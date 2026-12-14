const r = @import("raster.zig");
const sea = @import("sea.zig");
const game = @import("../game/session.zig");
const m = @import("../game/model.zig");
const int = r.int;
const Action = game.Action;
const Canvas = r.Canvas;
const gold = sea.gold;
const ice = sea.ice;
const white = sea.white;
const muted = 0x9ab8cd;
const mint = 0x57e6b5;
const coral = 0xff886b;
const pad = [_]Action{ .undo, .up, .restart, .left, .wait, .right, .help, .down, .hint };

pub fn hit(g: *const game.Session, x: i32, y: i32) ?Action {
    if (x < 0 or y < 0 or x >= r.W or y >= r.H) return null;
    if (g.help) return .help;
    if (x >= 344 and x <= 502 and y >= 71 and y <= 100) {
        if (x < 371) return .prev;
        if (x > 475) return .next;
    }
    if (x >= 344 and x <= 502 and y >= 198 and y < 300) {
        const i = @divTrunc(x - 344, 54);
        const j = @divTrunc(y - 198, 34);
        if (@mod(x - 344, 54) < 50 and @mod(y - 198, 34) < 30) return pad[@intCast(i + 3 * j)];
    }
    if (g.state.phase != .running and x < 341) return .confirm;
    return null;
}

fn button(c: *Canvas, x: i32, y: i32, w: i32, h: i32, active: bool) void {
    const mid: u32 = if (active) 0x205065 else 0x132e46;
    c.rect(x + 2, y + 2, w - 4, h - 1, 0x030f20);
    c.rect(x + 1, y, w - 2, h, mid);
    c.rect(x, y + 1, w, h - 3, mid);
    c.rect(x + 1, y, w - 2, 1, if (active) ice else 0x335570);
    c.rect(x + 1, y + h - 2, w - 2, 2, 0x0b2032);
}

