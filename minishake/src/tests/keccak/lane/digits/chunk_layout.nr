use crate::keccak::lane::digits::chunk_layout::{
    CHI_CHUNK_COUNT, CHI_CHUNK_LAYOUT, CHI_CHUNK_LEN, ChunkLayout, MAX_PARITY_CHUNK_COUNT, MIN_PARITY_CHUNK_COUNT,
    PARITY_CHUNK_LAYOUTS, PARITY_CHUNK_LEN,
};
use crate::keccak::parameters::LANE_BIT_LEN;

#[test]
fn parity_chunks_cover_the_lane_and_do_not_cross_the_wrap_position() {
    for rotation in 0..LANE_BIT_LEN {
        assert_valid_layout(PARITY_CHUNK_LAYOUTS[rotation], rotation, PARITY_CHUNK_LEN);
    }
}

#[test]
fn chi_chunks_cover_the_lane() {
    assert_valid_layout(CHI_CHUNK_LAYOUT, 0, CHI_CHUNK_LEN);
    assert_eq(CHI_CHUNK_LAYOUT.chunk_count, CHI_CHUNK_COUNT);
}

#[test]
fn parity_layouts_have_the_minimum_or_the_maximum_chunk_count() {
    for layout in PARITY_CHUNK_LAYOUTS {
        assert((layout.chunk_count == MIN_PARITY_CHUNK_COUNT) | (layout.chunk_count == MAX_PARITY_CHUNK_COUNT));
    }
    assert_eq(PARITY_CHUNK_LAYOUTS[0].chunk_count, MIN_PARITY_CHUNK_COUNT);
    assert_eq(PARITY_CHUNK_LAYOUTS[1].chunk_count, MAX_PARITY_CHUNK_COUNT);
}

fn assert_valid_layout<let MAX_CHUNK_COUNT: u32>(
    layout: ChunkLayout<MAX_CHUNK_COUNT>,
    rotation: u32,
    max_chunk_len: u32,
) {
    let wrap_position = LANE_BIT_LEN - rotation;
    let mut next_offset = 0;
    for chunk_index in 0..MAX_CHUNK_COUNT {
        let offset = layout.offsets[chunk_index];
        let chunk_end = offset + layout.lens[chunk_index];
        assert_eq(offset, next_offset);
        assert_eq(chunk_index < layout.chunk_count, layout.lens[chunk_index] > 0);
        assert(layout.lens[chunk_index] <= max_chunk_len);
        assert((chunk_end <= wrap_position) | (offset >= wrap_position));
        next_offset = chunk_end;
    }
    assert_eq(next_offset, LANE_BIT_LEN);
}
