use crate::keccak::lane::chi::ChiLane;
use crate::keccak::lane::digits::base::{CHI_BASE_POWERS, CHI_DIGIT_BASE};
use crate::keccak::lane::parity::ParitySum;
use crate::keccak::parameters::{LANE_BIT_LEN, LANE_COUNT, ROTATION_OFFSETS, ROUND_CONSTANTS};
use crate::tests::support::words::{lane_from_word, rotate_left, SAMPLE_WORDS, word_from_lane};

#[test]
fn chi_matches_the_word_chi() {
    for word in SAMPLE_WORDS {
        for next_word in SAMPLE_WORDS {
            for second_next_word in SAMPLE_WORDS {
                let output =
                    chi_lane_from_word(word).chi(chi_lane_from_word(next_word), chi_lane_from_word(second_next_word));
                assert_eq(word_from_lane(output), word_chi(word, next_word, second_next_word));
            }
        }
    }
}

#[test]
fn chi_then_xor_matches_the_word_operations_for_every_round_constant() {
    let (word, next_word, second_next_word) = (SAMPLE_WORDS[2], SAMPLE_WORDS[3], SAMPLE_WORDS[4]);
    for round_constant in ROUND_CONSTANTS {
        let output = chi_lane_from_word(word).chi_then_xor_constant(
            chi_lane_from_word(next_word),
            chi_lane_from_word(second_next_word),
            round_constant,
        );
        assert_eq(word_from_lane(output), word_chi(word, next_word, second_next_word) ^ round_constant);
    }
}

#[test]
fn random_lanes_match_the_word_chi_and_xor(word: u32, next_word: u32, second_next_word: u32) {
    let output = chi_lane_from_word(word).chi_then_xor_constant(
        chi_lane_from_word(next_word),
        chi_lane_from_word(second_next_word),
        ROUND_CONSTANTS[0],
    );
    assert_eq(word_from_lane(output), word_chi(word, next_word, second_next_word) ^ ROUND_CONSTANTS[0]);
}

#[test]
fn rotated_parity_in_chi_base_matches_the_word_rotation_for_every_keccak_rotation() {
    let word = SAMPLE_WORDS[4];
    for lane_index in 0..LANE_COUNT {
        let rotation = ROTATION_OFFSETS[lane_index];
        let rotated = ParitySum::of([lane_from_word(word)]).rotated_parity_in_chi_base(rotation);
        assert_eq(word_from_lane(rotated.chi(ChiLane::zero(), ChiLane::zero())), rotate_left(word, rotation));
    }
}

#[test(should_fail_with = "lane has a digit outside its chunks")]
fn chi_of_a_lane_with_too_many_digits_is_rejected() {
    let first_value_above_the_lane = CHI_BASE_POWERS[LANE_BIT_LEN - 1] * CHI_DIGIT_BASE as Field;
    let _ = ChiLane { packed: first_value_above_the_lane }.chi(ChiLane::zero(), ChiLane::zero());
}

fn chi_lane_from_word(word: u32) -> ChiLane {
    ParitySum::of([lane_from_word(word)]).rotated_parity_in_chi_base(0)
}

fn word_chi(word: u32, next_word: u32, second_next_word: u32) -> u32 {
    word ^ (!next_word & second_next_word)
}
