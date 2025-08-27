/// A = 8-bit register A
/// R16 = 16-bit register
/// R8 = 8-bit register
/// IMM16 = Immediate 16-bit data
/// IMM8 = Immediate 8-bit data
/// INDIRECT = Access memory through register 16 as address
/// COND = Jump Condition to use (the flags in F register)
pub const Instruction = union(enum) {
    NOP,
    LD_R16_IMM16: LD_R16_IMM16,
    LD_INDIRECT_A: LD_INDIRECT_A,
    LD_A_INDIRECT: LD_A_INDIRECT,
    LD_IMM16_SP: LD_IMM16_SP,
    INC_R16: INC_R16,
    DEC_R16: DEC_R16,
    ADD_HL_R16: ADD_HL_R16,
    INC_R8: INC_R8,
    DEC_R8: DEC_R8,
    LD_R8_IMM8: LD_R8_IMM8,
    RLCA,
    RRCA,
    RLA,
    RRA,
    DAA,
    CPL,
    SCF,
    CCF,
    JR_IMM8: JR_IMM8,
    JR_COND_IMM8: JR_COND_IMM8,
    STOP,
    LD_R8_R8: LD_R8_R8,
    HALT,
    ADD_A_R8: ADD_A_R8,
    ADC_A_R8: ADC_A_R8,
    SUB_A_R8: SUB_A_R8,
    SBC_A_R8: SBC_A_R8,
    AND_A_R8: AND_A_R8,
    XOR_A_R8: XOR_A_R8,
    OR_A_R8: OR_A_R8,
    CP_A_R8: CP_A_R8,
    ADD_A_IMM8: ADD_A_IMM8,
    ADC_A_IMM8: ADC_A_IMM8,
    SUB_A_IMM8: SUB_A_IMM8,
    SBC_A_IMM8: SBC_A_IMM8,
    AND_A_IMM8: AND_A_IMM8,
    XOR_A_IMM8: XOR_A_IMM8,
    OR_A_IMM8: OR_A_IMM8,
    CP_A_IMM8: CP_A_IMM8,
    RET_COND: RET_COND,
    RET,
    RETI,
    JP_COND_IMM16: JP_COND_IMM16,
    JP_IMM16: JP_IMM16,
    JP_HL,
    CALL_COND_IMM16: CALL_COND_IMM16,
    CALL_IMM16: CALL_IMM16,
    RST: RST,
    POP: POP,
    PUSH: PUSH,
    LDH_C_A,
    LDH_IMM8_A: LDH_IMM8_A,
    LD_IMM16_A: LD_IMM16_A,
    LDH_A_C,
    LDH_A_IMM8: LDH_A_IMM8,
    LD_A_IMM16: LD_A_IMM16,
    ADD_SP_IMM8: ADD_SP_IMM8,
    LD_HL_SP_PLUS_IMM8: LD_HL_SP_PLUS_IMM8,
    LD_SP_HL,
    DI,
    EI,
    RLC: RLC,
    RRC: RRC,
    RL: RL,
    RR: RR,
    SLA: SLA,
    SRA: SRA,
    SWAP: SWAP,
    SRL: SRL,
    BIT: BIT,
    RES: RES,
    SET: SET,
    INVALID,
};

pub const JumpCondition = enum {
    NZ,
    Z,
    NC,
    C,
};

pub const Register8 = enum {
    B,
    C,
    D,
    E,
    H,
    L,
    /// Indirect HL
    HLI,
    A,
};

pub const Register16 = enum {
    BC,
    DE,
    HL,
    SP,
    AF,
};

/// Describes how the pointer address should be updated
pub const PointerUpdate = enum {
    None,
    Increment,
    Decrement,
};

/// What register should be used to access memory and to update the pointer or not
pub const IndirectAccess = struct {
    register: Register16,
    update: PointerUpdate,
};

/// Next immediate word in program counter
pub const ImmediateWord = struct {
    immediate_word: u16,
};

/// Next immediate signed byte in program counter
pub const ImmediateSignedByte = struct {
    immediate_byte: i8,
};

/// Net immediate unsigned byte
pub const ImmediateUnsignedByte = struct {
    immediate_byte: u8,
};

pub const JumpImmediateWord = struct {
    condition: JumpCondition,
    immediate_word: u16,
};

pub const BitOperation = struct {
    register: Register8,
    bit: u3,
};

pub const LD_R16_IMM16 = struct {
    register: Register16,
    immediate_word: u16,
};

pub const LD_INDIRECT_A = IndirectAccess;
pub const LD_A_INDIRECT = IndirectAccess;
pub const LD_IMM16_SP = ImmediateWord;
pub const INC_R16 = Register16;
pub const DEC_R16 = Register16;
pub const ADD_HL_R16 = Register16;
pub const INC_R8 = Register8;
pub const DEC_R8 = Register8;
pub const LD_R8_IMM8 = struct {
    register: Register8,
    immediate_byte: u8,
};

pub const JR_IMM8 = ImmediateSignedByte;
pub const JR_COND_IMM8 = struct {
    condition: JumpCondition,
    offset: i8,
};

pub const LD_R8_R8 = struct {
    source: Register8,
    destination: Register8,
};

pub const ADD_A_R8 = Register8;
pub const ADC_A_R8 = Register8;
pub const SUB_A_R8 = Register8;
pub const OR_A_R8 = Register8;
pub const XOR_A_R8 = Register8;
pub const CP_A_R8 = Register8;
pub const AND_A_R8 = Register8;
pub const SBC_A_R8 = Register8;

pub const ADD_A_IMM8 = ImmediateUnsignedByte;
pub const ADC_A_IMM8 = ImmediateUnsignedByte;
pub const SUB_A_IMM8 = ImmediateUnsignedByte;
pub const SBC_A_IMM8 = ImmediateUnsignedByte;
pub const AND_A_IMM8 = ImmediateUnsignedByte;
pub const XOR_A_IMM8 = ImmediateUnsignedByte;
pub const OR_A_IMM8 = ImmediateUnsignedByte;
pub const CP_A_IMM8 = ImmediateUnsignedByte;

pub const RET_COND = JumpCondition;
pub const JP_COND_IMM16 = JumpImmediateWord;
pub const JP_IMM16 = ImmediateWord;

pub const CALL_COND_IMM16 = JumpImmediateWord;
pub const CALL_IMM16 = ImmediateWord;
pub const RST = struct {
    target: u8,
};

pub const POP = Register16;
pub const PUSH = Register16;

pub const LDH_IMM8_A = ImmediateUnsignedByte;
pub const LD_IMM16_A = ImmediateWord;
pub const LDH_A_IMM8 = ImmediateUnsignedByte;
pub const LD_A_IMM16 = ImmediateWord;

pub const ADD_SP_IMM8 = ImmediateSignedByte;
pub const LD_HL_SP_PLUS_IMM8 = ImmediateSignedByte;

pub const RLC = Register8;
pub const RRC = Register8;
pub const RL = Register8;
pub const RR = Register8;
pub const SLA = Register8;
pub const SRA = Register8;
pub const SWAP = Register8;
pub const SRL = Register8;
pub const BIT = BitOperation;
pub const RES = BitOperation;
pub const SET = BitOperation;
