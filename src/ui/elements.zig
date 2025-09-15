const std = @import("std");
const font = @import("../gfx/font.zig");
const gfx_color = @import("../gfx/color.zig");
const canvas = @import("../gfx/canvas.zig");

// Generic input event system - completely extensible
pub const Event = struct {
    type_id: u32, // Generic type identifier - developers can define their own
    data: ?*anyopaque = null,
    source_id: u32,
    timestamp: u64,

    pub fn init(type_id: u32, source_id: u32, data: ?*anyopaque) Event {
        return Event{
            .type_id = type_id,
            .source_id = source_id,
            .data = data,
            .timestamp = @as(u64, @intCast(std.time.timestamp())),
        };
    }
};

pub const EventHandler = *const fn (*anyopaque, Event) void;

pub const EventHandlerInfo = struct {
    type_id: u32,
    handler: EventHandler,
    context: *anyopaque,
};

pub const EventBus = struct {
    allocator: std.mem.Allocator,
    handlers: std.ArrayList(EventHandlerInfo),
    events: std.ArrayList(Event),

    pub fn init(allocator: std.mem.Allocator) EventBus {
        return EventBus{
            .allocator = allocator,
            .handlers = std.ArrayList(EventHandlerInfo).init(allocator),
            .events = std.ArrayList(Event).init(allocator),
        };
    }

    pub fn deinit(self: *EventBus) void {
        self.handlers.deinit();
        self.events.deinit();
    }

    // Subscribe to events by type_id - completely generic
    pub fn subscribe(self: *EventBus, type_id: u32, handler: EventHandler, context: *anyopaque) !void {
        try self.handlers.append(.{
            .type_id = type_id,
            .handler = handler,
            .context = context,
        });
    }

    pub fn emit(self: *EventBus, event: Event) !void {
        try self.events.append(event);
    }

    pub fn processEvents(self: *EventBus) void {
        for (self.events.items) |event| {
            for (self.handlers.items) |handler_info| {
                if (handler_info.type_id == event.type_id) {
                    handler_info.handler(handler_info.context, event);
                }
            }
        }
        self.events.clearRetainingCapacity();
    }
};

// Generic input event types - these are the only predefined events
pub const InputEventTypes = struct {
    // Pointer events
    pub const POINTER_MOVE: u32 = 0x0001;
    pub const POINTER_DOWN: u32 = 0x0002;
    pub const POINTER_UP: u32 = 0x0003;
    pub const POINTER_ENTER: u32 = 0x0004;
    pub const POINTER_EXIT: u32 = 0x0005;

    // Keyboard events
    pub const KEY_DOWN: u32 = 0x0006;
    pub const KEY_UP: u32 = 0x0007;
    pub const KEY_PRESS: u32 = 0x0008;

    // Drag events
    pub const DRAG_START: u32 = 0x0009;
    pub const DRAG_OVER: u32 = 0x000A;
    pub const DRAG_END: u32 = 0x000B;
    pub const DRAG_DROP: u32 = 0x000C;

    // Focus events
    pub const FOCUS_IN: u32 = 0x000D;
    pub const FOCUS_OUT: u32 = 0x000E;

    // Window events
    pub const WINDOW_RESIZE: u32 = 0x000F;
    pub const WINDOW_CLOSE: u32 = 0x0010;

    // Developers can define their own starting from 0x1000
    pub const USER_DEFINED_START: u32 = 0x1000;
};

// VTable for virtual dispatch - this is the key to extensibility
pub const ElementVTable = struct {
    render: *const fn (*anyopaque, *canvas.Canvas, *EventBus) void,
    handleMouseMove: *const fn (*anyopaque, i32, i32, *EventBus) void,
    handleMouseDown: *const fn (*anyopaque, i32, i32) void,
    handleMouseUp: *const fn (*anyopaque, i32, i32, *EventBus) void,
    deinit: *const fn (*anyopaque) void,
    getElement: *const fn (*anyopaque) *UIElement,
    renderChildren: *const fn (*anyopaque, *canvas.Canvas, *EventBus) void,
};

