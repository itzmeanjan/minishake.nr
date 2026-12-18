pub global BITS_PER_BYTE: u32 = 8;

global STATE_BIT_LEN: u32 = 800;
pub global STATE_BYTE_LEN: u32 = STATE_BIT_LEN / BITS_PER_BYTE;
pub global PLANE_COUNT: u32 = 5;
pub global LANES_PER_PLANE: u32 = 5;
pub global LANE_COUNT: u32 = PLANE_COUNT * LANES_PER_PLANE;
pub global LANE_BIT_LEN: u32 = STATE_BIT_LEN / LANE_COUNT;
pub global LANE_BYTE_LEN: u32 = LANE_BIT_LEN / BITS_PER_BYTE;
global LANE_BIT_LEN_LOG2: u32 = exact_log2(LANE_BIT_LEN);

pub global ROUND_COUNT: u32 = 12;
global SINGLE_BIT_LANE_ROUND_COUNT: u32 = 12;
global ROUNDS_PER_LANE_LEN_DOUBLING: u32 = 2;
global NOMINAL_ROUND_COUNT: u32 = SINGLE_BIT_LANE_ROUND_COUNT + ROUNDS_PER_LANE_LEN_DOUBLING * LANE_BIT_LEN_LOG2;
global FIRST_ROUND_INDEX: u32 = NOMINAL_ROUND_COUNT - ROUND_COUNT;

global PI_COLUMN_COEFFICIENT: u32 = 2;
global PI_PLANE_COEFFICIENT: u32 = 3;

global LFSR_BIT_LEN: u32 = 8;
global LFSR_FEEDBACK_TAPS: [u32; 4] = [0, 4, 5, 6];
global LFSR_INITIAL_STATE: [bool; LFSR_BIT_LEN] = [true, false, false, false, false, false, false, false];
global LFSR_STEPS_PER_ROUND: u32 = 7;

pub global ROTATION_OFFSETS: [u32; LANE_COUNT] = rotation_offsets();
pub global PI_SOURCE_LANES: [u32; LANE_COUNT] = pi_source_lanes();
pub global ROUND_CONSTANTS: [u32; ROUND_COUNT] = round_constants();

fn exact_log2(value: u32) -> u32 {
    let mut exponent = 0;
    let mut power = 1;
    for _ in 0..value {
        if power < value {
            power *= 2;
            exponent += 1;
        }
    }
    assert_eq(power, value);

    exponent
}

pub fn lane_index(column: u32, plane: u32) -> u32 {
    plane * LANES_PER_PLANE + column
}

fn pi_destination(column: u32, plane: u32) -> (u32, u32) {
    (plane, (PI_COLUMN_COEFFICIENT * column + PI_PLANE_COEFFICIENT * plane) % PLANE_COUNT)
}

fn rotation_offsets() -> [u32; LANE_COUNT] {
    let mut offsets = [0; LANE_COUNT];
    let mut position = (1, 0);
    let mut triangular_number = 0;
    for step in 1..LANE_COUNT {
        triangular_number += step;
        offsets[lane_index(position.0, position.1)] = triangular_number % LANE_BIT_LEN;
        position = pi_destination(position.0, position.1);
    }

    offsets
}

fn pi_source_lanes() -> [u32; LANE_COUNT] {
    let mut sources = [0; LANE_COUNT];
    for plane in 0..PLANE_COUNT {
        for column in 0..LANES_PER_PLANE {
            let destination = pi_destination(column, plane);
            sources[lane_index(destination.0, destination.1)] = lane_index(column, plane);
        }
    }

    sources
}

fn lfsr_step(state: [bool; LFSR_BIT_LEN]) -> [bool; LFSR_BIT_LEN] {
    let feedback = state[LFSR_BIT_LEN - 1];
    let mut next_state = [false; LFSR_BIT_LEN];
    for position in 1..LFSR_BIT_LEN {
        next_state[position] = state[position - 1];
    }
    for tap in LFSR_FEEDBACK_TAPS {
        next_state[tap] ^= feedback;
    }

    next_state
}

fn round_constants() -> [u32; ROUND_COUNT] {
    let mut constants = [0; ROUND_COUNT];
    let mut lfsr_state = LFSR_INITIAL_STATE;
    for round_index in 0..NOMINAL_ROUND_COUNT {
        for step in 0..LFSR_STEPS_PER_ROUND {
            if (round_index >= FIRST_ROUND_INDEX) & (step <= LANE_BIT_LEN_LOG2) & lfsr_state[0] {
                let bit_position = (1 << step) - 1;
                constants[round_index - FIRST_ROUND_INDEX] |= 1 << bit_position;
            }
            lfsr_state = lfsr_step(lfsr_state);
        }
    }

    constants
}
