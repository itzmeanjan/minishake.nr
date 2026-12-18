use crate::sponge::padding::pad;

global RATE: u32 = 4;
global DOMAIN_SEPARATOR: u8 = 0x0b;

#[test]
fn empty_message_gives_one_block() {
    assert_eq(pad::<RATE, DOMAIN_SEPARATOR, _>([]), [[0x0b, 0, 0, 0x80]]);
}

#[test]
fn message_one_byte_shorter_than_a_block_shares_the_last_byte() {
    assert_eq(pad::<RATE, DOMAIN_SEPARATOR, _>([1, 2, 3]), [[1, 2, 3, 0x8b]]);
}

#[test]
fn message_of_exactly_one_block_gives_a_second_block() {
    assert_eq(pad::<RATE, DOMAIN_SEPARATOR, _>([1, 2, 3, 4]), [[1, 2, 3, 4], [0x0b, 0, 0, 0x80]]);
}

#[test]
fn message_one_byte_longer_than_a_block_continues_in_the_second_block() {
    assert_eq(pad::<RATE, DOMAIN_SEPARATOR, _>([1, 2, 3, 4, 5]), [[1, 2, 3, 4], [5, 0x0b, 0, 0x80]]);
}

#[test]
fn smallest_and_largest_domain_separators_are_accepted() {
    assert_eq(pad::<RATE, 1_u8, _>([]), [[0x01, 0, 0, 0x80]]);
    assert_eq(pad::<RATE, 127_u8, _>([1, 2, 3]), [[1, 2, 3, 0xff]]);
}

#[test(should_fail_with = "domain separator must be in the range 0x01 to 0x7f")]
fn domain_separator_zero_is_rejected() {
    let _ = pad::<RATE, 0_u8, _>([]);
}

#[test(should_fail_with = "domain separator must be in the range 0x01 to 0x7f")]
fn domain_separator_above_the_range_is_rejected() {
    let _ = pad::<RATE, 128_u8, _>([]);
}
