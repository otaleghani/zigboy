const std = @import("std");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const RLC = @import("../instructions/types.zig").RLC;

pub fn process_RLC(gb: *emulator.EmulatorContext, data: RLC) void {
    const value: u8 = utils.readRegister8(gb, data);
    const result: u8 = std.math.rotl(u8, value, 1);
    const carry: u1 = @intFromBool((value & 0x80) != 0);
    const zero: u1 = @intFromBool(result == 0);

    utils.writeRegister8(gb, data, result);

    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.half_carry = 0;
}
