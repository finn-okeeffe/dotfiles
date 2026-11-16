# How NeSI jobs are costed

`scripts/nesi_cost.py` does these calculations. This method was worked out in the 10 November 2026 thread "GFCF Model NUTS Projections to Dev DB", where Finn asked for the cost of NUTS job 10721374 (16 cores, 64 GB, 3 h 56 m). The answer was 138.5 RSU. That thread quoted $5.03 at the public-sector price, but Finn has since said to always use the commercial price, which gives $5.66.

## RSUs

NeSI charges jobs against a project's allocation in REANNZ Service Units (RSUs). Source: [What is an allocation?](https://docs.nesi.org.nz/Getting_Started/Allocations/What_is_an_allocation/).

| Hardware | RSU per core-hour, GB-hour or device-hour |
|---|---|
| Genoa CPU / memory | 1.4 / 0.20 |
| Milan CPU / memory | 0.9 / 0.1286 |
| A100 / H100 / L4 GPU | 36 / 162 / 8 |

How the charge is worked out:

- **Cores:** charged per physical core, the `--cpus-per-task` value. sacct's AllocCPUS shows twice that.
- **Memory:** charged on the requested amount, not on use.
- **Time:** charged on the elapsed time, not the time limit.
- **Check against Slurm:** Slurm's `billing` value in `AllocTRES` is 5 × the RSU-per-hour rate. On job 10721374 it was 176, which is 5 × (16 × 1.4 + 64 × 0.20).
- **Running out:** using up the allocation doesn't stop jobs; it lowers the project's Fair Share priority.
- **nesi04305:** 4,000 RSU per year. Finn can see current use on my.nesi.org.nz.

## Dollars

NeSI's [pricing page](https://docs.nesi.org.nz/Service_Subscriptions/Pricing/) lists Genoa and Milan core-hours at $0.08 for public sector and not-for-profit users, and $0.09 for commercial users, excluding GST. GPUs are $0.90 or $1.00 per GPU-hour. The page gives no memory price and no RSU-to-dollar rate. So:

```
dollars = physical core-hours × $0.09   (commercial price, CPU only, excl. GST)
```

- Always use the commercial price (Finn's instruction, 11 November 2026). GPUs are $1.00 per GPU-hour.
- Quote RSUs as well, because memory shows up only there.

The price table is dated June 2025, and a 24 September 2026 banner says prices will change.

## Keeping the rates current

`nesi_cost.py actual` compares its RSU figure with Slurm's `billing` value. If it reports a mismatch, or the pricing banner has gone:

1. Re-read the two pages above.
2. Update the constants at the top of `scripts/nesi_cost.py`, keeping the source comments and the date checked.
3. Tell Finn what changed.

## Worked example

A 7-task array with 16 cores and 16 GB per task, expected to take 4 hours per task, with an 8-hour limit:

```bash
uv run --no-project python scripts/nesi_cost.py estimate --cores 16 --mem-gb 16 --hours 4 --limit-hours 8 --tasks 7
```

| | Core-hours | RSU | $ |
|---|---|---|---|
| Expected | 448 | 716.8 | $40.32 |
| At the time limit | 896 | 1,433.6 | $80.64 |

If 4 threads per chain is the useful maximum, offer 8 cores per task in the review request as a cheaper option.
