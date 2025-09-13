const std = @import("std");
const wm = @import("./wm.zig");
const imgui = @import("./imgui.zig");

pub const PanelType = enum {
    project,
    vm_preview,
    console,
    script_editor,
    pixel_editor,
};

pub const Panel = struct {
    id: u32,
    type: PanelType,
    x: i32,
    y: i32,
    width: u32,
    height: u32,
    title: []const u8,
    resizable: bool = true,
    visible: bool = true,

    pub fn init(id: u32, @"type": PanelType, x: i32, y: i32, width: u32, height: u32, title: []const u8) Panel {
        return Panel{
            .id = id,
            .type = @"type",
            .x = x,
            .y = y,
            .width = width,
            .height = height,
            .title = title,
        };
    }
};

pub const PanelSystem = struct {
    allocator: std.mem.Allocator,
    panels: std.ArrayList(Panel),
    splitter_width: u32 = 4,
    dragging_splitter: ?struct {
        panel1_id: u32,
        panel2_id: u32,
        start_x: i32,
        start_y: i32,
    } = null,

    pub fn init(allocator: std.mem.Allocator) PanelSystem {
        return PanelSystem{
            .allocator = allocator,
            .panels = std.ArrayList(Panel).init(allocator),
        };
    }

    pub fn deinit(self: *PanelSystem) void {
        self.panels.deinit();
    }

    pub fn addPanel(self: *PanelSystem, @"type": PanelType, x: i32, y: i32, width: u32, height: u32, title: []const u8) !u32 {
        const id = @as(u32, @intCast(self.panels.items.len + 1));
        const panel = Panel.init(id, @"type", x, y, width, height, title);
        try self.panels.append(panel);
        return id;
    }

    pub fn getPanel(self: *PanelSystem, id: u32) ?*Panel {
        for (self.panels.items) |*panel| {
            if (panel.id == id) return panel;
        }
        return null;
    }

    pub fn handleMouseDown(self: *PanelSystem, x: i32, y: i32) void {
        // Check if clicking on a splitter
        for (self.panels.items, 0..) |*panel1, i| {
            if (!panel1.visible) continue;

            // Check right edge
            if (x >= panel1.x + @as(i32, @intCast(panel1.width)) - @as(i32, @intCast(self.splitter_width / 2)) and
                x < panel1.x + @as(i32, @intCast(panel1.width)) + @as(i32, @intCast(self.splitter_width / 2)) and
                y >= panel1.y and y < panel1.y + @as(i32, @intCast(panel1.height)))
            {

                // Find adjacent panel
                for (self.panels.items, 0..) |*panel2, j| {
                    if (i != j and panel2.visible and panel2.x == panel1.x + @as(i32, @intCast(panel1.width))) {
                        self.dragging_splitter = .{
                            .panel1_id = panel1.id,
                            .panel2_id = panel2.id,
                            .start_x = x,
                            .start_y = y,
                        };
                        break;
                    }
                }
                break;
            }

            // Check bottom edge
            if (y >= panel1.y + @as(i32, @intCast(panel1.height)) - @as(i32, @intCast(self.splitter_width / 2)) and
                y < panel1.y + @as(i32, @intCast(panel1.height)) + @as(i32, @intCast(self.splitter_width / 2)) and
                x >= panel1.x and x < panel1.x + @as(i32, @intCast(panel1.width)))
            {

                // Find adjacent panel
                for (self.panels.items, 0..) |*panel2, j| {
                    if (i != j and panel2.visible and panel2.y == panel1.y + @as(i32, @intCast(panel1.height))) {
                        self.dragging_splitter = .{
                            .panel1_id = panel1.id,
                            .panel2_id = panel2.id,
                            .start_x = x,
                            .start_y = y,
                        };
                        break;
                    }
                }
                break;
            }
        }
    }

    pub fn handleMouseMove(self: *PanelSystem, x: i32, y: i32) void {
        if (self.dragging_splitter) |*drag| {
            const panel1 = self.getPanel(drag.panel1_id);
            const panel2 = self.getPanel(drag.panel2_id);

            if (panel1 != null and panel2 != null) {
                const delta_x = x - drag.start_x;
                const delta_y = y - drag.start_y;

                // Determine if this is a horizontal or vertical splitter
                if (panel1.?.x + @as(i32, @intCast(panel1.?.width)) == panel2.?.x) {
                    // Vertical splitter
                    const new_width1 = @as(u32, @intCast(@max(100, @as(i32, @intCast(panel1.?.width)) + delta_x)));
                    const new_width2 = @as(u32, @intCast(@max(100, @as(i32, @intCast(panel2.?.width)) - delta_x)));

                    panel1.?.width = new_width1;
                    panel2.?.width = new_width2;
                    panel2.?.x = panel1.?.x + @as(i32, @intCast(new_width1));
                } else if (panel1.?.y + @as(i32, @intCast(panel1.?.height)) == panel2.?.y) {
                    // Horizontal splitter
                    const new_height1 = @as(u32, @intCast(@max(100, @as(i32, @intCast(panel1.?.height)) + delta_y)));
                    const new_height2 = @as(u32, @intCast(@max(100, @as(i32, @intCast(panel2.?.height)) - delta_y)));

                    panel1.?.height = new_height1;
                    panel2.?.height = new_height2;
                    panel2.?.y = panel1.?.y + @as(i32, @intCast(new_height1));
                }

                drag.start_x = x;
                drag.start_y = y;
            }
        }
    }

    pub fn handleMouseUp(self: *PanelSystem) void {
        self.dragging_splitter = null;
    }

    pub fn render(self: *PanelSystem, backbuffer: []u32, width: usize, height: usize, gui: *imgui.IMGUI) void {
        for (self.panels.items) |*panel| {
            if (!panel.visible) continue;

            // Draw panel background
            self.drawRect(backbuffer, width, height, panel.x, panel.y, panel.width, panel.height, (imgui.Color{ .r = 0x1E, .g = 0x23, .b = 0x26, .a = 0xFF }).packARGB());

            // Draw panel border
            self.drawRectOutline(backbuffer, width, height, panel.x, panel.y, panel.width, panel.height, (imgui.Color{ .r = 0x40, .g = 0x40, .b = 0x40, .a = 0xFF }).packARGB());

            // Draw panel title
            gui.label(backbuffer, width, height, panel.x + 8, panel.y + 4, panel.title, (imgui.Color{ .r = 0xFF, .g = 0xFF, .b = 0xFF, .a = 0xFF }).packARGB());

            // Draw panel content based on type
            self.renderPanelContent(panel, backbuffer, width, height, gui);
        }

        // Draw splitters
        self.renderSplitters(backbuffer, width, height, gui);
    }

    fn renderPanelContent(self: *PanelSystem, panel: *Panel, backbuffer: []u32, width: usize, height: usize, gui: *imgui.IMGUI) void {
        _ = self;
        const content_x = panel.x + 8;
        const content_y = panel.y + 24; // Below title
        _ = panel.width - 16; // content_w
        _ = panel.height - 32; // content_h

        switch (panel.type) {
            .project => {
                gui.label(backbuffer, width, height, content_x, content_y, "Project Files", (imgui.Color{ .r = 0xCC, .g = 0xCC, .b = 0xCC, .a = 0xFF }).packARGB());
                gui.label(backbuffer, width, height, content_x, content_y + 16, "• main.bf", (imgui.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
                gui.label(backbuffer, width, height, content_x, content_y + 32, "• sprites.bfspr", (imgui.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
            },
            .vm_preview => {
                gui.label(backbuffer, width, height, content_x, content_y, "VM Preview", (imgui.Color{ .r = 0xCC, .g = 0xCC, .b = 0xCC, .a = 0xFF }).packARGB());
                gui.label(backbuffer, width, height, content_x, content_y + 16, "320x240 @ 60 FPS", (imgui.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
            },
            .console => {
                gui.label(backbuffer, width, height, content_x, content_y, "Console", (imgui.Color{ .r = 0xCC, .g = 0xCC, .b = 0xCC, .a = 0xFF }).packARGB());
                gui.label(backbuffer, width, height, content_x, content_y + 16, "> Ready", (imgui.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
            },
            .script_editor => {
                gui.label(backbuffer, width, height, content_x, content_y, "ScriptBook", (imgui.Color{ .r = 0xCC, .g = 0xCC, .b = 0xCC, .a = 0xFF }).packARGB());
                gui.label(backbuffer, width, height, content_x, content_y + 16, "// Edit your code here", (imgui.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
            },
            .pixel_editor => {
                gui.label(backbuffer, width, height, content_x, content_y, "PixelBench", (imgui.Color{ .r = 0xCC, .g = 0xCC, .b = 0xCC, .a = 0xFF }).packARGB());
                gui.label(backbuffer, width, height, content_x, content_y + 16, "Sprite editing tools", (imgui.Color{ .r = 0x88, .g = 0x88, .b = 0x88, .a = 0xFF }).packARGB());
            },
        }
    }

    fn renderSplitters(self: *PanelSystem, backbuffer: []u32, width: usize, height: usize, _: *imgui.IMGUI) void {
        for (self.panels.items) |*panel| {
            if (!panel.visible) continue;

            // Draw right edge splitter
            self.drawRect(backbuffer, width, height, panel.x + @as(i32, @intCast(panel.width)) - @as(i32, @intCast(self.splitter_width / 2)), panel.y, self.splitter_width, panel.height, (imgui.Color{ .r = 0x60, .g = 0x60, .b = 0x60, .a = 0xFF }).packARGB());

            // Draw bottom edge splitter
            self.drawRect(backbuffer, width, height, panel.x, panel.y + @as(i32, @intCast(panel.height)) - @as(i32, @intCast(self.splitter_width / 2)), panel.width, self.splitter_width, (imgui.Color{ .r = 0x60, .g = 0x60, .b = 0x60, .a = 0xFF }).packARGB());
        }
    }

    fn drawRect(self: *PanelSystem, backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, color: u32) void {
        _ = self;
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

    fn drawRectOutline(self: *PanelSystem, backbuffer: []u32, width: usize, height: usize, x: i32, y: i32, w: u32, h: u32, color: u32) void {
        // Top and bottom
        self.drawRect(backbuffer, width, height, x, y, w, 1, color);
        self.drawRect(backbuffer, width, height, x, y + @as(i32, @intCast(h - 1)), w, 1, color);
        // Left and right
        self.drawRect(backbuffer, width, height, x, y, 1, h, color);
        self.drawRect(backbuffer, width, height, x + @as(i32, @intCast(w - 1)), y, 1, h, color);
    }
};
