---
title: Traces
weight: 6
---

A trace is a CSV file with a header line and one row per job of the
workload to replay. It can come from a whole log of a real system, a part of
it, or a generator: kubs only reads this format.

```csv
t,nodes,runtime,user,requested
0.0,2,8.0,1,60
2.5,1,12.0,2,60
5.0,1,6.0,3,60
```

| Column | Required | Meaning |
|---|---|---|
| `t` | yes | When the job arrives, in seconds from the start of the trace. A decimal number. |
| `nodes` | yes | Nodes the job asks for. An integer. |
| `runtime` | yes | How long the job ran, in seconds. The replayed job sleeps for it. |
| `requested` | no | Time limit the job requested, in seconds. Used with `timeFrom: requested`. Empty or `-1`: none, and the limit comes from the runtime. |
| `submit_time` | no | Time of the row in the original log (RFC 3339), for `startAt` and `submitAt`. |
| `user` | no | User of the job in the log. Read but not used: every job is submitted as the SSH user of kubs. |

- **Sort the rows by `t`.** The replay submits them in file order: a row
  earlier than the one before it is submitted late, at once.
- **Times are replay times.** A job with `t = 90` is submitted 90 s after the
  start of the trace. To replay a long log faster, divide `t`, `runtime` and
  `requested` by the same factor before.
- **Columns are read by name,** in any order. Extra columns are ignored.
- **`nodes` must fit the partition.** A job larger than the partition stays
  pending, or Slurm rejects it.

[`examples/hello-world/trace.csv`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/hello-world/trace.csv)
is a trace of nine rows.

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
