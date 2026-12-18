const std = @import("std");
const builtin = @import("builtin");
const font = @import("font.zig");
pub const W = 512;
pub const H = 320;
pub const Color = u32;
pub fn int(v: anytype) i32 {
    return @intCast(v);
}
fn native(c: Color) Color {
    // Desktop APIs expect 0xAARRGGBB. ImageData uses RGBA byte order.
    return 0xff000000 | if (builtin.cpu.arch == .wasm32)
        ((c & 255) << 16 | (c & 0xff00) | ((c >> 16) & 255))
    else
        c;
}
pub fn mix(a: Color, b: Color, f: u32) Color {
    const k = 256 - f;
    const rb = (((a & 0xff00ff) * k + (b & 0xff00ff) * f) >> 8) & 0xff00ff;
    const green = (((a & 0x00ff00) * k + (b & 0x00ff00) * f) >> 8) & 0x00ff00;
    return rb | green;
}
pub fn noise(x: i32, y: i32) u32 {
    var v = @as(u32, @bitCast(x)) *% 0x31415927 +% @as(u32, @bitCast(y)) *% 0x9e3779b9;
    v = (v ^ (v >> 16)) *% 0x45d9f3b;
    return v ^ (v >> 16);
}
pub fn size(s: []const u8) i32 {
    return 6 * int(std.unicode.utf8CountCodepoints(s) catch unreachable) - 1;
}
pub const Canvas = struct {
    pixels: [H][W]u32 = undefined,
    pub fn dot(c: *Canvas, x: i32, y: i32, col: Color) void {
        if (x >= 0 and y >= 0 and x < W and y < H) c.pixels[@intCast(y)][@intCast(x)] = native(col);
    }
    pub fn rect(c: *Canvas, x: i32, y: i32, w: i32, h: i32, col: Color) void {
        const left = @max(x, 0);
        const right = @min(x + w, W);
        const first = @max(y, 0);
        const last = @min(y + h, H);
        if (right <= left or last <= first) return;
        for (@intCast(first)..@intCast(last)) |r|
            @memset(c.pixels[r][@intCast(left)..@intCast(right)], native(col));
    }
    pub fn frame(c: *Canvas, x: i32, y: i32, w: i32, h: i32, col: Color) void {
        c.rect(x, y, w, 1, col);
        c.rect(x, y + h - 1, w, 1, col);
        c.rect(x, y, 1, h, col);
        c.rect(x + w - 1, y, 1, h, col);
    }
    pub fn line(c: *Canvas, x0: i32, y0: i32, x1: i32, y1: i32, col: Color) void {
        const n = int(@max(@abs(x1 - x0), @abs(y1 - y0)));
        if (n == 0) return c.dot(x0, y0, col);
        var i: i32 = 0;
        while (i <= n) : (i += 1) c.dot(x0 + @divTrunc((x1 - x0) * i, n), y0 + @divTrunc((y1 - y0) * i, n), col);
    }
    pub fn disc(c: *Canvas, x: i32, y: i32, r: i32, col: Color) void {
        var i: i32 = -r;
        while (i <= r) : (i += 1) {
            var j: i32 = r;
            while (j * j + i * i > r * r) j -= 1;
            c.rect(x - j, y + i, 2 * j + 1, 1, col);
        }
    }
    pub fn text(c: *Canvas, x: i32, y: i32, s: []const u8, scale: i32, col: Color) void {
        const str = std.unicode.Utf8View.init(s) catch return;
        var it = str.iterator();
        var px = x;
        while (it.nextCodepoint()) |letter| {
            const glyph = font.glyph(letter);
            for (glyph, 0..) |bits, row| for (0..5) |i| {
                if (bits & (@as(u5, 16) >> @intCast(i)) != 0) c.rect(px + int(i) * scale, y + int(row) * scale, scale, scale, col);
            };
            px += 6 * scale;
        }
    }
    pub fn center(c: *Canvas, x: i32, y: i32, s: []const u8, scale: i32, col: Color) void {
        c.text(x - @divTrunc(size(s) * scale, 2), y, s, scale, col);
    }
    pub fn label(c: *Canvas, x: i32, y: i32, col: Color, comptime fmt: []const u8, args: anytype) void {
        var buf: [100]u8 = undefined;
        c.text(x, y, std.fmt.bufPrint(&buf, fmt, args) catch unreachable, 1, col);
    }
};
