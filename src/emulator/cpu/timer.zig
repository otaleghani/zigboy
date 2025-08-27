// https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html#relation-between-timer-and-divider-register
const emulator = @import("../mod.zig");

pub fn step(gb: *emulator.EmulatorContext, clock_falling_edge_mask: u64) void {
    const clock_tick: u1 = @truncate(switch (gb.memory_map.timer.TAC.clock_mode) {
        .Every4MCycles => clock_falling_edge_mask >> 3,
        .Every16MCycles => clock_falling_edge_mask >> 5,
        .Every64MCycles => clock_falling_edge_mask >> 7,
        .Every256MCycles => clock_falling_edge_mask >> 9,
    });

    if (clock_tick == 1) {
        const result: u8, const overflow: u1 = @addWithOverflow(gb.memory_map.timer.TIMA, 1);
        gb.memory_map.timer.TIMA = result;

        if (overflow == 1) {
            gb.memory_map.timer.TIMA = gb.memory_map.timer.TMA;
            gb.memory_map.IF.requested_interrupt.flag.timer = true;
        }
    }
}
