const std = @import("std");

// Generic drawing functions for UI elements
// This module provides low-level drawing primitives that can be used by any UI element

/// Draw a filled rectangle to the backbuffer
/// @param backbuffer: The target buffer to draw to (RGBA8888 format)
/// @param width: Width of the backbuffer
/// @param height: Height of the backbuffer
/// @param x: X position of the rectangle
/// @param y: Y position of the rectangle
/// @param w: Width of the rectangle
/// @param h: Height of the rectangle
/// @param color: Color in ARGB8888 format
pub fn drawRect(backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, color: u32) void {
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

/// Draw a rectangle outline to the backbuffer
/// @param backbuffer: The target buffer to draw to (RGBA8888 format)
/// @param width: Width of the backbuffer
/// @param height: Height of the backbuffer
/// @param x: X position of the rectangle
/// @param y: Y position of the rectangle
/// @param w: Width of the rectangle
/// @param h: Height of the rectangle
/// @param color: Color in ARGB8888 format
pub fn drawRectOutline(backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, color: u32) void {
    // Top and bottom
    drawRect(backbuffer, width, height, x, y, w, 1, color);
    drawRect(backbuffer, width, height, x, y + @as(i32, @intCast(h - 1)), w, 1, color);
    // Left and right
    drawRect(backbuffer, width, height, x, y, 1, h, color);
    drawRect(backbuffer, width, height, x + @as(i32, @intCast(w - 1)), y, 1, h, color);
}

/// Draw a filled circle to the backbuffer
/// @param backbuffer: The target buffer to draw to (RGBA8888 format)
/// @param width: Width of the backbuffer
/// @param height: Height of the backbuffer
/// @param center_x: X position of the circle center
/// @param center_y: Y position of the circle center
/// @param radius: Radius of the circle
/// @param color: Color in ARGB8888 format
pub fn drawCircle(backbuffer: []u32, width: usize, height: usize, center_x: i32, center_y: i32, radius: u32, color: u32) void {
    const r = @as(i32, @intCast(radius));
    var y: i32 = -r;
    while (y <= r) : (y += 1) {
        var x: i32 = -r;
        while (x <= r) : (x += 1) {
            if (x * x + y * y <= r * r) {
                const px = center_x + x;
                const py = center_y + y;
                if (px >= 0 and px < @as(i32, @intCast(width)) and py >= 0 and py < @as(i32, @intCast(height))) {
                    backbuffer[@as(usize, @intCast(py)) * width + @as(usize, @intCast(px))] = color;
                }
            }
        }
    }
}

/// Draw a line between two points
/// @param backbuffer: The target buffer to draw to (RGBA8888 format)
/// @param width: Width of the backbuffer
/// @param height: Height of the backbuffer
/// @param x1: X position of the first point
/// @param y1: Y position of the first point
/// @param x2: X position of the second point
/// @param y2: Y position of the second point
/// @param color: Color in ARGB8888 format
pub fn drawLine(backbuffer: []u32, width: usize, height: usize, x1: i32, y1: i32, x2: i32, y2: i32, color: u32) void {
    const dx = @abs(x2 - x1);
    const dy = @abs(y2 - y1);
    const sx = if (x1 < x2) 1 else -1;
    const sy = if (y1 < y2) 1 else -1;
    var err = dx - dy;

    var x = x1;
    var y = y1;

    while (true) {
        if (x >= 0 and x < @as(i32, @intCast(width)) and y >= 0 and y < @as(i32, @intCast(height))) {
            backbuffer[@as(usize, @intCast(y)) * width + @as(usize, @intCast(x))] = color;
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

/// Clear the entire backbuffer with a solid color
/// @param backbuffer: The target buffer to clear (RGBA8888 format)
/// @param color: Color in ARGB8888 format
pub fn clearBuffer(backbuffer: []u32, color: u32) void {
    @memset(std.mem.sliceAsBytes(backbuffer), 0);
    // Fill 32-bit color quickly
    var i: usize = 0;
    while (i < backbuffer.len) : (i += 1) backbuffer[i] = color;
}

/// Blend two colors using alpha blending
/// @param src: Source color (RGBA8888)
/// @param dst: Destination color (RGBA8888)
/// @return Blended color (RGBA8888)
pub fn blendColors(src: u32, dst: u32) u32 {
    const src_a = @as(u8, @truncate(src >> 24));
    const src_r = @as(u8, @truncate(src >> 16));
    const src_g = @as(u8, @truncate(src >> 8));
    const src_b = @as(u8, @truncate(src));

    const dst_a = @as(u8, @truncate(dst >> 24));
    const dst_r = @as(u8, @truncate(dst >> 16));
    const dst_g = @as(u8, @truncate(dst >> 8));
    const dst_b = @as(u8, @truncate(dst));

    const alpha = src_a;
    const inv_alpha = 255 - alpha;

    const new_r = (src_r * alpha + dst_r * inv_alpha) / 255;
    const new_g = (src_g * alpha + dst_g * inv_alpha) / 255;
    const new_b = (src_b * alpha + dst_b * inv_alpha) / 255;
    const new_a = @max(src_a, dst_a);

    return (@as(u32, new_a) << 24) | (@as(u32, new_r) << 16) | (@as(u32, new_g) << 8) | @as(u32, new_b);
}
