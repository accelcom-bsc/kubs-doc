---
title: Run without Kubernetes
weight: 7
---

The `replay` binary that the operator runs in each replay Job also runs by
hand. It is the quick way to try a trace or a scenario on a Slurm cluster, or
to debug one, with no Kubernetes and no install. It sends the same sbatch
commands as the Job of the same scenario.

What you lose without the operator: the queue of scenarios and `replace`,
which the testbed does, the `status` and the metrics. Do not run two replays
at once with the same user and job prefix: each one cancels the background
jobs of the other when it ends. To replace a run, stop it with Ctrl-C first.

## Get the binary

```sh
go install gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/cmd/replay@latest
```

The binary is static, so you can copy it to a login node.

## Run a scenario

`--scenario-file` takes a `ReplayScenario` manifest, the same file you would
apply to Kubernetes. The binary uses its `spec`: `from` or `startAt`,
`duration`, `submission`, `triggers`, `setup` and `teardown`. `spec.trace`
names a ConfigMap or a PVC, so the trace goes as an argument. Flags given on
the command line win over the manifest.

From your machine, over SSH:

```sh
replay trace.csv --scenario-file scenario.yaml --out results \
  --partition compute --job-prefix bg \
  --ssh-host login.example.org --ssh-user alice --ssh-dir ./ssh
```

`--ssh-dir` holds two files, as in the Secret of an install: the private key
in `ssh-privatekey` and the host keys in `known_hosts`. See
[Set up the connection](../how-it-works/#set-up-the-connection).

On the login node itself, without SSH:

```sh
replay trace.csv --scenario-file scenario.yaml --out results \
  --partition compute --job-prefix bg --local
```

With `--local` the Slurm commands and the `shell` actions run on this host,
as the user who runs the binary, with its environment (`PATH`,
`SLURM_CONF`).

To see the commands without a cluster, add `--dry-run`: they go to
`results/submit-log.jsonl` at once, without waiting for the trace times.

## What it does

The same as in a replay Job: the setup steps, the replay of the trace with
its triggers, the teardown steps, and then it cancels its own background
jobs and waits until Slurm no longer lists them. Interrupt it with Ctrl-C and
it stops submitting, runs the teardown and cancels its background jobs.

The results are the files of [Results](../results/), in `--out`.
`replay -h` lists every flag.
