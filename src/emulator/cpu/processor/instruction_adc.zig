const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const ADC_A_R8 = @import("../instructions/types.zig").ADC_A_R8;
const ADC_A_IMM8 = @import("../instructions/types.zig").ADC_A_IMM8;

pub fn process_ADC_A_R8(gb: *emulator.EmulatorContext, data: ADC_A_R8) void {
    process_ADC_A(gb, utils.readRegister8(gb, data));
}

pub fn process_ADC_A_IMM8(gb: *emulator.EmulatorContext, data: ADC_A_IMM8) void {
    process_ADC_A(gb, data.immediate_byte);
}

fn process_ADC_A(gb: *emulator.EmulatorContext, value: u8) void {
    const result_carry: u8, const carry_a: u1 = @addWithOverflow(gb.registers.af.bytes.a, gb.registers.af.bytes.f.flags.carry);
    const result: u8, const carry_b: u1 = @addWithOverflow(result_carry, value);

    const result_half_carry, const half_carry_a = @addWithOverflow(@as(u4, @truncate(gb.registers.af.bytes.a)), gb.registers.af.bytes.f.flags.carry);
    _, const half_carry_b = @addWithOverflow(result_half_carry, @as(u4, @truncate(value)));

    const zero = @intFromBool(result == 0);

    gb.registers.af.bytes.a = result;
    gb.registers.af.bytes.f.flags.carry = carry_a | carry_b;
    gb.registers.af.bytes.f.flags.half_carry = half_carry_a | half_carry_b;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.zero = zero;
}
