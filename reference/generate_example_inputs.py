from pathlib import Path

from minishake import minishake128, minishake256

EXAMPLES_DIRECTORY = Path(__file__).resolve().parent.parent / "examples"
MESSAGE_LENS = (64, 128)
DIGEST_LEN = 32


def write_example_inputs() -> None:
    for function in (minishake128, minishake256):
        for message_len in MESSAGE_LENS:
            message = bytes(range(message_len))
            digest = function(message, DIGEST_LEN)
            example_directory = EXAMPLES_DIRECTORY / f"{function.__name__}_{message_len}_bytes"
            (example_directory / "Prover.toml").write_text(f"message = {list(message)}\ndigest = {list(digest)}\n")


if __name__ == "__main__":
    write_example_inputs()
