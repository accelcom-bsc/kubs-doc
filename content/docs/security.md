---
title: Security
weight: 8
---

## What kubs does in Slurm

- **When a replay ends, it cancels its own background jobs**: the jobs of
  its SSH user named `<prefix><row index>`, by job id. It never cancels other
  jobs, of the experiment or of other users. The testbed never cancels
  anything: if a killed replay left background jobs, it holds the next
  scenario until you cancel them. A scenario that needs an empty Slurm checks
  it in its `setup`, and cancels its own jobs in its `teardown`. Other users
  share the nodes with the replay, so for clean results run kubs on a Slurm
  cluster that exists for the experiments.
- While a scenario is active, it only submits jobs and reads the queue and
  the accounting.
- It never drains or changes nodes or partitions, and never touches
  priorities, QOS or `AdminComment`.

## Shell steps and triggers

{{< callout type="error" >}}
**`shell` is dangerous,** in triggers and in setup and teardown steps. kubs
runs the script as written on the SSH host, as the user of the testbed, and
does not check it. A script can cancel every job, drain nodes or delete files, and
kubs does not undo it when the scenario ends.
{{< /callout >}}

Whoever can create a `ReplayScenario` can run anything on the SSH host, as
the user kubs runs there. If that user is root, it can read the key that
authenticates Slurm (munge or `slurm.key`). So creating a scenario is close to
being a Slurm administrator: a script, or an sbatch trigger with `--uid`, can
act as any Slurm user and run jobs as root on the compute nodes. Grant the
right to create scenarios only to those you would trust with that.

## Permissions

- The operator and the replay Jobs reach Slurm over SSH, with the key in
  the Secret of the testbed. The operator may read only that Secret, and the
  replay Jobs mount it read-only. Nothing of kubs has rights in the Slurm
  namespace.
- A Kubernetes Secret is not encrypted. In production keep the key in a
  secret manager: see [Keep the key safe](../how-it-works#keep-the-key-safe).
- Anyone who can create a pod in the install namespace can mount that
  Secret, and so act as the Slurm user of kubs. Let only trusted users create
  pods there.
- In the install namespace, the operator manages Jobs, its testbed and the
  scenarios, and lists pods. The chart creates these roles: see
  `charts/kubs/README.md`.
- The pods of kubs pass the restricted Pod Security Standard.
