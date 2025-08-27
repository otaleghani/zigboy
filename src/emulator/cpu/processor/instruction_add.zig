const emulator = @import("../../mod.zig");
const cpu = @import("../../cpu/mod.zig");
const utils = @import("utils.zig");
const ADD_HL_R16 = @import("../instructions/types.zig").ADD_HL_R16;
const ADD_A_R8 = @import("../instructions/types.zig").ADD_A_R8;
const ADD_A_IMM8 = @import("../instructions/types.zig").ADD_A_IMM8;
const ADD_SP_IMM8 = @import("../instructions/types.zig").ADD_SP_IMM8;

pub fn process_ADD_HL_R16(gb: *emulator.EmulatorContext, data: ADD_HL_R16) void {
    cpu.cycle(gb, 4);

    const value = utils.readRegister16(gb, data);
    const result: u16, const carry: u1 = @addWithOverflow(gb.registers.hl.pair, value);
    _, const half_carry = @addWithOverflow(@as(u12, @truncate(gb.registers.hl.pair)), @as(u12, @truncate(value)));

    gb.registers.hl.pair = result;
    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.half_carry = half_carry;
    gb.registers.af.bytes.f.flags.subtract = 0;
}

pub fn process_ADD_A_R8(gb: *emulator.EmulatorContext, data: ADD_A_R8) void {
    process_ADD_A(gb, utils.readRegister8(gb, data));
}

pub fn process_ADD_A_IMM8(gb: *emulator.EmulatorContext, data: ADD_A_IMM8) void {
    process_ADD_A(gb, data.immediate_byte);
}

pub fn process_ADD_SP_IMM8(gb: *emulator.EmulatorContext, data: ADD_SP_IMM8) !void {
    cpu.cycle(gb, 8);

    _, const carry = @addWithOverflow(@as(u8, @truncate(gb.registers.sp)), @as(u8, @bitCast(data.immediate_byte)));
    _, const half_carry = @addWithOverflow(@as(u4, @truncate(gb.registers.sp)), @as(u4, @intCast(data.immediate_byte & 0xf)));

    gb.registers.sp = gb.registers.sp +% @as(u16, @bitCast(@as(i16, data.immediate_byte)));
    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.half_carry = half_carry;
    gb.registers.af.bytes.f.flags.zero = 0;
    gb.registers.af.bytes.f.flags.subtract = 0;
}

fn process_ADD_A(gb: *emulator.EmulatorContext, value: u8) void {
    const result: u8, const carry: u1 = @addWithOverflow(gb.registers.af.bytes.a, value);
    _, const half_carry = @addWithOverflow(@as(u4, @truncate(gb.registers.af.bytes.a)), @as(u4, @truncate(value)));
    const zero: u1 = @intFromBool(result == 0);

    gb.registers.af.bytes.a = result;
    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.half_carry = half_carry;
    gb.registers.af.bytes.f.flags.subtract = 0;
}
