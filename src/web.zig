//! WebAssembly ABI. Only primitive numbers and two stable buffers cross this boundary.
const std = @import("std");
const model = @import("game/model.zig");
const game = @import("game/session.zig");
const raster = @import("view/raster.zig");
const panel = @import("view/panel.zig");
var screen = raster.Canvas{};
var g: game.Session = undefined;
var saved: game.Scores = .{0} ** model.count;
var ready = false;

export fn scores() [*]u8 {
    return &saved;
}
export fn start(sector: u32) u32 {
    g = game.Session.init(sector) catch return 0;
    g.restore(saved);
    ready = true;
    return 1;
}
export fn render(t: u32) [*]const u32 {
    if (ready) panel.draw(&screen, &g, @intCast(t % 100000));
    return @ptrCast(&screen.pixels);
}
export fn send(id: u32) u32 {
    if (!ready or id >= std.enums.values(game.Action).len) return 0;
    const event = g.apply(@enumFromInt(id)) catch return 255;
    saved = g.best;
    return @intFromEnum(event);
}
export fn hit(x: i32, y: i32) i32 {
    if (!ready) return -1;
    return if (panel.hit(&g, x, y)) |a| @intFromEnum(a) else -1;
}
export fn digest() u32 {
    return if (ready) g.digest() else 0;
}
export fn status() u32 {
    if (!ready) return 0;
    return @as(u32, @intCast(g.sector)) | (@as(u32, g.len) << 8) |
        (@as(u32, g.state.fuel) << 16) | (@as(u32, @intFromEnum(g.state.phase)) << 24) |
        (@as(u32, @intFromBool(g.finished)) << 26) | (@as(u32, @intFromBool(g.help)) << 27);
}
export fn hint() i32 {
    if (!ready) return -1;
    return if (g.advice) |h| @intFromEnum(h.first) else -1;
}
/// For the portrait layout, give the host exactly three displayed command ids.
export fn queue() u32 {
    if (!ready) return 0;
    const q = g.state.queue;
    return @as(u32, @intFromEnum(q[0])) | (@as(u32, @intFromEnum(q[1])) << 8) | (@as(u32, @intFromEnum(q[2])) << 16);
}
