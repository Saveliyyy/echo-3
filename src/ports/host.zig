const std = @import("std");
const g = @import("../game/session.zig");
const panel = @import("../view/panel.zig");
const raster = @import("../view/raster.zig");
pub const width = raster.W;
pub const height = raster.H;
pub var frame = raster.Canvas{};
var current: g.Session = undefined;
const name = "records-v1.bin";
fn records(write: bool) !void {
    const allocator = std.heap.page_allocator;
    const path = try std.fs.getAppDataDir(allocator, "echo-3");
    defer allocator.free(path);
    if (write) try std.fs.cwd().makePath(path);
    var dir = try std.fs.openDirAbsolute(path, .{});
    defer dir.close();
    if (write) {
        var temp = try dir.atomicFile(name, .{});
        defer temp.deinit();
        try temp.file.writeAll(&current.best);
        try temp.finish();
    } else {
        var bytes: g.Scores = undefined;
        const f = try dir.openFile(name, .{});
        defer f.close();
        if (try f.getEndPos() != bytes.len) return;
        try f.reader().readNoEof(&bytes);
        current.restore(bytes);
    }
}
pub fn start() !void {
    current = try g.Session.init(0);
    records(false) catch {};
}
pub fn paint(ms: u64) void {
    panel.draw(&frame, &current, @intCast((ms / 45) % 100000));
}
fn send(a: g.Action) void {
    const ev = current.apply(a) catch |err| {
        std.log.err("Game command failed: {s}", .{@errorName(err)});
        return;
    };
    if (ev == .win) records(true) catch |err| {
        std.log.warn("Score save failed: {s}", .{@errorName(err)});
    };
}
pub fn click(x: i32, y: i32) void {
    if (panel.hit(&current, x, y)) |a| send(a);
}
/// Normalized desktop keys. Arrows are mapped to WASD by each adapter.
pub fn key(k: u32) void {
    send(switch (k) {
        'W' => .up,
        'D' => .right,
        'S' => .down,
        'A' => .left,
        ' ' => .wait,
        8, 'Z' => .undo,
        'R' => .restart,
        'H' => .hint,
        'Q' => .prev,
        'E' => .next,
        '?' => .help,
        13 => .confirm,
        else => return,
    });
}
