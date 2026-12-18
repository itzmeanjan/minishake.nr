use minishake::{DEFAULT_DOMAIN_SEPARATOR, minishake256};

global MESSAGE_LEN: u32 = 128;
global DIGEST_LEN: u32 = 64;

fn main(message: [u8; MESSAGE_LEN], digest: pub [u8; DIGEST_LEN]) {
    assert_eq(minishake256::<DEFAULT_DOMAIN_SEPARATOR, _, _>(message), digest);
}
