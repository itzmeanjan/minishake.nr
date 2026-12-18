from pathlib import Path

REPOSITORY_DIRECTORY = Path(__file__).resolve().parent.parent
KATS_DIRECTORY = REPOSITORY_DIRECTORY / "kats"
NOIR_SOURCE_DIRECTORY = REPOSITORY_DIRECTORY / "known_answer_tests" / "src"
FUNCTION_NAMES = ("minishake128", "minishake256")

NOIR_HEADER = """use crate::hex::{{decode_hex, HEX_DIGITS_PER_BYTE}};
use minishake::{function_name};

"""
NOIR_TEST = """#[test]
fn count_{count}() {{
    assert_known_answer::<{domain_separator}_u8, {message_len}, {digest_len}>("{message}", "{digest}");
}}

"""
NOIR_ASSERTION = """fn assert_known_answer<let DOMAIN_SEPARATOR: u8, let MESSAGE_LEN: u32, let DIGEST_LEN: u32>(
    message: str<MESSAGE_LEN * HEX_DIGITS_PER_BYTE>,
    digest: str<DIGEST_LEN * HEX_DIGITS_PER_BYTE>,
) {{
    let message: [u8; MESSAGE_LEN] = decode_hex(message);
    let expected: [u8; DIGEST_LEN] = decode_hex(digest);
    assert_eq({function_name}::<DOMAIN_SEPARATOR, _, _>(message), expected);
}}
"""


def write_noir_tests() -> None:
    for function_name in FUNCTION_NAMES:
        known_answers = (KATS_DIRECTORY / f"{function_name}.kat").read_text()
        tests = [noir_test(entry) for entry in known_answers.strip().split("\n\n")]
        source = NOIR_HEADER.format(function_name=function_name) + "".join(tests) + NOIR_ASSERTION.format(function_name=function_name)
        (NOIR_SOURCE_DIRECTORY / f"{function_name}.nr").write_text(source)


def noir_test(entry: str) -> str:
    fields = dict(line.split(" =", 1) for line in entry.splitlines())
    message = bytes.fromhex(fields["Msg"])
    digest = bytes.fromhex(fields["MD"])
    return NOIR_TEST.format(
        count=int(fields["Count"]),
        domain_separator=int(fields["D"], 16),
        message_len=len(message),
        digest_len=len(digest),
        message=message.hex(),
        digest=digest.hex(),
    )


if __name__ == "__main__":
    write_noir_tests()
