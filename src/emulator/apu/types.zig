pub const ApuContext = struct {
    ch1: Channel1Context = .{},
    ch2: Channel2Context = .{},
    ch3: Channel3Context = .{},
    ch4: Channel4Context = .{},
};

pub const Channel1Context = struct {
    enabled: bool = false,
    period: PeriodState = .{},
    envelope: EnvelopeState = .{},
    period_sweep_counter: u3 = 0,
};

pub const Channel2Context = struct {
    enabled: bool = false,
    period: PeriodState = .{},
    envelope: EnvelopeState = .{},
};

pub const Channel3Context = struct {
    enabled: bool = false,
    period_counter: u11 = 0,
    sample_index: u5 = 0,
};

pub const Channel4Context = struct {
    enabled: bool = false,
    envelope: EnvelopeState = .{},
    lfsr: LFSR = .{ .mask = 0 },
    clock_counter: u3 = 0,
};

pub const PeriodState = struct {
    counter: u11 = 0,
    duty_index: u3 = 0,
};

pub const EnvelopeState = struct {
    counter: u3 = 0,
    volume: u4 = 0,
};

pub const LFSR = packed union {
    mask: u16,
    bits: packed struct {
        bit0: u1,
        bit1: u1,
        _unused_bit2_6: u5,
        bit7: u1,
        _unused_bit8_14: u7,
        bit15: u1,
    },
};

pub const Registers = packed struct {
    NR10: packed struct {
        step: u3,
        direction: enum(u1) {
            Add = 0,
            Sub = 1,
        },
        sweep_pace: u3,
        _unused: u1,
    },
    NR11: PulseLengthAndDuty,
    NR12: ChannelEnvelope,
    NR13_NR14: ChannelControlAndFrequency,
    NR20: u8,
    NR21: PulseLengthAndDuty,
    NR22: ChannelEnvelope,
    NR23_NR24: ChannelControlAndFrequency,
    NR30: packed struct {
        _unused: u7,
        enable_dac: bool,
    },
    NR31: packed struct {
        length_timer: u8,
    },
    NR32: packed struct {
        _unused0: u5,
        output_level: enum(u2) {
            Mute = 0,
            Volume100pcts = 1,
            Volume50pcts = 2,
            Volume25pcts = 3,
        },
        _unused1: u1,
    },
    NR33_NR34: ChannelControlAndFrequency,
    NR40: u8,
    NR41: packed struct {
        length_timer: u6,
        _unused: u2,
    },
    NR42: ChannelEnvelope,
    NR43: packed struct {
        clock_divider: u3,
        lfsr_width: enum(u1) {
            Long = 0,
            Short = 1,
        },
        clock_shift: u4,
    },
    NR44: packed struct {
        _unused: u6,
        enable_length_timer: bool,
        trigger: bool,
    },
    NR50: packed struct {
        volume_r: u3,
        enable_vin_r: bool,
        volume_l: u3,
        enable_vin_l: bool,
    },
    NR51: packed struct {
        enable_r: PerChannelBool,
        enable_l: PerChannelBool,
    },
    NR52: packed struct {
        enabled: PerChannelBool,
        _unused: u3,
        enable_apu: bool,
    },
    _unused_27: u8,
    _unused_28: u8,
    _unused_29: u8,
    _unused_2A: u8,
    _unused_2B: u8,
    _unused_2C: u8,
    _unused_2D: u8,
    _unused_2E: u8,
    _unused_2F: u8,
    WAV_PATTERN_0: u32,
    WAV_PATTERN_1: u32,
    WAV_PATTERN_2: u32,
    WAV_PATTERN_3: u32,
};

pub const PulseLengthAndDuty = packed struct {
    length_timer: u6,
    wave_duty: u2,
};

pub const ChannelControlAndFrequency = packed struct {
    period: u11,
    _unused: u3,
    enable_length_timer: bool,
    trigger: bool,
};

pub const ChannelEnvelope = packed union {
    envelope: EnvelopeProperties,
    enable_dac: packed struct {
        _unused: u3,
        mask: u5,
    },
};

pub const EnvelopeProperties = packed struct {
    sweep_pace: u3,
    envelope_direction: enum(u1) {
        DecreaseVolume = 0,
        IncreaseVolume = 1,
    },
    initial_volume: u4,
};

pub const PerChannelBool = packed struct {
    channel1: bool,
    channel2: bool,
    channel3: bool,
    channel4: bool,
};

pub const StereoSample = @Vector(2, f32);
