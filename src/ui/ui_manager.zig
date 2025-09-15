const std = @import("std");
const elements = @import("./elements.zig");
const canvas = @import("../gfx/canvas.zig");

pub const UIManager = struct {
    allocator: std.mem.Allocator,
    event_bus: elements.EventBus,
    root_elements: std.ArrayList(*elements.Element),
    next_id: u32 = 1,

    pub fn init(allocator: std.mem.Allocator) UIManager {
        return UIManager{
            .allocator = allocator,
            .event_bus = elements.EventBus.init(allocator),
            .root_elements = std.ArrayList(*elements.Element).init(allocator),
        };
    }

    pub fn deinit(self: *UIManager) void {
        // User is responsible for cleaning up elements
        self.root_elements.deinit();
        self.event_bus.deinit();
    }

    pub fn generateId(self: *UIManager) u32 {
        const id = self.next_id;
        self.next_id += 1;
        return id;
    }

    // Add an element to the UI tree - user is responsible for memory management
    pub fn addElement(self: *UIManager, element: *elements.Element) !void {
        try self.root_elements.append(element);
    }

    pub fn removeRootElement(self: *UIManager, element_id: u32) bool {
        for (self.root_elements.items, 0..) |*element, i| {
            const elem = element.getElement();
            if (elem.id == element_id) {
                _ = self.root_elements.swapRemove(i);
                return true;
            }
        }
        return false;
    }

    // Find elements
    pub fn findElement(self: *UIManager, element_id: u32) ?*elements.UIElement {
        for (self.root_elements.items) |root| {
            const elem = root.getElement();
            if (elem.id == element_id) return elem;
            if (elem.getChild(element_id)) |found| return found;
        }
        return null;
    }

    // Event handling
    pub fn handleMouseMove(self: *UIManager, x: i32, y: i32) void {
        for (self.root_elements.items) |element| {
            const elem = element.getElement();
            if (elem.visible) {
                element.handleMouseMove(x, y, &self.event_bus);
            }
        }
    }

    pub fn handleMouseDown(self: *UIManager, x: i32, y: i32) void {
        for (self.root_elements.items) |element| {
            const elem = element.getElement();
            if (elem.visible) {
                element.handleMouseDown(x, y);
            }
        }
    }

    pub fn handleMouseUp(self: *UIManager, x: i32, y: i32) void {
        for (self.root_elements.items) |element| {
            const elem = element.getElement();
            if (elem.visible) {
                element.handleMouseUp(x, y, &self.event_bus);
            }
        }
    }

    // Rendering
    pub fn render(self: *UIManager, backbuffer: []u32, width: usize, height: usize) void {
        // Process any pending events first
        self.event_bus.processEvents();

        // Create a canvas for drawing
        var canvas_obj = canvas.Canvas.init(backbuffer, width, height);

        // Render all root elements using vtable dispatch
        // Each element will handle its own children recursively
        for (self.root_elements.items) |element| {
            const elem = element.getElement();
            if (elem.visible) {
                element.render(&canvas_obj, &self.event_bus);
            }
        }
    }

    // Event subscription for external handlers - completely generic
    pub fn subscribe(self: *UIManager, type_id: u32, handler: elements.EventHandler, context: *anyopaque) !void {
        try self.event_bus.subscribe(type_id, handler, context);
    }
};
