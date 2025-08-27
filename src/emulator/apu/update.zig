const apu_types = @import("types.zig");
const Registers = apu_types.Registers;
const Channel1Context = apu_types.Channel1Context;
const Channel2Context = apu_types.Channel2Context;
const Channel3Context = apu_types.Channel3Context;
const Channel4Context = apu_types.Channel4Context;

pub fn channel1Dac(ch1: *Channel1Context, registers: *Registers) void {
    if (registers.NR12.enable_dac.mask == 0) {
        ch1.enabled = false;
    }
}

pub fn channel2Dac(ch2: *Channel2Context, registers: *Registers) void {
    if (registers.NR22.enable_dac.mask == 0) {
        ch2.enabled = false;
    }
}

pub fn channel3Dac(ch3: *Channel3Context, registers: *Registers) void {
    if (!registers.NR30.enable_dac) {
        ch3.enabled = false;
    }
}

pub fn channel4Dac(ch4: *Channel4Context, registers: *Registers) void {
    if (registers.NR42.enable_dac.mask == 0) {
        ch4.enabled = false;
    }
}
