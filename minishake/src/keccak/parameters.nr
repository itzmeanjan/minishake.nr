pub global BITS_PER_BYTE: u32 = 8;

pub global PLANE_COUNT: u32 = 5;
pub global LANES_PER_PLANE: u32 = 5;
pub global LANE_COUNT: u32 = PLANE_COUNT * LANES_PER_PLANE;
pub global LANE_BIT_LEN: u32 = 32;
pub global LANE_BYTE_LEN: u32 = LANE_BIT_LEN / BITS_PER_BYTE;
pub global STATE_BYTE_LEN: u32 = LANE_COUNT * LANE_BYTE_LEN;

pub global ROUND_COUNT: u32 = 12;

pub global ROTATION_OFFSETS: [u32; LANE_COUNT] =
    [0, 1, 30, 28, 27, 4, 12, 6, 23, 20, 3, 10, 11, 25, 7, 9, 13, 15, 21, 8, 18, 2, 29, 24, 14];

pub global PI_SOURCE_LANES: [u32; LANE_COUNT] =
    [0, 6, 12, 18, 24, 3, 9, 10, 16, 22, 1, 7, 13, 19, 20, 4, 5, 11, 17, 23, 2, 8, 14, 15, 21];

pub global ROUND_CONSTANTS: [u32; ROUND_COUNT] = [
    0x80008009, 0x8000000a, 0x8000808b, 0x0000008b, 0x00008089, 0x00008003, 0x00008002, 0x00000080, 0x0000800a,
    0x8000000a, 0x80008081, 0x00008080,
];

pub fn lane_index(column: u32, plane: u32) -> u32 {
    plane * LANES_PER_PLANE + column
}
