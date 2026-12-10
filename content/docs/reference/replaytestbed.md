---
title: ReplayTestbed
weight: 2
---

The Slurm cluster of a kubs install. It decides which scenario runs, empties
Slurm between scenarios and watches the queue. There is one per install: the
chart creates it from the [Helm values](../helm-values) `testbed.*`, named
after the release, and the operator ignores any other testbed.

```console
$ kubectl -n kubs get replaytestbed
NAME   ACTIVE   ALLOC   IDLE   PENDING   AGE
kubs            0       4      0         5d9h
```

## spec

Written by the chart from the Helm values. Change it with `helm upgrade`: the
operator follows the new spec at once. A `kubectl edit` works too, but the
next `helm upgrade` puts the values back.

| Field | Helm value | Description |
|---|---|---|
| `login.namespace` | `testbed.login.namespace` | Namespace of the Slurm login pod, where `sbatch`, `squeue` and `sinfo` run. |
| `login.selector` | `testbed.login.selector` | Label selector of the login pod. It must match the login pods of one Slurm cluster only. |
| `partition` | `testbed.partition` | Partition the scenarios load and the queue state counts. |
| `jobPrefix` | `testbed.jobPrefix` | The replayed jobs are named `<prefix><row index>`, which tells them from other jobs. |
| `queueInterval` | `testbed.queueInterval` | How often the queue state and the metrics are refreshed. |

## status

The operator writes the status. Read it with
`kubectl -n kubs get replaytestbed kubs -o yaml`.

| Field | Description |
|---|---|
| `activeScenario` | Name of the scenario that holds the testbed. Only one at a time. |
| `activeScenarioUID` | Its UID. A scenario deleted and created again with the same name is another scenario: it does not inherit the testbed, and taking it empties Slurm. |
| `queue.allocNodes`, `queue.idleNodes` | Nodes of the partition as `sinfo %A` counts them. Reserved idle nodes count as idle. |
| `queue.pendingJobs`, `queue.pendingNodes` | Pending jobs and the nodes they request (`squeue -t PD %D`). |
| `queue.observedAt` | When the counts last changed. The status is not written while they stay the same. |
| `conditions` | `Ready`: the login pod answers. `Cleaning`: the testbed is emptying Slurm between scenarios. |

## Cleaning

When a scenario is replaced or deleted, the testbed cancels every job in the
cluster, of any user, and waits until none is left before the next scenario
starts. It waits first for the replay Job of the old scenario to end, so its
teardown runs before the cancel. It never drains or changes nodes or
partitions, and never touches priorities, QOS or `AdminComment`.