fn arrow(c: *Canvas, x: i32, y: i32, dir: m.Command, col: u32) void {
    if (dir == .wait) {
        c.rect(x - 4, y - 5, 3, 11, col);
        c.rect(x + 2, y - 5, 3, 11, col);
        return;
    }
    const dx: i32 = if (dir == .left) -1 else if (dir == .right) 1 else 0;
    const dy: i32 = if (dir == .up) -1 else if (dir == .down) 1 else 0;
    for (0..13) |i| {
        const d = int(i) - 6;
        c.rect(x + dx * d - 1, y + dy * d - 1, 3, 3, col);
        if (d < 0) continue;
        for ([_]i32{ -1, 1 }) |k| c.rect(x + dx * d + k * dy * (6 - d) - 1, y + dy * d + k * dx * (6 - d) - 1, 3, 3, col);
    }
}
fn panel(c: *Canvas, g: *const game.Session) void {
    const l = g.level();
    button(c, 344, 71, 25, 30, false);
    button(c, 477, 71, 25, 30, false);
    arrow(c, 356, 85, .left, muted);
    arrow(c, 489, 85, .right, muted);
    c.label(382, 75, if (g.best[g.sector] > 0) mint else ice, "СЕКТОР {d:0>2} / 12", .{g.sector + 1});
    c.center(423, 89, l.name, 1, white);
    c.label(345, 111, white, "ЗАРЯД {d:0>2}", .{g.state.fuel});
    if (g.best[g.sector] > 0) c.label(441, 111, mint, "РЕКОРД {d:0>2}", .{g.best[g.sector]}) else c.label(441, 111, muted, "МИНИМУМ {d:0>2}", .{l.par});
    for (0..20) |i| {
        const used = i * l.start.fuel >= @as(usize, g.state.fuel) * 20;
        c.rect(344 + int(i) * 8, 124, 6, 6, if (used) 0x1b344c else if (g.state.fuel <= 3) coral else gold);
    }
    c.text(345, 142, "ОЧЕРЕДЬ ЭХА", 1, ice);
    c.text(464, 142, "3 ХОДА", 1, muted);
    for (g.state.queue, 0..) |cmd, i| {
        const x = 344 + int(i) * 55;
        c.rect(x, 155, 48, 33, if (i == 0) 0x134258 else 0x0e283d);
        c.frame(x, 155, 48, 33, if (i == 0) ice else 0x25445d);
        arrow(c, x + 23, 171, cmd, if (i == 0) ice else 0x88afc8);
        if (i > 0) c.rect(x - 5, 171, 3, 1, 0x477089);
    }
    for (pad, 0..) |a, i| {
        const x = 344 + 54 * int(i % 3);
        const y = 198 + 34 * int(i / 3);
        const hot = if (g.advice) |h| @intFromEnum(h.first) == @intFromEnum(a) else false;
        button(c, x, y, 50, 30, hot);
        switch (a) {
            .up, .left, .down, .right => arrow(c, x + 24, y + 14, @enumFromInt(@intFromEnum(a)), if (hot) gold else white),
            .wait => c.center(x + 25, y + 11, "ЖДАТЬ", 1, gold),
            .undo => c.center(x + 25, y + 11, "НАЗАД", 1, muted),
            .restart => c.center(x + 25, y + 11, "СБРОС", 1, muted),
            .help => c.center(x + 25, y + 11, "ПРАВИЛА", 1, muted),
            .hint => c.center(x + 25, y + 11, "СОНАР", 1, mint),
            else => unreachable,
        }
    }
}
fn message(c: *Canvas, g: *const game.Session) void {
    if (g.advice) |h| {
        const dirs = [_][]const u8{ "ЖДАТЬ", "ВВЕРХ", "ВПРАВО", "ВНИЗ", "ВЛЕВО" };
        c.label(12, 308, mint, "СОНАР  /  {s}     ДО СТЫКОВКИ  {d}", .{ dirs[@intFromEnum(h.first)], h.moves });
    } else if (g.no_path) {
        c.text(12, 308, correction, 1, coral);
    } else if (g.state.phase == .docked) {
        c.text(12, 308, "СТЫКОВКА ЗАВЕРШЕНА", 1, mint);
    } else if (g.state.phase == .depleted) {
        c.text(12, 308, "ВЕРНИ ХОД ИЛИ НАЧНИ ЗАНОВО", 1, coral);
    } else if (g.sector == 0 and g.len < 6) {
        c.text(12, 308, "ВЕДИ ЖЁЛТЫЙ ВПРАВО. ГОЛУБОЙ ПОВТОРИТ ЧЕРЕЗ 3 ХОДА.", 1, white);
    } else if (g.state.pilot == g.level().dock_p) {
        c.text(12, 308, "ЖЁЛТЫЙ НА МЕСТЕ. ЖДИ ИЛИ ПОПРАВЬ КУРС ЭХА.", 1, gold);
    } else if (g.sector >= 3) {
        c.text(12, 308, "РЕШЁТКА ПРОПУСКАЕТ ТОЛЬКО АППАРАТ СВОЕГО ЦВЕТА.", 1, white);
    } else {
        c.text(12, 308, "ПРИВЕДИ ОБА АППАРАТА К ПРИЧАЛАМ СВОЕГО ЦВЕТА.", 1, white);
    }
    c.label(345, 308, muted, "ХОД {d:0>2}", .{g.len});
    c.label(423, 308, muted, "ПРОЙДЕНО {d:0>2}/12", .{g.completed()});
}
const correction = "ЗАРЯДА НЕ ХВАТИТ. ОТМЕНИ ХОД ИЛИ СБРОСЬ СЕКТОР.";
fn sheet(c: *Canvas, x: i32, y: i32, w: i32, h: i32, accent: u32) void {
    c.rect(x + 3, y + 4, w, h, 0x06121d);
    c.rect(x, y, w, h, 0x091b30);
    c.frame(x, y, w, h, accent);
    c.frame(x + 3, y + 3, w - 6, h - 6, 0x224158);
}
fn overlay(c: *Canvas, g: *const game.Session) void {
    if (g.help) {
        sheet(c, 28, 76, 456, 222, ice);
        c.center(256, 91, "КАК ИГРАТЬ", 2, white);
        const lines = [_][]const u8{
            "ПРИВЕДИ ОБА АППАРАТА К СВОИМ ПРИЧАЛАМ В КОНЦЕ ОДНОГО ХОДА.",
            "ЖЁЛТЫЙ ИДЁТ СРАЗУ К КВАДРАТУ. ГОЛУБОЙ ИЩЕТ РОМБ.",
            "ЭХО ИСПОЛНЯЕТ КОМАНДУ ЧЕРЕЗ 3 ХОДА. СЛЕВА В ОЧЕРЕДИ ПЕРВАЯ.",
            "АППАРАТЫ ИДУТ НА РАЗНОЙ ГЛУБИНЕ И МОГУТ ПЕРЕСЕКАТЬСЯ.",
            "СКАЛА БЛОКИРУЕТ ШАГ. СВОЮ ЦВЕТНУЮ РЕШЁТКУ МОЖНО ПРОЙТИ.",
            "ДАЖЕ ОЖИДАНИЕ И УДАР О СКАЛУ ТРАТЯТ ЗАРЯД И ДВИГАЮТ ОЧЕРЕДЬ.",
            "СТРЕЛКИ ИЛИ WASD   ХОД       ПРОБЕЛ   ЖДАТЬ      Z   НАЗАД",
            "R   СБРОС      H   СОНАР      Q / E   СЕКТОР      ?   ПРАВИЛА",
        };
        for (lines, 0..) |s, i| c.text(47, 120 + int(i) * 17, s, 1, if (i == 1) gold else if (i == 2) ice else if (i >= 6) mint else white);
        c.center(256, 274, "НАЖМИ НА ЭКРАН ИЛИ ЛЮБУЮ ИГРОВУЮ КЛАВИШУ", 1, muted);
        return;
    }
    if (g.state.phase == .running) return;
    const win = g.state.phase == .docked;
    const accent: u32 = if (win) mint else coral;
    sheet(c, 40, 130, 264, 111, accent);
    c.center(172, 146, if (g.finished) "ЛЁД ПОЗАДИ" else if (win) "СТЫКОВКА" else "НЕТ ЗАРЯДА", 2, accent);
    if (g.finished) {
        c.center(172, 175, "ВСЕ 12 СЕКТОРОВ ПРОЙДЕНЫ", 1, white);
    } else if (win) {
        c.label(104, 175, white, "ХОДОВ {d:0>2}    МИНИМУМ {d:0>2}", .{ g.len, g.level().par });
    } else c.center(172, 175, "МОЖНО ВЕРНУТЬ ХОД КНОПКОЙ Z", 1, white);
    c.rect(71, 197, 202, 26, accent);
    const prompt = if (g.finished) "К НАЧАЛУ" else if (!win) "ЗАНОВО" else if (g.sector == 11 and g.completed() == 12) "ИТОГИ" else "ДАЛЬШЕ";
    c.center(172, 206, prompt, 1, 0x092032);
}
pub fn draw(c: *Canvas, g: *const game.Session, t: i32) void {
    c.rect(0, 0, r.W, r.H, 0x081629);
    sea.horizon(c, t);
    sea.board(c, g.level(), g.state, t);
    panel(c, g);
    message(c, g);
    overlay(c, g);
}
