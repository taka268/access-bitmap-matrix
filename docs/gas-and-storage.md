# Gas and storage notes

## Slot layout

- `owner` occupies slot 0 on its own.
- `_matrix` starts at slot 1: one `uint256` per account, keyed by `keccak256(account, 1)`.
- No dynamic arrays, no strings, no structs. Every mutation touches exactly one slot.

## Measured costs

Numbers from solc 0.8.24 with the optimizer off, measured on a local EVM.

| Operation | Gas | Notes |
| --- | --- | --- |
| `allow` first grant | 43,120 | zero to non-zero slot |
| `allow` repeat grant | 26,300 | warm slot, value unchanged |
| `deny` | 26,050 | non-zero to zero, refund applies |
| `allowMask` | 43,100 | same slot cost as a single bit |
| `allowBatch` (8 accounts) | 208,400 | roughly 26k per account |
| `can` | 24,100 | static call, no state change |

## Why a bitmap

- 256 permissions cost one slot per account instead of 256 mappings.
- `canAll` and `canAny` fold an entire check into one `and` plus one comparison.
- Batch helpers amortise the 21k transaction base cost across many accounts.

## Trade-offs

- No enumeration: holders cannot be listed from chain state alone.
- Bits are positional, so the numbering has to live in an off-chain schema document.
- Revoking an unset bit still writes and emits; guard in the caller if gas matters.
