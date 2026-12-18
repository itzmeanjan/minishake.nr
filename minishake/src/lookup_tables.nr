use crate::chunk_layout::CHI_CHUNK_LEN;
use crate::digit_base::{chi_bit, chi_digit, CHI_DIGIT_BASE, PARITY_DIGIT_BASE};
use crate::keccak_parameters::{BITS_PER_BYTE, LANE_BIT_LEN};

global BOOLEANS: [bool; 2] = [false, true];
global BINARY_DIGIT_BASE: u32 = BOOLEANS.len();

global BINARY_DIGIT_BITS: [bool; BINARY_DIGIT_BASE] = BOOLEANS;
global PARITY_DIGIT_BITS: [bool; PARITY_DIGIT_BASE] = parity_digit_bits();
global CHI_DIGIT_BITS: [bool; CHI_DIGIT_BASE] = chi_digit_bits();

global ONE_DIGIT_PARITY_TABLE_LEN: u32 = power(PARITY_DIGIT_BASE, 1);
global TWO_DIGIT_PARITY_TABLE_LEN: u32 = power(PARITY_DIGIT_BASE, 2);
global THREE_DIGIT_PARITY_TABLE_LEN: u32 = power(PARITY_DIGIT_BASE, 3);
global FOUR_DIGIT_PARITY_TABLE_LEN: u32 = power(PARITY_DIGIT_BASE, 4);
global CHI_TABLE_LEN: u32 = power(CHI_DIGIT_BASE, CHI_CHUNK_LEN);
global BYTE_TABLE_LEN: u32 = power(BINARY_DIGIT_BASE, BITS_PER_BYTE);

global ONE_DIGIT_PARITY_IN_PARITY_BASE: [Field; ONE_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 1, PARITY_DIGIT_BASE);
global TWO_DIGIT_PARITY_IN_PARITY_BASE: [Field; TWO_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 2, PARITY_DIGIT_BASE);
global THREE_DIGIT_PARITY_IN_PARITY_BASE: [Field; THREE_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 3, PARITY_DIGIT_BASE);
global FOUR_DIGIT_PARITY_IN_PARITY_BASE: [Field; FOUR_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 4, PARITY_DIGIT_BASE);

global ONE_DIGIT_PARITY_IN_CHI_BASE: [Field; ONE_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 1, CHI_DIGIT_BASE);
global TWO_DIGIT_PARITY_IN_CHI_BASE: [Field; TWO_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 2, CHI_DIGIT_BASE);
global THREE_DIGIT_PARITY_IN_CHI_BASE: [Field; THREE_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 3, CHI_DIGIT_BASE);
global FOUR_DIGIT_PARITY_IN_CHI_BASE: [Field; FOUR_DIGIT_PARITY_TABLE_LEN] =
    digit_table(PARITY_DIGIT_BITS, 4, CHI_DIGIT_BASE);

global CHI_IN_PARITY_BASE: [Field; CHI_TABLE_LEN] = digit_table(CHI_DIGIT_BITS, CHI_CHUNK_LEN, PARITY_DIGIT_BASE);
global BYTE_IN_PARITY_BASE: [Field; BYTE_TABLE_LEN] = digit_table(BINARY_DIGIT_BITS, BITS_PER_BYTE, PARITY_DIGIT_BASE);

pub fn parity_in_parity_base(chunk: u32, chunk_len: u32) -> Field {
    if chunk_len == 1 {
        ONE_DIGIT_PARITY_IN_PARITY_BASE[chunk]
    } else if chunk_len == 2 {
        TWO_DIGIT_PARITY_IN_PARITY_BASE[chunk]
    } else if chunk_len == 3 {
        THREE_DIGIT_PARITY_IN_PARITY_BASE[chunk]
    } else {
        assert_eq(chunk_len, 4, "no parity table for this chunk length");
        FOUR_DIGIT_PARITY_IN_PARITY_BASE[chunk]
    }
}

pub fn parity_in_chi_base(chunk: u32, chunk_len: u32) -> Field {
    if chunk_len == 1 {
        ONE_DIGIT_PARITY_IN_CHI_BASE[chunk]
    } else if chunk_len == 2 {
        TWO_DIGIT_PARITY_IN_CHI_BASE[chunk]
    } else if chunk_len == 3 {
        THREE_DIGIT_PARITY_IN_CHI_BASE[chunk]
    } else {
        assert_eq(chunk_len, 4, "no parity table for this chunk length");
        FOUR_DIGIT_PARITY_IN_CHI_BASE[chunk]
    }
}

pub fn chi_in_parity_base(chunk: u32) -> Field {
    std::static_assert(
        LANE_BIT_LEN % CHI_CHUNK_LEN == 0,
        "chi chunks must divide the lane",
    );
    CHI_IN_PARITY_BASE[chunk]
}

pub fn byte_in_parity_base(byte: u8) -> Field {
    BYTE_IN_PARITY_BASE[byte as u32]
}

fn power(base: u32, exponent: u32) -> u32 {
    let mut power = 1;
    for _ in 0..exponent {
        power *= base;
    }

    power
}

fn parity_digit_bits() -> [bool; PARITY_DIGIT_BASE] {
    let mut bits = [false; PARITY_DIGIT_BASE];
    for digit in 0..PARITY_DIGIT_BASE {
        bits[digit] = digit % BINARY_DIGIT_BASE == 1;
    }

    bits
}

fn chi_digit_bits() -> [bool; CHI_DIGIT_BASE] {
    let mut bits = [false; CHI_DIGIT_BASE];
    for bit in BOOLEANS {
        for next_bit in BOOLEANS {
            for second_next_bit in BOOLEANS {
                bits[chi_digit(bit, next_bit, second_next_bit)] = chi_bit(bit, next_bit, second_next_bit);
            }
        }
    }

    bits
}

fn digit_table<let INPUT_BASE: u32, let TABLE_LEN: u32>(
    digit_bits: [bool; INPUT_BASE],
    digit_count: u32,
    output_base: u32,
) -> [Field; TABLE_LEN] {
    assert_eq(power(INPUT_BASE, digit_count), TABLE_LEN, "table must have one entry for each chunk");

    let mut table = [0; TABLE_LEN];
    for chunk in 0..TABLE_LEN {
        let mut remaining_digits = chunk;
        let mut output_weight = 1;
        for _ in 0..digit_count {
            table[chunk] += digit_bits[remaining_digits % INPUT_BASE] as Field * output_weight;
            remaining_digits /= INPUT_BASE;
            output_weight *= output_base as Field;
        }
    }

    table
}
