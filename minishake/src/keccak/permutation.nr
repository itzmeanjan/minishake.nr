use crate::keccak::lane::chi::ChiLane;
use crate::keccak::lane::parity::{ParityLane, ParitySum, RotatedParity};
use crate::keccak::parameters::{
    LANE_COUNT, lane_index, LANES_PER_PLANE, PI_SOURCE_LANES, ROTATION_OFFSETS, ROUND_CONSTANTS, ROUND_COUNT,
};

global THETA_ROTATION: u32 = 1;
global CHI_INPUT_LANE_COUNT: u32 = 3;
global LAST_ROUND: u32 = ROUND_COUNT - 1;

pub fn permute<let OUTPUT_LANE_COUNT: u32>(state: [ParityLane; LANE_COUNT]) -> [ParityLane; OUTPUT_LANE_COUNT] {
    let mut round_state = state;
    for round in 0..LAST_ROUND {
        round_state = apply_round(round_state, ROUND_CONSTANTS[round]);
    }

    apply_round(round_state, ROUND_CONSTANTS[LAST_ROUND])
}

fn apply_round<let OUTPUT_LANE_COUNT: u32>(
    state: [ParityLane; LANE_COUNT],
    round_constant: u32,
) -> [ParityLane; OUTPUT_LANE_COUNT] {
    chi_iota(rho_pi::<OUTPUT_LANE_COUNT>(theta(state)), round_constant)
}

fn theta(state: [ParityLane; LANE_COUNT]) -> [ParitySum; LANE_COUNT] {
    let mut column_parities =
        [RotatedParity { unrotated: ParityLane::zero(), rotated: ParityLane::zero() }; LANES_PER_PLANE];
    for column in 0..LANES_PER_PLANE {
        column_parities[column] = column_parity(state, column);
    }

    let mut sums = [ParitySum::of([]); LANE_COUNT];
    for position in 0..LANE_COUNT {
        let column = position % LANES_PER_PLANE;
        let previous_column = (column + LANES_PER_PLANE - 1) % LANES_PER_PLANE;
        let next_column = (column + 1) % LANES_PER_PLANE;
        sums[position] = ParitySum::of([
            state[position],
            column_parities[previous_column].unrotated,
            column_parities[next_column].rotated,
        ]);
    }

    sums
}

fn rho_pi<let OUTPUT_LANE_COUNT: u32>(sums: [ParitySum; LANE_COUNT]) -> [ChiLane; LANE_COUNT] {
    let mut lanes = [ChiLane::zero(); LANE_COUNT];
    for position in 0..LANE_COUNT {
        if is_chi_input(position, OUTPUT_LANE_COUNT) {
            let source = PI_SOURCE_LANES[position];
            lanes[position] = sums[source].rotated_parity_in_chi_base(ROTATION_OFFSETS[source]);
        }
    }

    lanes
}

fn chi_iota<let OUTPUT_LANE_COUNT: u32>(
    lanes: [ChiLane; LANE_COUNT],
    round_constant: u32,
) -> [ParityLane; OUTPUT_LANE_COUNT] {
    let mut state = [ParityLane::zero(); OUTPUT_LANE_COUNT];
    for position in 0..OUTPUT_LANE_COUNT {
        let next = lanes[chi_input_position(position, 1)];
        let second_next = lanes[chi_input_position(position, 2)];
        state[position] = if position == 0 {
            lanes[position].chi_then_xor_constant(next, second_next, round_constant)
        } else {
            lanes[position].chi(next, second_next)
        };
    }

    state
}

fn is_chi_input(position: u32, output_lane_count: u32) -> bool {
    let mut is_input = false;
    for output_position in 0..output_lane_count {
        for distance in 0..CHI_INPUT_LANE_COUNT {
            is_input |= chi_input_position(output_position, distance) == position;
        }
    }

    is_input
}

fn column_parity(state: [ParityLane; LANE_COUNT], column: u32) -> RotatedParity {
    let first_three_planes_parity = ParitySum::of([
        state[lane_index(column, 0)],
        state[lane_index(column, 1)],
        state[lane_index(column, 2)],
    ])
        .parity();

    ParitySum::of(
        [first_three_planes_parity, state[lane_index(column, 3)], state[lane_index(column, 4)]],
    )
        .parity_with_rotation(THETA_ROTATION)
}

fn chi_input_position(output_position: u32, distance: u32) -> u32 {
    let column = output_position % LANES_PER_PLANE;
    let plane = output_position / LANES_PER_PLANE;

    lane_index((column + distance) % LANES_PER_PLANE, plane)
}
