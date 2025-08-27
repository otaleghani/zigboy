/// https://gbdev.io/pandocs/MBC2.html
pub const Mbc2State = struct {
    current_rom_bank: u5 = 1,
    ram_enable: bool = false,
    nibble_ram: []u4,
};
