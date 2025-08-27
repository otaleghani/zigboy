const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const SBC_A_R8 = @import("../instructions/types.zig").SBC_A_R8;
const SBC_A_IMM8 = @import("../instructions/types.zig").SBC_A_IMM8;

pub fn process_SBC_A_R8(gb: *emulator.EmulatorContext, data: SBC_A_R8) void {
    process_SBC_A(gb, utils.readRegister8(gb, data));
}

pub fn process_SBC_A_IMM8(gb: *emulator.EmulatorContext, data: SBC_A_IMM8) void {
    process_SBC_A(gb, data.immediate_byte);
}

fn process_SBC_A(gb: *emulator.EmulatorContext, value: u8) void {
    const result_carry, const carry_a = @subWithOverflow(gb.registers.af.bytes.a, gb.registers.af.bytes.f.flags.carry);
    const result, const carry_b = @subWithOverflow(result_carry, value);
    const result_half_carry, const half_carry_a = @subWithOverflow(@as(u4, @truncate(gb.registers.af.bytes.a)), gb.registers.af.bytes.f.flags.carry);
    _, const half_carry_b = @subWithOverflow(result_half_carry, @as(u4, @truncate(value)));
    const zero = @intFromBool(result == 0);

    gb.registers.af.bytes.a = result;
    gb.registers.af.bytes.f.flags.carry = carry_a | carry_b;
    gb.registers.af.bytes.f.flags.half_carry = half_carry_a | half_carry_b;
    gb.registers.af.bytes.f.flags.subtract = 1;
    gb.registers.af.bytes.f.flags.zero = zero;
}
