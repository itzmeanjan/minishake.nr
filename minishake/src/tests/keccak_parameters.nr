use crate::keccak_parameters::{
    LANE_BIT_LEN, LANE_COUNT, PI_SOURCE_LANES, ROTATION_OFFSETS, ROUND_CONSTANTS, ROUND_COUNT,
};

global FIPS_202_ROTATION_OFFSETS: [u32; LANE_COUNT] = [
    0, 1, 190, 28, 91, 36, 300, 6, 55, 276, 3, 10, 171, 153, 231, 105, 45, 15, 21, 136, 210, 66,
    253, 120, 78,
];

global KECCAK_F1600_PI_SOURCE_LANES: [u32; LANE_COUNT] =
    [0, 6, 12, 18, 24, 3, 9, 10, 16, 22, 1, 7, 13, 19, 20, 4, 5, 11, 17, 23, 2, 8, 14, 15, 21];

global KECCAK_F1600_ROUND_CONSTANTS_FROM_ROUND_10_TO_21: [u64; ROUND_COUNT] = [
    0x0000000080008009,
    0x000000008000000a,
    0x000000008000808b,
    0x800000000000008b,
    0x8000000000008089,
    0x8000000000008003,
    0x8000000000008002,
    0x8000000000000080,
    0x000000000000800a,
    0x800000008000000a,
    0x8000000080008081,
    0x8000000000008080,
];

#[test]
fn lanes_have_32_bits() {
    assert_eq(LANE_BIT_LEN, 32);
}

#[test]
fn rotation_offsets_match_fips_202_modulo_the_lane_length() {
    assert_eq(ROTATION_OFFSETS, FIPS_202_ROTATION_OFFSETS.map(|offset| offset % LANE_BIT_LEN));
}

#[test]
fn pi_source_lanes_match_keccak_f1600() {
    assert_eq(PI_SOURCE_LANES, KECCAK_F1600_PI_SOURCE_LANES);
}

#[test]
fn round_constants_are_truncated_keccak_f1600_constants_of_the_last_12_of_22_rounds() {
    assert_eq(
        ROUND_CONSTANTS,
        KECCAK_F1600_ROUND_CONSTANTS_FROM_ROUND_10_TO_21.map(|constant| constant as u32),
    );
}
