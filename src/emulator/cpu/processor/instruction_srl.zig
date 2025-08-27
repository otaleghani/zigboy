const std = @import("std");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const SRL = @import("../instructions/types.zig").SRL;

pub fn process_SRL(gb: *emulator.EmulatorContext, data: SRL) void {
    const value: u8 = utils.readRegister8(gb, data);
    const result: u8 = value >> 1;

    const carry: u1 = @intFromBool((value & 0x01) != 0);
    const zero: u1 = @intFromBool(result == 0);

    utils.writeRegister8(gb, data, result);

    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.half_carry = 0;
}
