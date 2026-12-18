//! Test-only reference. It knows neither VM addresses nor the bytecode format.
const std = @import("std");
const m = @import("game/model.zig");
const g = @import("game/session.zig");
const view = @import("view/panel.zig");
const t = std.testing;

fn move(level: *const m.Level, pos: u8, cmd: m.Command, own: m.Tile) u8 {
    var x: i32 = pos % m.pitch - 1;
    var y: i32 = pos / m.pitch - 1;
    switch (cmd) {
        .wait => {},
        .up => y -= 1,
        .right => x += 1,
        .down => y += 1,
        .left => x -= 1,
    }
    if (x < 0 or x >= m.width or y < 0 or y >= m.height) return pos;
    const dest = m.index(@intCast(x), @intCast(y));
    const cell = level.map[dest];
    return if (cell == .water or cell == own) dest else pos;
}
fn reference(level: *const m.Level, s: m.State, cmd: m.Command) m.State {
    const p = move(level, s.pilot, cmd, .gold);
    const e = move(level, s.echo, s.queue[0], .blue);
    return .{ .pilot = p, .echo = e, .queue = .{ s.queue[1], s.queue[2], cmd }, .fuel = s.fuel - 1, .phase = if (p == level.dock_p and e == level.dock_e) .docked else if (s.fuel == 1) .depleted else .running };
}
fn position(level: *const m.Level, rand: std.Random, own: m.Tile) u8 {
    while (true) {
        const p = rand.uintLessThan(u8, m.cells);
        if (level.map[p] == .water or level.map[p] == own) return p;
    }
}

test "model property: 24,000 random legal states match the geometric reference exactly" {
    var prng = std.Random.DefaultPrng.init(0xecc003);
    const rand = prng.random();
    for (&m.levels) |*level| {
        for (0..2000) |_| {
            var s = level.start;
            s.pilot = position(level, rand, .gold);
            s.echo = position(level, rand, .blue);
            s.fuel = rand.intRangeAtMost(u8, 1, level.start.fuel);
            for (&s.queue) |*cmd| cmd.* = rand.enumValue(m.Command);
            const action = rand.enumValue(m.Command);
            try t.expectEqualDeep(reference(level, s, action), try m.step(level, s, action));
        }
    }
}

test "blocked commands still enter FIFO and boats may share a cell" {
    const l = &m.levels[0];
    var s = l.start;
    s.pilot = m.index(0, 2);
    s.echo = m.index(1, 2);
    s.queue[0] = .left;
    const moved = try m.step(l, s, .left);
    try t.expectEqual(s.pilot, moved.pilot);
    try t.expectEqual(moved.echo, moved.pilot);
    try t.expectEqual(m.Command.left, moved.queue[2]);
    try t.expectEqual(s.fuel - 1, moved.fuel);
}
test "every prefix of a random playthrough can be unwound" {
    var prng = std.Random.DefaultPrng.init(0x51503);
    for (0..m.count) |i| {
        var session = try g.Session.init(i);
        var hashes: [m.max_fuel]u32 = undefined;
        while (session.state.phase == .running) {
            hashes[session.len] = session.digest();
            _ = try session.apply(@enumFromInt(prng.random().uintLessThan(u8, 5)));
        }
        while (session.len > 0) {
            _ = try session.apply(.undo);
            try t.expectEqual(hashes[session.len], session.digest());
        }
        try t.expectEqualDeep(m.levels[i].start, session.state);
    }
}
test "UI maps buttons, ignores margins and offers restart after depletion" {
    var s = try g.Session.init(0);
    try t.expectEqual(g.Action.right, view.hit(&s, 476, 246).?);
    try t.expectEqual(g.Action.hint, view.hit(&s, 478, 284).?);
    try t.expect(view.hit(&s, -1, 283) == null and view.hit(&s, 511, 319) == null);
    while (s.state.phase == .running) _ = try s.apply(.wait);
    try t.expectEqual(g.Action.confirm, view.hit(&s, 170, 209).?);
    _ = try s.apply(.confirm);
    try t.expectEqualDeep(s.level().start, s.state);
}
test "records reject impossible scores and survive level changes" {
    var s = try g.Session.init(0);
    var scores = [_]u8{255} ** m.count;
    scores[0] = 1;
    scores[1] = 12;
    s.restore(scores);
    _ = try s.apply(.prev);
    try t.expectEqual(@as(usize, m.count - 1), s.sector);
    try t.expectEqual(@as(u8, 1), s.completed());
    try t.expectEqual(@as(u8, 12), s.best[1]);
}
test "all 198 reference states have a stable cross-target signature" {
    try t.expectEqual(@as(u32, 0x2e16b679), try @import("check.zig").run());
}
test "raster preserves each color channel, including red and blue" {
    const r = @import("view/raster.zig");
    try t.expectEqual(@as(u32, 0x7f007f), r.mix(0xff0000, 0x0000ff, 128));
    try t.expectEqual(@as(u32, 0x112233), r.mix(0x112233, 0x111111, 0));
}
