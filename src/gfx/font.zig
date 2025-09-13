const std = @import("std");

// Simple 8x8 bitmap font data (placeholder - would be loaded from file in real implementation)
const FONT_WIDTH = 8;
const FONT_HEIGHT = 8;
const FONT_CHARS = 95; // ASCII 32-126

// Simple font data - each character is 8 bytes (8x8 bits)
const font_data = [_]u64{
    0x0000000000000000, // space (32)
    0x1818181818001818, // ! (33)
    0x6C6C6C0000000000, // " (34)
    0x6C6CFE6CFE6C6C00, // # (35)
    0x187C067C603C1800, // $ (36)
    0x0066CC1830660000, // % (37)
    0x386C6C386D663B00, // & (38)
    0x1818180000000000, // ' (39)
    0x0C18303030180C00, // ( (40)
    0x30180C0C0C183000, // ) (41)
    0x006C38FE386C0000, // * (42)
    0x0018187E18180000, // + (43)
    0x0000000000181830, // , (44)
    0x0000007E00000000, // - (45)
    0x0000000000181800, // . (46)
    0x00060C1830600000, // / (47)
    0x3C666E7666663C00, // 0 (48)
    0x1838181818187E00, // 1 (49)
    0x3C66060C18307E00, // 2 (50)
    0x3C66061C06663C00, // 3 (51)
    0x060E1E667F060600, // 4 (52)
    0x7E607C0606663C00, // 5 (53)
    0x3C60607C66663C00, // 6 (54)
    0x7E060C1818181800, // 7 (55)
    0x3C66663C66663C00, // 8 (56)
    0x3C66663E06663C00, // 9 (57)
    0x0000181800181800, // : (58)
    0x0000181800181830, // ; (59)
    0x0C18306030180C00, // < (60)
    0x00007E007E000000, // = (61)
    0x30180C060C183000, // > (62)
    0x3C66060C18001800, // ? (63)
    0x3C666E6A6E603C00, // @ (64)
    0x3C66667E66666600, // A (65)
    0x7C66667C66667C00, // B (66)
    0x3C66606060663C00, // C (67)
    0x786C6666666C7800, // D (68)
    0x7E60607C60607E00, // E (69)
    0x7E60607C60606000, // F (70)
    0x3C66606E66663C00, // G (71)
    0x6666667E66666600, // H (72)
    0x3C18181818183C00, // I (73)
    0x1E0C0C0C0C6C3800, // J (74)
    0x666C7870786C6600, // K (75)
    0x6060606060607E00, // L (76)
    0x63777F6B63636300, // M (77)
    0x66766E5E56666600, // N (78)
    0x3C66666666663C00, // O (79)
    0x7C66667C60606000, // P (80)
    0x3C6666666A6C3600, // Q (81)
    0x7C66667C6C666600, // R (82)
    0x3C60603C06663C00, // S (83)
    0x7E18181818181800, // T (84)
    0x6666666666663C00, // U (85)
    0x66666666663C1800, // V (86)
    0x63636B7F77636300, // W (87)
    0x66663C183C666600, // X (88)
    0x6666663C18181800, // Y (89)
    0x7E060C1830607E00, // Z (90)
    0x3C30303030303C00, // [ (91)
    0x006030180C060000, // \ (92)
    0x3C0C0C0C0C0C3C00, // ] (93)
    0x183C660000000000, // ^ (94)
    0x000000000000FF00, // _ (95)
    0x3018180000000000, // ` (96)
    0x003C067E663E0000, // a (97)
    0x60607C66667C0000, // b (98)
    0x003C6060603C0000, // c (99)
    0x06063E66663E0000, // d (100)
    0x003C667E603C0000, // e (101)
    0x0E183C1818180000, // f (102)
    0x003E66663E063C00, // g (103)
    0x60607C6666660000, // h (104)
    0x1800181818180000, // i (105)
    0x0C000C0C0C6C3800, // j (106)
    0x6060666C786C0000, // k (107)
    0x1818181818180000, // l (108)
    0x007E6B6B6B630000, // m (109)
    0x007C666666660000, // n (110)
    0x003C6666663C0000, // o (111)
    0x007C66667C606000, // p (112)
    0x003E66663E060600, // q (113)
    0x007C666060600000, // r (114)
    0x003C603C066C0000, // s (115)
    0x183C1818180E0000, // t (116)
    0x00666666663E0000, // u (117)
    0x006666663C180000, // v (118)
    0x00636B6B7E360000, // w (119)
    0x00663C183C660000, // x (120)
    0x006666663E063C00, // y (121)
    0x007E0C18307E0000, // z (122)
    0x0E18187018180E00, // { (123)
    0x1818181818181800, // | (124)
    0x7018180E18187000, // } (125)
    0x3B6E000000000000, // ~ (126)
};

pub const Font = struct {
    width: u32 = FONT_WIDTH,
    height: u32 = FONT_HEIGHT,

    pub fn init() Font {
        return Font{};
    }

    pub fn drawChar(self: *const Font, backbuffer: []u32, buffer_width: usize, buffer_height: usize, x: i32, y: i32, char: u8, color: u32) void {
        if (char < 32 or char > 126) return; // Only printable ASCII

        const char_index = char - 32;
        const font_row = font_data[char_index];

        var py: usize = 0;
        while (py < self.height) : (py += 1) {
            const sy = y + @as(i32, @intCast(py));
            if (sy < 0 or sy >= @as(i32, @intCast(buffer_height))) continue;

            const row = backbuffer[@as(usize, @intCast(sy)) * buffer_width .. (@as(usize, @intCast(sy)) + 1) * buffer_width];
            const bit_row = @as(u8, @intCast((font_row >> (@as(u6, @intCast(self.height - 1 - py)) * 8)) & 0xFF));

            var px: usize = 0;
            while (px < self.width) : (px += 1) {
                const sx = x + @as(i32, @intCast(px));
                if (sx < 0 or sx >= @as(i32, @intCast(buffer_width))) continue;

                const bit = (bit_row >> (@as(u3, @intCast(self.width - 1 - px)))) & 1;
                if (bit != 0) {
                    row[@as(usize, @intCast(sx))] = color;
                }
            }
        }
    }

    pub fn drawText(self: *const Font, backbuffer: []u32, buffer_width: usize, buffer_height: usize, x: i32, y: i32, text: []const u8, color: u32) void {
        var char_x = x;
        for (text) |char| {
            if (char == ' ') {
                char_x += @as(i32, @intCast(self.width));
                continue;
            }

            self.drawChar(backbuffer, buffer_width, buffer_height, char_x, y, char, color);
            char_x += @as(i32, @intCast(self.width));
        }
    }

    pub fn measureText(self: *const Font, text: []const u8) struct { width: u32, height: u32 } {
        var width: u32 = 0;
        for (text) |char| {
            if (char == ' ') {
                width += self.width;
            } else {
                width += self.width;
            }
        }
        return .{ .width = width, .height = self.height };
    }
};
