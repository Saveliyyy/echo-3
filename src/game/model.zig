const std = @import("std");
const vm = @import("../engine/vm.zig");
const forth = @import("../engine/forth.zig");

pub const width = 10;
pub const height = 7;
pub const pitch = width + 2;
pub const cells = pitch * (height + 2);
pub const count = 12;
pub const max_fuel = 48;
pub const Command = enum(u8) { wait, up, right, down, left };
pub const commands = std.enums.values(Command);
pub const Phase = enum(u8) { running, docked, depleted };
pub const Tile = enum(u8) { water, rock, gold, blue };
pub const State = struct {
    pilot: u8,
    echo: u8,
    queue: [3]Command = .{ .wait, .wait, .wait },
    fuel: u8,
    phase: Phase = .running,
};
pub const Level = struct {
    name: []const u8,
    map: [cells]Tile,
    dock_p: u8,
    dock_e: u8,
    start: State,
    par: u8,
};

pub fn index(x: usize, y: usize) u8 {
    return @intCast((y + 1) * pitch + x + 1);
}

fn parse(comptime maps: []const u8, comptime routes: []const u8) [count]Level {
    var result: [count]Level = undefined;
    var lines = std.mem.tokenizeAny(u8, maps, "\r\n");
    var refs = std.mem.tokenizeAny(u8, routes, "\r\n");
    for (&result, 0..) |*level, i| {
        const name = lines.next() orelse @compileError("Missing sector");
        const par = (refs.next() orelse @compileError("Missing route")).len;
        const fuel = par + (if (i < 4) 6 else if (i < 8) 5 else 4);
        if (fuel > max_fuel or par == 0) @compileError("Bad energy budget");
        var markers = [_]u8{0} ** 4;
        var tiles = [_]Tile{.rock} ** cells;
        for (0..height) |y| {
            const row = lines.next() orelse @compileError("Missing row");
            if (row.len != width) @compileError("Wrong row length");
            for (row, 0..) |c, x| {
                const pos = index(x, y);
                if (std.mem.indexOfScalar(u8, "ABXY", c)) |slot| {
                    if (markers[slot] != 0) @compileError("Duplicate marker");
                    markers[slot] = pos;
                    tiles[pos] = .water;
                } else tiles[pos] = switch (c) {
                    '.' => .water,
                    '#' => .rock,
                    'a' => .gold,
                    'b' => .blue,
                    else => @compileError("Unknown terrain"),
                };
            }
        }
        for (markers) |m| if (m == 0) @compileError("Missing station or boat");
        level.* = .{
            .name = name[3..],
            .map = tiles,
            .dock_p = markers[2],
            .dock_e = markers[3],
            .start = .{ .pilot = markers[0], .echo = markers[1], .fuel = fuel },
            .par = par,
        };
    }
    if (lines.next() != null or refs.next() != null) @compileError("Extra maps or routes");
    return result;
}

pub const levels = blk: {
    @setEvalBranchQuota(150000);
    break :blk parse(@embedFile("sectors.txt"), @embedFile("routes.txt"));
};
pub const program = blk: {
    @setEvalBranchQuota(150000);
    break :blk forth.compile(@embedFile("turn.fs")) catch |err| @compileError(@errorName(err));
};

/// ABI v1. The VM can only mutate its scratch copy. Validate the entire record
/// before the caller can replace the previous state or put it in the undo stack.
pub fn step(level: *const Level, old: State, action: Command) !State {
    if (old.phase != .running or old.fuel == 0) return error.Terminal;
    var ram = [_]u16{0} ** (16 + cells);
    ram[0] = old.pilot;
    ram[1] = old.echo;
    for (old.queue, 2..) |dir, i| ram[i] = @intFromEnum(dir);
    ram[5] = @intFromEnum(action);
    ram[6] = old.fuel;
    ram[8] = level.dock_p;
    ram[9] = level.dock_e;
    ram[10] = pitch;
    for (level.map, 16..) |tile, i| ram[i] = @intFromEnum(tile);
    try vm.run(&program, &ram, 512);
    if (ram[6] != old.fuel - 1 or ram[7] > 2 or (ram[6] == 0 and ram[7] == 0)) return error.InvalidResult;
    for (ram[0..2]) |pos| if (pos >= cells or level.map[pos] == .rock) return error.InvalidPosition;
    if (level.map[ram[0]] == .blue or level.map[ram[1]] == .gold) return error.InvalidGate;
    var queue: [3]Command = undefined;
    for (&queue, ram[2..5]) |*q, v| {
        if (v >= commands.len) return error.BadCommand;
        q.* = @enumFromInt(v);
    }
    return .{ .pilot = @intCast(ram[0]), .echo = @intCast(ram[1]), .queue = queue, .fuel = @intCast(ram[6]), .phase = @enumFromInt(ram[7]) };
}

test "all reference routes dock, including on the very last unit of energy" {
    var refs = std.mem.tokenizeAny(u8, @embedFile("routes.txt"), "\r\n");
    for (&levels) |*level| {
        var s = level.start;
        s.fuel = level.par;
        for (refs.next().?) |ch| {
            const action: Command = @enumFromInt(std.mem.indexOfScalar(u8, ".URDL", ch).?);
            s = try step(level, s, action);
        }
        try std.testing.expectEqual(Phase.docked, s.phase);
        try std.testing.expectEqual(@as(u8, 0), s.fuel);
        try std.testing.expectError(error.Terminal, step(level, s, .wait));
    }
}
test "delay is exactly three turns and waiting consumes one unit" {
    const l = &levels[0];
    var s = try step(l, l.start, .right);
    for (0..2) |_| s = try step(l, s, .wait);
    try std.testing.expectEqual(l.start.echo, s.echo);
    s = try step(l, s, .wait);
    try std.testing.expectEqual(l.start.echo + 1, s.echo);
    try std.testing.expectEqual(l.start.fuel - 4, s.fuel);
    s.fuel = 1;
    s = try step(l, s, .wait);
    try std.testing.expectEqual(Phase.depleted, s.phase);
}
