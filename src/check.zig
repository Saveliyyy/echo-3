const std = @import("std");
const model = @import("game/model.zig");
const game = @import("game/session.zig");
/// One cross-target signature over every intermediate state, in command order.
pub fn run() !u32 {
    var hash: u32 = 2166136261;
    var lines = std.mem.tokenizeAny(u8, @embedFile("game/routes.txt"), "\r\n");
    for (0..model.count) |i| {
        var g = try game.Session.init(i);
        const line = lines.next() orelse return error.MissingRoute;
        for (line) |ch| {
            const id = std.mem.indexOfScalar(u8, ".URDL", ch) orelse return error.InvalidAction;
            _ = try g.apply(@enumFromInt(id));
            hash = (hash ^ g.digest()) *% 16777619;
        }
        if (g.state.phase != .docked or g.len != g.level().par) return error.WrongResult;
    }
    return hash;
}
pub fn main() !void {
    try std.io.getStdOut().writer().print("ECHO-3  ptr={d}  hash={x:0>8}\n", .{ @bitSizeOf(usize), try run() });
}
