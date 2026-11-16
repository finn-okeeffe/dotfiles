#!/usr/bin/env python3
"""Estimate or measure the cost of NeSI Slurm jobs, in RSUs and NZ dollars.

Standard library only. Run it locally:

    uv run --no-project python scripts/nesi_cost.py estimate --cores 16 --mem-gb 64 \
        --hours 4 --limit-hours 8 [--tasks 7] [--partition genoa] [--gpus 0 --gpu-type a100]

    ssh -o BatchMode=yes nesi "sacct -j 123,456 -P --format=$(uv run --no-project \
        python scripts/nesi_cost.py sacct-format)" \
        | uv run --no-project python scripts/nesi_cost.py actual

`estimate` prints the expected cost and the most the job can be charged (every task
running to its time limit). `actual` reads `sacct -P` output on stdin and prints a
Markdown table per job and array task, plus totals and right-sizing notes.

Cost basis (worked out in the 10 November 2026 GFCF NUTS thread, job 10721374):
- RSUs: physical core-hours x the partition's core rate + requested GB-hours x its memory
  rate, over the elapsed time. Slurm's AllocTRES `billing` is 5 x the RSU-per-hour rate.
- Dollars: physical core-hours x NeSI's commercial core-hour price, CPU only, excl. GST.
  NeSI lists no dollar price for memory, and no RSU-to-dollar rate.
"""

from __future__ import annotations

import argparse
import re
import sys
from datetime import datetime

# docs.nesi.org.nz "What Is an Allocation?" (checked 2026-11-11). RSU = REANNZ Service Unit.
RSU_RATES = {
    "genoa": {"core_hour": 1.4, "gb_hour": 0.20},
    "milan": {"core_hour": 0.9, "gb_hour": 0.1286},
    "hugemem": {"core_hour": 0.9, "gb_hour": 0.1286},  # hugemem nodes are Milan
}
GPU_RSU_PER_HOUR = {"a100": 36.0, "l4": 8.0, "h100": 162.0, "rtxpro6000": 108.0}

# docs.nesi.org.nz "Pricing", HPC table "Last updated June 2025", excl. GST (checked
# 2026-11-11; a 24 Sept 2026 banner says prices will change). Genoa and Milan core-hours
# cost the same. Finn's instruction (2026-11-11): always use the commercial price.
DOLLARS_PER_CORE_HOUR = 0.09
DOLLARS_PER_GPU_HOUR = 1.00

# Slurm counts two hardware threads per physical core on Genoa and Milan nodes
# (--cpus-per-task 16 shows AllocCPUS=32 once running). Charges are per physical core.
LOGICAL_PER_PHYSICAL = 2

# Observed on nesi04305 jobs 10721374 (16 cores, 64 GB: billing=176 = 5 x 35.2) and
# 10739747 (4 cores, 24 GB: billing=52 = 5 x 10.4).
BILLING_PER_RSU_HOUR = 5

SACCT_FIELDS = [
    "JobID", "JobName%30", "Partition", "QOS", "State", "ExitCode", "AllocCPUS", "ReqCPUS",
    "ReqMem", "AllocTRES%80", "Submit", "Start", "End", "Elapsed", "Timelimit",
    "TotalCPU", "MaxRSS",
]


def rsu_per_hour(partition: str, cores: float, mem_gb: float, gpus: int, gpu_type: str) -> float:
    rates = RSU_RATES.get(partition)
    if rates is None:
        sys.exit(f"Unknown partition {partition!r}; known: {', '.join(RSU_RATES)}")
    gpu = 0.0
    if gpus:
        if gpu_type not in GPU_RSU_PER_HOUR:
            sys.exit(f"Unknown GPU type {gpu_type!r}; known: {', '.join(GPU_RSU_PER_HOUR)}")
        gpu = gpus * GPU_RSU_PER_HOUR[gpu_type]
    return cores * rates["core_hour"] + mem_gb * rates["gb_hour"] + gpu


def dollars(core_hours: float, gpu_hours: float = 0.0) -> float:
    return core_hours * DOLLARS_PER_CORE_HOUR + gpu_hours * DOLLARS_PER_GPU_HOUR


def money(core_hours: float, gpu_hours: float = 0.0) -> str:
    return f"${dollars(core_hours, gpu_hours):.2f}"


