# minishake.nr

This repository contains a [Noir] library for MiniSHAKE.
The library is optimized for having a low number of R1CS constraints in [ProveKit] proving backend.

MiniSHAKE is a family of extendable output functions (XOFs), specified in the [MiniSHAKE paper].
MiniSHAKE uses the 800-bit wide Keccak-p[800] permutation with 12 rounds.
For a short message, MiniSHAKE needs fewer Boolean operations than [SHAKE][FIPS 202] and [TurboSHAKE].

The library exposes two functions:

| Function | Capacity | Claimed security | Block size | Recommended minimum output size |
| --- | ---: | ---: | ---: | ---: |
| `minishake128` | 256 bits | 128 bits | 68 bytes | 32 bytes |
| `minishake256` | 512 bits | 256 bits | 36 bytes | 64 bytes |

The claimed security is the maximum security strength against all attacks.
For an output of `n` bits, the collision resistance is at most `n/2` bits.
With the recommended minimum output size, the claimed collision resistance is equal to the claimed security.

## Comparison

The tables compare the cost of one 2-to-1 hash with MiniSHAKE, SHAKE ([FIPS 202]) and [TurboSHAKE].
A lower number of constraints is better.
The R1CS constraint and witness counts are specific to [ProveKit].

This table shows the cost to hash the concatenation of two 32-byte digests into one 32-byte digest:

| Function | R1CS constraints | Witnesses | Constraints, relative to SHAKE128 |
| --- | ---: | ---: | ---: |
| SHAKE128 | 53,406 | 100,310 | 100% |
| TurboSHAKE128 | 28,506 | 53,467 | 53% |
| **MiniSHAKE128** | **17,107** | **31,332** | **32%** |

> [!TIP]
> MiniSHAKE128 has the lowest cost in the first table, because it has the smallest permutation state width.
> SHAKE128, TurboSHAKE128 and MiniSHAKE128 each need only one permutation call.

This table shows the cost to hash the concatenation of two 64-byte digests into one 64-byte digest:

| Function | R1CS constraints | Witnesses | Constraints, relative to SHAKE256 |
| --- | ---: | ---: | ---: |
| SHAKE256 | 54,028 | 101,407 | 100% |
| **TurboSHAKE256** | **29,184** | **54,650** | **54%** |
| MiniSHAKE256 | 73,893 | 134,231 | 137% |

> [!IMPORTANT]
> MiniSHAKE256 has the highest cost in the second table, because its small block size results in five permutation calls.
> SHAKE256 and TurboSHAKE256 each need only one permutation call.

> [!NOTE]
> The SHAKE and TurboSHAKE circuits use the same lookup method as this library.
> This repository does not contain the SHAKE and TurboSHAKE circuits.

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

In the example circuit, `_` instructs the compiler to infer the length from the array type.

### Domain separator

The domain separator is a `u8` value from `0x01` to `0x7f`.
A domain separator out of the range `0x01` to `0x7f` causes a compile error.
For the same message, two different domain separators give two unrelated outputs.

If your application uses MiniSHAKE for only one purpose, use `DEFAULT_DOMAIN_SEPARATOR`.
If your application uses MiniSHAKE for many purposes, use a different domain separator for each purpose.
The value of `DEFAULT_DOMAIN_SEPARATOR` is `0x01`.

## Prerequisites

To use the library in your package, you need only `nargo`.
To run the `make` commands in this repository, you need more dependencies:

| Software | Tested version | Purpose |
| --- | --- | --- |
| `nargo`, from [Noir] | 1.0.0-beta.26 | Compiles and tests the Noir code |
| `provekit-cli`, from [ProveKit] | 1.0.3 | Counts the constraints and witnesses for `make bench` |
| Python | 3.14.8 | Runs the reference implementation and the KAT vector generator scripts |
| GNU Make | 4.4.1 | Runs the `make` commands |
| OpenSSL | 4.0.3 | Computes the SHA3-256 hashes of the KAT files |

## Benchmarks

The directory `examples/` contains one example circuit for each function.
Each example circuit proves the knowledge of a secret preimage, the `message`, for a public MiniSHAKE digest.
The digest length in each example circuit is the recommended minimum output size.
The message in each example circuit has the length of two digests, as in 2-to-1 hashing.
The table shows the cost of each example circuit:

| Function | Message length | Digest length | Permutation calls | R1CS constraints | Witnesses |
| --- | ---: | ---: | ---: | ---: | ---: |
| `minishake128` | 64 bytes | 32 bytes | 1 | 17,107 | 31,332 |
| `minishake256` | 128 bytes | 64 bytes | 5 | 73,893 | 134,231 |

The constraint and witness counts are from `nargo` 1.0.0-beta.26 and `provekit-cli` 1.0.3.
Get the constraint and witness counts for your tool versions:

```bash
make bench
```

## Tests

Run the library tests:

```bash
make test
```

Run the known answer tests (KATs):

```bash
make test-kats
```

> [!NOTE]
> To see all `make` commands, run `make help`.

### Reference implementation

The file `reference/minishake.py` is a reference implementation of MiniSHAKE in Python.
The reference implementation accepts each capacity that is a multiple of 8 bits, up to 512 bits.

### Known answer tests

The files `kats/minishake128.kat` and `kats/minishake256.kat` contain the KATs for MiniSHAKE128 and MiniSHAKE256, respectively.
Compute the SHA3-256 hashes of the KAT files:

```bash
$ openssl dgst -sha3-256 kats/*.kat

SHA3-256(kats/minishake128.kat)= ed8399225a8959fce724169e3f78f76a8b51a11d352572a7aef4e897bb1d0d7b
SHA3-256(kats/minishake256.kat)= 801d12c7d53e80903beaba0b8eaee221f2b6271438150d5d51079c88742a9004
```

Each entry in a KAT file has four fields:

- `Count` is the number of the entry.
- `D` is the domain separator.
- `Msg` is the message.
- `MD` is the MiniSHAKE output.

The package `known_answer_tests/` contains one Noir test for each entry in the KAT files.

`make generate-kats` writes the KAT files and the Noir tests for the KATs.
Do not edit the KAT files, because `make generate-kats` overwrites them.
Do not edit the Noir tests for the KATs, because `make generate-kats` overwrites them.
After you change the reference implementation, generate the KATs again:

```bash
make generate-kats
```

## Limits

- The library has no security audit.
- The MiniSHAKE paper contains no test vectors.
- The reference implementation in this repository generates the KATs.
- The message length is fixed at compile time.
- The output length is fixed at compile time.
- The minimum output length is 1 byte.

## References

- [FIPS 202]
- [MiniSHAKE paper]
- [Noir]
- [ProveKit]
- [TurboSHAKE]

[FIPS 202]: https://doi.org/10.6028/NIST.FIPS.202
[MiniSHAKE paper]: https://eprint.iacr.org/2026/2363
[Noir]: https://noir-lang.org
[ProveKit]: https://github.com/worldfnd/provekit
[TurboSHAKE]: https://www.rfc-editor.org/rfc/rfc9861.html
