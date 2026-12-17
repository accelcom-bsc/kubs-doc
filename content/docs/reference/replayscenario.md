---
title: ReplayScenario
weight: 1
---

One replay of a trace on the testbed of its install. The replay starts when
the scenario is created. It stays as history when it ends. Its name has at
most 63 characters. Short name: `rsc`.

```yaml
apiVersion: kubs.bsc.es/v1alpha1
kind: ReplayScenario
metadata:
  name: hello-world
  namespace: kubs
spec:
  trace: {configMap: {name: hello-world}}
  duration: 40s
  submission: {timeFrom: requested, exclusive: true}
  triggers:
    - name: hello
      at: 15s
      sbatch: {args: ["--nodes=1", "--time=1"], script: "#!/bin/bash\necho hello"}
```

## spec

What you write in the YAML you apply.

| Field | Type | Default | Description |
|---|---|---|---|
| `trace` | [TraceSource](#tracesource) | required | The trace to replay. |
| `from` | duration | start of the trace | Trace time where the replay starts. Earlier rows are not submitted, so none of their jobs are in Slurm. Cannot be negative. |
| `startAt` | RFC 3339 time | | As `from`, in time of the original log. Needs a trace with a `submit_time` column. At most one of `from` and `startAt`. |
| `duration` | duration | up to the last arrival | Trace time to replay after `from`. Longer than the trace keeps recording the queue after the last arrival. |
| `replace` | bool | `false` | End every unfinished scenario created before this one, whose replays cancel their background jobs, and run this one, even if it then fails. Without it, the scenario waits in the queue. |
| `submission` | [Submission](#submission) | `{}` | The sbatch options of the replayed jobs. |
| `triggers` | [][Trigger](#trigger) | | Actions of the experiment, at most 32. A trigger that fails fails the scenario. |
| `setup` | [][Step](#step) | | Steps run in order before the replay, at most 16, such as a check that every node is up or that no other job is left. The first that fails fails the scenario before any job is submitted. |
| `teardown` | [][Step](#step) | | Steps run in order when the replay ends, whatever its result, at most 16. Every step runs. A failure sets the `TeardownFailed` condition without changing the phase. |

### TraceSource

Exactly one of the two.

| Field | Type | Description |
|---|---|---|
| `configMap.name` | string | ConfigMap of the scenario namespace. Up to 1 MiB. The trace is checked before the scenario takes the testbed. |
| `configMap.key` | string | Key of the trace. Default `trace.csv`. |
| `pvc.claimName` | string | PVC of the scenario namespace, mounted read-only. The trace is checked when the replay starts, once the scenario holds the testbed. |
| `pvc.path` | string | Path of the trace in the volume, relative, without `..`. |

### Submission

| Field | Type | Default | Description |
|---|---|---|---|
| `timeFrom` | `margin` or `requested` | `margin` | Where the `--time` of each job comes from. `margin`: the runtime times `timeMargin`, at least 60 s. `requested`: the requested column of the trace. |
| `timeMargin` | decimal string | `"2.0"` | Factor over the runtime for `timeFrom: margin`. |
| `exclusive` | bool | `false` | Whole nodes (`--exclusive`). |
| `chdir` | string | `/tmp` | Working directory of the jobs. |
| `extraArgs` | []string | | More sbatch arguments for every job. |

### Trigger

One action at a moment of the trace. Exactly one of `at` and `submitAt`, and
exactly one of `sbatch` and `shell`. The moment must fall at or after the
start of the replay and before its end.

| Field | Type | Description |
|---|---|---|
| `name` | string | Letters, digits, `.`, `_` and `-`, at most 63. The job name unless `sbatch.args` sets one. Two names cannot differ only in `-`, `.` and `_`. |
| `at` | duration | Trace time, from t = 0 of the trace like `from`. |
| `submitAt` | RFC 3339 time | Log time. Needs a `submit_time` column. |
| `sbatch` | [SbatchAction](#sbatchaction) | Submit a job. Slurm rejecting it fails the scenario. |
| `shell` | [ShellAction](#shellaction) | Run a bash script on the SSH host of Slurm. A non-zero exit or a timeout fails the scenario. |

The action runs with `KUBS_SCENARIO`, `KUBS_TRIGGER`, `KUBS_TRACE_TIME` (in
seconds, 3 decimals) and `KUBS_JOB_<name>`, the job id of each sbatch trigger
accepted before it, with `-` and `.` of the name turned into `_`.

### SbatchAction

The batch script is `script`, `path` or a `--wrap` argument in `args`.

| Field | Type | Description |
|---|---|---|
| `args` | []string | sbatch arguments, at most 64. `--job-name=<trigger name>` and the partition of the testbed are added when missing. |
| `script` | string | Batch script, passed on the standard input of sbatch. At most 64 KiB. |
| `path` | string | Absolute path of a batch script already in the cluster, as the SSH host sees it. Not with `script`. |

### ShellAction

A bash script run on the SSH host of Slurm, next to the replay: the replay does
not wait for it. **kubs runs it unchecked**, as the SSH user of the
testbed. See [Security](../../security).

| Field | Type | Default | Description |
|---|---|---|---|
| `script` | string | required | Passed on the standard input of bash. At most 64 KiB. |
| `timeout` | duration | `1m` | Wall time before the script is stopped. At most `30m`. |

### Step

| Field | Type | Description |
|---|---|---|
| `name` | string | Letters, digits, `.`, `_` and `-`, at most 63. |
| `shell` | [ShellAction](#shellaction) | The script. A non-zero exit or a timeout fails the step. |

A step runs with `KUBS_SCENARIO`, `KUBS_STAGE` (`setup` or `teardown`),
`KUBS_STEP`, and in the teardown the `KUBS_JOB_<name>` of the sbatch triggers
that ran.

## status

kubs writes the status: you do not set it in your YAML. Read it with
`kubectl -n kubs get replayscenario <name> -o yaml`. The columns of
`kubectl get` come from it.

| Field | Description |
|---|---|
| `phase` | `Pending` (waits for the testbed), `Running`, `Succeeded`, `Failed` or `Superseded` (ended by a later scenario with `replace`). |
| `message` | Why the scenario is in its phase, such as what it waits for or why it failed. |
| `jobName` | The `batch/v1` Job that runs the replay. |
| `t0` | Wall time when the replay started, at trace time `from`, with microseconds. The wall time of trace instant X is t0 + (X − from). |
| `traceTime` | Trace time last reported by the Job. |
| `submitted` | Jobs of the trace sent to Slurm. |
| `triggers` | Triggers that ran: `name`, `jobId` (sbatch) and `traceTime`. |
| `finishedAt` | When the scenario left `Running`. |
| `conditions` | `TeardownFailed` when a teardown step failed: Slurm may not be as the setup found it. `Cleaned`, written when the replay ends: true once Slurm lists none of its background jobs, false with the reason when it could not cancel them. A replay killed before the end does not write it: if it left background jobs, the testbed holds the next scenario until you cancel them (see [Cleaning](../replaytestbed/#cleaning)). |
