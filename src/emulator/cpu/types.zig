const std = @import("std");
const ppu = @import("../ppu/mod.zig");
const apu = @import("../apu/mod.zig");

/// Rappresentation of the F register as either flags or byte
pub const Flags = packed union {
    byte: u8,
    flags: packed struct {
        /// Bits 0-3, which are unused
        _unused: u4,
        /// Bit 4 (C)
        carry: u1,
        /// Bit 5 (H)
        half_carry: u1,
        /// Bit 6 (N)
        subtract: u1,
        /// Bit 7 (Z)
        zero: u1,
    },
};

/// Rappresentation of the CPU registers
pub const Registers = packed struct {
    bc: packed union {
        pair: u16,
        bytes: packed struct { c: u8, b: u8 },
    },
    de: packed union {
        pair: u16,
        bytes: packed struct { e: u8, d: u8 },
    },
    hl: packed union {
        pair: u16,
        bytes: packed struct { l: u8, h: u8 },
    },
    af: packed union {
        pair: u16,
        bytes: packed struct { f: Flags, a: u8 },
    },
    sp: u16,
    pc: u16,
};

const TimerRegisters = packed struct {
    DIV: u8,
    TIMA: u8,
    TMA: u8,
    TAC: packed struct {
        clock_mode: enum(u2) {
            Every256MCycles = 0,
            Every4MCycles = 1,
            Every16MCycles = 2,
            Every64MCycles = 3,
        },
        enable_timer: bool,
        _unused: u5,
    },
    _0x08: u8,
    _0x09: u8,
    _0x0A: u8,
    _0x0B: u8,
    _0x0C: u8,
    _0x0D: u8,
    _0x0E: u8,
};

const JoypadRegister = packed struct {
    released_state: u4,
    input_selector: enum(u2) {
        Both,
        Buttons,
        DPad,
        None,
    },
    _unused: u2,
};

