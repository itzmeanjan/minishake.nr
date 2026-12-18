use crate::keccak::parameters::BITS_PER_BYTE;

global HEX_DIGIT_BIT_LEN: u32 = 4;
global HEX_DIGITS_PER_BYTE: u32 = BITS_PER_BYTE / HEX_DIGIT_BIT_LEN;
global HEX_DIGIT_COUNT: u32 = 1 << HEX_DIGIT_BIT_LEN;
global HEX_DIGITS: [u8; HEX_DIGIT_COUNT] = "0123456789abcdef".as_bytes();

#[test]
fn every_hex_digit_is_decoded() {
    assert_eq(decode_hex("0123456789abcdef"), [0x01, 0x23, 0x45, 0x67, 0x89, 0xab, 0xcd, 0xef]);
}

#[test(should_fail_with = "invalid hex digit")]
fn character_that_is_not_a_hex_digit_is_rejected() {
    let _: [u8; 1] = decode_hex("0g");
}

pub fn decode_hex<let BYTE_LEN: u32>(digits: str<BYTE_LEN * HEX_DIGITS_PER_BYTE>) -> [u8; BYTE_LEN] {
    let digit_values = digits.as_bytes().map(|digit| hex_digit_value(digit));
    let mut bytes = [0; BYTE_LEN];
    for byte_index in 0..BYTE_LEN {
        let high_digit = digit_values[byte_index * HEX_DIGITS_PER_BYTE];
        let low_digit = digit_values[byte_index * HEX_DIGITS_PER_BYTE + 1];
        bytes[byte_index] = (high_digit << HEX_DIGIT_BIT_LEN as u8) | low_digit;
    }

    bytes
}

fn hex_digit_value(digit: u8) -> u8 {
    let mut digit_value = Option::none();
    for value in 0..HEX_DIGIT_COUNT {
        if HEX_DIGITS[value] == digit {
            digit_value = Option::some(value as u8);
        }
    }

    digit_value.expect(f"invalid hex digit")
}
