const std = @import("std");
const c = @cImport({
    @cDefine("SDL_MAIN_HANDLED", "1");
    @cInclude("SDL.h");
});

const Width = 1280;
const Height = 720;

fn sdlCheck(ok: c_int) !void {
    if (ok != 0) return error.SDLError;
}

fn sdlPtrCheck(ptr: ?*anyopaque) !*anyopaque {
    if (ptr == null) return error.SDLError;
    return ptr.?;
}

fn packARGB(a: u8, r: u8, g: u8, b: u8) u32 {
    return (@as(u32, a) << 24) | (@as(u32, r) << 16) | (@as(u32, g) << 8) | @as(u32, b);
}

fn clearBackbuffer(bb: []u32, color: u32) void {
    @memset(std.mem.sliceAsBytes(bb), 0);
    // Fill 32-bit color quickly
    var i: usize = 0;
    while (i < bb.len) : (i += 1) bb[i] = color;
}

fn drawRect(bb: []u32, w: usize, h: usize, x: usize, y: usize, rw: usize, rh: usize, color: u32) void {
    var yy: usize = 0;
    while (yy < rh) : (yy += 1) {
        const sy = y + yy;
        if (sy >= h) break;
        const row = bb[sy * w .. (sy + 1) * w];
        var xx: usize = 0;
        while (xx < rw) : (xx += 1) {
            const sx = x + xx;
            if (sx >= w) break;
            row[sx] = color;
        }
    }
}

fn blitPal8ToARGB(dst: []u32, dst_w: usize, dst_h: usize, dst_x: usize, dst_y: usize, src: []const u8, src_w: usize, src_h: usize, scale: usize, palette: []const u32) void {
    var y: usize = 0;
    while (y < src_h) : (y += 1) {
        const row_off = y * src_w;
        var sy: usize = 0;
        while (sy < scale) : (sy += 1) {
            const dy = dst_y + y * scale + sy;
            if (dy >= dst_h) break;
            var x2: usize = 0;
            while (x2 < src_w) : (x2 += 1) {
                const idx = src[row_off + x2];
                const color = palette[idx];
                var sx: usize = 0;
                while (sx < scale) : (sx += 1) {
                    const dx = dst_x + x2 * scale + sx;
                    if (dx >= dst_w) break;
                    dst[dy * dst_w + dx] = color;
                }
            }
        }
    }
}

