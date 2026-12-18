mod padding;

use crate::sponge::sponge;
use crate::tests::support::byte_sponge::{byte_sponge, counting_bytes};

global DOMAIN_SEPARATOR: u8 = 0x01;
global VECTOR_LEN: u32 = 32;
global EMPTY_MESSAGE_OUTPUT_AT_RATE_68: [u8; VECTOR_LEN] = [
    0x4e, 0x21, 0xf9, 0x5d, 0x5d, 0xae, 0x60, 0xdd, 0xca, 0x7b, 0xc2, 0x9b, 0x5a, 0x0d, 0xa7, 0x31, 0xd7, 0x10, 0xb9,
    0x1f, 0x7e, 0x1e, 0xff, 0xdb, 0x7b, 0xbd, 0x10, 0x55, 0xfd, 0x74, 0x61, 0x8c,
];
global TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_36: [u8; VECTOR_LEN] = [
    0x1c, 0xe2, 0x9e, 0x31, 0x94, 0x2b, 0xe2, 0x45, 0x12, 0x3a, 0x0f, 0xa8, 0x2c, 0x3e, 0xc4, 0xfc, 0x4f, 0x1f, 0x09,
    0xc8, 0x0e, 0xec, 0xc4, 0x4a, 0xfa, 0x81, 0xf3, 0x34, 0x3e, 0x6c, 0xdf, 0x7b,
];
global TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_99: [u8; VECTOR_LEN] = [
    0xb6, 0x5f, 0x4b, 0xcb, 0xf5, 0xe0, 0x73, 0x5a, 0xf8, 0x79, 0x21, 0x48, 0x11, 0x3e, 0xba, 0x87, 0x2f, 0x85, 0xfc,
    0x99, 0x16, 0xed, 0xb4, 0x61, 0xc5, 0x29, 0xfb, 0xe7, 0xc9, 0x2c, 0x9e, 0x1e,
];

#[test]
fn outputs_match_the_python_model() {
    assert_eq(sponge::<68, 0, VECTOR_LEN>([], DOMAIN_SEPARATOR), EMPTY_MESSAGE_OUTPUT_AT_RATE_68);
    assert_eq(sponge::<36, 36, VECTOR_LEN>(counting_bytes(), DOMAIN_SEPARATOR), TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_36);
    assert_eq(sponge::<99, 100, VECTOR_LEN>(counting_bytes(), DOMAIN_SEPARATOR), TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_99);
}

#[test]
fn message_lengths_around_the_block_boundary_match_the_byte_sponge() {
    assert_matches_byte_sponge::<68, 1, 32>();
    assert_matches_byte_sponge::<68, 66, 32>();
    assert_matches_byte_sponge::<68, 67, 32>();
    assert_matches_byte_sponge::<68, 68, 32>();
    assert_matches_byte_sponge::<68, 69, 32>();
    assert_matches_byte_sponge::<36, 108, 64>();
}

#[test]
fn output_lengths_around_the_block_boundary_match_the_byte_sponge() {
    assert_matches_byte_sponge::<36, 5, 1>();
    assert_matches_byte_sponge::<36, 5, 35>();
    assert_matches_byte_sponge::<36, 5, 36>();
    assert_matches_byte_sponge::<36, 5, 37>();
    assert_matches_byte_sponge::<36, 5, 75>();
}

#[test]
fn rates_that_split_a_lane_match_the_byte_sponge() {
    assert_matches_byte_sponge::<37, 80, 80>();
    assert_matches_byte_sponge::<99, 200, 100>();
}

#[test]
fn random_messages_match_the_byte_sponge(message: [u8; 70]) {
    // Safety: the byte sponge is the expected value of a test.
    let expected: [u8; VECTOR_LEN] = unsafe { byte_sponge(message, DOMAIN_SEPARATOR, 68) };
    assert_eq(sponge::<68, _, _>(message, DOMAIN_SEPARATOR), expected);
}

#[test]
fn domain_separators_give_different_outputs() {
    let message: [u8; 10] = counting_bytes();
    assert(sponge::<68, _, VECTOR_LEN>(message, 0x01) != sponge::<68, _, VECTOR_LEN>(message, 0x02));
}

fn assert_matches_byte_sponge<let RATE: u32, let MESSAGE_LEN: u32, let OUTPUT_LEN: u32>() {
    let message: [u8; MESSAGE_LEN] = counting_bytes();
    // Safety: the byte sponge is the expected value of a test.
    let expected: [u8; OUTPUT_LEN] = unsafe { byte_sponge(message, DOMAIN_SEPARATOR, RATE) };
    assert_eq(sponge::<RATE, MESSAGE_LEN, OUTPUT_LEN>(message, DOMAIN_SEPARATOR), expected);
}
