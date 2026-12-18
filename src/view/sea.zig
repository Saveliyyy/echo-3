//! Pixel scenery is procedural. Only the tick parameter is animated.
const r = @import("raster.zig");
const m = @import("../game/model.zig");
const Canvas = r.Canvas;
const int = r.int;
const mix = r.mix;
const noise = r.noise;
pub const gold = 0xffbc47;
pub const ice = 0x5de6ff;
pub const white = 0xe0f6f7;
pub const ox = 12;
pub const oy = 74;

fn tri(x: i32, period: i32) i32 {
    return int(@abs(@mod(x, period * 2) - period));
}

pub fn horizon(c: *Canvas, t: i32) void {
    // Aurora over three receding ridges.
    for (0..512) |i| {
        const x = int(i);
        const ridge = 41 - @divTrunc(tri(x + 14, 58) * 3, 8) - @divTrunc(tri(x + 36, 23), 3) - int(noise(x, 73) % 3);
        const light = 18 + @divTrunc(tri(x + 7, 85), 4) - @divTrunc(tri(x, 40), 4);
        for (0..50) |row| {
            const y = int(row);
            const col = mix(0x07142d, 0x437f91, @intCast(4 * y));
            const wave = @max(0, 20 - int(@abs(y - light + 10)));
            const factor = @min(180, wave * (5 + int(noise(@divTrunc(x, 2), 2) % 4)));
            const lit = mix(col, 0x39e9ba, @intCast(@divTrunc(factor * @min(x, 180), 180)));
            c.dot(x, y, lit);
        }
        if (noise(x, 22) % 6 == 0) c.dot(x, int(noise(x, 61) % 25), 0xa4dcdb);
        if (x > 134 and x < 456) {
            const dx = x - 312;
            for (0..39) |j| {
                const dy = int(j) - 23;
                if (dx * dx + dy * dy <= 15 * 15) c.dot(x, int(j), if (j < 24) 0xffe6aa else 0xffc580);
            }
        }
        if (x > 119) {
            c.rect(x, ridge, 1, 51 - ridge, if (tri(x + 14, 58) < tri(x + 15, 58)) 0x285069 else 0x356780);
            const snow = if (tri(x + 14, 58) < tri(x + 15, 58)) 1 + int(noise(x, 33) % 2) else 3 + int(noise(x, 45) % 6);
            c.rect(x, ridge, 1, snow, if (x < 302) 0x71b9c5 else 0x91c5ce);
        }
        const mid = 48 - @divTrunc(tri(x + 42, 75), 5) - @divTrunc(tri(x, 21), 4) - int(noise(@divTrunc(x, 2), 0) % 2);
        c.rect(x, mid, 1, 51 - mid, 0x18364e);
        const shore = 49 - @divTrunc(tri(x - 5, 41), 7) - int(noise(x, 77) % 2);
        c.rect(x, shore, 1, 51 - shore, 0x0b2338);
        c.rect(x, 50, 1, 13, 0x103044);
        for (0..12) |j| {
            const v = noise(@divTrunc(x + int(j) * 3, 4), int(j));
            if (v % 6 == 0) c.dot(x, 50 + int(j), if (@abs(x - 312) < 14 + j) 0xf6b377 else 0x246079);
        }
    }
    // Research station, catwalk and a blinking mast.
    for (0..8) |i| c.rect(367 + int(i) * 9, 43, 2, 8, 0x081927);
    c.rect(365, 42, 71, 3, 0x081927);
    c.rect(376, 32, 28, 12, 0x0a1f34);
    c.rect(375, 30, 30, 3, 0x78a9b5);
    c.rect(404, 36, 14, 7, 0x10283b);
    c.rect(404, 35, 15, 2, 0x88afba);
    for (0..6) |i| c.rect(378 + int(i) * 5, 35, 3, 3, if (i == 2) 0x486573 else 0xffbd66);
    c.rect(410, 38, 4, 2, gold);
    c.rect(384, 25, 4, 6, 0x0c2439);
    c.line(418, 42, 426, 12, 0x0a1a31);
    c.line(434, 42, 426, 12, 0x0a1a31);
    c.rect(425, 8, 2, 35, 0x0a1a31);
    for (0..4) |i| c.rect(423 - int(i), 21 + int(i) * 5, 7 + 2 * int(i), 1, 0x0a1a31);
    c.rect(420, 16, 13, 1, 0x0a1a31);
    c.rect(425, 7, 2, 2, if (@mod(t, 50) < 31) 0xff6945 else 0xffdbc1);
    c.rect(0, 62, 512, 3, 0x061627);
    c.rect(0, 62, 512, 1, 0x37859a);
    // Wordmark and three echo bars.
    c.rect(0, 0, 124, 62, 0x07192b);
    for (0..26) |j| c.rect(123 + int(j), 0, 1, 62 - int(j) * 2, 0x07192b);
    for (0..5) |i| {
        const h = 12 - 4 * int(@abs(int(i) - 2));
        c.rect(13 + int(i) * 4, 26 - h, 2, h * 2, if (i == 2) gold else ice);
    }
    c.text(39, 14, "ЭХО", 3, white);
    c.text(93, 14, "-3", 3, gold);
    c.text(14, 44, "ПОДЛЁДНАЯ СВЯЗЬ", 1, 0x91b6cb);
}

