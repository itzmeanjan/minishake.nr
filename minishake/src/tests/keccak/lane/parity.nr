use crate::keccak::lane::digits::base::{PARITY_BASE_POWERS, PARITY_DIGIT_BASE};
use crate::keccak::lane::parity::{ParityLane, ParitySum};
use crate::keccak::parameters::{LANE_BIT_LEN, LANE_COUNT, ROTATION_OFFSETS};
use crate::tests::support::words::{lane_from_word, rotate_left, SAMPLE_WORDS, word_from_lane};

#[test]
fn words_survive_the_conversion_to_a_lane_and_back() {
    for word in SAMPLE_WORDS {
        assert_eq(word_from_lane(lane_from_word(word)), word);
    }
}

#[test]
fn first_byte_holds_the_lowest_digits() {
    assert_eq(ParityLane::from_le_bytes([1, 0, 0, 0]).packed, 1);
    assert_eq(ParityLane::from_le_bytes([0, 0, 0, 0x80]).packed, PARITY_BASE_POWERS[LANE_BIT_LEN - 1]);
}

#[test]
fn xor_matches_the_word_xor() {
    for first in SAMPLE_WORDS {
        for second in SAMPLE_WORDS {
            assert_eq(word_from_lane(lane_from_word(first).xor(lane_from_word(second))), first ^ second);
        }
    }
}

#[test]
fn parity_of_three_lanes_matches_the_word_xor_for_every_keccak_rotation() {
    let words = [SAMPLE_WORDS[2], SAMPLE_WORDS[3], SAMPLE_WORDS[4]];
    let expected = words.reduce(|left: u32, right: u32| left ^ right);
    let sum = ParitySum::of(words.map(|word| lane_from_word(word)));
    for lane_index in 0..LANE_COUNT {
        let rotation = ROTATION_OFFSETS[lane_index];
        let parity = sum.parity_with_rotation(rotation);
        assert_eq(word_from_lane(parity.unrotated), expected);
        assert_eq(word_from_lane(parity.rotated), rotate_left(expected, rotation));
    }
}

#[test]
fn random_lanes_match_the_word_xor_and_rotation(first: u32, second: u32, third: u32) {
    let expected = first ^ second ^ third;
    let parity = ParitySum::of([first, second, third].map(|word| lane_from_word(word))).parity_with_rotation(1);
    assert_eq(word_from_lane(parity.unrotated), expected);
    assert_eq(word_from_lane(parity.rotated), rotate_left(expected, 1));
}

#[test(should_fail_with = "lane has a digit that is not a bit")]
fn lane_with_a_digit_above_one_has_no_bytes() {
    let _ = ParityLane { packed: 2 }.to_le_bytes();
}

#[test(should_fail_with = "lane has a digit outside its chunks")]
fn sum_with_too_many_digits_has_no_parity() {
    let first_value_above_the_lane = PARITY_BASE_POWERS[LANE_BIT_LEN - 1] * PARITY_DIGIT_BASE as Field;
    let _ = ParitySum { packed: first_value_above_the_lane }.parity();
}
