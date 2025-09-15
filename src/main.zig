const std = @import("std");
const c = @cImport({
    @cDefine("SDL_MAIN_HANDLED", "1");
    @cInclude("SDL.h");
});

const ui_manager = @import("./ui/ui_manager.zig");
const elements = @import("./ui/elements.zig");
const performance = @import("./ui/performance.zig");
const gfx_color = @import("./gfx/color.zig");
const canvas = @import("./gfx/canvas.zig");
const drawing = @import("./gfx/drawing.zig");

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

// These functions are now available in the drawing module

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
    var ui = ui_manager.UIManager.init(gpa);
    defer ui.deinit();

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

    // Create initial panels using the new vtable-based element system
    var project_panel = try gpa.create(elements.Panel);
    defer gpa.destroy(project_panel);
    project_panel.* = elements.Panel.init(gpa, ui.generateId(), 8, 8, 280, 200, "Project");
    var project_element = elements.Element{
        .vtable = &elements.Panel.vtable,
        .data = @ptrCast(project_panel),
        .element = &project_panel.element,
    };
    try ui.addElement(&project_element);

    var vm_preview_panel = try gpa.create(elements.Panel);
    defer gpa.destroy(vm_preview_panel);
    vm_preview_panel.* = elements.Panel.init(gpa, ui.generateId(), 8, 220, 280, 200, "VM Preview");
    var vm_preview_element = elements.Element{
        .vtable = &elements.Panel.vtable,
        .data = @ptrCast(vm_preview_panel),
        .element = &vm_preview_panel.element,
    };
    try ui.addElement(&vm_preview_element);

    var console_panel = try gpa.create(elements.Panel);
    defer gpa.destroy(console_panel);
    console_panel.* = elements.Panel.init(gpa, ui.generateId(), 8, 432, 280, 280, "Console");
    var console_element = elements.Element{
        .vtable = &elements.Panel.vtable,
        .data = @ptrCast(console_panel),
        .element = &console_panel.element,
    };
    try ui.addElement(&console_element);

    var script_editor_panel = try gpa.create(elements.Panel);
    defer gpa.destroy(script_editor_panel);
    script_editor_panel.* = elements.Panel.init(gpa, ui.generateId(), 300, 8, 680, 400, "ScriptBook");
    var script_editor_element = elements.Element{
        .vtable = &elements.Panel.vtable,
        .data = @ptrCast(script_editor_panel),
        .element = &script_editor_panel.element,
    };
    try ui.addElement(&script_editor_element);

    var pixel_editor_panel = try gpa.create(elements.Panel);
    defer gpa.destroy(pixel_editor_panel);
    pixel_editor_panel.* = elements.Panel.init(gpa, ui.generateId(), 300, 420, 680, 292, "PixelBench");
    var pixel_editor_element = elements.Element{
        .vtable = &elements.Panel.vtable,
        .data = @ptrCast(pixel_editor_panel),
        .element = &pixel_editor_panel.element,
    };
    try ui.addElement(&pixel_editor_element);

    // Create a test window
    var test_window = try gpa.create(elements.Window);
    defer gpa.destroy(test_window);
    test_window.* = elements.Window.init(gpa, ui.generateId(), 400, 100, 400, 300, "Test Window");
    var test_window_element = elements.Element{
        .vtable = &elements.Window.vtable,
        .data = @ptrCast(test_window),
        .element = &test_window.element,
    };

    // Add children to the window first (accounting for 24px title bar)
    var test_button = try gpa.create(elements.Button);
    defer gpa.destroy(test_button);
    test_button.* = elements.Button.init(gpa, ui.generateId(), 10, 54, 80, 24, "Test Button"); // 30 + 24 = 54
    var test_button_element = elements.Element{
        .vtable = &elements.Button.vtable,
        .data = @ptrCast(test_button),
        .element = &test_button.element,
    };

    var test_slider = try gpa.create(elements.Slider);
    defer gpa.destroy(test_slider);
    test_slider.* = elements.Slider.init(gpa, ui.generateId(), 10, 84, 100, 20, 0.5, 0.0, 1.0); // 60 + 24 = 84
    var test_slider_element = elements.Element{
        .vtable = &elements.Slider.vtable,
        .data = @ptrCast(test_slider),
        .element = &test_slider.element,
    };

    try test_window_element.element.addChild(&test_button_element);
    try test_window_element.element.addChild(&test_slider_element);

    // Add the window to root elements (now with children)
    try ui.addElement(&test_window_element);

    // Example: Define custom event types (completely extensible!)
    const CustomEventTypes = struct {
        pub const MY_CUSTOM_EVENT: u32 = elements.InputEventTypes.USER_DEFINED_START + 1;
        pub const ANOTHER_EVENT: u32 = elements.InputEventTypes.USER_DEFINED_START + 2;
    };

    // Example: Subscribe to generic input events
    const handleInputEvent = struct {
        fn handler(context: *anyopaque, event: elements.Event) void {
            _ = context;
            std.debug.print("Input event received! Type: 0x{x}, Source: {d}\n", .{ event.type_id, event.source_id });
        }
    }.handler;

    // Subscribe to generic pointer events - any element can emit these
    try ui.subscribe(elements.InputEventTypes.POINTER_UP, handleInputEvent, @ptrFromInt(0x1234));
    try ui.subscribe(elements.InputEventTypes.POINTER_MOVE, handleInputEvent, @ptrFromInt(0x5678));
    try ui.subscribe(CustomEventTypes.MY_CUSTOM_EVENT, handleInputEvent, @ptrFromInt(0x9ABC));

    var running = true;
    var last_ticks: u32 = c.SDL_GetTicks();
    var t: f32 = 0.0;
    var mouse_x: i32 = 0;
    var mouse_y: i32 = 0;
    var mouse_down: bool = false;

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
                    ui.handleMouseMove(mouse_x, mouse_y);
                },
                c.SDL_MOUSEBUTTONDOWN => {
                    if (ev.button.button == c.SDL_BUTTON_LEFT) {
                        mouse_down = true;
                        // Transform mouse coordinates from actual window size to internal coordinate system
                        const scaled_x = @as(i32, @intFromFloat(@as(f32, @floatFromInt(ev.button.x)) / scale_x));
                        const scaled_y = @as(i32, @intFromFloat(@as(f32, @floatFromInt(ev.button.y)) / scale_y));
                        ui.handleMouseDown(scaled_x, scaled_y);
                    }
                },
                c.SDL_MOUSEBUTTONUP => {
                    if (ev.button.button == c.SDL_BUTTON_LEFT) {
                        mouse_down = false;
                        ui.handleMouseUp(mouse_x, mouse_y);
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

        // VM preview animation will be implemented in M2

        // Compose editor backbuffer
        const dark_slate = gfx_color.Color{ .r = 0x12, .g = 0x14, .b = 0x18, .a = 0xFF };
        var canvas_obj = canvas.Canvas.init(backbuffer, Width, Height);
        canvas_obj.clear(dark_slate.packARGB()); // dark slate

        // Render UI using the new component system
        ui.render(backbuffer, Width, Height);

        // VM preview will be moved to VM preview panel in M2

        // Render performance overlay
        perf_overlay.render(backbuffer, Width, Height);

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
