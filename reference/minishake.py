from pathlib import Path

BITS_PER_BYTE = 8
BYTE_VALUE_COUNT = 1 << BITS_PER_BYTE

PLANE_COUNT = 5
LANES_PER_PLANE = 5
LANE_COUNT = PLANE_COUNT * LANES_PER_PLANE
LANE_BIT_LEN = 32
LANE_BYTE_LEN = LANE_BIT_LEN // BITS_PER_BYTE
LANE_MASK = (1 << LANE_BIT_LEN) - 1
STATE_BYTE_LEN = LANE_COUNT * LANE_BYTE_LEN

THETA_ROTATION = 1
ROTATION_OFFSETS = (0, 1, 30, 28, 27, 4, 12, 6, 23, 20, 3, 10, 11, 25, 7, 9, 13, 15, 21, 8, 18, 2, 29, 24, 14)
PI_SOURCE_LANES = (0, 6, 12, 18, 24, 3, 9, 10, 16, 22, 1, 7, 13, 19, 20, 4, 5, 11, 17, 23, 2, 8, 14, 15, 21)
ROUND_CONSTANTS = (
    0x80008009, 0x8000000A, 0x8000808B, 0x0000008B, 0x00008089, 0x00008003,
    0x00008002, 0x00000080, 0x0000800A, 0x8000000A, 0x80008081, 0x00008080,
)

MINISHAKE128_CAPACITY = 256
MINISHAKE256_CAPACITY = 512
FINAL_PADDING_BIT = 0x80
DEFAULT_DOMAIN_SEPARATOR = 0x01
DOMAIN_SEPARATORS = range(0x01, FINAL_PADDING_BIT)

EXAMPLES_DIRECTORY = Path(__file__).resolve().parent.parent / "examples"
EXAMPLE_MESSAGE_LENS = (64, 128)
EXAMPLE_DIGEST_LEN = 32


def rotate_left(lane: int, rotation: int) -> int:
    return ((lane << rotation) | (lane >> (LANE_BIT_LEN - rotation))) & LANE_MASK


def theta(lanes: list[int]) -> list[int]:
    parities = [0] * LANES_PER_PLANE
    for position, lane in enumerate(lanes):
        parities[position % LANES_PER_PLANE] ^= lane
    return [
        lane
        ^ parities[(position - 1) % LANES_PER_PLANE]
        ^ rotate_left(parities[(position + 1) % LANES_PER_PLANE], THETA_ROTATION)
        for position, lane in enumerate(lanes)
    ]


def rho_pi(lanes: list[int]) -> list[int]:
    return [rotate_left(lanes[source], ROTATION_OFFSETS[source]) for source in PI_SOURCE_LANES]


def chi(lanes: list[int]) -> list[int]:
    mixed_lanes = []
    for plane_start in range(0, LANE_COUNT, LANES_PER_PLANE):
        plane = lanes[plane_start : plane_start + LANES_PER_PLANE]
        for column, lane in enumerate(plane):
            next_lane = plane[(column + 1) % LANES_PER_PLANE]
            second_next_lane = plane[(column + 2) % LANES_PER_PLANE]
            mixed_lanes.append(lane ^ (~next_lane & second_next_lane))
    return mixed_lanes


def permute(state: list[int]) -> list[int]:
    for round_constant in ROUND_CONSTANTS:
        state = chi(rho_pi(theta(state)))
        state[0] ^= round_constant
    return state


def words_from_bytes(data: bytes) -> list[int]:
    return [int.from_bytes(data[start : start + LANE_BYTE_LEN], "little") for start in range(0, len(data), LANE_BYTE_LEN)]


def bytes_from_words(words: list[int]) -> bytes:
    return b"".join(word.to_bytes(LANE_BYTE_LEN, "little") for word in words)


def pad(message: bytes, domain_separator: int, rate: int) -> bytes:
    padded = bytearray(message) + bytes([domain_separator])
    padded += bytes(-len(padded) % rate)
    padded[-1] ^= FINAL_PADDING_BIT
    return bytes(padded)


def minishake(message: bytes, domain_separator: int, capacity: int, output_len: int) -> bytes:
    if domain_separator not in DOMAIN_SEPARATORS:
        raise ValueError("domain separator must be in the range 0x01 to 0x7f")

    rate = STATE_BYTE_LEN - capacity // BITS_PER_BYTE
    rate_word_count = rate // LANE_BYTE_LEN
    message_words = words_from_bytes(pad(message, domain_separator, rate))

    state = [0] * LANE_COUNT
    for block_start in range(0, len(message_words), rate_word_count):
        for position in range(rate_word_count):
            state[position] ^= message_words[block_start + position]
        state = permute(state)

    output_words = state[:rate_word_count]
    while len(output_words) * LANE_BYTE_LEN < output_len:
        state = permute(state)
        output_words += state[:rate_word_count]
    return bytes_from_words(output_words)[:output_len]


def minishake128(message: bytes, output_len: int, domain_separator: int = DEFAULT_DOMAIN_SEPARATOR) -> bytes:
    return minishake(message, domain_separator, MINISHAKE128_CAPACITY, output_len)


def minishake256(message: bytes, output_len: int, domain_separator: int = DEFAULT_DOMAIN_SEPARATOR) -> bytes:
    return minishake(message, domain_separator, MINISHAKE256_CAPACITY, output_len)


def write_example_inputs() -> None:
    for function in (minishake128, minishake256):
        for message_len in EXAMPLE_MESSAGE_LENS:
            message = bytes(position % BYTE_VALUE_COUNT for position in range(message_len))
            digest = function(message, EXAMPLE_DIGEST_LEN)
            example_directory = EXAMPLES_DIRECTORY / f"{function.__name__}_{message_len}_bytes"
            (example_directory / "Prover.toml").write_text(f"message = {list(message)}\ndigest = {list(digest)}\n")
            print(f"{function.__name__} {message_len} {digest.hex()}")


if __name__ == "__main__":
    write_example_inputs()
