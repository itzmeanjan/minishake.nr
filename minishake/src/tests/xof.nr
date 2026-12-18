use crate::tests::support::byte_sponge::{byte_sponge, counting_bytes};
use crate::tests::support::hex::decode_hex;
use crate::xof::{minishake, minishake128, minishake256};

global DEFAULT_DOMAIN_SEPARATOR: u8 = 0x01;

#[test]
fn minishake128_matches_the_python_model() {
    assert_eq(
        minishake128::<DEFAULT_DOMAIN_SEPARATOR, 0, 32>(counting_bytes()),
        decode_hex(
            "4e21f95d5dae60ddca7bc29b5a0da731d710b91f7e1effdb7bbd1055fd74618c",
        ),
    );
    assert_eq(
        minishake128::<DEFAULT_DOMAIN_SEPARATOR, 64, 32>(counting_bytes()),
        decode_hex(
            "1306d9e34cf7bf19a4812fe2aa6a8c018a5857d04fed9cc9c0aad9b8e295df50",
        ),
    );
    assert_eq(
        minishake128::<DEFAULT_DOMAIN_SEPARATOR, 200, 48>(counting_bytes()),
        decode_hex(
            "ff1014b3a208b399d85355a09c1c5d6ae45d57eacb01899b01ce7f02e3277f877d459642d66f9745b00d8f42eb68e300",
        ),
    );
    assert_eq(
        minishake128::<11_u8, 64, 32>(counting_bytes()),
        decode_hex(
            "35c7606032788427efb3076480c980aa9208455b8207cc232e78e6a57c3ec630",
        ),
    );
}

#[test]
fn minishake256_matches_the_python_model() {
    assert_eq(
        minishake256::<DEFAULT_DOMAIN_SEPARATOR, 0, 32>(counting_bytes()),
        decode_hex(
            "1e56563204eef4cef068b1666eec7ef033c43b70b8133d020773e6197dc7b611",
        ),
    );
    assert_eq(
        minishake256::<DEFAULT_DOMAIN_SEPARATOR, 32, 32>(counting_bytes()),
        decode_hex(
            "0447caa4b0f3a039596e7a5fe3baa28707b43425153a06f07152dbf36bfab935",
        ),
    );
    assert_eq(
        minishake256::<DEFAULT_DOMAIN_SEPARATOR, 200, 48>(counting_bytes()),
        decode_hex(
            "cff880d4a3079979724c7a109061dc27099abcc28f9b4b016ab2ab0e77f4b71dca741b22a5d28a3393ff6df6e7047884",
        ),
    );
    assert_eq(
        minishake256::<11_u8, 32, 32>(counting_bytes()),
        decode_hex(
            "a15deded817926f9c857f6b22210393bb4392adefd424ca2d03f567817303954",
        ),
    );
}

#[test]
fn unnamed_capacities_match_the_byte_sponge() {
    let message: [u8; 100] = counting_bytes();
    // Safety: the byte sponge is the expected value of a test.
    let (expected_at_rate_99, expected_at_rate_72): ([u8; 32], [u8; 32]) = unsafe {
        (byte_sponge(message, DEFAULT_DOMAIN_SEPARATOR, 99), byte_sponge(message, DEFAULT_DOMAIN_SEPARATOR, 72))
    };
    assert_eq(minishake::<8, DEFAULT_DOMAIN_SEPARATOR, _, _>(message), expected_at_rate_99);
    assert_eq(minishake::<224, DEFAULT_DOMAIN_SEPARATOR, _, _>(message), expected_at_rate_72);
}

#[test]
fn longer_output_starts_with_the_shorter_output() {
    let message: [u8; 10] = counting_bytes();
    let short: [u8; 20] = minishake256::<DEFAULT_DOMAIN_SEPARATOR, _, _>(message);
    let long: [u8; 80] = minishake256::<DEFAULT_DOMAIN_SEPARATOR, _, _>(message);
    for position in 0..short.len() {
        assert_eq(short[position], long[position]);
    }
}

#[test(should_fail_with = "capacity must be a multiple of 8 bits")]
fn capacity_that_splits_a_byte_is_rejected() {
    let _: [u8; 32] = minishake::<252, DEFAULT_DOMAIN_SEPARATOR, _, _>([]);
}

#[test(should_fail_with = "capacity must not exceed 512 bits")]
fn capacity_above_the_maximum_is_rejected() {
    let _: [u8; 32] = minishake::<520, DEFAULT_DOMAIN_SEPARATOR, _, _>([]);
}
