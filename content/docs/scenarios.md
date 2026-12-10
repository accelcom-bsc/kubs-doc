---
title: Scenarios
weight: 5
---

A `ReplayScenario` is one run of a trace. The complete list of fields, with
comments, is
[`examples/scenario.yaml`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/scenario.yaml).

```yaml
apiVersion: kubs.bsc.es/v1alpha1
kind: ReplayScenario
metadata:
  name: hello-world
spec:
  trace:
    configMap:
      name: hello-world     # a ConfigMap with the key trace.csv
  duration: 40s
  submission:
    timeFrom: requested     # --time from the requested column of the trace
    exclusive: true         # whole nodes
  triggers:
    - name: hello
      at: 15s
      sbatch:
        args: ["--nodes=1", "--time=1"]
        script: |
          #!/bin/bash
          echo "hello world from $(hostname)"
```

## The trace and the window

- **`trace`** is a ConfigMap (key `trace.csv`, up to 1 MiB) or a file in a
  PVC of the install namespace. See [Traces](../traces) for the format.
- **`from`** starts the replay at a trace time instead of 0. **`startAt`**
  starts it at a time of the original log, if the trace has a `submit_time`
  column.
- **`duration`** is how much trace time to replay after `from`. Without it,
  the replay ends at the last arrival. With a longer one, it keeps recording
  the queue after the last arrival.

A scenario that starts inside the trace submits none of the earlier rows:
the jobs that would be running or pending at that instant are missing. To study the
queue at some instant, start a while before it. Long jobs in the trace need a
longer warm-up.

A scenario whose trace cannot be read, or whose `from` is past the end of the
trace, fails with the reason. With a ConfigMap it fails at once and does not
take the testbed. With a PVC the operator only checks that the claim exists:
the file is read when the replay starts, after the testbed has cleaned the
background jobs of the previous scenario.

## Triggers

Triggers are the actions of the experiment. Each runs at a moment of the
trace, `at` (trace time, from t = 0 like `from`) or `submitAt` (log time), on
the same clock as the trace.

- **`sbatch`** submits a job, such as the application under test. Its batch
  script is `script` (written in the scenario), `path` (a script already in
  the cluster) or a `--wrap` argument. kubs adds `--job-name=<name>` and the
  partition of the testbed unless `args` set them.
- **`shell`** runs a bash script on the SSH host of Slurm, such as one that
  injects a fault. It has a `timeout`, 1m by default and 30m at most.

Triggers get these environment variables:

| Variable | Value |
|---|---|
| `KUBS_SCENARIO` | the scenario name |
| `KUBS_TRIGGER` | the trigger name |
| `KUBS_TRACE_TIME` | the trace time of the trigger, in seconds with 3 decimals |
| `KUBS_JOB_<name>` | the job id of each `sbatch` trigger that ran before (`-` and `.` become `_`) |

The triggers that ran are in `status.triggers`. A trigger outside the
replayed window fails the scenario when it is created. One that Slurm
rejects, or a script that exits non-zero or outlives its timeout, fails the
scenario when it runs.

## Setup and teardown

`setup` and `teardown` are shell steps run in order before and after the
replay, for what the experiment needs Slurm to be.

- **A setup step checks**, such as every node being up, or waits, such as
  for an empty partition when the experiment needs one. A failed step fails
  the scenario before any job is submitted.
- **A teardown step restores**, such as cancelling the jobs of the
  experiment or resuming a node a fault drained. The testbed cancels only
  the background jobs, so the teardown cancels the rest. It runs whatever
  the result, before the testbed cancels the background jobs, and
  in the grace period of the pod when the scenario is replaced. A failed
  teardown step sets the `TeardownFailed` condition and leaves the phase
  alone.

```yaml
setup:
  - name: slurm-empty          # wait up to 5 minutes for an empty partition
    shell:
      timeout: 5m
      script: |
        until [ -z "$(squeue -h -p compute -o %i)" ]; do sleep 10; done
teardown:
  - name: cancel-probe
    shell:
      script: |
        [ -z "${KUBS_JOB_probe:-}" ] || scancel "$KUBS_JOB_probe"
```

A teardown cannot run if the pod dies at once, such as a force-deleted pod or
a failed node, so the next setup should check rather than trust it. The
teardown also runs after a failed or stopped setup, so it must cope with a
setup that did not finish, and `KUBS_JOB_*` is unset for a trigger that did
not run.

The steps get `KUBS_SCENARIO`, `KUBS_STAGE`, `KUBS_STEP`, and in the teardown
the `KUBS_JOB_*` of the triggers. A shell script that is running when the
scenario is replaced, in a step or a trigger, is not cut: it ends on its own
or at its timeout, so it never runs next to the following scenario.

{{< callout type="warning" >}}
`shell` runs anything on the SSH host of Slurm. Read [Security](../security)
before you use it on a shared cluster.
{{< /callout >}}

## Queue and replace

A scenario created while another runs waits, and the oldest waiting runs
next. One with `replace: true` ends the running one and the queue, and
cancels their background jobs, even if it then fails: replacing says the old runs are no
longer wanted.
