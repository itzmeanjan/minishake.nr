use crate::keccak::parameters::{BITS_PER_BYTE, STATE_BYTE_LEN};
use crate::sponge::sponge;

pub global DEFAULT_DOMAIN_SEPARATOR: u8 = 0x01;

global MAX_CAPACITY: u32 = 512;
global CAPACITY_PER_SECURITY_BIT: u32 = 2;
global MINISHAKE128_CAPACITY: u32 = CAPACITY_PER_SECURITY_BIT * 128;
global MINISHAKE256_CAPACITY: u32 = CAPACITY_PER_SECURITY_BIT * 256;

pub fn minishake128<let DOMAIN_SEPARATOR: u8, let MESSAGE_LEN: u32, let OUTPUT_LEN: u32>(
    message: [u8; MESSAGE_LEN],
) -> [u8; OUTPUT_LEN] {
    minishake::<MINISHAKE128_CAPACITY, DOMAIN_SEPARATOR, MESSAGE_LEN, OUTPUT_LEN>(message)
}

pub fn minishake256<let DOMAIN_SEPARATOR: u8, let MESSAGE_LEN: u32, let OUTPUT_LEN: u32>(
    message: [u8; MESSAGE_LEN],
) -> [u8; OUTPUT_LEN] {
    minishake::<MINISHAKE256_CAPACITY, DOMAIN_SEPARATOR, MESSAGE_LEN, OUTPUT_LEN>(message)
}

pub fn minishake<let CAPACITY: u32, let DOMAIN_SEPARATOR: u8, let MESSAGE_LEN: u32, let OUTPUT_LEN: u32>(
    message: [u8; MESSAGE_LEN],
) -> [u8; OUTPUT_LEN] {
    std::static_assert(
        CAPACITY % BITS_PER_BYTE == 0,
        "capacity must be a multiple of 8 bits",
    );
    std::static_assert(
        CAPACITY <= MAX_CAPACITY,
        "capacity must not exceed 512 bits",
    );

    sponge::<STATE_BYTE_LEN - CAPACITY / BITS_PER_BYTE, DOMAIN_SEPARATOR, MESSAGE_LEN, OUTPUT_LEN>(message)
}
