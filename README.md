# access-bitmap-matrix

A 256-bit permission bitmap per address. One `uint256` slot holds every flag, and each
grant or revocation is emitted as an event so indexers can replay the matrix without
archive state.

## Quick start

```sh
git clone https://github.com/taka268/access-bitmap-matrix.git
cd access-bitmap-matrix
./tools/compile_abi.py
```

The script shells out to `solc`, compiles every file under `src/`, and drops ABI plus
bytecode bundles in `build/`.

```
solc 0.8.24+commit.e11b9ed9.Linux.g++
wrote build/AccessMatrix.json
wrote build/IAccessMatrix.json
```

## Contract surface

| Function | Kind | Purpose |
| --- | --- | --- |
| `allow(account, bit)` | write | set a single bit, owner only |
| `allowMask(account, mask)` | write | OR a 256-bit mask into the slot |
| `allowBatch(accounts, bits)` | write | one bit per account in one tx |
| `deny(account, bit)` | write | clear a single bit |
| `denyMask(account, mask)` | write | clear every bit in a mask |
| `reset(account)` | write | zero the whole slot |
| `can(account, bit)` | view | read one bit |
| `canAll(account, mask)` | view | every bit in the mask must be set |
| `canAny(account, mask)` | view | at least one bit in the mask |
| `bitmapOf(account)` | view | raw slot value |
| `grantCount(account)` | view | popcount of the slot |
| `sharedBits(left, right)` | view | intersection of two slots |
| `transferOwnership(next)` | write | hand admin rights over |

Bit indexes are `uint8`, so the 0..255 range is enforced by the type system; masks are
`uint256` and can be combined freely.

## Events

`BitGranted` and `BitRevoked` carry the account, the bit, and the operator, all indexed.
Batch calls emit one event per account, which keeps log ordering identical to single
grants. `MaskGranted`, `MaskRevoked`, and `OwnerChanged` cover the wider operations.

## Project layout

```
src/AccessMatrix.sol           matrix logic, admin controls, events
src/IAccessMatrix.sol          read-only interface for integrators
tools/compile_abi.py           solc wrapper that writes build/*.json
docs/gas-and-storage.md        slot layout and measured gas numbers
docs/deployment-checklist.md   pre-flight steps for a new chain
```

## Development

```sh
solc --bin --abi src/AccessMatrix.sol
solc --bin --abi src/IAccessMatrix.sol
./tools/compile_abi.py
```

Both sources compile standalone with solc 0.8.20 or newer. There are no imports, no
framework dependencies, and no build script beyond the wrapper above.

## Limits

The matrix is not enumerable: `bitmapOf` returns a word, not a list of accounts. Revoking
a bit that was never set still emits an event, which keeps replay simple but costs gas.
Ownership is a single key; use a multisig as the initial owner for anything real.