fn rock(c: *Canvas, l: *const m.Level, pos: u8, x: i32, y: i32) void {
    const above = l.map[pos - m.pitch] != .rock or pos < 2 * m.pitch;
    const below = l.map[pos + m.pitch] != .rock or pos >= m.height * m.pitch;
    const left = l.map[pos - 1] != .rock or pos % m.pitch == 1;
    const right = l.map[pos + 1] != .rock or pos % m.pitch == m.width;
    // Chipped glacial walls. The complete square remains impassable.
    for (0..32) |j| {
        const dy = int(j);
        const cut = int(noise(pos, @divTrunc(dy, 4)) % 3);
        const corner = if (above and dy < 5) 5 - dy else if (below and dy > 26) dy - 26 else 0;
        const lp = if (left) cut + corner else 0;
        const rp = if (right) cut + corner else 0;
        c.rect(x + lp, y + dy, 32 - lp - rp, 1, 0x0a172a);
        if (left) c.rect(x + lp, y + dy, 2, 1, 0x244562);
        if (right) c.rect(x + 30 - rp, y + dy, 2, 1, 0x173749);
        if (@mod(dy, 5) == 0) c.rect(x + 7 + cut * 3, y + dy, 3 + cut * 2, 1, 0x14283a);
    }
    for (0..32) |i| {
        const dx = int(i);
        const edge = @min(if (left) dx else 12, if (right) 31 - dx else 12);
        const cut = @max(0, 6 - edge) + int(noise(@divTrunc(x + dx, 4), pos) % 3);
        if (above) {
            const h = 2 + int(noise(@divTrunc(x + dx, 5), 43) % 6);
            c.rect(x + dx, y + cut, 1, h + 3, 0x1e425b);
            c.rect(x + dx, y + cut, 1, @min(h, 4), 0x366785);
            c.rect(x + dx, y + cut, 1, 1, 0x5b98ac);
        }
        if (below) {
            c.rect(x + dx, y + 28 - cut, 1, 4, 0x112f47);
            c.dot(x + dx, y + 31 - cut, 0x244660);
        }
    }
    for (0..9) |i| {
        const v = noise(pos, int(i));
        const sx = x + 6 + int(v % 18);
        const sy = y + 10 + int((v >> 8) % 15);
        c.rect(sx, sy, 2 + int(v % 4), 1, if (v % 3 == 0) 0x25506c else 0x132d46);
        c.dot(sx - 1, sy + 1, 0x18354a);
    }
    if (above and !below and pos % 3 == 0) {
        c.line(x + 10, y + 6, x + 15, y + 14, 0x101f31);
        c.line(x + 15, y + 14, x + 12, y + 20, 0x101f31);
    }
}

