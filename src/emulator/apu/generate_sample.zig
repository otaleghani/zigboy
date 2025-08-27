const memory_map_offsets = @import("../cpu/mod.zig").memory_map_offsets;
const std = @import("std");
const apu_types = @import("types.zig");
pub const Registers = apu_types.Registers;
const Channel1Context = apu_types.Channel1Context;
const Channel2Context = apu_types.Channel2Context;
const Channel3Context = apu_types.Channel3Context;
const Channel4Context = apu_types.Channel4Context;
const PerChannelBool = apu_types.PerChannelBool;
const StereoSample = apu_types.StereoSample;

const wav_start = 0x30;
const wav_end = 0x3F;
const channel_off_sample = 0;
const duty_cycles: [4][8]u1 = .{
    .{ 1, 1, 1, 1, 1, 1, 1, 0 },
    .{ 0, 1, 1, 1, 1, 1, 1, 0 },
    .{ 0, 1, 1, 1, 1, 0, 0, 0 },
    .{ 1, 0, 0, 0, 0, 0, 0, 1 },
};

pub fn channel1(ch1: Channel1Context, registers: *const Registers) u4 {
    const channel_active = ch1.enabled and (!registers.NR13_NR14.enable_length_timer or registers.NR11.length_timer > 0);
    if (!channel_active) {
        return channel_off_sample;
    }
    return duty_cycles[registers.NR11.wave_duty][ch1.period.duty_index] * ch1.envelope.volume;
}

pub fn channel2(ch2: Channel2Context, registers: *const Registers) u4 {
    const channel_active = ch2.enabled and (!registers.NR23_NR24.enable_length_timer or registers.NR21.length_timer > 0);
    if (!channel_active) {
        return channel_off_sample;
    }
    return duty_cycles[registers.NR21.wave_duty][ch2.period.duty_index] * ch2.envelope.volume;
}

pub fn channel3(ch3: Channel3Context, registers: *const Registers) u4 {
    const channel_active = ch3.enabled and (!registers.NR33_NR34.enable_length_timer or registers.NR31.length_timer > 0);

    if (!channel_active) {
        return channel_off_sample;
    }

    const wave_registers_bytes = std.mem.asBytes(registers)[wav_start - memory_map_offsets.NR10 .. wav_end + 1 - memory_map_offsets.NR10];

    const wave_sample_byte = wave_registers_bytes[ch3.sample_index / 2];
    const wave_sample_nibble: u4 = if (ch3.sample_index % 2 == 0) @truncate(wave_sample_byte >> 4) else @truncate(wave_sample_byte);

    const sample = switch (registers.NR32.output_level) {
        .Mute => 0,
        .Volume100pcts => wave_sample_nibble,
        .Volume50pcts => wave_sample_nibble >> 1,
        .Volume25pcts => wave_sample_nibble >> 2,
    };

    return sample;
}

pub fn channel4(ch4: Channel4Context, registers: *const Registers) u4 {
    const channel_active = ch4.enabled and (!registers.NR44.enable_length_timer or registers.NR41.length_timer > 0);
    if (!channel_active) {
        return channel_off_sample;
    }
    return ch4.lfsr.bits.bit0 * ch4.envelope.volume;
}

pub fn convertGeneratedSampleToFloat(sample: u4, dac_enabled: bool) f32 {
    if (dac_enabled) {
        return (@as(f32, @floatFromInt(sample)) / 7.5) - 1.0;
    } else {
        return 0.0;
    }
}

pub fn mixChannelSamples(registers: *const Registers, channel_samples_vec: @Vector(4, f32)) StereoSample {
    const zero_vec: @Vector(4, f32) = @splat(0.0);

    const enable_r_vec = convertPerChannelBoolToVec(registers.NR51.enable_r);
    const enable_l_vec = convertPerChannelBoolToVec(registers.NR51.enable_l);

    var mix_r = @reduce(.Add, @select(f32, enable_r_vec, channel_samples_vec, zero_vec));
    var mix_l = @reduce(.Add, @select(f32, enable_l_vec, channel_samples_vec, zero_vec));

    mix_r *= convertChannelVolumeToFloat(registers.NR50.volume_r);
    mix_l *= convertChannelVolumeToFloat(registers.NR50.volume_l);

    return .{ mix_r, mix_l };
}

pub fn convertPerChannelBoolToVec(s: PerChannelBool) @Vector(4, bool) {
    return .{ s.channel1, s.channel2, s.channel3, s.channel4 };
}

pub fn convertChannelVolumeToFloat(volume: u3) f32 {
    return (@as(f32, @floatFromInt(volume)) + 1.0) / 8.0;
}
