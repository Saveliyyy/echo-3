//! Takt-16. Single pass, backwards references only, last word is the entry point.
//! Definitions are sealed at ';'. A word under construction is invisible to itself.
const std = @import("std");
const vm = @import("vm.zig");
const Token = []const u8;
const Word = struct { name: Token, pc: u16 };
const primitives = [_]struct { Token, vm.Op }{
    .{ "@", .load },    .{ "!", .store },   .{ "dup", .dup }, .{ "drop", .drop },
    .{ "swap", .swap }, .{ "+", .add },     .{ "-", .sub },   .{ "=", .eq },
    .{ "and", .both },  .{ "or", .either },
};

fn eq(a: Token, b: Token) bool {
    return std.mem.eql(u8, a, b);
}

fn lookup(words: []const Word, token: Token) ?vm.Instruction {
    for (primitives) |item| if (eq(token, item[0])) return .{ .op = item[1] };
    for (words) |w| if (eq(token, w.name)) return .{ .op = .call, .arg = w.pc };
    const number = std.fmt.parseInt(u16, token, 10) catch return null;
    return .{ .op = .lit, .arg = number };
}

pub fn compile(source: Token) !vm.Program {
    var p = vm.Program{};
    var words: [64]Word = undefined;
    var n: usize = 0;
    var patches: [16]u16 = undefined;
    var depth: usize = 0;
    var inside = false;
    var lines = std.mem.tokenizeScalar(u8, source, '\n');
    while (lines.next()) |line| {
        var tokens = std.mem.tokenizeAny(u8, line[0 .. std.mem.indexOfScalar(u8, line, '\\') orelse line.len], " \t\r");
        while (tokens.next()) |t| {
            if (eq(t, ":")) {
                if (inside or n == words.len) return error.BadDefinition;
                const name = tokens.next() orelse return error.MissingName;
                if (lookup(words[0..n], name) != null) return error.DuplicateWord;
                for ([_]Token{ ":", ";", "if", "else", "then" }) |keyword|
                    if (eq(name, keyword)) return error.BadDefinition;
                words[n] = .{ .name = name, .pc = p.len };
                p.entry = p.len;
                inside = true;
            } else if (!inside) {
                return error.OutsideWord;
            } else if (eq(t, ";")) {
                if (depth != 0) return error.UnclosedIf;
                _ = try p.emit(.{ .op = .ret });
                n += 1;
                inside = false;
            } else if (eq(t, "if")) {
                if (depth == patches.len) return error.TooDeep;
                patches[depth] = try p.emit(.{ .op = .jz });
                depth += 1;
            } else if (eq(t, "else")) {
                if (depth == 0) return error.UnexpectedElse;
                const addr = patches[depth - 1];
                if (p.code[addr].op != .jz) return error.UnexpectedElse;
                patches[depth - 1] = try p.emit(.{ .op = .jump });
                p.code[addr].arg = p.len;
            } else if (eq(t, "then")) {
                if (depth == 0) return error.UnexpectedThen;
                depth -= 1;
                p.code[patches[depth]].arg = p.len;
            } else {
                _ = try p.emit(lookup(words[0..n], t) orelse return error.UnknownWord);
            }
        }
    }
    if (inside or n == 0) return error.MissingEnd;
    return p;
}

test "compile and execute nested branches, a word, wrapping arithmetic and RAM" {
    var mem = [_]u16{0};
    const p = try compile(": wrap 65535 1 + ;\n: main wrap 0 = if 0 if 2 else 42 then else 9 then 0 ! ;");
    try vm.run(&p, &mem, 64);
    try std.testing.expectEqual(@as(u16, 42), mem[0]);
}
test "malformed sources are refused" {
    try std.testing.expectError(error.UnknownWord, compile(": foo foo ;"));
    try std.testing.expectError(error.DuplicateWord, compile(": x ; : x ;"));
    try std.testing.expectError(error.UnclosedIf, compile(": foo if ;"));
    try std.testing.expectError(error.UnexpectedElse, compile(": foo if else else then ;"));
    try std.testing.expectError(error.UnexpectedThen, compile(": foo then ;"));
    try std.testing.expectError(error.MissingEnd, compile(": main 42"));
}
test "memory access and stack effects are checked" {
    var mem = [_]u16{7};
    try std.testing.expectError(error.BadAddress, vm.run(&try compile(": x 9 1 ! ;"), &mem, 8));
    try std.testing.expectEqual(@as(u16, 7), mem[0]);
    try std.testing.expectError(error.Underflow, vm.run(&try compile(": x + ;"), &mem, 8));
    try std.testing.expectError(error.DirtyStack, vm.run(&try compile(": x 1 ;"), &mem, 8));
}