// Base UI element - now much simpler
pub const UIElement = struct {
    id: u32,
    x: i32,
    y: i32,
    width: u32,
    height: u32,
    visible: bool = true,
    enabled: bool = true,
    parent: ?*UIElement = null,
    children: std.ArrayList(Element),
    allocator: std.mem.Allocator,

    // Internal state
    is_hot: bool = false,
    is_active: bool = false,
    mouse_inside: bool = false,
    focused: bool = false,

    pub fn init(allocator: std.mem.Allocator, id: u32, x: i32, y: i32, width: u32, height: u32) UIElement {
        return UIElement{
            .id = id,
            .x = x,
            .y = y,
            .width = width,
            .height = height,
            .children = std.ArrayList(Element).init(allocator),
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *UIElement) void {
        for (self.children.items) |*child| {
            child.deinit();
        }
        self.children.deinit();
    }

    pub fn addChild(self: *UIElement, child: *Element) !void {
        const child_ui_element = child.getElement();
        child_ui_element.parent = self;
        try self.children.append(child.*);
    }

    pub fn removeChild(self: *UIElement, child_id: u32) bool {
        for (self.children.items, 0..) |child, i| {
            var mutable_child = child;
            if (mutable_child.getElement().id == child_id) {
                const removed_child = self.children.swapRemove(i);
                var mutable_removed = removed_child;
                mutable_removed.getElement().parent = null;
                return true;
            }
        }
        return false;
    }

    pub fn getChild(self: *UIElement, child_id: u32) ?*UIElement {
        for (self.children.items) |child| {
            var mutable_child = child;
            if (mutable_child.getElement().id == child_id) return mutable_child.getElement();
            if (mutable_child.getElement().getChild(child_id)) |found| return found;
        }
        return null;
    }

    pub fn contains(self: *UIElement, x: i32, y: i32) bool {
        return x >= self.x and x < self.x + @as(i32, @intCast(self.width)) and
            y >= self.y and y < self.y + @as(i32, @intCast(self.height));
    }

    pub fn getGlobalPosition(self: *UIElement) struct { x: i32, y: i32 } {
        var x = self.x;
        var y = self.y;
        var current = self.parent;
        while (current) |parent| {
            x += parent.x;
            y += parent.y;
            current = parent.parent;
        }
        return .{ .x = x, .y = y };
    }

    pub fn setPosition(self: *UIElement, x: i32, y: i32) void {
        self.x = x;
        self.y = y;
    }

    pub fn setSize(self: *UIElement, width: u32, height: u32) void {
        self.width = width;
        self.height = height;
    }

    pub fn setVisible(self: *UIElement, visible: bool) void {
        self.visible = visible;
    }

    pub fn setEnabled(self: *UIElement, enabled: bool) void {
        self.enabled = enabled;
    }

    pub fn focus(self: *UIElement) void {
        self.focused = true;
    }

    pub fn unfocus(self: *UIElement) void {
        self.focused = false;
    }

    pub fn handleMouseMove(self: *UIElement, x: i32, y: i32, event_bus: *EventBus) void {
        const was_inside = self.mouse_inside;
        self.mouse_inside = self.contains(x, y);

        // Handle pointer enter/exit
        if (self.mouse_inside and !was_inside) {
            self.is_hot = true;
            _ = event_bus.emit(Event.init(InputEventTypes.POINTER_ENTER, self.id, null)) catch {};
        } else if (!self.mouse_inside and was_inside) {
            self.is_hot = false;
            _ = event_bus.emit(Event.init(InputEventTypes.POINTER_EXIT, self.id, null)) catch {};
        }

        // Propagate to children
        for (self.children.items) |*child| {
            const child_ui_element = child.getElement();
            if (child_ui_element.visible) {
                child.handleMouseMove(x, y, event_bus);
            }
        }
    }

    pub fn handleMouseDown(self: *UIElement, x: i32, y: i32) void {
        if (self.contains(x, y) and self.enabled) {
            self.is_active = true;
        }

        // Propagate to children
        for (self.children.items) |*child| {
            const child_ui_element = child.getElement();
            if (child_ui_element.visible) {
                child_ui_element.handleMouseDown(x, y);
            }
        }
    }

    pub fn handleMouseUp(self: *UIElement, x: i32, y: i32, event_bus: *EventBus) void {
        if (self.is_active) {
            self.is_active = false;
        }

        // Propagate to children
        for (self.children.items) |*child| {
            const child_ui_element = child.getElement();
            if (child_ui_element.visible) {
                child.handleMouseUp(x, y, event_bus);
            }
        }
    }

    // Helper method to render children
    pub fn renderChildren(self: *UIElement, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        // Render all children recursively
        for (self.children.items) |*child| {
            const child_ui_element = child.getElement();
            if (child_ui_element.visible) {
                child.render(canvas_ptr, event_bus);
            }
        }
    }
};

// Generic element wrapper that uses vtables
pub const Element = struct {
    vtable: *const ElementVTable,
    data: *anyopaque,
    element: *UIElement,

    pub fn render(self: *Element, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        self.vtable.render(self.data, canvas_ptr, event_bus);
    }

    pub fn handleMouseMove(self: *Element, x: i32, y: i32, event_bus: *EventBus) void {
        self.vtable.handleMouseMove(self.data, x, y, event_bus);
    }

    pub fn handleMouseDown(self: *Element, x: i32, y: i32) void {
        self.vtable.handleMouseDown(self.data, x, y);
    }

    pub fn handleMouseUp(self: *Element, x: i32, y: i32, event_bus: *EventBus) void {
        self.vtable.handleMouseUp(self.data, x, y, event_bus);
    }

    pub fn deinit(self: *Element) void {
        self.vtable.deinit(self.data);
    }

    pub fn getElement(self: *Element) *UIElement {
        return self.element;
    }

    pub fn renderChildren(self: *Element, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        self.vtable.renderChildren(self.data, canvas_ptr, event_bus);
    }
};

// Button implementation using vtable
pub const Button = struct {
    element: UIElement,
    text: []const u8,
    font: font.Font,
    background_color: gfx_color.Color,
    hover_color: gfx_color.Color,
    active_color: gfx_color.Color,
    border_color: gfx_color.Color,
    text_color: gfx_color.Color,

    pub fn init(allocator: std.mem.Allocator, id: u32, x: i32, y: i32, width: u32, height: u32, text: []const u8) Button {
        return Button{
            .element = UIElement.init(allocator, id, x, y, width, height),
            .text = text,
            .font = font.Font.init(),
            .background_color = gfx_color.Color{ .r = 60, .g = 60, .b = 60, .a = 255 },
            .hover_color = gfx_color.Color{ .r = 80, .g = 80, .b = 80, .a = 255 },
            .active_color = gfx_color.Color{ .r = 40, .g = 40, .b = 40, .a = 255 },
            .border_color = gfx_color.Color{ .r = 120, .g = 120, .b = 120, .a = 255 },
            .text_color = gfx_color.Color.WHITE,
        };
    }

    pub fn deinit(self: *Button) void {
        self.element.deinit();
    }

    pub fn setText(self: *Button, text: []const u8) void {
        self.text = text;
    }

    pub fn setColors(self: *Button, background: gfx_color.Color, hover: gfx_color.Color, active: gfx_color.Color, border: gfx_color.Color, text: gfx_color.Color) void {
        self.background_color = background;
        self.hover_color = hover;
        self.active_color = active;
        self.border_color = border;
        self.text_color = text;
    }

    // VTable implementations
    pub fn renderImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Button, @ptrCast(@alignCast(data)));
        if (!self.element.visible) return;

        // Get global position for rendering
        const global_pos = self.element.getGlobalPosition();

        // Determine button color based on state
        var button_color = self.background_color;
        if (self.element.is_active) {
            button_color = self.active_color;
        } else if (self.element.is_hot) {
            button_color = self.hover_color;
        }

        // Draw button background
        canvas_ptr.drawRect(global_pos.x, global_pos.y, self.element.width, self.element.height, button_color.packARGB());

        // Draw border
        const border_color = if (self.element.is_active) gfx_color.Color{ .r = 100, .g = 100, .b = 100, .a = 255 } else self.border_color;
        canvas_ptr.drawRectOutline(global_pos.x, global_pos.y, self.element.width, self.element.height, border_color.packARGB());

        // Draw text (centered)
        const text_metrics = self.font.measureText(self.text);
        const text_x = global_pos.x + @as(i32, @intCast(self.element.width / 2)) - @as(i32, @intCast(text_metrics.width / 2));
        const text_y = global_pos.y + @as(i32, @intCast(self.element.height / 2)) - @as(i32, @intCast(text_metrics.height / 2));
        self.font.drawText(canvas_ptr.buffer, canvas_ptr.width, canvas_ptr.height, text_x, text_y, self.text, self.text_color.packARGB());

        // Render children
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub fn handleMouseMoveImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Button, @ptrCast(@alignCast(data)));
        self.element.handleMouseMove(x, y, event_bus);
    }

    pub fn handleMouseDownImpl(data: *anyopaque, x: i32, y: i32) void {
        const self = @as(*Button, @ptrCast(@alignCast(data)));
        self.element.handleMouseDown(x, y);
    }

    pub fn handleMouseUpImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Button, @ptrCast(@alignCast(data)));
        self.element.handleMouseUp(x, y, event_bus);

        // Emit pointer up event - elements can decide how to handle it
        if (self.element.is_active and self.element.contains(x, y)) {
            _ = event_bus.emit(Event.init(InputEventTypes.POINTER_UP, self.element.id, @ptrCast(self))) catch {};
        }
    }

    pub fn deinitImpl(data: *anyopaque) void {
        const self = @as(*Button, @ptrCast(@alignCast(data)));
        self.deinit();
        // Note: We can't free the memory here because we don't have access to the allocator
        // The UI manager should handle freeing the allocated objects
    }

    pub fn getElementImpl(data: *anyopaque) *UIElement {
        const self = @as(*Button, @ptrCast(@alignCast(data)));
        return &self.element;
    }

    pub fn renderChildrenImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Button, @ptrCast(@alignCast(data)));
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub const vtable = ElementVTable{
        .render = renderImpl,
        .handleMouseMove = handleMouseMoveImpl,
        .handleMouseDown = handleMouseDownImpl,
        .handleMouseUp = handleMouseUpImpl,
        .deinit = deinitImpl,
        .getElement = getElementImpl,
        .renderChildren = renderChildrenImpl,
    };
};

