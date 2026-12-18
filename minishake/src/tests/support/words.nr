use crate::keccak::lane::parity::ParityLane;
use crate::keccak::parameters::LANE_BIT_LEN;

pub global SAMPLE_WORDS: [u32; 5] = [0x00000000, 0xffffffff, 0x80000001, 0x12345678, 0xdeadbeef];

pub fn lane_from_word(word: u32) -> ParityLane {
    ParityLane::from_le_bytes((word as Field).to_le_bytes())
}

pub fn word_from_lane(lane: ParityLane) -> u32 {
    Field::from_le_bytes(lane.to_le_bytes()) as u32
}

pub fn rotate_left(word: u32, rotation: u32) -> u32 {
    if rotation == 0 {
        word
    } else {
        (word << rotation) | (word >> (LANE_BIT_LEN - rotation))
    }
}