fn dock(c: *Canvas, x: i32, y: i32, accent: u32, t: i32, blue: bool) void {
    const ink = mix(0x082436, accent, 58);
    c.disc(x, y, 14, 0x0a1a2e);
    c.disc(x, y, 13, ink);
    c.disc(x, y, 11, 0x0b2539);
    for ([_]i32{ -1, 1 }) |a| for ([_]i32{ -1, 1 }) |b| {
        c.line(x + 6 * a, y + 12 * b, x + 10 * a, y + 12 * b, accent);
        c.line(x + 10 * a, y + 12 * b, x + 12 * a, y + 10 * b, accent);
        c.line(x + 12 * a, y + 10 * b, x + 12 * a, y + 6 * b, accent);
    };
    const f = if (@mod(t, 40) < 20) accent else mix(ink, accent, 188);
    if (blue) {
        for ([_]i32{ -1, 1 }) |a| for ([_]i32{ -1, 1 }) |b| c.line(x + 7 * a, y, x, y + 7 * b, f);
    } else {
        c.frame(x - 6, y - 6, 13, 13, f);
        c.frame(x - 5, y - 5, 11, 11, f);
    }
    c.rect(x - 1, y - 1, 3, 3, f);
}
fn gate(c: *Canvas, x: i32, y: i32, col: u32) void {
    const dim = mix(0x0a243b, col, 84);
    c.frame(x + 2, y + 2, 28, 28, dim);
    for (0..5) |i| {
        const px = x + 5 + 5 * int(i);
        c.rect(px, y + 4, 2, 24, dim);
        c.rect(px, y + 4, 2, 4, col);
        c.rect(px, y + 24, 2, 4, col);
    }
}
const hull = [_][]const u8{
    "          kk          ",
    "         kllk         ",
    "        kkkk          ",
    "       kggggk         ",
    "  k   kddgggdkkkk     ",
    " kgkkkkggggggggggkk   ",
    " kgkdgggggggkkkkgggk  ",
    " kdkgggggggkwwwikggk  ",
    "kkdkgggggggkwiiikgggk ",
    " kdkddddgggkiibikgggk ",
    " kdkdddddddgkkkkggdk  ",
    " kdkksddddddddddddkk  ",
    "  k  kkssssssssskk    ",
    "       kkkkkkkkk      ",
    "        kk    kk      ",
    "       kkkkkkkkkk     ",
};
fn boat(c: *Canvas, x: i32, y: i32, blue: bool, t: i32) void {
    const col: u32 = if (blue) ice else gold;
    const shade: u32 = if (blue) 0x1689c9 else 0xeb7224;
    for (hull, 0..) |row, j| for (row, 0..) |ch, i| {
        const rgb: u32 = switch (ch) {
            'k' => 0x061225,
            'l' => 0xfff9d5,
            'g' => col,
            'd' => shade,
            's' => if (blue) 0x12669f else 0xab4020,
            'w' => 0xe7fff7,
            'i' => 0x60deed,
            'b' => 0x166699,
            else => continue,
        };
        c.dot(x - 11 + int(i), y - 8 + int(j), rgb);
    };
    c.rect(x - 5, y - 3, 6, 1, if (blue) 0xbcfaff else 0xffe486);
    c.rect(x + 9, y, 2, 2, 0xffffbf);
    c.rect(x + 12, y, 2, 2, col);
    c.dot(x - 13, y - @mod(@divTrunc(t, 5), 6), 0x91e5e9);
    c.dot(x - 12, y + 3, 0x508796);
}
pub fn board(c: *Canvas, l: *const m.Level, s: m.State, t: i32) void {
    c.frame(ox - 3, oy - 3, 326, 230, 0x30546c);
    c.frame(ox - 2, oy - 2, 324, 228, 0x071522);
    for (0..m.height) |row| for (0..m.width) |col| {
        const pos = m.index(col, row);
        const x = ox + 32 * int(col);
        const y = oy + 32 * int(row);
        const water = mix(0x104863, 0x0a223e, @intCast(31 * row + noise(pos, 123) % 18));
        c.rect(x, y, 32, 32, water);
        c.rect(x, y, 32, 1, mix(water, 0x000811, 52));
        c.rect(x, y, 1, 32, mix(water, 0x000811, 52));
        c.dot(x, y, 0x50829a);
        for (0..4) |j| {
            const h = noise(pos, int(j) + 1);
            const yy = @mod(int((h >> 7) % 32) - @divTrunc(t, 4 + int(h % 9)), 32);
            c.dot(x + int(h % 30) + 1, y + yy, mix(water, ice, if (j == 0) 71 else 28));
        }
        switch (l.map[pos]) {
            .rock => rock(c, l, pos, x, y),
            .gold => gate(c, x, y, gold),
            .blue => gate(c, x, y, ice),
            .water => {},
        }
        if (pos == l.dock_p) dock(c, x + 16, y + 16, gold, t, false);
        if (pos == l.dock_e) dock(c, x + 16, y + 16, ice, t, true);
        const shared = s.pilot == s.echo;
        if (pos == s.pilot) boat(c, x + 16, y + (if (shared) @as(i32, 8) else 16), false, t);
        if (pos == s.echo) boat(c, x + 16, y + (if (shared) @as(i32, 24) else 16), true, t + 9);
    };
}
