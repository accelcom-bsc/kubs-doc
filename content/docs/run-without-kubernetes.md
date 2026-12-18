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

## Installation

Each release publishes a static `replay` binary for `linux-amd64`,
`linux-arm64`, `darwin-amd64` and `darwin-arm64`, with their `SHA256SUMS`:

```sh
VERSION=0.8.1 platform=linux-amd64
bin=https://gitlab.bsc.es/api/v4/projects/7435/packages/generic/replay/$VERSION
curl -fLO $bin/replay-$platform
curl -fLO $bin/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
chmod +x replay-$platform && mv replay-$platform replay
```

The binary is static, so you can copy it to a login node as it is.

The binaries are built with Nix and are reproducible: the same tag gives the
same bytes. To check a release, build it from its tag and compare:

```sh
nix build 'git+https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs?ref=refs/tags/v0.8.1#replay-binaries'
cat result/SHA256SUMS
```

## Usage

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
[SSH setup](../how-it-works/#ssh-setup).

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

## Behavior

Before anything else it checks that `sacct` works, and exits with an error if
Slurm has no accounting: without it the run could not record its jobs.

Then the same as in a replay Job: the setup steps, the replay of the trace with
its triggers, the teardown steps, and then it cancels its own background
jobs and waits until Slurm no longer lists them. Interrupt it with Ctrl-C and
it stops submitting, runs the teardown and cancels its background jobs.

The results are the files of [Results](../results/), in `--out`.
[replay binary](../reference/replay) lists every flag.
