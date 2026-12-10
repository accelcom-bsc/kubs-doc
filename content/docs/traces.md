---
title: Traces
weight: 6
---

A trace is a CSV with one row per job of the original workload, in seconds:

```csv
t,nodes,runtime,user,requested
0.0,2,8.0,1,60
2.5,1,12.0,2,60
```

| Column | Meaning |
|---|---|
| `t` | arrival time, from the start of the trace |
| `nodes` | nodes the job used |
| `runtime` | how long it ran: the replayed job sleeps for it |
| `user` | user id in the log |
| `requested` | time limit it requested, optional; empty or `-1` means none |
| `submit_time` | time of the row in the original log (RFC 3339), optional |

Columns are read by name, so extra columns do not change the replay.

## Where traces come from

- **A real log.** The [Parallel Workloads Archive](https://www.cs.huji.ac.il/labs/parallel/workload/)
  publishes logs of real HPC systems in SWF. A trace samples a window of a
  log, scaled to the size of the emulated cluster and compressed in time.
- **Synthetic.** `scripts/synth_trace.py` writes a trace for a cluster of N
  nodes and M minutes, with Poisson arrivals and a target load:

  ```sh
  python3 scripts/synth_trace.py trace.csv --nodes 6 --minutes 5 --load 2.0 --seed 4
  ```

- **By hand.** [`examples/hello-world/trace.csv`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/hello-world/trace.csv)
  has nine rows.

## Start at a log time

With a `submit_time` column, a scenario can start at a time of the original
log with `startAt: "2017-07-03T14:00:00+02:00"`, instead of a trace time with
`from`. `scripts/trace_submit_time.py` adds the column to a trace sampled
from an SWF log, given the log and the window the trace was sampled from.

## Where to put the trace

In a ConfigMap, up to 1 MiB (some 40,000 rows):

```sh
kubectl -n kubs create configmap my-trace --from-file=trace.csv=trace.csv
```

If it does not fit, put it in a file of a PVC in the install namespace and
name it in the scenario with `trace.pvc.claimName` and `trace.pvc.path`. The
replay mounts the PVC read-only, so use `ReadOnlyMany` or `ReadWriteMany`, or
a claim that no other pod mounts: otherwise the replay pod may never start.
