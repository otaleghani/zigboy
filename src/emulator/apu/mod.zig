const std = @import("std");
const emulator = @import("../mod.zig");
const trigger = @import("trigger.zig");
const update = @import("update.zig");
const tick = @import("tick.zig");
const generate_sample = @import("generate_sample.zig");
const memory_map_offsets = @import("../cpu/mod.zig").memory_map_offsets;
const apu_types = @import("types.zig");
pub const ApuContext = apu_types.ApuContext;
pub const Registers = apu_types.Registers;
pub const StereoSample = apu_types.StereoSample;
pub const Channel1Context = apu_types.Channel1Context;
pub const Channel2Context = apu_types.Channel2Context;
pub const Channel3Context = apu_types.Channel3Context;
pub const Channel4Context = apu_types.Channel4Context;
pub const PeriodState = apu_types.PeriodState;
pub const ChannelControlAndFrequency = apu_types.ChannelControlAndFrequency;
pub const EnvelopeState = apu_types.EnvelopeState;
pub const EnvelopeProperties = apu_types.EnvelopeProperties;
pub const LFSR = apu_types.LFSR;

pub fn createApuContext() ApuContext {
    return .{};
}

fn resetApu(apu: *ApuContext) void {
    apu.* = createApuContext();
}

pub fn readByte(apu: *const ApuContext, mmio: *const Registers, mmio_bytes: []u8, offset: u8) u8 {
    _ = apu;
    _ = mmio;

    switch (offset) {
        memory_map_offsets.NR52 => return mmio_bytes[offset],
        else => return mmio_bytes[offset],
    }
}

pub fn writeByte(apu: *ApuContext, mmio: *Registers, mmio_bytes: []u8, offset: u8, value: u8) void {
    switch (offset) {
        memory_map_offsets.NR12 => {
            mmio_bytes[offset] = value;
            update.channel1Dac(&apu.ch1, mmio);
        },
        memory_map_offsets.NR22 => {
            mmio_bytes[offset] = value;
            update.channel2Dac(&apu.ch2, mmio);
        },
        memory_map_offsets.NR30 => {
            mmio_bytes[offset] = value;
            update.channel3Dac(&apu.ch3, mmio);
        },
        memory_map_offsets.NR42 => {
            mmio_bytes[offset] = value;
            update.channel4Dac(&apu.ch4, mmio);
        },
        memory_map_offsets.NR14 => {
            mmio_bytes[offset] = value;
            trigger.channel1(&apu.ch1, mmio);
        },
        memory_map_offsets.NR24 => {
            mmio_bytes[offset] = value;
            trigger.channel2(&apu.ch2, mmio);
        },
        memory_map_offsets.NR34 => {
            mmio_bytes[offset] = value;
            trigger.channel3(&apu.ch3, mmio);
        },
        memory_map_offsets.NR44 => {
            mmio_bytes[offset] = value;
            trigger.channel4(&apu.ch4, mmio);
        },
        memory_map_offsets.NR52 => {
            const apu_was_on = mmio.NR52.enable_apu;
            mmio_bytes[offset] = value;
            const apu_is_on = mmio.NR52.enable_apu;

            if (!apu_was_on and apu_is_on) {
                resetApu(apu);
            }
        },
        else => mmio_bytes[offset] = value,
    }
}

pub fn step(gb: *emulator.EmulatorContext, clock_falling_edge_mask: u64, m_cycles_count: u8) void {
    const tick_64hz: u1 = @truncate(clock_falling_edge_mask >> 15);
    const tick_128hz: u1 = @truncate(clock_falling_edge_mask >> 14);
    const tick_256hz: u1 = @truncate(clock_falling_edge_mask >> 13);
    const tick_lfsr_rate: u1 = @truncate(clock_falling_edge_mask >> (6 + @as(u6, gb.memory_map.apu.NR43.clock_shift)));

    if (tick_64hz == 1) {
        tick.envelopeSweep(gb.apu.ch1.enabled, &gb.apu.ch1.envelope, gb.memory_map.apu.NR12.envelope);
        tick.envelopeSweep(gb.apu.ch2.enabled, &gb.apu.ch2.envelope, gb.memory_map.apu.NR22.envelope);
        tick.envelopeSweep(gb.apu.ch4.enabled, &gb.apu.ch4.envelope, gb.memory_map.apu.NR42.envelope);
    }

    if (tick_128hz == 1) {
        tick.periodSweep(&gb.apu.ch1, &gb.memory_map.apu);
    }

    if (tick_256hz == 1) {
        tick.lengthTimers(&gb.apu, &gb.memory_map.apu);
    }

    if (tick_lfsr_rate == 1) {
        tick.LSFR(gb.apu.ch4.enabled, &gb.apu.ch4.lfsr, &gb.memory_map.apu);
    }

    tick.periodCounter(gb.apu.ch1.enabled, &gb.apu.ch1.period, gb.memory_map.apu.NR13_NR14, m_cycles_count);
    tick.periodCounter(gb.apu.ch2.enabled, &gb.apu.ch2.period, gb.memory_map.apu.NR23_NR24, m_cycles_count);
    tick.periodCounterChannel3(&gb.apu.ch3, gb.memory_map.apu.NR33_NR34, m_cycles_count);
}

pub fn sampleChannels(gb: *emulator.EmulatorContext) StereoSample {
    var channel_samples: [4]u4 = undefined;
    var channel_dac_enabled: [4]bool = undefined;

    channel_dac_enabled[0] = gb.memory_map.apu.NR12.enable_dac.mask != 0;
    channel_dac_enabled[1] = gb.memory_map.apu.NR22.enable_dac.mask != 0;
    channel_dac_enabled[2] = gb.memory_map.apu.NR30.enable_dac;
    channel_dac_enabled[3] = gb.memory_map.apu.NR42.enable_dac.mask != 0;

    channel_samples[0] = generate_sample.channel1(gb.apu.ch1, &gb.memory_map.apu);
    channel_samples[1] = generate_sample.channel2(gb.apu.ch2, &gb.memory_map.apu);
    channel_samples[2] = generate_sample.channel3(gb.apu.ch3, &gb.memory_map.apu);
    channel_samples[3] = generate_sample.channel4(gb.apu.ch4, &gb.memory_map.apu);

    var channel_samples_f32: [4]f32 = undefined;

    for (&channel_samples_f32, channel_samples, channel_dac_enabled) |*sample_float, sample, dac_enabled| {
        sample_float.* = generate_sample.convertGeneratedSampleToFloat(sample, dac_enabled);
    }

    const mixed_sample = generate_sample.mixChannelSamples(&gb.memory_map.apu, channel_samples_f32);
    const normalized_sample = mixed_sample / @as(StereoSample, @splat(4.0));
    return normalized_sample;
}
