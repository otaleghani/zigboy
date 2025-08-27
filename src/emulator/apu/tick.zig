const apu_types = @import("types.zig");
const Registers = apu_types.Registers;
const Channel1Context = apu_types.Channel1Context;
const Channel2Context = apu_types.Channel2Context;
const Channel3Context = apu_types.Channel3Context;
const Channel4Context = apu_types.Channel4Context;
const ApuContext = apu_types.ApuContext;
const PeriodState = apu_types.PeriodState;
const LFSR = apu_types.LFSR;
const ChannelControlAndFrequency = apu_types.ChannelControlAndFrequency;
const EnvelopeState = apu_types.EnvelopeState;
const EnvelopeProperties = apu_types.EnvelopeProperties;

pub fn lengthTimers(apu: *ApuContext, registers: *Registers) void {
    if (apu.ch1.enabled and registers.NR13_NR14.enable_length_timer) {
        registers.NR11.length_timer, const overflow = @addWithOverflow(registers.NR11.length_timer, 1);
        if (overflow == 1) {
            apu.ch1.enabled = false;
        }
    }

    if (apu.ch2.enabled and registers.NR23_NR24.enable_length_timer) {
        registers.NR21.length_timer, const overflow = @addWithOverflow(registers.NR21.length_timer, 1);
        if (overflow == 1) {
            apu.ch2.enabled = false;
        }
    }

    if (apu.ch3.enabled and registers.NR33_NR34.enable_length_timer) {
        registers.NR31.length_timer, const overflow = @addWithOverflow(registers.NR31.length_timer, 1);

        if (overflow == 1) {
            apu.ch3.enabled = false;
        }
    }

    if (apu.ch4.enabled and registers.NR44.enable_length_timer) {
        registers.NR41.length_timer, const overflow = @addWithOverflow(registers.NR41.length_timer, 1);

        if (overflow == 1) {
            apu.ch4.enabled = false;
        }
    }
}

pub fn periodCounter(channel_enabled: bool, state: *PeriodState, frequency: ChannelControlAndFrequency, m_cycles_count: u8) void {
    for (0..m_cycles_count) |_| {
        if (channel_enabled) {
            state.counter, const overflow = @addWithOverflow(state.counter, 1);

            if (overflow == 1) {
                state.counter = frequency.period;
                state.duty_index +%= 1;
            }
        }
    }
}

pub fn periodCounterChannel3(ch3: *Channel3Context, frequency: ChannelControlAndFrequency, m_cycles_count: u8) void {
    for (0..m_cycles_count) |_| {
        if (ch3.enabled) {
            ch3.period_counter, const overflow = @addWithOverflow(ch3.period_counter, 2);

            if (overflow == 1) {
                ch3.period_counter = frequency.period;
                ch3.sample_index +%= 1;
            }
        }
    }
}

pub fn envelopeSweep(channel_enabled: bool, state: *EnvelopeState, envelope: EnvelopeProperties) void {
    if (!channel_enabled or envelope.sweep_pace == 0) {
        return;
    }

    state.counter -= 1;
    if (state.counter == 0) {
        state.counter = envelope.sweep_pace;

        switch (envelope.envelope_direction) {
            .DecreaseVolume => {
                if (state.volume > 0) {
                    state.volume -%= 1;
                }
            },
            .IncreaseVolume => {
                if (state.volume < 15) {
                    state.volume +%= 1;
                }
            },
        }
    }
}

pub fn periodSweep(ch1: *Channel1Context, registers: *Registers) void {
    if (ch1.enabled) {
        const period_delta = registers.NR13_NR14.period >> registers.NR10.step;

        if (registers.NR10.sweep_pace != 0) {
            ch1.period_sweep_counter, const overflow_sweep_count = @subWithOverflow(ch1.period_sweep_counter, 1);

            if (overflow_sweep_count == 1) {
                switch (registers.NR10.direction) {
                    .Add => {
                        _, const overflow_period = @addWithOverflow(registers.NR13_NR14.period, period_delta);
                        if (overflow_period == 1) {
                            ch1.enabled = false;
                        } else {
                            registers.NR13_NR14.period += period_delta;
                        }
                    },
                    .Sub => {
                        registers.NR13_NR14.period -= period_delta;
                    },
                }

                ch1.period_sweep_counter = registers.NR10.sweep_pace - 1;
            }
        }
    }
}

pub fn LSFR(channel_enabled: bool, lfsr: *LFSR, registers: *const Registers) void {
    if (channel_enabled) {
        const new_bit = ~(lfsr.bits.bit0 ^ lfsr.bits.bit1);

        lfsr.bits.bit15 = new_bit;

        if (registers.NR43.lfsr_width == .Short) {
            lfsr.bits.bit7 = new_bit;
        }

        lfsr.mask >>= 1;
    }
}
