import hashlib
from pathlib import Path

PLANE_COUNT = 5
LANES_PER_PLANE = 5
LANE_COUNT = PLANE_COUNT * LANES_PER_PLANE
BITS_PER_BYTE = 8
BYTE_VALUE_COUNT = 1 << BITS_PER_BYTE
FINAL_PADDING_BIT = 1 << (BITS_PER_BYTE - 1)

SINGLE_BIT_LANE_ROUND_COUNT = 12
ROUNDS_PER_LANE_LEN_DOUBLING = 2
THETA_ROTATION = 1
PI_COLUMN_COEFFICIENT = 2
PI_PLANE_COEFFICIENT = 3

LFSR_BIT_LEN = 8
LFSR_TOP_BIT = 1 << (LFSR_BIT_LEN - 1)
LFSR_FEEDBACK_TAPS = (0, 4, 5, 6)
LFSR_FEEDBACK = (1 << LFSR_BIT_LEN) | sum(1 << tap for tap in LFSR_FEEDBACK_TAPS)
LFSR_STEPS_PER_ROUND = 7

SHAKE_LANE_BIT_LEN = 64
SHAKE_ROUND_COUNT = 24
SHAKE_DOMAIN_SEPARATOR = 0x1F
SHAKE_REFERENCES = {256: hashlib.shake_128, 512: hashlib.shake_256}
SHAKE_CHECK_MESSAGE_LENS = range(0, 400, 7)
SHAKE_CHECK_OUTPUT_LEN = 200

MINISHAKE_LANE_BIT_LEN = 32
MINISHAKE_ROUND_COUNT = 12
MINISHAKE128_CAPACITY = 256
MINISHAKE256_CAPACITY = 512
DEFAULT_DOMAIN_SEPARATOR = 0x01
DOMAIN_SEPARATORS = range(0x01, FINAL_PADDING_BIT)

EXAMPLES_DIRECTORY = Path(__file__).resolve().parent.parent / "examples"
EXAMPLE_MESSAGE_LENS = (64, 128)
EXAMPLE_DIGEST_LEN = 32


def rotate_left(lane, rotation, lane_bit_len):
    rotation %= lane_bit_len
    return ((lane << rotation) | (lane >> (lane_bit_len - rotation))) & ((1 << lane_bit_len) - 1)


def round_constants(lane_bit_len, round_count):
    lane_len_log2 = lane_bit_len.bit_length() - 1
    nominal_round_count = SINGLE_BIT_LANE_ROUND_COUNT + ROUNDS_PER_LANE_LEN_DOUBLING * lane_len_log2
    lfsr_state = 1
    constants = []
    for _ in range(nominal_round_count):
        constant = 0
        for step in range(LFSR_STEPS_PER_ROUND):
            if lfsr_state & 1 and step <= lane_len_log2:
                constant |= 1 << ((1 << step) - 1)
            lfsr_state = (lfsr_state << 1) ^ (LFSR_FEEDBACK if lfsr_state & LFSR_TOP_BIT else 0)
        constants.append(constant)
    return constants[nominal_round_count - round_count :]


