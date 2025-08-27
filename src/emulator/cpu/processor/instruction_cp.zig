const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const CP_A_R8 = @import("../instructions/types.zig").CP_A_R8;
const CP_A_IMM8 = @import("../instructions/types.zig").CP_A_IMM8;

pub fn process_CP_A_R8(gb: *emulator.EmulatorContext, data: CP_A_R8) void {
    process_CP_A(gb, utils.readRegister8(gb, data));
}

pub fn process_CP_A_IMM8(gb: *emulator.EmulatorContext, data: CP_A_IMM8) void {
    process_CP_A(gb, data.immediate_byte);
}

fn process_CP_A(gb: *emulator.EmulatorContext, value: u8) void {
    _, const carry: u1 = @subWithOverflow(gb.registers.af.bytes.a, value);
    _, const half_carry: u1 = @subWithOverflow(@as(u4, @truncate(gb.registers.af.bytes.a)), @as(u4, @truncate(value)));
    const zero: u1 = @intFromBool(gb.registers.af.bytes.a == value);

    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.half_carry = half_carry;
    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.subtract = 1;
}
