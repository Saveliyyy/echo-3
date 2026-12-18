//! A bounded 16-bit threaded interpreter. No host pointers enter guest memory.
const std = @import("std");

pub const Op = enum { lit, load, store, dup, drop, swap, add, sub, eq, both, either, jz, jump, call, ret };
pub const Instruction = struct { op: Op, arg: u16 = 0 };
pub const Program = struct {
    code: [512]Instruction = undefined,
    len: u16 = 0,
    entry: u16 = 0,

    pub fn emit(self: *Program, ins: Instruction) !u16 {
        if (self.len == self.code.len) return error.ProgramFull;
        self.code[self.len] = ins;
        self.len += 1;
        return self.len - 1;
    }
};

fn Stack(comptime size: usize) type {
    return struct {
        data: [size]u16 = undefined,
        n: usize = 0,
        fn push(self: *@This(), value: u16) !void {
            if (self.n == size) return error.Overflow;
            self.data[self.n] = value;
            self.n += 1;
        }
        fn pop(self: *@This()) !u16 {
            if (self.n == 0) return error.Underflow;
            self.n -= 1;
            return self.data[self.n];
        }
    };
}

pub fn run(program: *const Program, ram: []u16, budget: usize) !void {
    var data = Stack(32){};
    var calls = Stack(16){};
    var pc = program.entry;
    for (0..budget) |_| {
        if (pc >= program.len or pc >= program.code.len) return error.BadPC;
        const ins = program.code[pc];
        pc += 1;
        switch (ins.op) {
            .lit => try data.push(ins.arg),
            .load, .store => {
                const addr = try data.pop();
                if (addr >= ram.len) return error.BadAddress;
                if (ins.op == .load) try data.push(ram[addr]) else ram[addr] = try data.pop();
            },
            .dup => {
                const a = try data.pop();
                try data.push(a);
                try data.push(a);
            },
            .drop => _ = try data.pop(),
            .swap => {
                const b = try data.pop();
                const a = try data.pop();
                try data.push(b);
                try data.push(a);
            },
            .add, .sub, .eq, .both, .either => {
                const b = try data.pop();
                const a = try data.pop();
                try data.push(switch (ins.op) {
                    .add => a +% b,
                    .sub => a -% b,
                    .eq => @intFromBool(a == b),
                    .both => a & b,
                    .either => a | b,
                    else => unreachable,
                });
            },
            .jump => pc = ins.arg,
            .jz => if (try data.pop() == 0) {
                pc = ins.arg;
            },
            .call => {
                try calls.push(pc);
                pc = ins.arg;
            },
            .ret => {
                if (calls.n == 0) {
                    if (data.n != 0) return error.DirtyStack;
                    return;
                }
                pc = try calls.pop();
            },
        }
    }
    return error.Budget;
}

test "VM checks the program counter, budget and return stack" {
    var p = Program{};
    var mem = [_]u16{0};
    try std.testing.expectError(error.BadPC, run(&p, &mem, 2));
    _ = try p.emit(.{ .op = .jump });
    try std.testing.expectError(error.Budget, run(&p, &mem, 12));
    p.code[0].op = .call;
    try std.testing.expectError(error.Overflow, run(&p, &mem, 18));
}
