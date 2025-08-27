const cartridge = @import("cartridge/mod.zig");
const cpu = @import("cpu/mod.zig");
const ppu = @import("ppu/mod.zig");
const apu = @import("apu/mod.zig");
const joypad = @import("joypad.zig");

pub const EmulatorContext = struct {
    cartridge: *cartridge.CartridgeContext,
    registers: cpu.Registers,
    ram: []u8,
    vram: []u8,
    memory_map: cpu.MemoryMap,

    enable_interrupts_master: bool = false,
    is_halted: bool = false,
    pending_t_cycles: u8 = 0,
    clock: packed union { t_cycles: u64, bits: packed struct {
        _unused_0: u8,
        div: u8,
        _unused_1: u48,
    } },

    dma_active: bool = false,
    dma_current_offset: u8 = 0,
    keys: joypad.Keys,
    ppu: ppu.PpuContext,
    screen_output: []u8,
    apu: apu.ApuContext,
    audio_ring_buffer: []f32,
    rb_write: usize = 0,
    rb_read: usize = 0,
    sample_counter: u32 = 0,
};
