use crate::keccak::lane::digits::base::{CHI_BASE_POWERS, CHI_DIGIT_BASE, PARITY_BASE_POWERS, PARITY_DIGIT_BASE, power};
use crate::keccak::lane::digits::chunk_layout::{
    CHI_CHUNK_COUNT, CHI_CHUNK_LAYOUT, CHI_CHUNK_LEN, MAX_PARITY_CHUNK_COUNT,
};
use crate::keccak::lane::digits::chunks::{assert_recomposition, chi_chunks, parity_chunks};
use crate::keccak::parameters::LANE_BIT_LEN;

#[test]
fn parity_chunks_split_a_lane_at_the_wrap_position() {
    let top_digit = PARITY_DIGIT_BASE - 1;
    let packed = 1 + top_digit as Field * PARITY_BASE_POWERS[LANE_BIT_LEN - 1];
    let chunks: [u32; MAX_PARITY_CHUNK_COUNT] = parity_chunks(packed, 1);
    let mut expected = [0; MAX_PARITY_CHUNK_COUNT];
    expected[0] = 1;
    expected[MAX_PARITY_CHUNK_COUNT - 1] = top_digit;
    assert_eq(chunks, expected);
}

#[test]
fn chi_chunks_of_the_largest_lane_are_the_largest_chunks() {
    let largest_digit = CHI_DIGIT_BASE - 1;
    let largest_lane = CHI_BASE_POWERS
        .map(|digit_weight| largest_digit as Field * digit_weight)
        .reduce(|left: Field, right: Field| left + right);
    assert_eq(chi_chunks(largest_lane), [power(CHI_DIGIT_BASE, CHI_CHUNK_LEN) - 1; CHI_CHUNK_COUNT]);
}

#[test(should_fail_with = "lane has a digit outside its chunks")]
fn parity_lane_with_too_many_digits_is_rejected() {
    let first_value_above_the_lane = PARITY_BASE_POWERS[LANE_BIT_LEN - 1] * PARITY_DIGIT_BASE as Field;
    let _: [u32; MAX_PARITY_CHUNK_COUNT] = parity_chunks(first_value_above_the_lane, 1);
}

#[test(should_fail_with = "lane has a digit outside its chunks")]
fn chi_lane_with_too_many_digits_is_rejected() {
    let first_value_above_the_lane = CHI_BASE_POWERS[LANE_BIT_LEN - 1] * CHI_DIGIT_BASE as Field;
    let _ = chi_chunks(first_value_above_the_lane);
}

#[test(should_fail_with = "lane has a digit outside its chunks")]
fn forged_chunks_are_rejected() {
    let packed = CHI_BASE_POWERS[CHI_CHUNK_LEN];
    let mut forged_chunks = chi_chunks(packed);
    forged_chunks[0] += 1;
    assert_recomposition(packed, forged_chunks, CHI_CHUNK_LAYOUT, CHI_BASE_POWERS);
}
