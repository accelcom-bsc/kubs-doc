---
title: Security
weight: 7
---

## What kubs does in Slurm

- **Between scenarios, it cancels every job in the cluster**, of any user,
  so the next trace starts from an empty queue. Run kubs on a Slurm cluster
  that exists for the experiments, not on one with other users.
- While a scenario is active, it only submits jobs and reads the queue and
  the accounting.
- It never drains or changes nodes or partitions, and never touches
  priorities, QOS or `AdminComment`.

## Shell steps and triggers

{{< callout type="error" >}}
**`shell` is dangerous,** in triggers and in setup and teardown steps. kubs
runs the script as written, with the rights of the Slurm login pod, and does
not check it. A script can cancel every job, drain nodes or delete files, and
kubs does not undo it when the scenario ends.
{{< /callout >}}

Whoever can create a `ReplayScenario` can run anything in the login pod. On a
shared cluster, grant that only to those who can already use the login pod.

## Permissions

- The operator reads and runs commands in the Slurm login pod (`pods/exec`
  in the Slinky namespace) and manages Jobs, its testbed and the scenarios in
  the install namespace. The chart creates these roles: see
  `charts/kubs/README.md`.
- The pods of kubs pass the restricted Pod Security Standard.
