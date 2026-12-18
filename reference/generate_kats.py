from pathlib import Path

from minishake import DEFAULT_DOMAIN_SEPARATOR, minishake128, minishake256

KATS_DIRECTORY = Path(__file__).resolve().parent.parent / "kats"
MAX_MESSAGE_LEN = 136
DIGEST_LEN = 137


def write_known_answers() -> None:
    for function in (minishake128, minishake256):
        entries = []
        for message_len in range(MAX_MESSAGE_LEN + 1):
            message = bytes(range(message_len))
            digest = function(message, DIGEST_LEN, DEFAULT_DOMAIN_SEPARATOR)
            entries.append(format_entry(message_len + 1, DEFAULT_DOMAIN_SEPARATOR, message, digest))
        (KATS_DIRECTORY / f"{function.__name__}.kat").write_text("".join(entries))


def format_entry(count: int, domain_separator: int, message: bytes, digest: bytes) -> str:
    return f"Count = {count}\nD = {domain_separator:02X}\nMsg = {message.hex().upper()}\nMD = {digest.hex().upper()}\n\n"


if __name__ == "__main__":
    write_known_answers()
