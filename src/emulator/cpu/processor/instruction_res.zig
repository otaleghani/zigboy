const std = @import("std");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const RES = @import("../instructions/types.zig").RES;

pub fn process_RES(gb: *emulator.EmulatorContext, data: RES) void {
    const value: u8 = utils.readRegister8(gb, data.register);
    const bit: u8 = @as(u8, 1) << data.bit;
    const result: u8 = value & ~bit;
    utils.writeRegister8(gb, data.register, result);
}