// Panel implementation using vtable
pub const Panel = struct {
    element: UIElement,
    title: []const u8,
    font: font.Font,
    background_color: gfx_color.Color,
    border_color: gfx_color.Color,
    title_color: gfx_color.Color,
    resizable: bool,

    pub fn init(allocator: std.mem.Allocator, id: u32, x: i32, y: i32, width: u32, height: u32, title: []const u8) Panel {
        return Panel{
            .element = UIElement.init(allocator, id, x, y, width, height),
            .title = title,
            .font = font.Font.init(),
            .background_color = gfx_color.Color{ .r = 0x1E, .g = 0x23, .b = 0x26, .a = 0xFF },
            .border_color = gfx_color.Color{ .r = 0x40, .g = 0x40, .b = 0x40, .a = 0xFF },
            .title_color = gfx_color.Color.WHITE,
            .resizable = true,
        };
    }

    pub fn deinit(self: *Panel) void {
        self.element.deinit();
    }

    pub fn setTitle(self: *Panel, title: []const u8) void {
        self.title = title;
    }

    pub fn setColors(self: *Panel, background: gfx_color.Color, border: gfx_color.Color, title: gfx_color.Color) void {
        self.background_color = background;
        self.border_color = border;
        self.title_color = title;
    }

    // VTable implementations
    pub fn renderImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Panel, @ptrCast(@alignCast(data)));
        if (!self.element.visible) return;

        // Draw panel background
        canvas_ptr.drawRect(self.element.x, self.element.y, self.element.width, self.element.height, self.background_color.packARGB());

        // Draw panel border
        canvas_ptr.drawRectOutline(self.element.x, self.element.y, self.element.width, self.element.height, self.border_color.packARGB());

        // Draw panel title
        self.font.drawText(canvas_ptr.buffer, canvas_ptr.width, canvas_ptr.height, self.element.x + 8, self.element.y + 4, self.title, self.title_color.packARGB());

        // Render children
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub fn handleMouseMoveImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Panel, @ptrCast(@alignCast(data)));
        self.element.handleMouseMove(x, y, event_bus);
    }

    pub fn handleMouseDownImpl(data: *anyopaque, x: i32, y: i32) void {
        const self = @as(*Panel, @ptrCast(@alignCast(data)));
        self.element.handleMouseDown(x, y);
    }

    pub fn handleMouseUpImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Panel, @ptrCast(@alignCast(data)));
        self.element.handleMouseUp(x, y, event_bus);
    }

    pub fn deinitImpl(data: *anyopaque) void {
        const self = @as(*Panel, @ptrCast(@alignCast(data)));
        self.deinit();
    }

    pub fn getElementImpl(data: *anyopaque) *UIElement {
        const self = @as(*Panel, @ptrCast(@alignCast(data)));
        return &self.element;
    }

    pub fn renderChildrenImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Panel, @ptrCast(@alignCast(data)));
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub const vtable = ElementVTable{
        .render = renderImpl,
        .handleMouseMove = handleMouseMoveImpl,
        .handleMouseDown = handleMouseDownImpl,
        .handleMouseUp = handleMouseUpImpl,
        .deinit = deinitImpl,
        .getElement = getElementImpl,
        .renderChildren = renderChildrenImpl,
    };
};

