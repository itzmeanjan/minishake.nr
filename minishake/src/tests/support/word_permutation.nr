use crate::keccak::parameters::{
    LANE_COUNT, lane_index, LANES_PER_PLANE, PI_SOURCE_LANES, PLANE_COUNT, ROTATION_OFFSETS, ROUND_CONSTANTS,
};
use crate::tests::support::words::rotate_left;

pub unconstrained fn permute_words(state: [u32; LANE_COUNT]) -> [u32; LANE_COUNT] {
    let mut round_state = state;
    for round_constant in ROUND_CONSTANTS {
        let mut column_parities = [0; LANES_PER_PLANE];
        for position in 0..LANE_COUNT {
            column_parities[position % LANES_PER_PLANE] ^= round_state[position];
        }

        let mut rotated = [0; LANE_COUNT];
        for position in 0..LANE_COUNT {
            let source = PI_SOURCE_LANES[position];
            let column = source % LANES_PER_PLANE;
            let theta_effect = column_parities[(column + LANES_PER_PLANE - 1) % LANES_PER_PLANE]
                ^ rotate_left(column_parities[(column + 1) % LANES_PER_PLANE], 1);
            rotated[position] = rotate_left(round_state[source] ^ theta_effect, ROTATION_OFFSETS[source]);
        }

        for plane in 0..PLANE_COUNT {
            for column in 0..LANES_PER_PLANE {
                let next = rotated[lane_index((column + 1) % LANES_PER_PLANE, plane)];
                let second_next = rotated[lane_index((column + 2) % LANES_PER_PLANE, plane)];
                let position = lane_index(column, plane);
                round_state[position] = rotated[position] ^ (!next & second_next);
            }
        }
        round_state[0] ^= round_constant;
    }

    round_state
}
