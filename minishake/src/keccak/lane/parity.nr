use crate::keccak::lane::chi::ChiLane;
use crate::keccak::lane::digits::base::{
    CHI_BASE_POWERS, MAX_PARITY_ADDEND_COUNT, PARITY_BASE_POWERS, PARITY_DIGIT_BASE,
};
use crate::keccak::lane::digits::chunk_layout::{MAX_PARITY_CHUNK_COUNT, MIN_PARITY_CHUNK_COUNT, PARITY_CHUNK_LAYOUTS};
use crate::keccak::lane::digits::chunks::parity_chunks;
use crate::keccak::lane::digits::lookup_tables::{byte_in_parity_base, parity_in_chi_base, parity_in_parity_base};
use crate::keccak::parameters::{BITS_PER_BYTE, LANE_BIT_LEN, LANE_BYTE_LEN};

pub struct ParityLane {
    pub(crate) packed: Field,
}

pub struct ParitySum {
    pub(crate) packed: Field,
}

pub struct RotatedParity {
    pub unrotated: ParityLane,
    pub rotated: ParityLane,
}

struct RotatedDigits {
    unrotated: Field,
    rotated: Field,
}

impl ParityLane {
    pub fn xor(self, other: Self) -> Self {
        ParitySum::of([self, other]).parity()
    }

    pub fn to_le_bytes(self) -> [u8; LANE_BYTE_LEN] {
        // Safety: the next assertion binds the bytes, because each byte has a different packed form.
        let bytes = unsafe { self.byte_hints() };
        assert_eq(ParityLane::from_le_bytes(bytes).packed - self.packed, 0, "lane has a digit that is not a bit");

        bytes
    }

    pub fn from_le_bytes(bytes: [u8; LANE_BYTE_LEN]) -> Self {
        let mut packed = 0;
        for byte_index in 0..LANE_BYTE_LEN {
            packed += byte_in_parity_base(bytes[byte_index]) * PARITY_BASE_POWERS[byte_index * BITS_PER_BYTE];
        }

        ParityLane { packed }
    }

    unconstrained fn byte_hints(self) -> [u8; LANE_BYTE_LEN] {
        let mut remaining_digits = self.packed as u128;
        let mut bytes = [0; LANE_BYTE_LEN];
        for bit_position in 0..LANE_BIT_LEN {
            let bit = (remaining_digits % PARITY_DIGIT_BASE as u128) as u8 & 1;
            bytes[bit_position / BITS_PER_BYTE] |= bit << (bit_position % BITS_PER_BYTE) as u8;
            remaining_digits /= PARITY_DIGIT_BASE as u128;
        }

        bytes
    }

    pub fn zero() -> Self {
        ParityLane { packed: 0 }
    }
}

impl ParitySum {
    pub fn parity(self) -> ParityLane {
        self.parity_with_rotation(0).unrotated
    }

    pub fn parity_with_rotation(self, rotation: u32) -> RotatedParity {
        let digits = self.map_chunks(rotation, parity_in_parity_base, PARITY_BASE_POWERS);
        RotatedParity {
            unrotated: ParityLane { packed: digits.unrotated },
            rotated: ParityLane { packed: digits.rotated },
        }
    }

    pub fn rotated_parity_in_chi_base(self, rotation: u32) -> ChiLane {
        ChiLane { packed: self.map_chunks(rotation, parity_in_chi_base, CHI_BASE_POWERS).rotated }
    }

    fn map_chunks(
        self,
        rotation: u32,
        lookup: fn(u32, u32) -> Field,
        output_powers: [Field; LANE_BIT_LEN],
    ) -> RotatedDigits {
        if PARITY_CHUNK_LAYOUTS[rotation].chunk_count == MIN_PARITY_CHUNK_COUNT {
            self.map_exact_chunks::<MIN_PARITY_CHUNK_COUNT>(rotation, lookup, output_powers)
        } else {
            self.map_exact_chunks::<MAX_PARITY_CHUNK_COUNT>(rotation, lookup, output_powers)
        }
    }

    fn map_exact_chunks<let CHUNK_COUNT: u32>(
        self,
        rotation: u32,
        lookup: fn(u32, u32) -> Field,
        output_powers: [Field; LANE_BIT_LEN],
    ) -> RotatedDigits {
        let layout = PARITY_CHUNK_LAYOUTS[rotation];
        let chunks: [u32; CHUNK_COUNT] = parity_chunks(self.packed, rotation);
        let mut unrotated = 0;
        let mut rotated = 0;
        for chunk_index in 0..CHUNK_COUNT {
            let offset = layout.offsets[chunk_index];
            let output = lookup(chunks[chunk_index], layout.lens[chunk_index]);
            unrotated += output * output_powers[offset];
            rotated += output * output_powers[(offset + rotation) % LANE_BIT_LEN];
        }

        RotatedDigits { unrotated, rotated }
    }

    pub fn of<let ADDEND_COUNT: u32>(addends: [ParityLane; ADDEND_COUNT]) -> Self {
        std::static_assert(
            ADDEND_COUNT <= MAX_PARITY_ADDEND_COUNT,
            "a digit cannot hold this many addends",
        );
        let mut packed = 0;
        for addend in addends {
            packed += addend.packed;
        }

        ParitySum { packed }
    }
}
