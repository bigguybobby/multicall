# 📡 Multicall — Batch Multiple Calls in One Transaction

> Aggregate reads/writes to save RPC calls. tryAggregate for partial failures. ETH value support.

## Functions

- `aggregate` — batch calls, revert on any failure
- `tryAggregate` — batch with per-call success/failure tracking
- `aggregateWithValue` — batch with ETH value per call + refund
- `getEthBalance` / `getBlockNumber` / `getBlockTimestamp` — helpers

## Stats

- ✅ **15/15 tests**, 100% line coverage
- ✅ Slither clean (High = expected call-in-loop pattern)

## License

MIT
