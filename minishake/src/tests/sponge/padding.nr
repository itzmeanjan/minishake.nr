use crate::sponge::padding::pad;

global RATE: u32 = 4;
global DOMAIN_SEPARATOR: u8 = 0x0b;

#[test]
fn empty_message_gives_one_block() {
    assert_eq(pad::<RATE, _>([], DOMAIN_SEPARATOR), [[0x0b, 0, 0, 0x80]]);
}

#[test]
fn message_one_byte_shorter_than_a_block_shares_the_last_byte() {
    assert_eq(pad::<RATE, _>([1, 2, 3], DOMAIN_SEPARATOR), [[1, 2, 3, 0x8b]]);
}

#[test]
fn message_of_exactly_one_block_gives_a_second_block() {
    assert_eq(pad::<RATE, _>([1, 2, 3, 4], DOMAIN_SEPARATOR), [[1, 2, 3, 4], [0x0b, 0, 0, 0x80]]);
}

#[test]
fn message_one_byte_longer_than_a_block_continues_in_the_second_block() {
    assert_eq(pad::<RATE, _>([1, 2, 3, 4, 5], DOMAIN_SEPARATOR), [[1, 2, 3, 4], [5, 0x0b, 0, 0x80]]);
}
