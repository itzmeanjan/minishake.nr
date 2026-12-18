use crate::keccak::lane::digits::base::{
    CHI_BASE_POWERS, CHI_DIGIT_OFFSET, CHI_LANE_WEIGHT, PARITY_BASE_POWERS, PARITY_DIGIT_BASE,
};
use crate::keccak::lane::digits::chunk_layout::{CHI_CHUNK_LEN, PARITY_CHUNK_LEN};
use crate::keccak::lane::digits::lookup_tables::{
    byte_in_parity_base, chi_in_parity_base, parity_in_chi_base, parity_in_parity_base,
};
use crate::keccak::parameters::{BITS_PER_BYTE, LANE_BIT_LEN};

global BYTE_VALUE_COUNT: u32 = 1 << BITS_PER_BYTE;

#[test]
unconstrained fn parity_tables_xor_three_words_of_every_chunk_length() {
    for chunk_len in 1..PARITY_CHUNK_LEN + 1 {
        let word_count = 1 << chunk_len;
        for first in 0..word_count {
            for second in 0..word_count {
                for third in 0..word_count {
                    let chunk = [first, second, third]
                        .map(|word| pack(word, chunk_len, PARITY_BASE_POWERS))
                        .reduce(|left: Field, right: Field| left + right) as u32;
                    let xor = first ^ second ^ third;
                    assert_eq(parity_in_parity_base(chunk, chunk_len), pack(xor, chunk_len, PARITY_BASE_POWERS));
                    assert_eq(parity_in_chi_base(chunk, chunk_len), pack(xor, chunk_len, CHI_BASE_POWERS));
                }
            }
        }
    }
}

#[test]
unconstrained fn chi_table_applies_chi_to_every_word_triple() {
    let word_count = 1 << CHI_CHUNK_LEN;
    let word_mask = word_count - 1;
    let every_digit_offset = CHI_DIGIT_OFFSET as Field * pack(word_mask, CHI_CHUNK_LEN, CHI_BASE_POWERS);
    for word in 0..word_count {
        for next_word in 0..word_count {
            for second_next_word in 0..word_count {
                let chunk = CHI_LANE_WEIGHT as Field * pack(word, CHI_CHUNK_LEN, CHI_BASE_POWERS)
                    + pack(next_word, CHI_CHUNK_LEN, CHI_BASE_POWERS)
                    + every_digit_offset
                    - pack(second_next_word, CHI_CHUNK_LEN, CHI_BASE_POWERS);
                let expected = word ^ ((next_word ^ word_mask) & second_next_word);
                assert_eq(chi_in_parity_base(chunk as u32), pack(expected, CHI_CHUNK_LEN, PARITY_BASE_POWERS));
            }
        }
    }
}

#[test]
unconstrained fn byte_table_packs_every_byte() {
    for byte in 0..BYTE_VALUE_COUNT {
        assert_eq(byte_in_parity_base(byte as u8), pack(byte, BITS_PER_BYTE, PARITY_BASE_POWERS));
    }
}

#[test(should_fail)]
fn parity_chunk_above_its_table_is_rejected() {
    let _ = parity_in_parity_base(PARITY_DIGIT_BASE, 1);
}

#[test(should_fail)]
fn chi_chunk_above_its_table_is_rejected() {
    let first_chunk_above_the_table = CHI_BASE_POWERS[CHI_CHUNK_LEN] as u32;
    let _ = chi_in_parity_base(first_chunk_above_the_table);
}

#[test(should_fail_with = "no parity table for this chunk length")]
fn parity_chunk_length_without_a_table_is_rejected() {
    let _ = parity_in_chi_base(0, PARITY_CHUNK_LEN + 1);
}

fn pack(word: u32, bit_len: u32, powers: [Field; LANE_BIT_LEN]) -> Field {
    let mut packed = 0;
    for position in 0..bit_len {
        packed += ((word >> position) & 1) as Field * powers[position];
    }

    packed
}
