use crate::keccak::lane::digits::base::{CHI_BASE_POWERS, CHI_DIGIT_OFFSET, CHI_LANE_WEIGHT, PARITY_BASE_POWERS};
use crate::keccak::lane::digits::chunk_layout::{CHI_CHUNK_COUNT, CHI_CHUNK_LAYOUT, CHI_CHUNK_LEN};
use crate::keccak::lane::digits::chunks::chi_chunks;
use crate::keccak::lane::digits::lookup_tables::{byte_in_parity_base, chi_in_parity_base, parity_in_parity_base};
use crate::keccak::lane::parity::ParityLane;

global EVERY_CHI_DIGIT_OFFSET: Field = every_chi_digit_offset();
global CHI_CHUNK_MASK: u32 = (1 << CHI_CHUNK_LEN) - 1;

pub struct ChiLane {
    pub(crate) packed: Field,
}

impl ChiLane {
    pub fn chi(self, next: Self, second_next: Self) -> ParityLane {
        self.chi_then_xor_constant(next, second_next, 0)
    }

    pub fn chi_then_xor_constant(self, next: Self, second_next: Self, constant: u32) -> ParityLane {
        let chi_digits =
            CHI_LANE_WEIGHT as Field * self.packed + next.packed + EVERY_CHI_DIGIT_OFFSET - second_next.packed;
        let chunks = chi_chunks(chi_digits);
        let mut packed = 0;
        for chunk_index in 0..CHI_CHUNK_COUNT {
            let offset = CHI_CHUNK_LAYOUT.offsets[chunk_index];
            let constant_chunk = (constant >> offset) & CHI_CHUNK_MASK;
            let output = xor_constant_chunk(chi_in_parity_base(chunks[chunk_index]), constant_chunk);
            packed += output * PARITY_BASE_POWERS[offset];
        }

        ParityLane { packed }
    }

    pub fn zero() -> Self {
        ChiLane { packed: 0 }
    }
}

fn xor_constant_chunk(chunk: Field, constant_chunk: u32) -> Field {
    if constant_chunk == 0 {
        chunk
    } else {
        let digit_sum = chunk + byte_in_parity_base(constant_chunk as u8);
        // Safety: the next assertion binds the table index to the digit sum.
        let table_index = unsafe { table_index_hint(digit_sum) };
        assert_eq(table_index as Field - digit_sum, 0);

        parity_in_parity_base(table_index, CHI_CHUNK_LEN)
    }
}

unconstrained fn table_index_hint(digit_sum: Field) -> u32 {
    digit_sum as u32
}

fn every_chi_digit_offset() -> Field {
    let mut offset = 0;
    for digit_weight in CHI_BASE_POWERS {
        offset += CHI_DIGIT_OFFSET as Field * digit_weight;
    }

    offset
}