BASIS = (
    "RSU = core-hours x {core} + GB-hours x {gb} ({partition}); dollars = physical core-hours "
    "x $0.09 (commercial price), CPU only, excl. GST"
)


def cmd_estimate(a: argparse.Namespace) -> None:
    per_task_hour = rsu_per_hour(a.partition, a.cores, a.mem_gb, a.gpus, a.gpu_type)
    print(
        f"Per task: {a.cores:g} physical cores, {a.mem_gb:g} GB"
        + (f", {a.gpus} {a.gpu_type} GPU" if a.gpus else "")
        + f" on {a.partition} = {per_task_hour:.1f} RSU per hour"
    )
    for label, hours in (("Expected", a.hours), ("At time limit", a.limit_hours)):
        if hours is None:
            continue
        task_hours = hours * a.tasks
        rsu = per_task_hour * task_hours
        print(
            f"{label}: {a.tasks} task(s) x {hours:g} h = {task_hours * a.cores:.1f} core-hours, "
            f"{rsu:.1f} RSU, {money(a.cores * task_hours, a.gpus * task_hours)}"
        )
    rates = RSU_RATES[a.partition]
    print("Basis: " + BASIS.format(core=rates["core_hour"], gb=rates["gb_hour"], partition=a.partition))


def parse_duration(s: str) -> float:
    """Slurm [D-]HH:MM:SS, MM:SS or MM:SS.mmm -> hours."""
    if not s or s in ("UNLIMITED", "Partition_Limit", "INVALID"):
        return 0.0
    days = 0
    if "-" in s:
        d, s = s.split("-", 1)
        days = int(d)
    parts = [float(p) for p in s.split(":")]
    while len(parts) < 3:
        parts.insert(0, 0.0)
    h, m, sec = parts
    return days * 24 + h + m / 60 + sec / 3600


def parse_mem_gb(s: str, alloc_cpus: int) -> float:
    """ReqMem / MaxRSS such as 64G, 16750000K, 4000Mc, 64Gn -> GB."""
    m = re.fullmatch(r"([\d.]+)([KMGT]?)([nc]?)", s or "")
    if not m:
        return 0.0
    value, unit, per = float(m.group(1)), m.group(2) or "K", m.group(3)
    gb = value * {"K": 1 / 1024**2, "M": 1 / 1024, "G": 1, "T": 1024}[unit]
    return gb * alloc_cpus if per == "c" else gb


def parse_time(s: str) -> datetime | None:
    try:
        return datetime.fromisoformat(s)
    except ValueError:
        return None


def fmt_h(hours: float) -> str:
    total_min = round(hours * 60)
    return f"{total_min // 60}h {total_min % 60:02d}m"


