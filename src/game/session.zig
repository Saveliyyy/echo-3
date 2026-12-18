//! Owns history and local scores. No windowing, clock, files or host handles.
const std = @import("std");
const model = @import("model.zig");
const solver = @import("sonar.zig");
pub const Action = enum(u8) { wait, up, right, down, left, undo, restart, hint, prev, next, help, confirm };
pub const Event = enum(u8) { none, move, block, wait, win, loss, rewind, menu, ping };
pub const Scores = [model.count]u8;
pub const Session = struct {
    sector: usize,
    state: model.State,
    history: [model.max_fuel]model.State = undefined,
    len: u8 = 0,
    best: Scores = .{0} ** model.count,
    sonar: solver.Sonar,
    advice: ?solver.Hint = null,
    no_path: bool = false,
    help: bool = false,
    finished: bool = false,

    pub fn init(i: usize) !Session {
        if (i >= model.count) return error.BadLevel;
        const l = &model.levels[i];
        return .{ .sector = i, .state = l.start, .sonar = try solver.Sonar.init(l) };
    }
    pub fn level(self: *const Session) *const model.Level {
        return &model.levels[self.sector];
    }
    pub fn completed(self: *const Session) u8 {
        var n: u8 = 0;
        for (self.best) |v| {
            if (v != 0) n += 1;
        }
        return n;
    }
    pub fn restore(self: *Session, scores: Scores) void {
        for (scores, &model.levels, 0..) |v, *l, i| {
            if (v >= l.par and v <= l.start.fuel) self.best[i] = v;
        }
    }
    fn select(self: *Session, i: usize) !Event {
        const previous = self.best;
        self.* = try init(i);
        self.best = previous;
        return .menu;
    }
    fn clearAdvice(self: *Session) void {
        self.advice = null;
        self.no_path = false;
    }

    pub fn apply(self: *Session, a: Action) !Event {
        if (a == .help or self.help) {
            self.help = !self.help;
            return .menu;
        }
        if (a == .prev) return self.select((self.sector + model.count - 1) % model.count);
        if (a == .next) return self.select((self.sector + 1) % model.count);
        if (a == .restart) return self.select(self.sector);
        if (a == .undo) {
            if (self.len == 0) return .none;
            self.clearAdvice();
            self.finished = false;
            self.len -= 1;
            self.state = self.history[self.len];
            return .rewind;
        }
        if (a == .confirm and self.finished) return self.select(0);
        const old = self.state;
        if (old.phase != .running) {
            if (a != .confirm) return .none;
            if (old.phase == .depleted) return self.select(self.sector);
            if (self.completed() == model.count and self.sector == model.count - 1) {
                self.finished = true;
                return .menu;
            }
            return self.select((self.sector + 1) % model.count);
        }
        if (a == .hint) {
            self.advice = self.sonar.solve(self.level(), old);
            self.no_path = (self.advice == null);
            return .ping;
        }
        if (a == .confirm) return .none;
        const dir: model.Command = @enumFromInt(@intFromEnum(a));
        const new = try model.step(self.level(), old, dir);
        if (self.len == self.history.len) return error.HistoryFull;
        self.clearAdvice();
        self.history[self.len] = old;
        self.len += 1;
        self.state = new;
        if (new.phase == .docked) {
            const best = &self.best[self.sector];
            if (best.* == 0 or self.len < best.*) best.* = self.len;
            return .win;
        }
        if (new.phase == .depleted) return .loss;
        if (dir == .wait) return .wait;
        return if (old.pilot == new.pilot) .block else .move;
    }

    /// Compact, endian-independent diagnostic used by all three ports.
    pub fn digest(self: *const Session) u32 {
        const s = self.state;
        var hash: u32 = 2166136261;
        for ([_]u8{ @intCast(self.sector), s.pilot, s.echo, @intFromEnum(s.queue[0]), @intFromEnum(s.queue[1]), @intFromEnum(s.queue[2]), s.fuel, @intFromEnum(s.phase), self.len }) |v| hash = (hash ^ v) *% 16777619;
        return hash;
    }
};

test "undo restores FIFO, positions, state and energy, including after winning" {
    var game = try Session.init(0);
    for (0..8) |i| _ = try game.apply(if (i < 6) .right else .wait);
    const before = game.digest();
    try std.testing.expectEqual(Event.win, try game.apply(.wait));
    try std.testing.expectEqual(Event.none, try game.apply(.left));
    _ = try game.apply(.undo);
    try std.testing.expectEqual(before, game.digest());
    _ = try game.apply(.restart);
    try std.testing.expectEqual(@as(u8, 9), game.best[0]);
    try std.testing.expectEqual(@as(u8, 0), game.len);
}
test "help and failed hint never consume a turn" {
    var game = try Session.init(0);
    for (0..7) |_| _ = try game.apply(.wait);
    const before = game.digest();
    _ = try game.apply(.help);
    _ = try game.apply(.right);
    _ = try game.apply(.hint);
    try std.testing.expect(game.no_path);
    try std.testing.expectEqual(before, game.digest());
}
