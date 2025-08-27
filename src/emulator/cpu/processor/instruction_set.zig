const std = @import("std");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const SET = @import("../instructions/types.zig").SET;

pub fn process_SET(gb: *emulator.EmulatorContext, data: SET) void {
    const value: u8 = utils.readRegister8(gb, data.register);
    const bit = @as(u8, 1) << data.bit;
    const result: u8 = value | bit;
    utils.writeRegister8(gb, data.register, result);
}
