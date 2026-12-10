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

Whoever can create a `ReplayScenario` can run anything in the login pod, as
the user kubs runs there. That user is usually root, and can read the key that
authenticates Slurm (munge or `slurm.key`). So creating a scenario is close to
being a Slurm administrator: a script, or an sbatch trigger with `--uid`, can
act as any Slurm user and run jobs as root on the compute nodes. Grant the
right to create scenarios only to those you would trust with that.

## Permissions

- The operator and the replay Jobs run commands in the Slurm login pod. For
  that they may list pods and exec into them in its namespace. Kubernetes
  cannot limit exec to the login pod, so they may exec into **every** pod of
  that namespace. With Slinky, slurmctld, slurmdbd and the accounting
  database live in the same namespace. When you can, put the login pod in a
  namespace of its own.
- Anyone who can create a pod in the install namespace can run it with the
  service account of the replay, and so exec into those pods. Let only
  trusted users create pods there.
- In the install namespace, the operator manages Jobs, its testbed and the
  scenarios, and lists pods. The chart creates these roles: see
  `charts/kubs/README.md`.
- The pods of kubs pass the restricted Pod Security Standard.
