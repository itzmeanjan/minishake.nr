use crate::keccak::parameters::{BITS_PER_BYTE, LANE_BYTE_LEN, STATE_BYTE_LEN};
use crate::sponge::padding::FINAL_PADDING_BIT;
use crate::tests::support::word_permutation::permute_words;

global COUNTING_PERIOD: u32 = 251;

pub unconstrained fn byte_sponge<let MESSAGE_LEN: u32, let OUTPUT_LEN: u32>(
    message: [u8; MESSAGE_LEN],
    domain_separator: u8,
    rate: u32,
) -> [u8; OUTPUT_LEN] {
    let mut state = [0; STATE_BYTE_LEN];
    let mut rate_position = 0;
    for byte in message {
        state[rate_position] ^= byte;
        rate_position += 1;
        if rate_position == rate {
            state = permute_bytes(state);
            rate_position = 0;
        }
    }
    state[rate_position] ^= domain_separator;
    state[rate - 1] ^= FINAL_PADDING_BIT;

    let mut output = [0; OUTPUT_LEN];
    for position in 0..OUTPUT_LEN {
        if position % rate == 0 {
            state = permute_bytes(state);
        }
        output[position] = state[position % rate];
    }

    output
}

pub fn counting_bytes<let LEN: u32>() -> [u8; LEN] {
    [0; LEN].mapi(|position, _| (position % COUNTING_PERIOD) as u8)
}

unconstrained fn permute_bytes(state: [u8; STATE_BYTE_LEN]) -> [u8; STATE_BYTE_LEN] {
    let mut words = [0; STATE_BYTE_LEN / LANE_BYTE_LEN];
    for position in 0..STATE_BYTE_LEN {
        words[position / LANE_BYTE_LEN] |= (state[position] as u32) << (BITS_PER_BYTE * (position % LANE_BYTE_LEN));
    }
    let permuted = permute_words(words);

    state.mapi(|position, _| (permuted[position / LANE_BYTE_LEN] >> (BITS_PER_BYTE * (position % LANE_BYTE_LEN))) as u8)
}
