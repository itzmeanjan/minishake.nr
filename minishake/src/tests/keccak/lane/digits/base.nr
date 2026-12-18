use crate::keccak::lane::digits::base::{
    CHI_BASE_POWERS, chi_bit, chi_digit, CHI_DIGIT_BASE, PARITY_BASE_POWERS, PARITY_DIGIT_BASE,
};
use crate::keccak::parameters::LANE_BIT_LEN;

global BOOLEANS: [bool; 2] = [false, true];

#[test]
fn every_chi_digit_is_below_the_base_and_determines_the_chi_bit() {
    let mut bit_of_digit = [Option::none(); CHI_DIGIT_BASE];
    for bit in BOOLEANS {
        for next_bit in BOOLEANS {
            for second_next_bit in BOOLEANS {
                let digit = chi_digit(bit, next_bit, second_next_bit);
                let expected = chi_bit(bit, next_bit, second_next_bit);
                assert(digit < CHI_DIGIT_BASE);
                assert_eq(bit_of_digit[digit].unwrap_or(expected), expected);
                bit_of_digit[digit] = Option::some(expected);
            }
        }
    }
    assert(bit_of_digit.all(|bit: Option<bool>| bit.is_some()));
}

#[test]
fn powers_start_at_one_and_grow_by_the_base() {
    assert_eq(PARITY_BASE_POWERS[0], 1);
    assert_eq(CHI_BASE_POWERS[0], 1);
    for exponent in 1..LANE_BIT_LEN {
        assert_eq(PARITY_BASE_POWERS[exponent], PARITY_BASE_POWERS[exponent - 1] * PARITY_DIGIT_BASE as Field);
        assert_eq(CHI_BASE_POWERS[exponent], CHI_BASE_POWERS[exponent - 1] * CHI_DIGIT_BASE as Field);
    }
}