// Window implementation using vtable
pub const Window = struct {
    element: UIElement,
    title: []const u8,
    font: font.Font,
    background_color: gfx_color.Color,
    title_bar_color: gfx_color.Color,
    border_color: gfx_color.Color,
    title_color: gfx_color.Color,
    resizable: bool,
    movable: bool,
    closable: bool,
    title_bar_height: u32,
    is_dragging: bool,
    drag_offset_x: i32,
    drag_offset_y: i32,

    pub fn init(allocator: std.mem.Allocator, id: u32, x: i32, y: i32, width: u32, height: u32, title: []const u8) Window {
        return Window{
            .element = UIElement.init(allocator, id, x, y, width, height),
            .title = title,
            .font = font.Font.init(),
            .background_color = gfx_color.Color{ .r = 0x2A, .g = 0x2A, .b = 0x2A, .a = 0xFF },
            .title_bar_color = gfx_color.Color{ .r = 0x40, .g = 0x40, .b = 0x40, .a = 0xFF },
            .border_color = gfx_color.Color{ .r = 0x60, .g = 0x60, .b = 0x60, .a = 0xFF },
            .title_color = gfx_color.Color.WHITE,
            .resizable = true,
            .movable = true,
            .closable = true,
            .title_bar_height = 24,
            .is_dragging = false,
            .drag_offset_x = 0,
            .drag_offset_y = 0,
        };
    }

    pub fn deinit(self: *Window) void {
        self.element.deinit();
    }

    pub fn setTitle(self: *Window, title: []const u8) void {
        self.title = title;
    }

    pub fn setColors(self: *Window, background: gfx_color.Color, title_bar: gfx_color.Color, border: gfx_color.Color, title: gfx_color.Color) void {
        self.background_color = background;
        self.title_bar_color = title_bar;
        self.border_color = border;
        self.title_color = title;
    }

    // VTable implementations
    pub fn renderImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Window, @ptrCast(@alignCast(data)));
        if (!self.element.visible) return;

        // Draw window background
        canvas_ptr.drawRect(self.element.x, self.element.y, self.element.width, self.element.height, self.background_color.packARGB());

        // Draw window title bar
        canvas_ptr.drawRect(self.element.x, self.element.y, self.element.width, self.title_bar_height, self.title_bar_color.packARGB());

        // Draw window title
        self.font.drawText(canvas_ptr.buffer, canvas_ptr.width, canvas_ptr.height, self.element.x + 8, self.element.y + 4, self.title, self.title_color.packARGB());

        // Draw window border
        canvas_ptr.drawRectOutline(self.element.x, self.element.y, self.element.width, self.element.height, self.border_color.packARGB());

        // Render children
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub fn handleMouseMoveImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Window, @ptrCast(@alignCast(data)));
        self.element.handleMouseMove(x, y, event_bus);

        // Handle window dragging
        if (self.is_dragging) {
            self.element.x = x - self.drag_offset_x;
            self.element.y = y - self.drag_offset_y;
        }
    }

    pub fn handleMouseDownImpl(data: *anyopaque, x: i32, y: i32) void {
        const self = @as(*Window, @ptrCast(@alignCast(data)));
        self.element.handleMouseDown(x, y);

        // Check if clicking on title bar for moving
        if (self.movable and y >= self.element.y and y < self.element.y + @as(i32, @intCast(self.title_bar_height))) {
            // Focus this window
            self.element.focus();
            // Start dragging
            self.is_dragging = true;
            self.drag_offset_x = x - self.element.x;
            self.drag_offset_y = y - self.element.y;
        }
    }

    pub fn handleMouseUpImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Window, @ptrCast(@alignCast(data)));
        self.element.handleMouseUp(x, y, event_bus);

        // Stop dragging
        self.is_dragging = false;
    }

    pub fn deinitImpl(data: *anyopaque) void {
        const self = @as(*Window, @ptrCast(@alignCast(data)));
        self.deinit();
    }

    pub fn getElementImpl(data: *anyopaque) *UIElement {
        const self = @as(*Window, @ptrCast(@alignCast(data)));
        return &self.element;
    }

    pub fn renderChildrenImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Window, @ptrCast(@alignCast(data)));
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub const vtable = ElementVTable{
        .render = renderImpl,
        .handleMouseMove = handleMouseMoveImpl,
        .handleMouseDown = handleMouseDownImpl,
        .handleMouseUp = handleMouseUpImpl,
        .deinit = deinitImpl,
        .getElement = getElementImpl,
        .renderChildren = renderChildrenImpl,
    };
};

