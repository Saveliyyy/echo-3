//! Reproducible framebuffer export for documentation. Writes raw BGRA to stdout.
const std = @import("std");
const game = @import("game/session.zig");
const r = @import("view/raster.zig");
const view = @import("view/panel.zig");
var screen = r.Canvas{};
pub fn main() !void {
    const allocator = std.heap.page_allocator;
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);
    const index = if (args.len > 1) try std.fmt.parseInt(usize, args[1], 10) else 0;
    var session = try game.Session.init(index);
    if (args.len > 2) for (args[2]) |ch| {
        const id = std.mem.indexOfScalar(u8, ".URDLZRHQE?+", ch) orelse return error.BadButton;
        _ = try session.apply(@enumFromInt(id));
    };
    view.draw(&screen, &session, 0);
    try std.io.getStdOut().writeAll(std.mem.asBytes(&screen.pixels));
}
