const std = @import("std");

pub const WindowId = u32;
pub const WindowFlags = packed struct {
    resizable: bool = false,
    movable: bool = true,
    closable: bool = true,
    focused: bool = false,
    _padding: u28 = 0,
};

pub const Window = struct {
    id: WindowId,
    x: i32,
    y: i32,
    width: u32,
    height: u32,
    title: []const u8,
    flags: WindowFlags,
    content: ?*anyopaque = null,
    content_type: ContentType = .none,

    pub const ContentType = enum {
        none,
        vm_preview,
        script_editor,
        pixel_editor,
        console,
    };
};

pub const Backplane = struct {
    allocator: std.mem.Allocator,
    windows: std.ArrayList(Window),
    next_window_id: WindowId = 1,
    focused_window: ?WindowId = null,
    drag_state: ?struct {
        window_id: WindowId,
        drag_x: i32,
        drag_y: i32,
    } = null,

    pub fn init(allocator: std.mem.Allocator) Backplane {
        return Backplane{
            .allocator = allocator,
            .windows = std.ArrayList(Window).init(allocator),
        };
    }

    pub fn deinit(self: *Backplane) void {
        self.windows.deinit();
    }

    pub fn createWindow(self: *Backplane, x: i32, y: i32, width: u32, height: u32, title: []const u8, flags: WindowFlags) !WindowId {
        const id = self.next_window_id;
        self.next_window_id += 1;

        const window = Window{
            .id = id,
            .x = x,
            .y = y,
            .width = width,
            .height = height,
            .title = title,
            .flags = flags,
        };

        try self.windows.append(window);
        return id;
    }

    pub fn getWindow(self: *Backplane, id: WindowId) ?*Window {
        for (self.windows.items) |*window| {
            if (window.id == id) return window;
        }
        return null;
    }

    pub fn focusWindow(self: *Backplane, id: WindowId) void {
        // Unfocus current window
        if (self.focused_window) |focused_id| {
            if (self.getWindow(focused_id)) |window| {
                window.flags.focused = false;
            }
        }

        // Focus new window
        if (self.getWindow(id)) |window| {
            window.flags.focused = true;
            self.focused_window = id;
        }
    }

    pub fn moveWindow(self: *Backplane, id: WindowId, x: i32, y: i32) void {
        if (self.getWindow(id)) |window| {
            window.x = x;
            window.y = y;
        }
    }

    pub fn resizeWindow(self: *Backplane, id: WindowId, width: u32, height: u32) void {
        if (self.getWindow(id)) |window| {
            if (window.flags.resizable) {
                window.width = width;
                window.height = height;
            }
        }
    }

    pub fn closeWindow(self: *Backplane, id: WindowId) void {
        if (self.getWindow(id)) |window| {
            if (window.flags.closable) {
                const index = for (self.windows.items, 0..) |w, i| {
                    if (w.id == id) break i;
                } else return;

                _ = self.windows.swapRemove(index);

                if (self.focused_window == id) {
                    self.focused_window = null;
                }
            }
        }
    }

    pub fn handleMouseDown(self: *Backplane, x: i32, y: i32) void {
        // Check if clicking on window title bar
        for (self.windows.items) |*window| {
            if (x >= window.x and x < window.x + @as(i32, @intCast(window.width)) and
                y >= window.y and y < window.y + 24)
            { // 24px title bar height

                self.focusWindow(window.id);

                if (window.flags.movable) {
                    self.drag_state = .{
                        .window_id = window.id,
                        .drag_x = x - window.x,
                        .drag_y = y - window.y,
                    };
                }
                break;
            }
        }
    }

    pub fn handleMouseMove(self: *Backplane, x: i32, y: i32) void {
        if (self.drag_state) |*drag| {
            if (self.getWindow(drag.window_id)) |window| {
                window.x = x - drag.drag_x;
                window.y = y - drag.drag_y;
            }
        }
    }

    pub fn handleMouseUp(self: *Backplane) void {
        self.drag_state = null;
    }

    pub fn getWindowAt(self: *Backplane, x: i32, y: i32) ?WindowId {
        // Check windows in reverse order (top to bottom)
        var i = self.windows.items.len;
        while (i > 0) {
            i -= 1;
            const window = self.windows.items[i];
            if (x >= window.x and x < window.x + @as(i32, @intCast(window.width)) and
                y >= window.y and y < window.y + @as(i32, @intCast(window.height)))
            {
                return window.id;
            }
        }
        return null;
    }
};
