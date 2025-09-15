// Shared color utilities for the graphics system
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

    // Common color constants
    pub const BLACK = Color{ .r = 0x00, .g = 0x00, .b = 0x00, .a = 0xFF };
    pub const WHITE = Color{ .r = 0xFF, .g = 0xFF, .b = 0xFF, .a = 0xFF };
    pub const RED = Color{ .r = 0xFF, .g = 0x00, .b = 0x00, .a = 0xFF };
    pub const GREEN = Color{ .r = 0x00, .g = 0xFF, .b = 0x00, .a = 0xFF };
    pub const BLUE = Color{ .r = 0x00, .g = 0x00, .b = 0xFF, .a = 0xFF };
    pub const GRAY = Color{ .r = 0x80, .g = 0x80, .b = 0x80, .a = 0xFF };
    pub const DARK_GRAY = Color{ .r = 0x40, .g = 0x40, .b = 0x40, .a = 0xFF };
    pub const LIGHT_GRAY = Color{ .r = 0xC0, .g = 0xC0, .b = 0xC0, .a = 0xFF };
};
