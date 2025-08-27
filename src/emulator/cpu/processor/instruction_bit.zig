const std = @import("std");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const BIT = @import("../instructions/types.zig").BIT;

pub fn process_BIT(gb: *emulator.EmulatorContext, data: BIT) void {
    const value: u8 = utils.readRegister8(gb, data.register);
    const bit = @as(u8, 1) << data.bit;
    const result: u8 = value & bit;

    const zero: u1 = @intFromBool(result == 0);

    // utils.writeRegister8(gb, data.register, result);

    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.half_carry = 1;
}