def cmd_actual(args: argparse.Namespace) -> None:
    del args
    rows = [line.rstrip("\n").split("|") for line in sys.stdin if line.strip()]
    if not rows or rows[0][0] != "JobID":
        sys.exit("Expected `sacct -P` output with a header line starting JobID (use sacct-format).")
    header = rows[0]
    jobs: dict[str, dict] = {}
    for r in (dict(zip(header, row)) for row in rows[1:]):
        jid = r["JobID"]
        if "." in jid:  # step line: only MaxRSS is wanted
            parent = jobs.get(jid.split(".", 1)[0])
            if parent is not None:
                parent["max_rss_gb"] = max(parent["max_rss_gb"], parse_mem_gb(r.get("MaxRSS", ""), 1))
            continue
        if r["State"].startswith("PENDING") or "[" in jid:
            continue
        alloc = int(r["AllocCPUS"] or 0)
        cores = alloc / LOGICAL_PER_PHYSICAL
        part = r["Partition"].split(",")[0]
        mem = parse_mem_gb(r["ReqMem"], alloc)
        hours = parse_duration(r["Elapsed"])
        gpus, billing = 0, None
        for item in r.get("AllocTRES", "").split(","):
            k, _, v = item.partition("=")
            if k == "billing":
                billing = float(v)
            elif k == "gres/gpu":
                gpus = int(v)
        rates = RSU_RATES.get(part, RSU_RATES["genoa"])
        submit, start = parse_time(r["Submit"]), parse_time(r["Start"])
        jobs[jid] = {
            "name": r["JobName"], "partition": part, "qos": r["QOS"], "state": r["State"],
            "exit": r["ExitCode"], "cores": cores, "mem_gb": mem, "hours": hours, "gpus": gpus,
            "limit_h": parse_duration(r["Timelimit"]),
            "wait_h": (start - submit).total_seconds() / 3600 if submit and start else None,
            "cpu_eff": parse_duration(r["TotalCPU"]) / (hours * alloc) if hours and alloc else None,
            "max_rss_gb": 0.0,
            "rsu": hours * (cores * rates["core_hour"] + mem * rates["gb_hour"]),
            "rsu_billing": billing * hours / BILLING_PER_RSU_HOUR if billing else None,
        }
    if not jobs:
        sys.exit("No finished or running jobs found in the sacct output.")

    print("| Job | Name | State (exit) | Partition/QoS | Cores | Memory req / peak | "
          "Queue wait | Wall time / limit | CPU use | Core-hours | RSU | $ |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|")
    tot_rsu = tot_core_h = tot_gpu_h = tot_h = 0.0
    notes = []
    for jid, j in jobs.items():
        core_h, gpu_h = j["cores"] * j["hours"], j["gpus"] * j["hours"]
        wait = fmt_h(j["wait_h"]) if j["wait_h"] is not None else "-"
        eff = f"{j['cpu_eff']:.0%}" if j["cpu_eff"] is not None else "-"
        print(
            f"| {jid} | {j['name']} | {j['state']} ({j['exit']}) | {j['partition']}/{j['qos']} | "
            f"{j['cores']:g} | {j['mem_gb']:.0f} / {j['max_rss_gb']:.1f} GB | {wait} | "
            f"{fmt_h(j['hours'])} / {fmt_h(j['limit_h'])} | {eff} | {core_h:.1f} | "
            f"{j['rsu']:.1f} | {dollars(core_h, gpu_h):.2f} |"
        )
        tot_rsu += j["rsu"]
        tot_core_h += core_h
        tot_gpu_h += gpu_h
        tot_h += j["hours"]
        if j["rsu_billing"] is not None and abs(j["rsu_billing"] - j["rsu"]) > 0.05 * max(j["rsu"], 0.1):
            notes.append(
                f"{jid}: rates give {j['rsu']:.1f} RSU but Slurm billing gives "
                f"{j['rsu_billing']:.1f}; the rate table or core count may be out of date."
            )
        if j["mem_gb"] and j["max_rss_gb"] > 0.9 * j["mem_gb"]:
            notes.append(f"{jid}: peak memory is within 10% of the request.")
        if j["mem_gb"] and 0 < j["max_rss_gb"] < 0.5 * j["mem_gb"]:
            notes.append(f"{jid}: used under half the requested memory; request less next time.")
        if j["cpu_eff"] is not None and j["cpu_eff"] < 0.5 and j["hours"] > 0.25:
            notes.append(f"{jid}: CPU use {j['cpu_eff']:.0%}; fewer cores would cost less.")
    print(
        f"\nTotal: {len(jobs)} job(s), {fmt_h(tot_h)} summed wall time, {tot_core_h:.1f} core-hours, "
        f"{tot_rsu:.1f} RSU, {money(tot_core_h, tot_gpu_h)}."
    )
    print("Basis: RSU at NeSI's allocation rates; dollars = physical core-hours x $0.09 "
          "(commercial price), CPU only, excl. GST.")
    for n in notes:
        print(f"Note: {n}")


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)

    e = sub.add_parser("estimate", help="cost before submitting")
    e.add_argument("--cores", type=float, required=True, help="physical cores per task (--cpus-per-task)")
    e.add_argument("--mem-gb", type=float, required=True, help="requested memory per task, GB")
    e.add_argument("--hours", type=float, required=True, help="expected wall time per task")
    e.add_argument("--limit-hours", type=float, help="--time limit per task, hours")
    e.add_argument("--tasks", type=int, default=1, help="array tasks or jobs with these settings")
    e.add_argument("--partition", default="genoa", choices=sorted(RSU_RATES))
    e.add_argument("--gpus", type=int, default=0)
    e.add_argument("--gpu-type", default="a100", choices=sorted(GPU_RSU_PER_HOUR))
    e.set_defaults(func=cmd_estimate)

    a = sub.add_parser("actual", help="cost after the jobs finish, from `sacct -P` on stdin")
    a.set_defaults(func=cmd_actual)

    f = sub.add_parser("sacct-format", help="print the --format value `actual` needs")
    f.set_defaults(func=lambda _args: print(",".join(SACCT_FIELDS)))

    args = p.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
