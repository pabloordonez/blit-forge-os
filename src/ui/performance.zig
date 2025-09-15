const std = @import("std");
const font = @import("../gfx/font.zig");
const gfx_color = @import("../gfx/color.zig");
const drawing = @import("../gfx/drawing.zig");

pub const PerformanceOverlay = struct {
    allocator: std.mem.Allocator,
    frame_times: std.ArrayList(f32),
    max_samples: usize = 60, // 1 second at 60 FPS
    last_time: u64 = 0,
    frame_count: u32 = 0,
    fps: f32 = 0.0,
    avg_frame_time: f32 = 0.0,
    min_frame_time: f32 = 0.0,
    max_frame_time: f32 = 0.0,
    visible: bool = true,
    font: font.Font,

    pub fn init(allocator: std.mem.Allocator) PerformanceOverlay {
        return PerformanceOverlay{
            .allocator = allocator,
            .frame_times = std.ArrayList(f32).init(allocator),
            .font = font.Font.init(),
        };
    }

    pub fn deinit(self: *PerformanceOverlay) void {
        self.frame_times.deinit();
    }

    pub fn update(self: *PerformanceOverlay, current_time: u64) void {
        if (self.last_time == 0) {
            self.last_time = current_time;
            return;
        }

        const frame_time = @as(f32, @floatFromInt(current_time - self.last_time)) / 1000.0; // Convert to seconds
        self.last_time = current_time;

        // Add frame time to buffer
        if (self.frame_times.items.len >= self.max_samples) {
            _ = self.frame_times.swapRemove(0);
        }
        self.frame_times.append(frame_time) catch return;

        self.frame_count += 1;

        // Calculate statistics
        if (self.frame_times.items.len > 0) {
            var sum: f32 = 0.0;
            self.min_frame_time = self.frame_times.items[0];
            self.max_frame_time = self.frame_times.items[0];

            for (self.frame_times.items) |time| {
                sum += time;
                self.min_frame_time = @min(self.min_frame_time, time);
                self.max_frame_time = @max(self.max_frame_time, time);
            }

            self.avg_frame_time = sum / @as(f32, @floatFromInt(self.frame_times.items.len));
            self.fps = if (self.avg_frame_time > 0.0) 1.0 / self.avg_frame_time else 0.0;
        }
    }

    pub fn render(self: *PerformanceOverlay, backbuffer: []u32, width: usize, height: usize) void {
        if (!self.visible) return;

        const overlay_x: i32 = 10;
        const overlay_y: i32 = 10;
        const overlay_width: u32 = 200;
        const overlay_height: u32 = 120;

        // Draw overlay background
        drawing.drawRect(backbuffer, width, height, overlay_x, overlay_y, overlay_width, overlay_height, (gfx_color.Color{ .r = 0x00, .g = 0x00, .b = 0x00, .a = 0x80 }).packARGB());

        // Draw overlay border
        drawing.drawRectOutline(backbuffer, width, height, overlay_x, overlay_y, overlay_width, overlay_height, (gfx_color.Color{ .r = 0x40, .g = 0x40, .b = 0x40, .a = 0xFF }).packARGB());

        // Draw performance text
        var y_offset: i32 = overlay_y + 8;
        const line_height: i32 = 16;

        // FPS
        const fps_text = std.fmt.allocPrint(self.allocator, "FPS: {d:.1}", .{self.fps}) catch "FPS: --";
        defer self.allocator.free(fps_text);
        self.font.drawText(backbuffer, width, height, overlay_x + 8, y_offset, fps_text, gfx_color.Color.WHITE.packARGB());
        y_offset += line_height;

        // Frame time
        const frame_time_text = std.fmt.allocPrint(self.allocator, "Frame: {d:.2}ms", .{self.avg_frame_time * 1000.0}) catch "Frame: --ms";
        defer self.allocator.free(frame_time_text);
        self.font.drawText(backbuffer, width, height, overlay_x + 8, y_offset, frame_time_text, gfx_color.Color.WHITE.packARGB());
        y_offset += line_height;

        // Min/Max frame times
        const min_text = std.fmt.allocPrint(self.allocator, "Min: {d:.2}ms", .{self.min_frame_time * 1000.0}) catch "Min: --ms";
        defer self.allocator.free(min_text);
        self.font.drawText(backbuffer, width, height, overlay_x + 8, y_offset, min_text, (gfx_color.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
        y_offset += line_height;

        const max_text = std.fmt.allocPrint(self.allocator, "Max: {d:.2}ms", .{self.max_frame_time * 1000.0}) catch "Max: --ms";
        defer self.allocator.free(max_text);
        self.font.drawText(backbuffer, width, height, overlay_x + 8, y_offset, max_text, (gfx_color.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
        y_offset += line_height;

        // Frame count
        const frame_count_text = std.fmt.allocPrint(self.allocator, "Frames: {d}", .{self.frame_count}) catch "Frames: --";
        defer self.allocator.free(frame_count_text);
        self.font.drawText(backbuffer, width, height, overlay_x + 8, y_offset, frame_count_text, (gfx_color.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
    }
};
