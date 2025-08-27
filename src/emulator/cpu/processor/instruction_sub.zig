const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const SUB_A_R8 = @import("../instructions/types.zig").SUB_A_R8;
const SUB_A_IMM8 = @import("../instructions/types.zig").SUB_A_IMM8;

pub fn process_SUB_A_R8(gb: *emulator.EmulatorContext, data: SUB_A_R8) void {
    process_SUB_A(gb, utils.readRegister8(gb, data));
}

pub fn process_SUB_A_IMM8(gb: *emulator.EmulatorContext, data: SUB_A_IMM8) void {
    process_SUB_A(gb, data.immediate_byte);
}

fn process_SUB_A(gb: *emulator.EmulatorContext, value: u8) void {
    const result, const carry = @subWithOverflow(gb.registers.af.bytes.a, value);
    _, const half_carry = @subWithOverflow(@as(u4, @truncate(gb.registers.af.bytes.a)), @as(u4, @truncate(value)));
    const zero = @intFromBool(result == 0);

    gb.registers.af.bytes.a = result;
    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.half_carry = half_carry;
    gb.registers.af.bytes.f.flags.subtract = 1;
    gb.registers.af.bytes.f.flags.zero = zero;
}
