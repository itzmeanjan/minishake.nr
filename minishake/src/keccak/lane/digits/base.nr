use crate::keccak::parameters::LANE_BIT_LEN;

pub global MAX_PARITY_ADDEND_COUNT: u32 = 3;
pub global PARITY_DIGIT_BASE: u32 = MAX_PARITY_ADDEND_COUNT + 1;

pub global CHI_LANE_WEIGHT: u32 = 2;
pub global CHI_DIGIT_OFFSET: u32 = 1;
global MAX_CHI_DIGIT: u32 = chi_digit(true, true, false);
pub global CHI_DIGIT_BASE: u32 = MAX_CHI_DIGIT + 1;

pub global PARITY_BASE_POWERS: [Field; LANE_BIT_LEN] = powers(PARITY_DIGIT_BASE);
pub global CHI_BASE_POWERS: [Field; LANE_BIT_LEN] = powers(CHI_DIGIT_BASE);

pub fn chi_digit(bit: bool, next_bit: bool, second_next_bit: bool) -> u32 {
    CHI_LANE_WEIGHT * bit as u32 + next_bit as u32 + CHI_DIGIT_OFFSET - second_next_bit as u32
}

pub fn chi_bit(bit: bool, next_bit: bool, second_next_bit: bool) -> bool {
    bit ^ (!next_bit & second_next_bit)
}

pub fn power(base: u32, exponent: u32) -> u32 {
    let mut power = 1;
    for _ in 0..exponent {
        power *= base;
    }

    power
}

fn powers<let POWER_COUNT: u32>(base: u32) -> [Field; POWER_COUNT] {
    let mut powers = [1; POWER_COUNT];
    for exponent in 1..POWER_COUNT {
        powers[exponent] = powers[exponent - 1] * base as Field;
    }

    powers
}
