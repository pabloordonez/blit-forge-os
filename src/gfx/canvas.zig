const std = @import("std");
const color = @import("./color.zig");

/// Canvas represents a drawing surface with its own dimensions and drawing methods
pub const Canvas = struct {
    buffer: []u32,
    width: usize,
    height: usize,

    pub fn init(buffer: []u32, width: usize, height: usize) Canvas {
        return Canvas{
            .buffer = buffer,
            .width = width,
            .height = height,
        };
    }

    /// Draw a filled rectangle
    pub fn drawRect(self: *Canvas, x: i32, y: i32, w: u32, h: u32, color_argb: u32) void {
        var yy: usize = 0;
        while (yy < h) : (yy += 1) {
            const sy = y + @as(i32, @intCast(yy));
            if (sy < 0 or sy >= @as(i32, @intCast(self.height))) continue;
            const row = self.buffer[@as(usize, @intCast(sy)) * self.width .. (@as(usize, @intCast(sy)) + 1) * self.width];
            var xx: usize = 0;
            while (xx < w) : (xx += 1) {
                const sx = x + @as(i32, @intCast(xx));
                if (sx < 0 or sx >= @as(i32, @intCast(self.width))) continue;
                row[@as(usize, @intCast(sx))] = color_argb;
            }
        }
    }

    /// Draw a rectangle outline
    pub fn drawRectOutline(self: *Canvas, x: i32, y: i32, w: u32, h: u32, color_argb: u32) void {
        // Top and bottom
        self.drawRect(x, y, w, 1, color_argb);
        self.drawRect(x, y + @as(i32, @intCast(h - 1)), w, 1, color_argb);
        // Left and right
        self.drawRect(x, y, 1, h, color_argb);
        self.drawRect(x + @as(i32, @intCast(w - 1)), y, 1, h, color_argb);
    }

    /// Draw a filled circle
    pub fn drawCircle(self: *Canvas, center_x: i32, center_y: i32, radius: u32, color_argb: u32) void {
        const r = @as(i32, @intCast(radius));
        var y: i32 = -r;
        while (y <= r) : (y += 1) {
            var x: i32 = -r;
            while (x <= r) : (x += 1) {
                if (x * x + y * y <= r * r) {
                    const px = center_x + x;
                    const py = center_y + y;
                    if (px >= 0 and px < @as(i32, @intCast(self.width)) and
                        py >= 0 and py < @as(i32, @intCast(self.height)))
                    {
                        self.buffer[@as(usize, @intCast(py)) * self.width + @as(usize, @intCast(px))] = color_argb;
                    }
                }
            }
        }
    }

    /// Draw a line between two points
    pub fn drawLine(self: *Canvas, x1: i32, y1: i32, x2: i32, y2: i32, color_argb: u32) void {
        const dx = @abs(x2 - x1);
        const dy = @abs(y2 - y1);
        const sx = if (x1 < x2) 1 else -1;
        const sy = if (y1 < y2) 1 else -1;
        var err = dx - dy;

        var x = x1;
        var y = y1;

        while (true) {
            if (x >= 0 and x < @as(i32, @intCast(self.width)) and
                y >= 0 and y < @as(i32, @intCast(self.height)))
            {
                self.buffer[@as(usize, @intCast(y)) * self.width + @as(usize, @intCast(x))] = color_argb;
            }

            if (x == x2 and y == y2) break;

            const e2 = 2 * err;
            if (e2 > -dy) {
                err -= dy;
                x += sx;
            }
            if (e2 < dx) {
                err += dx;
                y += sy;
            }
        }
    }

    /// Clear the entire canvas with a color
    pub fn clear(self: *Canvas, color_argb: u32) void {
        for (self.buffer) |*pixel| {
            pixel.* = color_argb;
        }
    }

    /// Blend two colors using alpha blending
    pub fn blendColors(self: *Canvas, background: u32, foreground: u32) u32 {
        _ = self;
        const bg_a = (background >> 24) & 0xFF;
        const bg_r = (background >> 16) & 0xFF;
        const bg_g = (background >> 8) & 0xFF;
        const bg_b = background & 0xFF;

        const fg_a = (foreground >> 24) & 0xFF;
        const fg_r = (foreground >> 16) & 0xFF;
        const fg_g = (foreground >> 8) & 0xFF;
        const fg_b = foreground & 0xFF;

        const alpha = fg_a;
        const inv_alpha = 255 - alpha;

        const r = (@as(u32, bg_r) * inv_alpha + @as(u32, fg_r) * alpha) / 255;
        const g = (@as(u32, bg_g) * inv_alpha + @as(u32, fg_g) * alpha) / 255;
        const b = (@as(u32, bg_b) * inv_alpha + @as(u32, fg_b) * alpha) / 255;

        return (bg_a << 24) | (r << 16) | (g << 8) | b;
    }

    /// Get the width of the canvas
    pub fn getWidth(self: *const Canvas) usize {
        return self.width;
    }

    /// Get the height of the canvas
    pub fn getHeight(self: *const Canvas) usize {
        return self.height;
    }

    /// Get a pixel at the specified coordinates
    pub fn getPixel(self: *const Canvas, x: i32, y: i32) ?u32 {
        if (x < 0 or x >= @as(i32, @intCast(self.width)) or
            y < 0 or y >= @as(i32, @intCast(self.height)))
        {
            return null;
        }
        return self.buffer[@as(usize, @intCast(y)) * self.width + @as(usize, @intCast(x))];
    }

    /// Set a pixel at the specified coordinates
    pub fn setPixel(self: *Canvas, x: i32, y: i32, color_argb: u32) void {
        if (x >= 0 and x < @as(i32, @intCast(self.width)) and
            y >= 0 and y < @as(i32, @intCast(self.height)))
        {
            self.buffer[@as(usize, @intCast(y)) * self.width + @as(usize, @intCast(x))] = color_argb;
        }
    }
};
