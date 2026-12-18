---
title: replay binary
weight: 4
---

The `replay` binary replays one trace on a Slurm cluster, over SSH or on a
login node. See [Run without Kubernetes](../../run-without-kubernetes) for
how to use it.

```text
replay TRACE [flags]
```

`TRACE` is the trace CSV (see [Traces](../../traces)). The flags go before
or after it. `replay -h` prints them.

## Scenario manifest

| Flag | Default | Description |
|---|---|---|
| `--scenario-file` | | A `ReplayScenario` manifest. The binary takes from its `spec` the window, the submission options, the triggers, the setup and the teardown. `spec.trace` is ignored: the trace is `TRACE`. Flags given on the command line win over the manifest. |

## Slurm access

Exactly one of `--ssh-host` and `--local`.

| Flag | Default | Description |
|---|---|---|
| `--ssh-host` | | SSH host where the Slurm commands run, such as a login node. |
| `--ssh-port` | `22` | Port of `--ssh-host`. |
| `--ssh-user` | | User on `--ssh-host`. |
| `--ssh-dir` | | Folder with the private key, `ssh-privatekey`, without a passphrase, and the host keys, `known_hosts`. The binary does not connect to a host whose key is not there. |
| `--local` | `false` | Run the Slurm commands and the `shell` actions on this host, without SSH, as the user that runs the binary. |
| `--dry-run` | `false` | Write the commands to `submit-log.jsonl` at once, without a cluster and without waiting for the trace times. |

## Window

| Flag | Default | Description |
|---|---|---|
| `--from` | `0` | Trace time, in seconds, where the replay starts. Earlier rows are not submitted. |
| `--start-at` | | Log time (RFC 3339) where the replay starts, instead of `--from`. Needs a trace with a `submit_time` column. |
| `--duration` | up to the last arrival | Seconds of replay after `--from`. No job is submitted at or after it, and the last queue sample is taken at it. |

## Submission

| Flag | Default | Description |
|---|---|---|
| `--partition` | `compute` | Slurm partition of the jobs. |
| `--job-prefix` | `bg` | Each job is named `<prefix><row index>`. The replay cancels the jobs of its user with this prefix when it ends. |
| `--time-from` | `margin` | Where the `--time` of each job comes from. `margin`: the runtime times `--time-margin`. `requested`: the `requested` column of the trace. |
| `--time-margin` | `2` | Factor over the runtime for `--time-from margin`. |
| `--exclusive` | `false` | Jobs ask for whole nodes. |
| `--chdir` | `/tmp` | Working directory of the jobs. |
| `--sbatch-arg` | | Extra `sbatch` argument for every job. Repeatable. |

## Experiment actions

These flags take JSON. A manifest given with `--scenario-file` is easier to
write: see [Scenarios](../../scenarios).

| Flag | Description |
|---|---|
| `--trigger` | An action at a moment of the trace: `{"name", "at" (s) or "submit_at" (RFC 3339), "sbatch": {"args", "script"} or "shell": {"script", "timeout" (s)}}`. Repeatable. |
| `--setup` | A step run before the replay: `{"name", "shell": {"script", "timeout" (s)}}`. Repeatable, in order. |
| `--teardown` | A step run after the replay: `{"name", "shell": {"script", "timeout" (s)}}`. Repeatable, in order. |

## Results

| Flag | Default | Description |
|---|---|---|
| `--out` | `out` | Folder for the results of the run (see [Results](../../results)). Use a new folder for each run: some files are appended to. |
| `--queue-interval` | `15` | Seconds between queue samples. `0`: none. |

## Progress reports

Optional: the replay can report its progress to the status of a
`ReplayScenario`, in the Kubernetes cluster where it runs.

| Flag | Default | Description |
|---|---|---|
| `--scenario` | | `ReplayScenario` whose status gets the progress. Empty: no reports. |
| `--scenario-namespace` | `default` | Namespace of `--scenario`. |
| `--report-interval` | `10` | Seconds between progress reports to the scenario status. |

## Exit and signals

| Exit code | Meaning |
|---|---|
| `0` | The replay ran to the end. |
| `1` | The trace cannot be read, Slurm cannot be reached or has no accounting (`sacct` fails), or the replay failed, such as a trigger or a setup step that failed. |
| `2` | A wrong command line or manifest, or a window that does not fit the trace, such as `--from` past its end or a trigger outside the window. |

On `SIGINT` (Ctrl-C) or `SIGTERM` it stops submitting, runs the teardown and
cancels its background jobs before it exits.
