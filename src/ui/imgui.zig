const std = @import("std");
const font = @import("../gfx/font.zig");

pub const Color = struct {
    r: u8,
    g: u8,
    b: u8,
    a: u8 = 255,

    pub fn packARGB(self: Color) u32 {
        return (@as(u32, self.a) << 24) | (@as(u32, self.r) << 16) | (@as(u32, self.g) << 8) | @as(u32, self.b);
    }

    pub fn fromARGB(argb: u32) Color {
        return Color{
            .a = @intCast((argb >> 24) & 0xFF),
            .r = @intCast((argb >> 16) & 0xFF),
            .g = @intCast((argb >> 8) & 0xFF),
            .b = @intCast(argb & 0xFF),
        };
    }
};

pub const Rect = struct {
    x: i32,
    y: i32,
    width: u32,
    height: u32,

    pub fn contains(self: Rect, x: i32, y: i32) bool {
        return x >= self.x and x < self.x + @as(i32, @intCast(self.width)) and
            y >= self.y and y < self.y + @as(i32, @intCast(self.height));
    }
};

pub const IMGUI = struct {
    allocator: std.mem.Allocator,
    mouse_x: i32 = 0,
    mouse_y: i32 = 0,
    mouse_down: bool = false,
    hot_id: ?u32 = null,
    active_id: ?u32 = null,
    next_id: u32 = 1,
    font: font.Font,

    pub fn init(allocator: std.mem.Allocator) IMGUI {
        return IMGUI{
            .allocator = allocator,
            .font = font.Font.init(),
        };
    }

    pub fn deinit(self: *IMGUI) void {
        _ = self;
    }

    pub fn beginFrame(self: *IMGUI, mouse_x: i32, mouse_y: i32, mouse_down: bool) void {
        self.mouse_x = mouse_x;
        self.mouse_y = mouse_y;
        self.mouse_down = mouse_down;

        if (!mouse_down) {
            self.active_id = null;
        }
    }

    fn generateId(self: *IMGUI) u32 {
        const id = self.next_id;
        self.next_id += 1;
        return id;
    }

    fn isHot(self: *IMGUI, id: u32) bool {
        return self.hot_id == id;
    }

    fn isActive(self: *IMGUI, id: u32) bool {
        return self.active_id == id;
    }

    fn isPressed(self: *IMGUI, id: u32) bool {
        return self.isActive(id) and !self.mouse_down;
    }

    pub fn button(self: *IMGUI, backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, text: []const u8) bool {
        const id = self.generateId();
        const rect = Rect{ .x = x, .y = y, .width = w, .height = h };

        // Update hot/active state
        if (rect.contains(self.mouse_x, self.mouse_y)) {
            self.hot_id = id;
            if (self.mouse_down and self.active_id == null) {
                self.active_id = id;
            }
        }

        // Draw button
        var color: Color = Color{ .r = 60, .g = 60, .b = 60 }; // Default gray
        if (self.isActive(id)) {
            color = Color{ .r = 40, .g = 40, .b = 40 }; // Darker when pressed
        } else if (self.isHot(id)) {
            color = Color{ .r = 80, .g = 80, .b = 80 }; // Lighter when hovered
        }

        self.drawRect(backbuffer, width, height, x, y, w, h, color.packARGB());

        // Draw border
        const border_color = if (self.isActive(id)) Color{ .r = 100, .g = 100, .b = 100 } else Color{ .r = 120, .g = 120, .b = 120 };
        self.drawRectOutline(backbuffer, width, height, x, y, w, h, border_color.packARGB());

        // Draw text (centered)
        const text_metrics = self.font.measureText(text);
        const text_x = x + @as(i32, @intCast(w / 2)) - @as(i32, @intCast(text_metrics.width / 2));
        const text_y = y + @as(i32, @intCast(h / 2)) - @as(i32, @intCast(text_metrics.height / 2));
        self.font.drawText(backbuffer, width, height, text_x, text_y, text, (Color{ .r = 255, .g = 255, .b = 255, .a = 255 }).packARGB());

        return self.isPressed(id);
    }

    pub fn label(self: *IMGUI, backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, text: []const u8, color: u32) void {
        self.font.drawText(backbuffer, width, height, x, y, text, color);
    }

    pub fn slider(self: *IMGUI, backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, value: *f32, min: f32, max: f32) bool {
        const id = self.generateId();
        const rect = Rect{ .x = x, .y = y, .width = w, .height = h };

        // Update hot/active state
        if (rect.contains(self.mouse_x, self.mouse_y)) {
            self.hot_id = id;
            if (self.mouse_down and self.active_id == null) {
                self.active_id = id;
            }
        }

        // Update value if active
        var changed = false;
        if (self.isActive(id)) {
            const normalized = @as(f32, @floatFromInt(self.mouse_x - x)) / @as(f32, @floatFromInt(w));
            const new_value = min + normalized * (max - min);
            const clamped_value = std.math.clamp(new_value, min, max);
            if (clamped_value != value.*) {
                value.* = clamped_value;
                changed = true;
            }
        }

        // Draw slider track
        self.drawRect(backbuffer, width, height, x, y, w, h, (Color{ .r = 40, .g = 40, .b = 40, .a = 255 }).packARGB());

        // Draw slider thumb
        const thumb_width: u32 = 8;
        const thumb_x = x + @as(i32, @intFromFloat((value.* - min) / (max - min) * @as(f32, @floatFromInt(w - thumb_width))));
        const thumb_color = if (self.isActive(id)) Color{ .r = 200, .g = 200, .b = 200, .a = 255 } else Color{ .r = 160, .g = 160, .b = 160, .a = 255 };
        self.drawRect(backbuffer, width, height, thumb_x, y, thumb_width, h, thumb_color.packARGB());

        // Draw border
        self.drawRectOutline(backbuffer, width, height, x, y, w, h, (Color{ .r = 100, .g = 100, .b = 100, .a = 255 }).packARGB());

        return changed;
    }

    fn drawRect(_: *IMGUI, backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, color: u32) void {
        var yy: usize = 0;
        while (yy < h) : (yy += 1) {
            const sy = y + @as(i32, @intCast(yy));
            if (sy < 0 or sy >= @as(i32, @intCast(height))) continue;
            const row = backbuffer[@as(usize, @intCast(sy)) * width .. (@as(usize, @intCast(sy)) + 1) * width];
            var xx: usize = 0;
            while (xx < w) : (xx += 1) {
                const sx = x + @as(i32, @intCast(xx));
                if (sx < 0 or sx >= @as(i32, @intCast(width))) continue;
                row[@as(usize, @intCast(sx))] = color;
            }
        }
    }

    fn drawRectOutline(self: *IMGUI, backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, color: u32) void {
        // Top and bottom
        self.drawRect(backbuffer, width, height, x, y, w, 1, color);
        self.drawRect(backbuffer, width, height, x, y + @as(i32, @intCast(h - 1)), w, 1, color);
        // Left and right
        self.drawRect(backbuffer, width, height, x, y, 1, h, color);
        self.drawRect(backbuffer, width, height, x + @as(i32, @intCast(w - 1)), y, 1, h, color);
    }
};