/// Every field prefixed with _ is an unused field.
pub const MemoryMap = packed struct {
    JOYP: JoypadRegister,
    SB: u8,
    SC: u8,
    _0x03: u8,
    timer: TimerRegisters,
    IF: InterruptFlag,
    apu: apu.Registers,
    ppu: ppu.Registers,
    BANK: u8,
    HDMA1: u8,
    HDMA2: u8,
    HDMA3: u8,
    HDMA4: u8,
    HDMA5: u8,
    RP: u8,
    _0x57: u8,
    _0x58: u8,
    _0x59: u8,
    _0x5A: u8,
    _0x5B: u8,
    _0x5C: u8,
    _0x5D: u8,
    _0x5E: u8,
    _0x5F: u8,
    _0x60: u8,
    _0x61: u8,
    _0x62: u8,
    _0x63: u8,
    _0x64: u8,
    _0x65: u8,
    _0x66: u8,
    _0x67: u8,
    BGPI: u8,
    BGPD: u8,
    OBPI: u8,
    OBPD: u8,
    OPRI: u8,
    _0x6D: u8,
    _0x6E: u8,
    _0x6F: u8,
    SVBK: u8,
    PSM: u8,
    PSWX: u8,
    PSWY: u8,
    PSW: u8,
    UNKNOWN5: u8,
    PCM12: u8,
    PCM34: u8,
    _0x78: u8,
    _0x79: u8,
    _0x7A: u8,
    _0x7B: u8,
    _0x7C: u8,
    _0x7D: u8,
    _0x7E: u8,
    _0x7F: u8,
    // HRAM, 127 bytes
    hram_0x80: u8,
    hram_0x81: u8,
    hram_0x82: u8,
    hram_0x83: u8,
    hram_0x84: u8,
    hram_0x85: u8,
    hram_0x86: u8,
    hram_0x87: u8,
    hram_0x88: u8,
    hram_0x89: u8,
    hram_0x8A: u8,
    hram_0x8B: u8,
    hram_0x8C: u8,
    hram_0x8D: u8,
    hram_0x8E: u8,
    hram_0x8F: u8,
    hram_0x90: u8,
    hram_0x91: u8,
    hram_0x92: u8,
    hram_0x93: u8,
    hram_0x94: u8,
    hram_0x95: u8,
    hram_0x96: u8,
    hram_0x97: u8,
    hram_0x98: u8,
    hram_0x99: u8,
    hram_0x9A: u8,
    hram_0x9B: u8,
    hram_0x9C: u8,
    hram_0x9D: u8,
    hram_0x9E: u8,
    hram_0x9F: u8,
    hram_0xA0: u8,
    hram_0xA1: u8,
    hram_0xA2: u8,
    hram_0xA3: u8,
    hram_0xA4: u8,
    hram_0xA5: u8,
    hram_0xA6: u8,
    hram_0xA7: u8,
    hram_0xA8: u8,
    hram_0xA9: u8,
    hram_0xAA: u8,
    hram_0xAB: u8,
    hram_0xAC: u8,
    hram_0xAD: u8,
    hram_0xAE: u8,
    hram_0xAF: u8,
    hram_0xB0: u8,
    hram_0xB1: u8,
    hram_0xB2: u8,
    hram_0xB3: u8,
    hram_0xB4: u8,
    hram_0xB5: u8,
    hram_0xB6: u8,
    hram_0xB7: u8,
    hram_0xB8: u8,
    hram_0xB9: u8,
    hram_0xBA: u8,
    hram_0xBB: u8,
    hram_0xBC: u8,
    hram_0xBD: u8,
    hram_0xBE: u8,
    hram_0xBF: u8,
    hram_0xC0: u8,
    hram_0xC1: u8,
    hram_0xC2: u8,
    hram_0xC3: u8,
    hram_0xC4: u8,
    hram_0xC5: u8,
    hram_0xC6: u8,
    hram_0xC7: u8,
    hram_0xC8: u8,
    hram_0xC9: u8,
    hram_0xCA: u8,
    hram_0xCB: u8,
    hram_0xCC: u8,
    hram_0xCD: u8,
    hram_0xCE: u8,
    hram_0xCF: u8,
    hram_0xD0: u8,
    hram_0xD1: u8,
    hram_0xD2: u8,
    hram_0xD3: u8,
    hram_0xD4: u8,
    hram_0xD5: u8,
    hram_0xD6: u8,
    hram_0xD7: u8,
    hram_0xD8: u8,
    hram_0xD9: u8,
    hram_0xDA: u8,
    hram_0xDB: u8,
    hram_0xDC: u8,
    hram_0xDD: u8,
    hram_0xDE: u8,
    hram_0xDF: u8,
    hram_0xE0: u8,
    hram_0xE1: u8,
    hram_0xE2: u8,
    hram_0xE3: u8,
    hram_0xE4: u8,
    hram_0xE5: u8,
    hram_0xE6: u8,
    hram_0xE7: u8,
    hram_0xE8: u8,
    hram_0xE9: u8,
    hram_0xEA: u8,
    hram_0xEB: u8,
    hram_0xEC: u8,
    hram_0xED: u8,
    hram_0xEE: u8,
    hram_0xEF: u8,
    hram_0xF0: u8,
    hram_0xF1: u8,
    hram_0xF2: u8,
    hram_0xF3: u8,
    hram_0xF4: u8,
    hram_0xF5: u8,
    hram_0xF6: u8,
    hram_0xF7: u8,
    hram_0xF8: u8,
    hram_0xF9: u8,
    hram_0xFA: u8,
    hram_0xFB: u8,
    hram_0xFC: u8,
    hram_0xFD: u8,
    hram_0xFE: u8,
    IE: InterruptEnable,
};

pub const InterruptEnable = packed struct {
    enabled_interrupt_mask: u5,
    _unused: u3,
};

pub const InterruptFlag = packed struct {
    requested_interrupt: packed union {
        mask: u5,
        flag: packed struct {
            vblank: bool,
            lcd: bool,
            timer: bool,
            serial: bool,
            joypad: bool,
        },
    },
    _unused: u3,
};

