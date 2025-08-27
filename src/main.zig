const emulator = @import("emulator/mod.zig");

pub fn main() !void {
    try emulator.run();
}
