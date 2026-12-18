use crate::keccak::parameters::BITS_PER_BYTE;

pub global FINAL_PADDING_BIT: u8 = 1 << (BITS_PER_BYTE - 1) as u8;
global MIN_DOMAIN_SEPARATOR: u8 = 1;
global MAX_DOMAIN_SEPARATOR: u8 = FINAL_PADDING_BIT - 1;

pub fn pad<let RATE: u32, let DOMAIN_SEPARATOR: u8, let MESSAGE_LEN: u32>(
    message: [u8; MESSAGE_LEN],
) -> [[u8; RATE]; MESSAGE_LEN / RATE + 1] {
    std::static_assert(
        (DOMAIN_SEPARATOR >= MIN_DOMAIN_SEPARATOR) & (DOMAIN_SEPARATOR <= MAX_DOMAIN_SEPARATOR),
        "domain separator must be in the range 0x01 to 0x7f",
    );

    let last_block = MESSAGE_LEN / RATE;
    let mut blocks = [[0; RATE]; MESSAGE_LEN / RATE + 1];
    for position in 0..MESSAGE_LEN {
        blocks[position / RATE][position % RATE] = message[position];
    }
    blocks[last_block][MESSAGE_LEN % RATE] = DOMAIN_SEPARATOR;
    blocks[last_block][RATE - 1] += FINAL_PADDING_BIT;

    blocks
}
