use crate::keccak::parameters::LANE_COUNT;
use crate::keccak::permutation::permute;
use crate::tests::support::word_permutation::permute_words;
use crate::tests::support::words::{lane_from_word, word_from_lane};

global ZERO_WORDS: [u32; LANE_COUNT] = [0; LANE_COUNT];
global PERMUTED_ZERO_WORDS: [u32; LANE_COUNT] = [
    0x256e3e0b, 0xd2eb9acb, 0xc1257f4d, 0xed369666, 0xf74ecfa9, 0xd54deac9, 0x178e308c, 0x6819ea93, 0x118d9fad,
    0x01fe06c2, 0x448de291, 0xa42b4292, 0x627af65a, 0x9749f0c6, 0xc5f2c18f, 0x48b13a9a, 0xd08133c7, 0x03f6b92b,
    0xee81a0e2, 0x38b8e2ca, 0xe914ba14, 0x2d3df2b8, 0x357a532e, 0x498091ac, 0xdd6f823a,
];
global COUNTING_WORDS: [u32; LANE_COUNT] = ZERO_WORDS.mapi(|position, _| position);
global PERMUTED_COUNTING_WORDS: [u32; LANE_COUNT] = [
    0xe4190343, 0xb9d4499c, 0xf0a35821, 0xb75c9535, 0x49dce047, 0x671b3bf7, 0x90cf6917, 0x471a4bdd, 0x3f718d49,
    0x39f7dc48, 0x43cb764e, 0x4fc79c61, 0x53ea2dea, 0xf04fb59c, 0x00748dc0, 0x64dfeb4d, 0xe5d22513, 0xc5c32f3b,
    0x6cff8fb7, 0xf01c18d0, 0x38a0f84b, 0x7fe22b99, 0xb58a791b, 0x3d64c9f4, 0xf5ab5fe9,
];

#[test]
unconstrained fn word_permutation_matches_the_known_answers() {
    assert_eq(permute_words(ZERO_WORDS), PERMUTED_ZERO_WORDS);
    assert_eq(permute_words(COUNTING_WORDS), PERMUTED_COUNTING_WORDS);
}

#[test]
fn permutation_of_constant_states_matches_the_known_answers() {
    assert_eq(permute_through_lanes(ZERO_WORDS), PERMUTED_ZERO_WORDS);
    assert_eq(permute_through_lanes(COUNTING_WORDS), PERMUTED_COUNTING_WORDS);
}

#[test]
fn permutation_of_random_states_matches_the_word_permutation(state: [u32; LANE_COUNT]) {
    // Safety: the word permutation is the expected value of a test.
    let expected = unsafe { permute_words(state) };
    assert_eq(permute_through_lanes(state), expected);
}

#[test]
fn permutation_to_fewer_lanes_gives_the_first_lanes() {
    assert_prefix::<1>();
    assert_prefix::<4>();
    assert_prefix::<8>();
    assert_prefix::<16>();
    assert_prefix::<17>();
}

fn permute_through_lanes<let OUTPUT_LANE_COUNT: u32>(state: [u32; LANE_COUNT]) -> [u32; OUTPUT_LANE_COUNT] {
    permute(state.map(|word| lane_from_word(word))).map(|lane| word_from_lane(lane))
}

fn assert_prefix<let OUTPUT_LANE_COUNT: u32>() {
    let prefix: [u32; OUTPUT_LANE_COUNT] = permute_through_lanes(COUNTING_WORDS);
    for position in 0..OUTPUT_LANE_COUNT {
        assert_eq(prefix[position], PERMUTED_COUNTING_WORDS[position]);
    }
}
