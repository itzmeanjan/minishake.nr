use crate::keccak::parameters::BITS_PER_BYTE;

pub global FINAL_PADDING_BIT: u8 = 1 << (BITS_PER_BYTE - 1) as u8;

pub fn pad<let RATE: u32, let MESSAGE_LEN: u32>(
    message: [u8; MESSAGE_LEN],
    domain_separator: u8,
) -> [[u8; RATE]; MESSAGE_LEN / RATE + 1] {
    let last_block = MESSAGE_LEN / RATE;
    let mut blocks = [[0; RATE]; MESSAGE_LEN / RATE + 1];
    for position in 0..MESSAGE_LEN {
        blocks[position / RATE][position % RATE] = message[position];
    }
    blocks[last_block][MESSAGE_LEN % RATE] = domain_separator;
    blocks[last_block][RATE - 1] += FINAL_PADDING_BIT;

    blocks
}
