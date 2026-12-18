# minishake.nr

This repository contains MiniSHAKE for [Noir](https://noir-lang.org), with few R1CS constraints in [ProveKit](https://github.com/worldfnd/provekit).

MiniSHAKE is a family of extendable output functions (XOFs) from the Keccak team.
It uses the Keccak-p[800, 12] permutation, which has half the width of the SHAKE permutation.
Thus, a hash of a short message needs fewer constraints.
The specification is in [this paper](https://eprint.iacr.org/2026/2363).

| Function | Capacity | Claimed security | Block size |
| --- | ---: | ---: | ---: |
| `minishake128` | 256 bits | 128 bits | 68 bytes |
| `minishake256` | 512 bits | 256 bits | 36 bytes |

## Usage

Add the library to your `Nargo.toml`:

```toml
[dependencies]
minishake = { git = "https://github.com/itzmeanjan/minishake.nr", tag = "main", directory = "minishake" }
```

Call the function with a byte array:

```rust
use minishake::{DEFAULT_DOMAIN_SEPARATOR, minishake128};

fn main(message: [u8; 64], digest: pub [u8; 32]) {
    assert_eq(minishake128::<DEFAULT_DOMAIN_SEPARATOR, _, _>(message), digest);
}
```

The generic parameters are the domain separator, the message length and the output length.
The compiler finds the two lengths from the types.

### Domain separator

The domain separator is a `u8` in the range `0x01` to `0x7f`.
The compiler rejects all other values.
Different domain separators give unrelated outputs for the same message.
If you need only one function, use `DEFAULT_DOMAIN_SEPARATOR`, which is `0x01`.
Write other values with their type, for example `0x0b_u8`.

### Compiler reports

`nargo` can report that a Brillig call "isn't properly covered by a manual constraint".
The library constrains each hint, but `nargo` looks back only 10 operations by default.
Increase this distance to remove the reports:

```bash
nargo compile --deny-warnings --brillig-constraints-check-max-ancestor-distance 100000
```

## Cost

Each example proves the knowledge of a message that has a public 32-byte digest.

| Example | Permutations | R1CS constraints | Witnesses |
| --- | ---: | ---: | ---: |
| `minishake128`, 64 bytes | 1 | 17,108 | 31,333 |
| `minishake128`, 128 bytes | 2 | 31,531 | 57,520 |
| `minishake256`, 64 bytes | 2 | 31,273 | 57,014 |
| `minishake256`, 128 bytes | 4 | 59,721 | 108,622 |

The tools were `nargo` 1.0.0-beta.26 and `provekit-cli` 1.0.3.
Run `make bench` to measure the counts again.

## Development

| Command | Function |
| --- | --- |
| `make test` | Runs library tests |
| `make test-kats` | Runs known answer tests (KATs) |
| `make run-examples` | Runs examples |
| `make bench` | Shows constraint and witness counts |
| `make lint` | Lints code |
| `make format` | Formats code |
| `make generate-kats` | Generates KATs |
| `make generate-example-inputs` | Generates example inputs |

### Reference implementation

`reference/minishake.py` is a reference implementation in Python.
It uses only the standard library, and it supports each capacity that the paper permits.

### Known answer tests

The directory `kats/` contains one file for each function.
The files have the format of the NIST lightweight cryptography competition, with one more field for the domain separator `D`.
Each file has 137 entries, for messages of 0 to 136 bytes.

The scripts in `reference/` write these files and the Noir tests in `known_answer_tests/`.
Do not edit the generated files, because `make generate-kats` overwrites them.
After you change a script in `reference/`, run `make generate-kats` and commit the result.
The CI workflow runs the KATs, but it does not generate them again.

## Limits

- Nobody has audited this library.
- The KATs come from the reference implementation in this repository, because the paper contains no test vectors.
- The message length and the output length are fixed at compile time.
- The output must have at least one byte.

## License

The license is MIT.