// Label implementation using vtable
pub const Label = struct {
    element: UIElement,
    text: []const u8,
    font: font.Font,
    text_color: gfx_color.Color,

    pub fn init(allocator: std.mem.Allocator, id: u32, x: i32, y: i32, text: []const u8, text_color: gfx_color.Color) Label {
        const text_metrics = font.Font.init().measureText(text);
        return Label{
            .element = UIElement.init(allocator, id, x, y, @intCast(text_metrics.width), @intCast(text_metrics.height)),
            .text = text,
            .font = font.Font.init(),
            .text_color = text_color,
        };
    }

    pub fn deinit(self: *Label) void {
        self.element.deinit();
    }

    pub fn setText(self: *Label, text: []const u8) void {
        self.text = text;
        // Update size based on new text
        const text_metrics = self.font.measureText(text);
        self.element.setSize(@intCast(text_metrics.width), @intCast(text_metrics.height));
    }

    pub fn setTextColor(self: *Label, color: gfx_color.Color) void {
        self.text_color = color;
    }

    // VTable implementations
    pub fn renderImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Label, @ptrCast(@alignCast(data)));
        if (!self.element.visible) return;

        // Get global position for rendering
        const global_pos = self.element.getGlobalPosition();

        self.font.drawText(canvas_ptr.buffer, canvas_ptr.width, canvas_ptr.height, global_pos.x, global_pos.y, self.text, self.text_color.packARGB());

        // Render children
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub fn handleMouseMoveImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Label, @ptrCast(@alignCast(data)));
        self.element.handleMouseMove(x, y, event_bus);
    }

    pub fn handleMouseDownImpl(data: *anyopaque, x: i32, y: i32) void {
        const self = @as(*Label, @ptrCast(@alignCast(data)));
        self.element.handleMouseDown(x, y);
    }

    pub fn handleMouseUpImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Label, @ptrCast(@alignCast(data)));
        self.element.handleMouseUp(x, y, event_bus);
    }

    pub fn deinitImpl(data: *anyopaque) void {
        const self = @as(*Label, @ptrCast(@alignCast(data)));
        self.deinit();
    }

    pub fn getElementImpl(data: *anyopaque) *UIElement {
        const self = @as(*Label, @ptrCast(@alignCast(data)));
        return &self.element;
    }

    pub fn renderChildrenImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Label, @ptrCast(@alignCast(data)));
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub const vtable = ElementVTable{
        .render = renderImpl,
        .handleMouseMove = handleMouseMoveImpl,
        .handleMouseDown = handleMouseDownImpl,
        .handleMouseUp = handleMouseUpImpl,
        .deinit = deinitImpl,
        .getElement = getElementImpl,
        .renderChildren = renderChildrenImpl,
    };
};

