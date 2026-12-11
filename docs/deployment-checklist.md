# Deployment checklist

Run through this list before pointing a production service at a new deployment.

## Before deploy

- Confirm the compiler: `solc --version` should report 0.8.20 or newer.
- Freeze the bit schema first; every consumer indexes into the same map.
- Pick the initial owner. A single key is fine on a testnet, use a multisig elsewhere.
- Compile both sources standalone and keep the ABI bundle under version control.

## Deploy

```sh
solc --bin --abi src/AccessMatrix.sol
solc --bin --abi src/IAccessMatrix.sol
```

- Deploy `AccessMatrix` with the chosen owner address.
- Verify the source on the explorer using the same compiler settings.
- Call `bitmapOf(owner)` and confirm it returns zero.

## After deploy

- Grant the first operational bits with `allowBatch` and watch `BitGranted` fire.
- Point the indexer at the deployment block, not at genesis.
- Record the address, block number, and compiler version in the runbook.
- Rehearse `transferOwnership` on a fork before using it for real.

## Rollback

- Bits can be revoked with `deny` or `denyMask` without redeploying.
- A full reset per account is one `reset` call; it emits `MaskRevoked`.
