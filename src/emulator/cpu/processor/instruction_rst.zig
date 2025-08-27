const emulator = @import("../../mod.zig");
const RST = @import("../instructions/types.zig").RST;
const process_CALL = @import("instruction_call.zig").process_CALL;

pub fn process_RST(gb: *emulator.EmulatorContext, data: RST) void {
    process_CALL(gb, data.target);
}
