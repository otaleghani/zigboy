const bus = @import("../bus.zig");
const cpu = @import("../mod.zig");
const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const RET_COND = @import("../instructions/types.zig").RET_COND;

pub fn process_RET(gb: *emulator.EmulatorContext) void {
    const previous_program_counter = bus.readWord(gb, gb.registers.sp);
    utils.writeProgramCounter(gb, previous_program_counter);
    gb.registers.sp += 2;
}

pub fn process_RET_COND(gb: *emulator.EmulatorContext, data: RET_COND) void {
    cpu.cycle(gb, 4);

    if (utils.shouldJump(gb, data)) {
        process_RET(gb);
    }
}
