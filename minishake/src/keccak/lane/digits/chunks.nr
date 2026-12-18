use crate::keccak::lane::digits::base::{CHI_BASE_POWERS, CHI_DIGIT_BASE, PARITY_BASE_POWERS, PARITY_DIGIT_BASE, power};
use crate::keccak::lane::digits::chunk_layout::{CHI_CHUNK_COUNT, CHI_CHUNK_LAYOUT, ChunkLayout, PARITY_CHUNK_LAYOUTS};
use crate::keccak::parameters::LANE_BIT_LEN;

pub fn parity_chunks<let CHUNK_COUNT: u32>(packed: Field, rotation: u32) -> [u32; CHUNK_COUNT] {
    // Safety: the next assertion binds the chunks, because each chunk is also the index of a read from its table.
    let chunks = unsafe { parity_chunk_hints(packed, rotation) };
    assert_recomposition(
        packed,
        chunks,
        PARITY_CHUNK_LAYOUTS[rotation],
        PARITY_BASE_POWERS,
    );

    chunks
}

pub fn chi_chunks(packed: Field) -> [u32; CHI_CHUNK_COUNT] {
    // Safety: the next assertion binds the chunks, because each chunk is also the index of a read from its table.
    let chunks = unsafe { chi_chunk_hints(packed) };
    assert_recomposition(packed, chunks, CHI_CHUNK_LAYOUT, CHI_BASE_POWERS);

    chunks
}

unconstrained fn parity_chunk_hints<let CHUNK_COUNT: u32>(packed: Field, rotation: u32) -> [u32; CHUNK_COUNT] {
    chunk_hints(packed, PARITY_CHUNK_LAYOUTS[rotation], PARITY_DIGIT_BASE)
}

unconstrained fn chi_chunk_hints(packed: Field) -> [u32; CHI_CHUNK_COUNT] {
    chunk_hints(packed, CHI_CHUNK_LAYOUT, CHI_DIGIT_BASE)
}

pub fn assert_recomposition<let CHUNK_COUNT: u32, let MAX_CHUNK_COUNT: u32>(
    packed: Field,
    chunks: [u32; CHUNK_COUNT],
    layout: ChunkLayout<MAX_CHUNK_COUNT>,
    base_powers: [Field; LANE_BIT_LEN],
) {
    let mut recomposed = 0;
    for chunk_index in 0..CHUNK_COUNT {
        recomposed += chunks[chunk_index] as Field * base_powers[layout.offsets[chunk_index]];
    }
    assert_eq(recomposed - packed, 0, "lane has a digit outside its chunks");
}

unconstrained fn chunk_hints<let CHUNK_COUNT: u32, let MAX_CHUNK_COUNT: u32>(
    packed: Field,
    layout: ChunkLayout<MAX_CHUNK_COUNT>,
    digit_base: u32,
) -> [u32; CHUNK_COUNT] {
    let mut remaining_digits = packed as u128;
    let mut chunks = [0; CHUNK_COUNT];
    for chunk_index in 0..CHUNK_COUNT {
        let chunk_value_count = power(digit_base, layout.lens[chunk_index]) as u128;
        chunks[chunk_index] = (remaining_digits % chunk_value_count) as u32;
        remaining_digits /= chunk_value_count;
    }

    chunks
}
