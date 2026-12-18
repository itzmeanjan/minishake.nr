# minishake.nr

This repository contains a [Noir] library for MiniSHAKE.
The library is optimized for having a low number of R1CS constraints in [ProveKit] proving backend.

MiniSHAKE is a family of extendable output functions (XOFs), specified in the [MiniSHAKE paper].
MiniSHAKE uses the Keccak-p[800] permutation with 12 rounds.
For a short message, MiniSHAKE needs fewer Boolean operations than SHAKE, standardized as part of the [FIPS 202].

The library exposes two functions:

| Function | Capacity | Claimed security | Block size | Recommended minimum output size |
| --- | ---: | ---: | ---: | ---: |
| `minishake128` | 256 bits | 128 bits | 68 bytes | 32 bytes |
| `minishake256` | 512 bits | 256 bits | 36 bytes | 64 bytes |

The claimed security is the maximum security strength against all attacks.
For an output of `n` bits, the collision resistance is at most `n/2` bits.
With the recommended minimum output size, the claimed collision resistance is equal to the claimed security.

## Usage

Add the library to the `Nargo.toml` file of your package:

```toml
[dependencies]
minishake = { git = "https://github.com/itzmeanjan/minishake.nr", tag = "main", directory = "minishake" }
```

The example circuit below checks that `digest` is the MiniSHAKE128 output for `message`:

```rust
use minishake::{DEFAULT_DOMAIN_SEPARATOR, minishake128};

fn main(message: [u8; 64], digest: pub [u8; 32]) {
    assert_eq(minishake128::<DEFAULT_DOMAIN_SEPARATOR, _, _>(message), digest);
}
```

`minishake128` and `minishake256` have the same three generic parameters, in this order:

1. The domain separator.
2. The message length in bytes.
3. The output length in bytes.

In the example circuit, `_` tells the compiler to get a length from an array type.

### Domain separator

The domain separator is a `u8` value from `0x01` to `0x7f`.
A domain separator out of the range `0x01` to `0x7f` causes a compile error.
For the same message, two different domain separators give two unrelated outputs.

If your application uses MiniSHAKE for only one purpose, use `DEFAULT_DOMAIN_SEPARATOR`.
If your application uses MiniSHAKE for many purposes, use a different domain separator for each purpose.
The value of `DEFAULT_DOMAIN_SEPARATOR` is `0x01`.

Write a literal domain separator with the `u8` type, for example `0x0b_u8`.
A literal domain separator without a type causes a compile error.

### Incorrect compiler reports

`nargo` shows this incorrect report when you compile a circuit that uses the library:

```text
bug: Brillig function call isn't properly covered by a manual constraint
```

The report says that the circuit does not constrain the result of an unconstrained function.
The library constrains the result of each unconstrained function that it calls.
The report occurs because the default search distance of `nargo` is too short to find the constraints.

Without the `--deny-warnings` option, the report does not stop the compilation.
With the `--deny-warnings` option, the report stops the compilation.
To remove the report, compile with a longer search distance:

```bash
nargo compile --brillig-constraints-check-max-ancestor-distance 100000
```

## Cost

The directory `examples/` contains four example circuits.
Each example circuit checks that a public digest is the MiniSHAKE output for a private message.
The digest length in each example circuit is the recommended minimum output size.
The table shows the cost of each example circuit:

| Function | Message length | Digest length | Permutation calls | R1CS constraints | Witnesses |
| --- | ---: | ---: | ---: | ---: | ---: |
| `minishake128` | 64 bytes | 32 bytes | 1 | 17,108 | 31,333 |
| `minishake128` | 128 bytes | 32 bytes | 2 | 31,531 | 57,520 |
| `minishake256` | 64 bytes | 64 bytes | 3 | 45,461 | 82,639 |
| `minishake256` | 128 bytes | 64 bytes | 5 | 73,909 | 134,247 |

The constraint and witness counts are from `nargo` 1.0.0-beta.26 and `provekit-cli` 1.0.3.
To get the constraint and witness counts for your tool versions, run `make bench`.

## Development

| Command | Action |
| --- | --- |
| `make test` | Runs library tests |
| `make test-kats` | Runs known answer tests (KATs) |
| `make run-examples` | Runs examples |
| `make bench` | Shows constraint and witness counts |
| `make lint` | Lints code |
| `make format` | Formats code |
| `make check-format` | Checks format |
| `make generate-kats` | Generates KATs |
| `make generate-example-inputs` | Generates example inputs |
| `make clean` | Removes build artifacts |

### Reference implementation

The file `reference/minishake.py` is a reference implementation of MiniSHAKE in Python.
The reference implementation uses only the Python standard library.
The reference implementation accepts each capacity that is a multiple of 8 bits, up to 512 bits.

### Known answer tests

The file `kats/minishake128.kat` contains the KATs for `minishake128`.
The file `kats/minishake256.kat` contains the KATs for `minishake256`.
Each KAT file has one entry for each message length from 0 to 136 bytes.

Each entry in a KAT file has four fields:

- `Count` is the number of the entry.
- `D` is the domain separator.
- `Msg` is the message.
- `MD` is the MiniSHAKE output.

The package `known_answer_tests/` contains one Noir test for each entry in the KAT files.

`make generate-kats` writes the KAT files and the Noir tests for the KATs.
Do not edit the KAT files, because `make generate-kats` overwrites them.
Do not edit the Noir tests for the KATs, because `make generate-kats` overwrites them.
After you change the reference implementation, run `make generate-kats`.

## Limits

- The library has no security audit.
- The MiniSHAKE paper contains no test vectors.
- The reference implementation in this repository generates the KATs.
- The message length is fixed at compile time.
- The output length is fixed at compile time.
- The minimum output length is 1 byte.

## License

The library has the MIT license.

## References

- [FIPS 202]
- [MiniSHAKE paper]
- [Noir]
- [ProveKit]

[FIPS 202]: https://doi.org/10.6028/NIST.FIPS.202
[MiniSHAKE paper]: https://eprint.iacr.org/2026/2363
[Noir]: https://noir-lang.org
[ProveKit]: https://github.com/worldfnd/provekit
