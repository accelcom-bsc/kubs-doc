---
title: ReplayTestbed
weight: 2
---

The Slurm cluster of a kubs install. It decides which scenario runs, checks
that no background jobs are left before the next one, and watches the queue.
It never cancels or changes anything in Slurm. There is one per install: the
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
| `ssh.host` | `testbed.ssh.host` | SSH host where the Slurm commands run: a login node, or the Slinky login Service. |
| `ssh.port` | `testbed.ssh.port` | Its port, 22 by default. |
| `ssh.user` | `testbed.ssh.user` | The user kubs runs as. Any user that may submit jobs. |
| `ssh.secretName` | `testbed.ssh.secretName` | Secret of type `kubernetes.io/ssh-auth` with `ssh-privatekey` and `known_hosts`. kubs does not connect to a host whose key is not there. |
| `partition` | `testbed.partition` | Partition the scenarios load and the queue state counts. |
| `jobPrefix` | `testbed.jobPrefix` | The replayed jobs are named `<prefix><row index>`, which tells them from other jobs. |
| `queueInterval` | `testbed.queueInterval` | How often the queue state and the metrics are refreshed. |

## status

The operator writes the status. Read it with
`kubectl -n kubs get replaytestbed kubs -o yaml`.

| Field | Description |
|---|---|
| `activeScenario` | Name of the scenario that holds the testbed. Only one at a time. |
| `activeScenarioUID` | Its UID. A scenario deleted and created again with the same name is another scenario: it does not inherit the testbed and waits in the queue like any other. |
| `queue.allocNodes`, `queue.idleNodes` | Nodes of the partition as `sinfo %A` counts them. Reserved idle nodes count as idle. |
| `queue.pendingJobs`, `queue.pendingNodes` | Pending jobs and the nodes they request (`squeue -t PD %D`). |
| `queue.observedAt` | When the counts last changed. The status is not written while they stay the same. |
| `conditions` | `Ready`: Slurm answers over SSH and has accounting. `Cleaning`: the testbed waits for Slurm to be clean before the next scenario. Reason `BackgroundLeft`: a replay left background jobs, listed in the message, and the next scenario waits until you cancel them. |

## Cleaning

The testbed never cancels or changes anything in Slurm. Each replay cancels
its own background jobs, the jobs of the SSH user named
`<prefix><row index>`, when it ends, after its teardown. Before the next
scenario starts, the testbed waits for the replay Job of the old scenario
to end, then checks that Slurm lists none of those jobs. A replay killed
before it could cancel them leaves them behind: the testbed sets `Cleaning`
with reason `BackgroundLeft` and their ids, sets
`kubs_leftover_background_jobs`, and the next scenario waits until you
cancel them:

```sh
scancel <ids from the message>
```

The jobs of the experiment are the scenario's to cancel in its teardown.
