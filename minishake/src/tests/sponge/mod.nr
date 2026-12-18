mod padding;

use crate::sponge::sponge;
use crate::tests::support::byte_sponge::{byte_sponge, counting_bytes};
use crate::tests::support::hex::decode_hex;

global DOMAIN_SEPARATOR: u8 = 0x01;
global VECTOR_LEN: u32 = 32;
global EMPTY_MESSAGE_OUTPUT_AT_RATE_68: [u8; VECTOR_LEN] = decode_hex(
    "4e21f95d5dae60ddca7bc29b5a0da731d710b91f7e1effdb7bbd1055fd74618c",
);
global TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_36: [u8; VECTOR_LEN] = decode_hex(
    "1ce29e31942be245123a0fa82c3ec4fc4f1f09c80eecc44afa81f3343e6cdf7b",
);
global TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_99: [u8; VECTOR_LEN] = decode_hex(
    "b65f4bcbf5e0735af8792148113eba872f85fc9916edb461c529fbe7c92c9e1e",
);

#[test]
fn outputs_match_the_known_answers() {
    assert_eq(sponge::<68, DOMAIN_SEPARATOR, 0, VECTOR_LEN>([]), EMPTY_MESSAGE_OUTPUT_AT_RATE_68);
    assert_eq(sponge::<36, DOMAIN_SEPARATOR, 36, VECTOR_LEN>(counting_bytes()), TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_36);
    assert_eq(sponge::<99, DOMAIN_SEPARATOR, 100, VECTOR_LEN>(counting_bytes()), TWO_BLOCK_MESSAGE_OUTPUT_AT_RATE_99);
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
    assert_eq(sponge::<68, DOMAIN_SEPARATOR, _, _>(message), expected);
}

#[test]
fn domain_separators_give_different_outputs() {
    let message: [u8; 10] = counting_bytes();
    assert(sponge::<68, 1_u8, _, VECTOR_LEN>(message) != sponge::<68, 2_u8, _, VECTOR_LEN>(message));
}

fn assert_matches_byte_sponge<let RATE: u32, let MESSAGE_LEN: u32, let OUTPUT_LEN: u32>() {
    let message: [u8; MESSAGE_LEN] = counting_bytes();
    // Safety: the byte sponge is the expected value of a test.
    let expected: [u8; OUTPUT_LEN] = unsafe { byte_sponge(message, DOMAIN_SEPARATOR, RATE) };
    assert_eq(sponge::<RATE, DOMAIN_SEPARATOR, MESSAGE_LEN, OUTPUT_LEN>(message), expected);
}
