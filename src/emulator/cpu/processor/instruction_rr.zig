const std = @import("std");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const RR = @import("../instructions/types.zig").RR;

pub fn process_RR(gb: *emulator.EmulatorContext, data: RR) void {
    const value: u8 = utils.readRegister8(gb, data);
    const result: u8 = (value >> 1) | (@as(u8, gb.registers.af.bytes.f.flags.carry) << 7);
    const carry: u1 = @intFromBool((value & 0x01) != 0);
    const zero: u1 = @intFromBool(result == 0);

    utils.writeRegister8(gb, data, result);

    gb.registers.af.bytes.f.flags.carry = carry;
    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.half_carry = 0;
}
