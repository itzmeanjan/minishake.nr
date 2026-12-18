use crate::keccak::parameters::LANE_BIT_LEN;

pub global PARITY_CHUNK_LEN: u32 = 4;
pub global MIN_PARITY_CHUNK_COUNT: u32 = chunk_count(LANE_BIT_LEN, PARITY_CHUNK_LEN);
pub global MAX_PARITY_CHUNK_COUNT: u32 = MIN_PARITY_CHUNK_COUNT + 1;
pub global PARITY_CHUNK_LAYOUTS: [ChunkLayout<MAX_PARITY_CHUNK_COUNT>; LANE_BIT_LEN] = parity_chunk_layouts();

pub global CHI_CHUNK_LEN: u32 = 4;
pub global CHI_CHUNK_COUNT: u32 = chunk_count(LANE_BIT_LEN, CHI_CHUNK_LEN);
pub global CHI_CHUNK_LAYOUT: ChunkLayout<CHI_CHUNK_COUNT> = ChunkLayout::for_rotation(0, CHI_CHUNK_LEN);

pub struct ChunkLayout<let MAX_CHUNK_COUNT: u32> {
    pub offsets: [u32; MAX_CHUNK_COUNT],
    pub lens: [u32; MAX_CHUNK_COUNT],
    pub chunk_count: u32,
}

impl<let MAX_CHUNK_COUNT: u32> ChunkLayout<MAX_CHUNK_COUNT> {
    fn for_rotation(rotation: u32, max_chunk_len: u32) -> Self {
        let wrap_position = LANE_BIT_LEN - rotation;
        let mut offsets = [LANE_BIT_LEN; MAX_CHUNK_COUNT];
        let mut lens = [0; MAX_CHUNK_COUNT];
        let mut chunk_count = 0;
        let mut offset = 0;
        for chunk_index in 0..MAX_CHUNK_COUNT {
            if offset < LANE_BIT_LEN {
                let part_end = if offset < wrap_position {
                    wrap_position
                } else {
                    LANE_BIT_LEN
                };
                let chunk_len = std::cmp::min(part_end - offset, max_chunk_len);

                offsets[chunk_index] = offset;
                lens[chunk_index] = chunk_len;
                chunk_count += 1;
                offset += chunk_len;
            }
        }
        assert_eq(offset, LANE_BIT_LEN, "chunks do not cover the lane");

        ChunkLayout { offsets, lens, chunk_count }
    }
}

fn chunk_count(bit_len: u32, max_chunk_len: u32) -> u32 {
    (bit_len + max_chunk_len - 1) / max_chunk_len
}

fn parity_chunk_layouts() -> [ChunkLayout<MAX_PARITY_CHUNK_COUNT>; LANE_BIT_LEN] {
    let mut layouts = [ChunkLayout::for_rotation(0, PARITY_CHUNK_LEN); LANE_BIT_LEN];
    for rotation in 1..LANE_BIT_LEN {
        layouts[rotation] = ChunkLayout::for_rotation(rotation, PARITY_CHUNK_LEN);
    }

    layouts
}
