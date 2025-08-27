/// https://gbdev.io/pandocs/MBC1.html
pub const Mbc1State = struct {
    current_rom_bank: u5 = 1,
    current_ram_bank: u2 = 0,
    rom_address_mask: u21,
    ram: []u8,
    ram_enable: bool = false,
    banking_mode: enum(u1) { Simple = 0, Advanced = 1 } = .Simple,
};

// https://gbdev.io/pandocs/MBC1.html#addressing-diagrams
const MBC1ROMAddressHelper = packed struct {
    base_addr: u14,
    bank_index: u5,
    extended: u2,
};

pub fn getRomAddress(address: u14, mbc1: Mbc1State, bank_index: u5) u21 {
    const rom_address_helper = MBC1ROMAddressHelper{
        .base_addr = address,
        .bank_index = bank_index,
        .extended = if (mbc1.banking_mode == .Advanced) mbc1.current_ram_bank else 0,
    };

    const rom_address: u21 = @bitCast(rom_address_helper);
    return rom_address & mbc1.rom_address_mask;
}

// https://gbdev.io/pandocs/MBC1.html#addressing-diagrams
const MBC1RAMAddressHelper = packed struct {
    base_addr: u13,
    bank_index: u2,
};

pub fn getRamAddress(address: u13, mbc1: Mbc1State) u15 {
    const ram_address_helper = MBC1RAMAddressHelper{
        .base_addr = address,
        .bank_index = mbc1.current_ram_bank,
    };

    const ram_address: u15 = @bitCast(ram_address_helper);
    return ram_address;
}
