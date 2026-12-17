---
title: Documentation
---

kubs is a workload emulator for Slurm. It runs on Kubernetes and replays a
workload trace by submitting its jobs to a Slurm cluster at their times. The
scheduler is the real Slurm and the jobs of the trace are emulated.

kubs reaches Slurm over SSH, as a user would: on a login node of an HPC
cluster, or on the login pod of a [Slinky](https://github.com/SlinkyProject)
cluster. So far kubs has been tested on Slinky. See
[How it works](how-it-works).

Runs are not deterministic: compare repetitions, not single runs.

{{< callout type="warning" >}}
kubs is alpha software. The API (`kubs.bsc.es/v1alpha1`) may change between
releases.
{{< /callout >}}

The replay technique comes from *MPI Malleability Validation under Replayed
Real-World HPC Conditions* (Iserte et al.,
[arXiv 2604.26576](https://arxiv.org/abs/2604.26576)).

{{< cards >}}
  {{< card link="getting-started/quick-start" title="Quick start" subtitle="A 30 s trace with one job of your own, with the replay binary and no Kubernetes." >}}
  {{< card link="getting-started/kubernetes" title="Hello world on Kubernetes" subtitle="The same experiment with the operator, its status and Grafana." >}}
  {{< card link="concepts" title="Concepts" subtitle="The testbed, the scenario and what kubs does in Slurm." >}}
  {{< card link="how-it-works" title="How it works" subtitle="The SSH connection to Slurm, how the jobs are submitted and what they are." >}}
  {{< card link="scenarios" title="Scenarios" subtitle="Traces, windows, triggers, setup and teardown." >}}
  {{< card link="results" title="Results" subtitle="Output files, metrics, the dashboard and the figure of a run." >}}
{{< /cards >}}