/// Rapresents the memory offsets of the MemoryMap struct
pub const memory_map_offsets = struct {
    pub const JOYP = 0x00; // Joypad
    pub const SB = 0x01; // Serial transfer data
    pub const SC = 0x02; // Serial Transfer Control
    pub const DIV = 0x04; // Divider Register
    pub const TIMA = 0x05; // Timer counter
    pub const TMA = 0x06; // Timer Modulo
    pub const TAC = 0x07; // Timer Control
    pub const IF = 0x0F; // Interrupt Flag

    // APU
    pub const NR10 = 0x10; // Channel 1 Sweep register
    pub const NR11 = 0x11; // Channel 1 Sound length/Wave pattern duty
    pub const NR12 = 0x12; // Channel 1 Volume Envelope
    pub const NR13 = 0x13; // Channel 1 Frequency lo
    pub const NR14 = 0x14; // Channel 1 Frequency hi
    pub const NR21 = 0x16; // Channel 2 Sound Length/Wave Pattern Duty
    pub const NR22 = 0x17; // Channel 2 Volume Envelope
    pub const NR23 = 0x18; // Channel 2 Frequency lo data
    pub const NR24 = 0x19; // Channel 2 Frequency hi data
    pub const NR30 = 0x1A; // Channel 3 Sound on/off
    pub const NR31 = 0x1B; // Channel 3 Sound Length
    pub const NR32 = 0x1C; // Channel 3 Select output level
    pub const NR33 = 0x1D; // Channel 3 Frequency's lower data
    pub const NR34 = 0x1E; // Channel 3 Frequency's higher data
    pub const NR41 = 0x20; // Channel 4 Sound Length
    pub const NR42 = 0x21; // Channel 4 Volume Envelope
    pub const NR43 = 0x22; // Channel 4 Polynomial Counter
    pub const NR44 = 0x23; // Channel 4 Counter/consecutive, Inital
    pub const NR50 = 0x24; // Channel control / ON-OFF / Volume
    pub const NR51 = 0x25; // Selection of Sound output terminal
    pub const NR52 = 0x26; // Audio master control
    pub const WAV_START = 0x30; // Wave pattern start
    pub const WAV_END = 0x3F; // Wave pattern end

    // PPU
    pub const LCDC = 0x40; // LCD Control
    pub const STAT = 0x41; // LCDC Status
    pub const SCY = 0x42; // Scroll Y
    pub const SCX = 0x43; // Scroll X
    pub const LY = 0x44; // LCDC Y-Coordinate
    pub const LYC = 0x45; // LY Compare
    pub const DMA = 0x46;
    pub const BGP = 0x47; // BG Palette Data
    pub const OBP0 = 0x48; // Object Palette 0 Data
    pub const OBP1 = 0x49; // Object Palette 1 Data
    pub const WY = 0x4A; // Window Y Position
    pub const WX = 0x4B; // Window X Position minus 7
    pub const KEY0 = 0x4C; // Controls DMG mode and PGB mode
    pub const KEY1 = 0x4D; // CGB Mode Only
    pub const VBK = 0x4F; // CGB Mode Only

    pub const BANK = 0x50;
    pub const HDMA1 = 0x51; // CGB Mode Only
    pub const HDMA2 = 0x52; // CGB Mode Only
    pub const HDMA3 = 0x53; // CGB Mode Only
    pub const HDMA4 = 0x54; // CGB Mode Only
    pub const HDMA5 = 0x55; // CGB Mode Only
    pub const RP = 0x56; // CGB Mode Only
    pub const BGPI = 0x68; // CGB Mode Only
    pub const BGPD = 0x69; // CGB Mode Only
    pub const OBPI = 0x6A; // CGB Mode Only
    pub const OBPD = 0x6B; // CGB Mode Only
    pub const OPRI = 0x6C; // Affects object priority
    pub const SVBK = 0x70; // CGB Mode Only
    pub const PSM = 0x71; // Palette Selection Mode
    pub const PSWX = 0x72; // X position palette window
    pub const PSWY = 0x73; // Y position palette window
    pub const PSW = 0x74; // Trigger palette switching window
    pub const UNKNOWN5 = 0x75; // (8Fh)
    pub const PCM12 = 0x76; // Channels 1 and 2 amplitudes
    pub const PCM34 = 0x77; // Channels 3 and 4 amplitudes
    pub const IE = 0xFF; // Interrupt Enable
};

pub const mmio_size_bytes = 256;
comptime {
    std.debug.assert(@sizeOf(MemoryMap) == mmio_size_bytes);
    std.debug.assert(@sizeOf(Registers) == 16);
}