// Slider implementation using vtable
pub const Slider = struct {
    element: UIElement,
    value: f32,
    min_value: f32,
    max_value: f32,
    thumb_width: u32,
    track_color: gfx_color.Color,
    thumb_color: gfx_color.Color,
    thumb_hover_color: gfx_color.Color,
    border_color: gfx_color.Color,

    pub fn init(allocator: std.mem.Allocator, id: u32, x: i32, y: i32, width: u32, height: u32, initial_value: f32, min_val: f32, max_val: f32) Slider {
        return Slider{
            .element = UIElement.init(allocator, id, x, y, width, height),
            .value = initial_value,
            .min_value = min_val,
            .max_value = max_val,
            .thumb_width = 8,
            .track_color = gfx_color.Color{ .r = 40, .g = 40, .b = 40, .a = 255 },
            .thumb_color = gfx_color.Color{ .r = 160, .g = 160, .b = 160, .a = 255 },
            .thumb_hover_color = gfx_color.Color{ .r = 200, .g = 200, .b = 200, .a = 255 },
            .border_color = gfx_color.Color{ .r = 100, .g = 100, .b = 100, .a = 255 },
        };
    }

    pub fn deinit(self: *Slider) void {
        self.element.deinit();
    }

    pub fn setValue(self: *Slider, value: f32) void {
        self.value = std.math.clamp(value, self.min_value, self.max_value);
    }

    pub fn getValue(self: *Slider) f32 {
        return self.value;
    }

    pub fn setRange(self: *Slider, min_val: f32, max_val: f32) void {
        self.min_value = min_val;
        self.max_value = max_val;
        self.value = std.math.clamp(self.value, min_val, max_val);
    }

    // VTable implementations
    pub fn renderImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Slider, @ptrCast(@alignCast(data)));
        if (!self.element.visible) return;

        // Get global position for rendering
        const global_pos = self.element.getGlobalPosition();

        // Draw slider track
        canvas_ptr.drawRect(global_pos.x, global_pos.y, self.element.width, self.element.height, self.track_color.packARGB());

        // Draw slider thumb
        const thumb_x = global_pos.x + @as(i32, @intFromFloat((self.value - self.min_value) / (self.max_value - self.min_value) * @as(f32, @floatFromInt(self.element.width - self.thumb_width))));
        const thumb_color = if (self.element.is_active) self.thumb_hover_color else self.thumb_color;
        canvas_ptr.drawRect(thumb_x, global_pos.y, self.thumb_width, self.element.height, thumb_color.packARGB());

        // Draw border
        canvas_ptr.drawRectOutline(global_pos.x, global_pos.y, self.element.width, self.element.height, self.border_color.packARGB());

        // Render children
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub fn handleMouseMoveImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Slider, @ptrCast(@alignCast(data)));
        self.element.handleMouseMove(x, y, event_bus);

        // Update value if slider is active
        if (self.element.is_active and self.element.contains(x, y)) {
            const normalized = @as(f32, @floatFromInt(x - self.element.x)) / @as(f32, @floatFromInt(self.element.width));
            const new_value = self.min_value + normalized * (self.max_value - self.min_value);
            const clamped_value = std.math.clamp(new_value, self.min_value, self.max_value);
            if (clamped_value != self.value) {
                self.value = clamped_value;
                _ = event_bus.emit(Event.init(InputEventTypes.POINTER_MOVE, self.element.id, @ptrCast(self))) catch {};
            }
        }
    }

    pub fn handleMouseDownImpl(data: *anyopaque, x: i32, y: i32) void {
        const self = @as(*Slider, @ptrCast(@alignCast(data)));
        self.element.handleMouseDown(x, y);
    }

    pub fn handleMouseUpImpl(data: *anyopaque, x: i32, y: i32, event_bus: *EventBus) void {
        const self = @as(*Slider, @ptrCast(@alignCast(data)));
        self.element.handleMouseUp(x, y, event_bus);
    }

    pub fn deinitImpl(data: *anyopaque) void {
        const self = @as(*Slider, @ptrCast(@alignCast(data)));
        self.deinit();
    }

    pub fn getElementImpl(data: *anyopaque) *UIElement {
        const self = @as(*Slider, @ptrCast(@alignCast(data)));
        return &self.element;
    }

    pub fn renderChildrenImpl(data: *anyopaque, canvas_ptr: *canvas.Canvas, event_bus: *EventBus) void {
        const self = @as(*Slider, @ptrCast(@alignCast(data)));
        self.element.renderChildren(canvas_ptr, event_bus);
    }

    pub const vtable = ElementVTable{
        .render = renderImpl,
        .handleMouseMove = handleMouseMoveImpl,
        .handleMouseDown = handleMouseDownImpl,
        .handleMouseUp = handleMouseUpImpl,
        .deinit = deinitImpl,
        .getElement = getElementImpl,
        .renderChildren = renderChildrenImpl,
    };
};

// Re-export Color for convenience
pub const Color = gfx_color.Color;
