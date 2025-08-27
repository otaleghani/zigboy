const emulator = @import("../../mod.zig");
const utils = @import("utils.zig");
const bus = @import("../bus.zig");
const cpu = @import("../mod.zig");
const PUSH = @import("../instructions/types.zig").PUSH;

pub fn process_PUSH(gb: *emulator.EmulatorContext, data: PUSH) void {
    cpu.cycle(gb, 4);
    gb.registers.sp -= 2;
    bus.writeWord(gb, gb.registers.sp, utils.readRegister16(gb, data));
}