def keccak_p(lanes, lane_bit_len, round_count):
    lane_mask = (1 << lane_bit_len) - 1
    for round_constant in round_constants(lane_bit_len, round_count):
        parities = [0] * LANES_PER_PLANE
        for position, lane in enumerate(lanes):
            parities[position % LANES_PER_PLANE] ^= lane
        lanes = [
            lane
            ^ parities[(position - 1) % LANES_PER_PLANE]
            ^ rotate_left(parities[(position + 1) % LANES_PER_PLANE], THETA_ROTATION, lane_bit_len)
            for position, lane in enumerate(lanes)
        ]

        column, plane = 1, 0
        moving_lane = lanes[column]
        for step in range(1, LANE_COUNT):
            column, plane = plane, (PI_COLUMN_COEFFICIENT * column + PI_PLANE_COEFFICIENT * plane) % PLANE_COUNT
            position = plane * LANES_PER_PLANE + column
            rotated_lane = rotate_left(moving_lane, step * (step + 1) // 2, lane_bit_len)
            moving_lane, lanes[position] = lanes[position], rotated_lane

        mixed_lanes = []
        for plane in range(PLANE_COUNT):
            row = lanes[plane * LANES_PER_PLANE : (plane + 1) * LANES_PER_PLANE]
            for column in range(LANES_PER_PLANE):
                next_lane = row[(column + 1) % LANES_PER_PLANE]
                second_next_lane = row[(column + 2) % LANES_PER_PLANE]
                mixed_lanes.append(row[column] ^ (~next_lane & lane_mask & second_next_lane))
        lanes = mixed_lanes
        lanes[0] ^= round_constant
    return lanes


def permute_bytes(state, lane_bit_len, round_count):
    lane_byte_len = lane_bit_len // BITS_PER_BYTE
    lanes = [int.from_bytes(state[start : start + lane_byte_len], "little") for start in range(0, len(state), lane_byte_len)]
    return bytearray(b"".join(lane.to_bytes(lane_byte_len, "little") for lane in keccak_p(lanes, lane_bit_len, round_count)))


def sponge(message, domain_separator, capacity, output_len, lane_bit_len, round_count):
    state = bytearray(LANE_COUNT * lane_bit_len // BITS_PER_BYTE)
    rate = len(state) - capacity // BITS_PER_BYTE
    padded = bytearray(message) + bytes([domain_separator])
    padded += bytes(-len(padded) % rate)
    padded[-1] ^= FINAL_PADDING_BIT
    for block_start in range(0, len(padded), rate):
        for position in range(rate):
            state[position] ^= padded[block_start + position]
        state = permute_bytes(state, lane_bit_len, round_count)

    output = bytes(state[:rate])
    while len(output) < output_len:
        state = permute_bytes(state, lane_bit_len, round_count)
        output += bytes(state[:rate])
    return output[:output_len]


def minishake(message, domain_separator, capacity, output_len):
    if domain_separator not in DOMAIN_SEPARATORS:
        raise ValueError("domain separator must be in the range 0x01 to 0x7f")
    return sponge(message, domain_separator, capacity, output_len, MINISHAKE_LANE_BIT_LEN, MINISHAKE_ROUND_COUNT)


def minishake128(message, output_len, domain_separator=DEFAULT_DOMAIN_SEPARATOR):
    return minishake(message, domain_separator, MINISHAKE128_CAPACITY, output_len)


def minishake256(message, output_len, domain_separator=DEFAULT_DOMAIN_SEPARATOR):
    return minishake(message, domain_separator, MINISHAKE256_CAPACITY, output_len)


def check_sponge_against_hashlib():
    for capacity, reference in SHAKE_REFERENCES.items():
        for message_len in SHAKE_CHECK_MESSAGE_LENS:
            message = counting_bytes(message_len)
            output = sponge(message, SHAKE_DOMAIN_SEPARATOR, capacity, SHAKE_CHECK_OUTPUT_LEN, SHAKE_LANE_BIT_LEN, SHAKE_ROUND_COUNT)
            if output != reference(message).digest(SHAKE_CHECK_OUTPUT_LEN):
                raise SystemExit(f"sponge with capacity {capacity} does not match hashlib for {message_len} bytes")


def counting_bytes(length):
    return bytes(position % BYTE_VALUE_COUNT for position in range(length))


def write_example_inputs():
    for function in (minishake128, minishake256):
        for message_len in EXAMPLE_MESSAGE_LENS:
            message = counting_bytes(message_len)
            digest = function(message, EXAMPLE_DIGEST_LEN)
            example_directory = EXAMPLES_DIRECTORY / f"{function.__name__}_{message_len}_bytes"
            (example_directory / "Prover.toml").write_text(f"message = {list(message)}\ndigest = {list(digest)}\n")
            print(f"{function.__name__} {message_len} {digest.hex()}")


if __name__ == "__main__":
    check_sponge_against_hashlib()
    write_example_inputs()
