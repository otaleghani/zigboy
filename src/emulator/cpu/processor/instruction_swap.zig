const std = @import("std");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const SWAP = @import("../instructions/types.zig").SWAP;

pub fn process_SWAP(gb: *emulator.EmulatorContext, data: SWAP) void {
    const value: u8 = utils.readRegister8(gb, data);
    const result: u8 = (value << 4) | (value >> 4);
    const zero: u1 = @intFromBool(result == 0);

    utils.writeRegister8(gb, data, result);

    gb.registers.af.bytes.f.flags.zero = zero;
    gb.registers.af.bytes.f.flags.carry = 0;
    gb.registers.af.bytes.f.flags.subtract = 0;
    gb.registers.af.bytes.f.flags.half_carry = 0;
}
