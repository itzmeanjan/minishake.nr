pub(crate) mod padding;

use crate::keccak::lane::parity::ParityLane;
use crate::keccak::parameters::{LANE_BYTE_LEN, LANE_COUNT, STATE_BYTE_LEN};
use crate::keccak::permutation::permute;
use padding::pad;

pub fn sponge<let RATE: u32, let DOMAIN_SEPARATOR: u8, let MESSAGE_LEN: u32, let OUTPUT_LEN: u32>(
    message: [u8; MESSAGE_LEN],
) -> [u8; OUTPUT_LEN] {
    std::static_assert(RATE <= STATE_BYTE_LEN, "rate exceeds the state");
    std::static_assert(OUTPUT_LEN > 0, "output must have at least one byte");

    squeeze::<RATE, OUTPUT_LEN>(
        absorb_before_last_permutation(pad::<RATE, DOMAIN_SEPARATOR, MESSAGE_LEN>(message)),
    )
}

fn absorb_before_last_permutation<let RATE: u32, let BLOCK_COUNT: u32>(
    blocks: [[u8; RATE]; BLOCK_COUNT],
) -> [ParityLane; LANE_COUNT] {
    let mut state = lanes_from_block(blocks[0]);
    for block_index in 1..BLOCK_COUNT {
        state = permute(state);

        let block_lanes = lanes_from_block(blocks[block_index]);
        for lane_index in 0..LANE_COUNT {
            if lane_index * LANE_BYTE_LEN < RATE {
                state[lane_index] = state[lane_index].xor(block_lanes[lane_index]);
            }
        }
    }

    state
}

fn squeeze<let RATE: u32, let OUTPUT_LEN: u32>(state_before_permutation: [ParityLane; LANE_COUNT]) -> [u8; OUTPUT_LEN] {
    let last_block = (OUTPUT_LEN - 1) / RATE;
    let mut output = [0; OUTPUT_LEN];
    let mut state = state_before_permutation;
    for block_index in 0..last_block {
        state = permute(state);
        output = write_block(output, block_index * RATE, RATE, state);
    }

    let last_block_start = last_block * RATE;
    let last_lanes: [ParityLane; (OUTPUT_LEN - (OUTPUT_LEN - 1) / RATE * RATE + LANE_BYTE_LEN - 1) / LANE_BYTE_LEN] =
        permute(state);

    write_block(
        output,
        last_block_start,
        OUTPUT_LEN - last_block_start,
        last_lanes,
    )
}

fn lanes_from_block<let RATE: u32>(block: [u8; RATE]) -> [ParityLane; LANE_COUNT] {
    let mut lanes = [ParityLane::zero(); LANE_COUNT];
    for lane_index in 0..LANE_COUNT {
        let mut lane_bytes = [0; LANE_BYTE_LEN];
        for byte_index in 0..LANE_BYTE_LEN {
            let position = lane_index * LANE_BYTE_LEN + byte_index;
            if position < RATE {
                lane_bytes[byte_index] = block[position];
            }
        }
        lanes[lane_index] = ParityLane::from_le_bytes(lane_bytes);
    }

    lanes
}

fn write_block<let OUTPUT_LEN: u32, let BLOCK_LANE_COUNT: u32>(
    output: [u8; OUTPUT_LEN],
    block_start: u32,
    block_len: u32,
    lanes: [ParityLane; BLOCK_LANE_COUNT],
) -> [u8; OUTPUT_LEN] {
    let mut written = output;
    for lane_index in 0..BLOCK_LANE_COUNT {
        let lane_start = lane_index * LANE_BYTE_LEN;
        if lane_start < block_len {
            let lane_bytes = lanes[lane_index].to_le_bytes();
            for byte_index in 0..LANE_BYTE_LEN {
                if lane_start + byte_index < block_len {
                    written[block_start + lane_start + byte_index] = lane_bytes[byte_index];
                }
            }
        }
    }

    written
}
