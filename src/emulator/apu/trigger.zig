const apu_types = @import("types.zig");
pub const Registers = apu_types.Registers;
const Channel1Context = apu_types.Channel1Context;
const Channel2Context = apu_types.Channel2Context;
const Channel3Context = apu_types.Channel3Context;
const Channel4Context = apu_types.Channel4Context;

pub fn channel1(ch1: *Channel1Context, registers: *Registers) void {
    if (registers.NR12.enable_dac.mask == 0) {
        ch1.enabled = false;
        return;
    }
    if (registers.NR13_NR14.trigger) {
        ch1.enabled = true;
        ch1.period.counter = 0;

        // Reload envelope volume AND counter
        ch1.envelope.volume = registers.NR12.envelope.initial_volume;
        ch1.envelope.counter = registers.NR12.envelope.sweep_pace;

        if (registers.NR10.sweep_pace > 0) {
            ch1.period_sweep_counter = registers.NR10.sweep_pace - 1;
        }
    }
}

pub fn channel2(ch2: *Channel2Context, registers: *Registers) void {
    if (registers.NR22.enable_dac.mask == 0) {
        ch2.enabled = false;
        return;
    }
    if (registers.NR23_NR24.trigger) {
        ch2.enabled = true;
        ch2.period.counter = 0;
        ch2.envelope.volume = registers.NR22.envelope.initial_volume;
        ch2.envelope.counter = registers.NR22.envelope.sweep_pace;
    }
}

pub fn channel3(ch3: *Channel3Context, registers: *Registers) void {
    if (!registers.NR30.enable_dac) {
        ch3.enabled = false;
        return;
    }
    if (registers.NR33_NR34.trigger) {
        ch3.enabled = true;
        ch3.period_counter = 0;
        ch3.sample_index = 1;
    }
}

pub fn channel4(ch4: *Channel4Context, registers: *Registers) void {
    if (registers.NR42.enable_dac.mask == 0) {
        ch4.enabled = false;
        return;
    }
    if (registers.NR44.trigger) {
        ch4.enabled = true;
        ch4.envelope.volume = registers.NR42.envelope.initial_volume;
        ch4.envelope.counter = registers.NR42.envelope.sweep_pace;
    }
}
