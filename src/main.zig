const std = @import("std");
const c = @cImport({
    @cDefine("SDL_MAIN_HANDLED", "1");
    @cInclude("SDL.h");
});

const wm = @import("./ui/wm.zig");
const imgui = @import("./ui/imgui.zig");
const panels = @import("./ui/panels.zig");
const performance = @import("./ui/performance.zig");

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

fn drawRect(bb: []u32, w: usize, h: usize, x: i32, y: i32, rw: u32, rh: u32, color: u32) void {
    var yy: u32 = 0;
    while (yy < rh) : (yy += 1) {
        const sy = y + @as(i32, @intCast(yy));
        if (sy < 0 or sy >= @as(i32, @intCast(h))) continue;
        const row = bb[@as(usize, @intCast(sy)) * w .. (@as(usize, @intCast(sy)) + 1) * w];
        var xx: u32 = 0;
        while (xx < rw) : (xx += 1) {
            const sx = x + @as(i32, @intCast(xx));
            if (sx < 0 or sx >= @as(i32, @intCast(w))) continue;
            row[@as(usize, @intCast(sx))] = color;
        }
    }
}

fn drawRectOutline(bb: []u32, w: usize, h: usize, x: i32, y: i32, rw: u32, rh: u32, color: u32) void {
    // Top and bottom
    drawRect(bb, w, h, x, y, rw, 1, color);
    drawRect(bb, w, h, x, y + @as(i32, @intCast(rh - 1)), rw, 1, color);
    // Left and right
    drawRect(bb, w, h, x, y, 1, rh, color);
    drawRect(bb, w, h, x + @as(i32, @intCast(rw - 1)), y, 1, rh, color);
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

    // Initialize UI systems
    var backplane = wm.Backplane.init(gpa);
    defer backplane.deinit();

    var gui = imgui.IMGUI.init(gpa);
    defer gui.deinit();

    var panel_system = panels.PanelSystem.init(gpa);
    defer panel_system.deinit();

    var perf_overlay = performance.PerformanceOverlay.init(gpa);
    defer perf_overlay.deinit();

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

    // VM preview will be implemented in M2

    // Create initial panels
    _ = try panel_system.addPanel(.project, 8, 8, 280, 200, "Project");
    _ = try panel_system.addPanel(.vm_preview, 8, 220, 280, 200, "VM Preview");
    _ = try panel_system.addPanel(.console, 8, 432, 280, 280, "Console");
    _ = try panel_system.addPanel(.script_editor, 300, 8, 680, 400, "ScriptBook");
    _ = try panel_system.addPanel(.pixel_editor, 300, 420, 680, 292, "PixelBench");

    // Create a test window
    _ = try backplane.createWindow(400, 100, 400, 300, "Test Window", wm.WindowFlags{ .resizable = true });

    var running = true;
    var last_ticks: u32 = c.SDL_GetTicks();
    var t: f32 = 0.0;
    var mouse_x: i32 = 0;
    var mouse_y: i32 = 0;
    var mouse_down: bool = false;
    var slider_value: f32 = 0.5;

    // Get actual window size for coordinate scaling
    var actual_width: c_int = 0;
    var actual_height: c_int = 0;
    c.SDL_GetWindowSize(@ptrCast(window), &actual_width, &actual_height);
    var scale_x = @as(f32, @floatFromInt(actual_width)) / @as(f32, @floatFromInt(Width));
    var scale_y = @as(f32, @floatFromInt(actual_height)) / @as(f32, @floatFromInt(Height));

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
                c.SDL_WINDOWEVENT => {
                    if (ev.window.event == c.SDL_WINDOWEVENT_RESIZED) {
                        // Update scale factors when window is resized
                        actual_width = ev.window.data1;
                        actual_height = ev.window.data2;
                        scale_x = @as(f32, @floatFromInt(actual_width)) / @as(f32, @floatFromInt(Width));
                        scale_y = @as(f32, @floatFromInt(actual_height)) / @as(f32, @floatFromInt(Height));
                    }
                },
                c.SDL_MOUSEMOTION => {
                    // Transform mouse coordinates from actual window size to internal coordinate system
                    mouse_x = @as(i32, @intFromFloat(@as(f32, @floatFromInt(ev.motion.x)) / scale_x));
                    mouse_y = @as(i32, @intFromFloat(@as(f32, @floatFromInt(ev.motion.y)) / scale_y));
                    backplane.handleMouseMove(mouse_x, mouse_y);
                    panel_system.handleMouseMove(mouse_x, mouse_y);
                },
                c.SDL_MOUSEBUTTONDOWN => {
                    if (ev.button.button == c.SDL_BUTTON_LEFT) {
                        mouse_down = true;
                        // Transform mouse coordinates from actual window size to internal coordinate system
                        const scaled_x = @as(i32, @intFromFloat(@as(f32, @floatFromInt(ev.button.x)) / scale_x));
                        const scaled_y = @as(i32, @intFromFloat(@as(f32, @floatFromInt(ev.button.y)) / scale_y));
                        backplane.handleMouseDown(scaled_x, scaled_y);
                        panel_system.handleMouseDown(scaled_x, scaled_y);
                    }
                },
                c.SDL_MOUSEBUTTONUP => {
                    if (ev.button.button == c.SDL_BUTTON_LEFT) {
                        mouse_down = false;
                        backplane.handleMouseUp();
                        panel_system.handleMouseUp();
                    }
                },
                else => {},
            }
        }

        const now = c.SDL_GetTicks();
        const dt_ms = now - last_ticks;
        last_ticks = now;
        t += @as(f32, @floatFromInt(dt_ms)) / 1000.0;

        // Update performance overlay
        perf_overlay.update(now);

        // Begin IMGUI frame
        gui.beginFrame(mouse_x, mouse_y, mouse_down);

        // VM preview animation will be implemented in M2

        // Compose editor backbuffer
        clearBackbuffer(backbuffer, packARGB(0xFF, 0x12, 0x14, 0x18)); // dark slate

        // Render panels
        panel_system.render(backbuffer, Width, Height, &gui);

        // Render windows
        for (backplane.windows.items) |*win| {
            // Draw window background
            drawRect(backbuffer, Width, Height, win.x, win.y, win.width, win.height, packARGB(0xFF, 0x2A, 0x2A, 0x2A));

            // Draw window title bar
            drawRect(backbuffer, Width, Height, win.x, win.y, win.width, 24, packARGB(0xFF, 0x40, 0x40, 0x40));

            // Draw window title
            gui.label(backbuffer, Width, Height, win.x + 8, win.y + 4, win.title, packARGB(0xFF, 0xFF, 0xFF, 0xFF));

            // Draw window border
            drawRectOutline(backbuffer, Width, Height, win.x, win.y, win.width, win.height, packARGB(0xFF, 0x60, 0x60, 0x60));

            // Draw some test content in the window
            if (gui.button(backbuffer, Width, Height, win.x + 10, win.y + 30, 80, 24, "Test Button")) {
                std.debug.print("Button clicked!\n", .{});
            }

            _ = gui.slider(backbuffer, Width, Height, win.x + 10, win.y + 60, 100, 20, &slider_value, 0.0, 1.0);
        }

        // VM preview will be moved to VM preview panel in M2

        // Render performance overlay
        perf_overlay.render(backbuffer, Width, Height, &gui);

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
