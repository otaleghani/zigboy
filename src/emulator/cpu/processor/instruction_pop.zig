const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const bus = @import("../bus.zig");
const POP = @import("../instructions/types.zig").POP;

pub fn process_POP(gb: *emulator.EmulatorContext, data: POP) void {
    const value = bus.readWord(gb, gb.registers.sp);
    utils.writeRegister16(gb, data, value);
    gb.registers.sp += 2;
}
