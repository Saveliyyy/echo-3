//! Exact first move and distance. See docs/decisions.md for the factorization.
//! Assumes static terrain, noninteracting boats and a fixed delay of three.
const std = @import("std");
const m = @import("model.zig");
const Cmd = m.Command;
pub const Hint = struct { first: Cmd, moves: u8 };
const Table = [m.cells][m.commands.len]u8;
fn next(table: *const Table, pos: u8, action: Cmd) u8 {
    return table[pos][@intFromEnum(action)];
}

pub const Sonar = struct {
    pilot: Table,
    echo: Table,

    /// Query the real guest instead of copying movement rules into a heuristic.
    pub fn init(level: *const m.Level) !Sonar {
        var result = std.mem.zeroes(Sonar);
        for (level.map, 0..) |tile, p| {
            if (tile == .rock) continue;
            for (m.commands, 0..) |command, d| {
                var state = level.start;
                if (tile != .blue) state.pilot = @intCast(p);
                if (tile != .gold) state.echo = @intCast(p);
                state.queue[0] = command;
                const moved = try m.step(level, state, command);
                result.pilot[p][d] = moved.pilot;
                result.echo[p][d] = moved.echo;
            }
        }
        return result;
    }

    /// The last n commands cannot reach the second boat before docking.
    fn suffix(self: *const Sonar, pos: u8, dock: u8, n: u8) ?Cmd {
        for (m.commands) |action| {
            const dest = next(&self.pilot, pos, action);
            if (n == 1) {
                if (dest == dock) return action;
            } else if (self.suffix(dest, dock, n - 1) != null) return action;
        }
        return null;
    }

    pub fn solve(self: *const Sonar, level: *const m.Level, s: m.State) ?Hint {
        if (s.phase != .running) return null;
        var future = s.echo;
        for (s.queue, 1..) |old, i| {
            if (i > s.fuel) return null;
            future = next(&self.echo, future, old);
            if (future == level.dock_e) {
                if (self.suffix(s.pilot, level.dock_p, @intCast(i))) |d|
                    return .{ .first = d, .moves = @intCast(i) };
            }
        }
        const Node = struct { p: u8, e: u8, first: Cmd, depth: u8 };
        var seen = std.mem.zeroes([m.cells][m.cells]bool);
        var fifo: [m.cells * m.cells]Node = undefined;
        fifo[0] = .{ .p = s.pilot, .e = future, .first = .wait, .depth = 0 };
        seen[s.pilot][future] = true;
        var read: usize = 0;
        var write: usize = 1;
        while (read < write) : (read += 1) {
            const node = fifo[read];
            if (node.depth + 3 >= s.fuel) continue;
            for (m.commands) |d| {
                const p = next(&self.pilot, node.p, d);
                const e = next(&self.echo, node.e, d);
                if (seen[p][e]) continue;
                seen[p][e] = true;
                const first = if (node.depth == 0) d else node.first;
                if (e == level.dock_e and self.suffix(p, level.dock_p, 3) != null)
                    return .{ .first = first, .moves = node.depth + 4 };
                fifo[write] = .{ .p = p, .e = e, .first = first, .depth = node.depth + 1 };
                write += 1;
            }
        }
        return null;
    }
};

test "every hint leads to a shortest win and one unit less is impossible" {
    for (&m.levels) |*level| {
        const sonar = try Sonar.init(level);
        var s = level.start;
        var left = level.par;
        while (left > 0) : (left -= 1) {
            const h = sonar.solve(level, s) orelse return error.MissingPath;
            try std.testing.expectEqual(left, h.moves);
            var low = s;
            low.fuel = left - 1;
            try std.testing.expect(sonar.solve(level, low) == null);
            s = try m.step(level, s, h.first);
        }
        try std.testing.expectEqual(m.Phase.docked, s.phase);
    }
}
