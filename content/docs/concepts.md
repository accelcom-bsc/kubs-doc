---
title: Concepts
weight: 2
---

kubs adds two resources in `kubs.bsc.es/v1alpha1` and one operator. One
install drives one Slurm cluster.

## ReplayTestbed

The Slurm cluster of an install. The chart creates it from its values, one
per install, named after the release.

- **One scenario at a time.** It decides which scenario is active. A scenario
  created while another runs waits in a queue, and the oldest waiting runs
  next.
- **No background jobs left between scenarios.** Each replay cancels its
  own background jobs when it ends. Before a scenario starts, the testbed
  checks that none is left. It never cancels them: if a killed replay left
  some, it holds the next scenario until you cancel them. Other jobs are the scenario's to handle in its setup and
  teardown.
- **The queue state.** It samples the partition every `testbed.queueInterval`
  and reports it in its `status` and as Prometheus metrics, whether a
  scenario runs or not.

It never drains or changes nodes or partitions, and never touches
priorities, QOS or `AdminComment`.

```console
$ kubectl -n kubs get replaytestbed kubs
NAME   ACTIVE   ALLOC   IDLE   PENDING   AGE
kubs            0       4      0         5d9h
```

## ReplayScenario

One run of a trace, created in the install namespace. It names:

- the trace, in a ConfigMap or a PVC,
- where in the trace to start (`from` in trace time, or `startAt` in log
  time) and how much of it to replay (`duration`),
- the `sbatch` options of the replayed jobs,
- the actions of the experiment: triggers, setup and teardown steps.

The operator runs it as a Job that submits the jobs to Slurm over SSH. See
[How it works](../how-it-works). See [Scenarios](../scenarios) for every field.

```console
$ kubectl -n kubs get replayscenario
NAME          PHASE       TRACE TIME      SUBMITTED   AGE
hello-world   Succeeded   40.098384213s   9           44s
```

A scenario goes through `Pending` (waiting for the testbed), `Running`, and
ends as `Succeeded`, `Failed` or `Superseded` (replaced by another one).

## Emulation, not simulation

kubs is an emulator. The scheduler is the real Slurm, with its backfill,
priorities and limits. The jobs sleep for the runtime of the trace, on
whatever nodes the cluster has: real machines, or pods as in the local test
cluster. Two runs of the same trace differ, because Slurm makes
its decisions on real time: conclusions come from repetitions, not from one
run.
