---
title: Documentation
---

kubs is a workload emulator for Slurm on Kubernetes. It runs next to a
[Slinky](https://github.com/SlinkyProject) Slurm cluster and replays a
workload trace by submitting its jobs to Slurm at their times. The scheduler
is the real Slurm. The nodes and the jobs are emulated.

Runs are not deterministic: compare repetitions, not single runs.

{{< callout type="warning" >}}
kubs is alpha software. The API (`kubs.bsc.es/v1alpha1`) may change between
releases.
{{< /callout >}}

The replay technique comes from *MPI Malleability Validation under Replayed
Real-World HPC Conditions* (Iserte et al.,
[arXiv 2604.26576](https://arxiv.org/abs/2604.26576)).

{{< cards >}}
  {{< card link="getting-started/quick-start" title="Quick start" subtitle="A 30 s trace on a local 4-node cluster, with one job of your own." >}}
  {{< card link="concepts" title="Concepts" subtitle="The testbed, the scenario and what kubs does in Slurm." >}}
  {{< card link="scenarios" title="Scenarios" subtitle="Traces, windows, triggers, setup and teardown." >}}
  {{< card link="results" title="Results" subtitle="Output files, metrics, the dashboard and the figure of a run." >}}
{{< /cards >}}