pub fn main() !void {
    var gpa = std.heap.page_allocator;

    if (c.SDL_Init(c.SDL_INIT_VIDEO | c.SDL_INIT_EVENTS | c.SDL_INIT_TIMER) != 0) {
        std.debug.print("SDL_Init failed: {s}\n", .{std.mem.span(c.SDL_GetError())});
        return error.SDLError;
    }
    defer c.SDL_Quit();

    const window = try sdlPtrCheck(c.SDL_CreateWindow(
        "BlitForge OS",
        c.SDL_WINDOWPOS_CENTERED,
        c.SDL_WINDOWPOS_CENTERED,
        Width,
        Height,
        c.SDL_WINDOW_SHOWN | c.SDL_WINDOW_RESIZABLE,
    ));
    defer c.SDL_DestroyWindow(@ptrCast(window));

    const renderer = try sdlPtrCheck(c.SDL_CreateRenderer(@ptrCast(window), -1, c.SDL_RENDERER_ACCELERATED | c.SDL_RENDERER_PRESENTVSYNC));
    defer c.SDL_DestroyRenderer(@ptrCast(renderer));

    const texture = try sdlPtrCheck(c.SDL_CreateTexture(@ptrCast(renderer), c.SDL_PIXELFORMAT_ARGB8888, c.SDL_TEXTUREACCESS_STREAMING, Width, Height));
    defer c.SDL_DestroyTexture(@ptrCast(texture));

    var backbuffer = try gpa.alloc(u32, Width * Height);
    defer gpa.free(backbuffer);

    // VM preview surface (pal8 test pattern)
    const vm_w: usize = 320;
    const vm_h: usize = 240;
    var vm_pixels = try gpa.alloc(u8, vm_w * vm_h);
    defer gpa.free(vm_pixels);
    var palette: [256]u32 = undefined;
    for (&palette, 0..) |*p, i| {
        const r: u8 = @intCast((i & 0xE0));
        const g: u8 = @intCast((i << 3) & 0xE0);
        const b: u8 = @intCast(((i << 6) & 0xC0));
        p.* = packARGB(0xFF, r, g, b);
    }

    var running = true;
    var last_ticks: u32 = c.SDL_GetTicks();
    var t: f32 = 0.0;

    while (running) {
        var ev: c.SDL_Event = undefined;
        while (c.SDL_PollEvent(&ev) != 0) {
            switch (ev.type) {
                c.SDL_QUIT => running = false,
                c.SDL_KEYDOWN => {
                    if (ev.key.keysym.sym == c.SDLK_ESCAPE) {
                        running = false;
                    }
                },
                else => {},
            }
        }

        const now = c.SDL_GetTicks();
        const dt_ms = now - last_ticks;
        last_ticks = now;
        t += @as(f32, @floatFromInt(dt_ms)) / 1000.0;

        // Fill VM preview with a simple animated pattern.
        var y: usize = 0;
        while (y < vm_h) : (y += 1) {
            var x: usize = 0;
            while (x < vm_w) : (x += 1) {
                const fx = @as(f32, @floatFromInt(x));
                const fy = @as(f32, @floatFromInt(y));
                const combined: f32 = @abs(@sin((fx + t * 60.0) * 0.05) * 127.0 + @cos((fy - t * 40.0) * 0.05) * 127.0);
                const clamped: f32 = @min(combined, 255.0);
                const v: u8 = @intFromFloat(clamped);
                vm_pixels[y * vm_w + x] = v;
            }
        }

        // Compose editor backbuffer
        clearBackbuffer(backbuffer, packARGB(0xFF, 0x12, 0x14, 0x18)); // dark slate
        // Panels
        drawRect(backbuffer, Width, Height, 8, 8, 280, Height - 16, packARGB(0xFF, 0x1E, 0x23, 0x26)); // left panel
        drawRect(backbuffer, Width, Height, Width - 288, 8, 280, Height - 16, packARGB(0xFF, 0x1E, 0x23, 0x26)); // right panel
        // VM preview centered
        const scale: usize = 2; // 320x240 -> 640x480
        const vm_dx: usize = (Width - vm_w * scale) / 2;
        const vm_dy: usize = (Height - vm_h * scale) / 2;
        blitPal8ToARGB(backbuffer, Width, Height, vm_dx, vm_dy, vm_pixels, vm_w, vm_h, scale, &palette);

        // Upload backbuffer to SDL texture
        var pitch: c_int = 0;
        var pixels_ptr: ?*anyopaque = null;
        if (c.SDL_LockTexture(@ptrCast(texture), null, &pixels_ptr, &pitch) != 0) {
            std.debug.print("SDL_LockTexture failed: {s}\n", .{std.mem.span(c.SDL_GetError())});
            break;
        }
        const row_bytes = Width * 4;
        const dst_bytes = @as([*]u8, @ptrCast(pixels_ptr.?));
        var row: usize = 0;
        while (row < Height) : (row += 1) {
            const src_slice = std.mem.sliceAsBytes(backbuffer[row * Width .. (row + 1) * Width]);
            const dst_off: usize = row * @as(usize, @intCast(pitch));
            std.mem.copyForwards(u8, dst_bytes[dst_off .. dst_off + row_bytes], src_slice);
        }
        c.SDL_UnlockTexture(@ptrCast(texture));

        _ = c.SDL_SetRenderDrawColor(@ptrCast(renderer), 0, 0, 0, 255);
        _ = c.SDL_RenderClear(@ptrCast(renderer));
        _ = c.SDL_RenderCopy(@ptrCast(renderer), @ptrCast(texture), null, null);
        c.SDL_RenderPresent(@ptrCast(renderer));
    }
}
