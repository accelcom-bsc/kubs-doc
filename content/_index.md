---
title: kubs
layout: hextra-home
---

{{< hextra/hero-headline >}}
Replay HPC workloads on a real Slurm scheduler
{{< /hextra/hero-headline >}}

{{< hextra/hero-subtitle >}}
kubs runs next to a Slinky Slurm cluster on Kubernetes and submits the jobs
of a workload trace at their times. The scheduler is real Slurm. Nodes and
jobs are emulated.
{{< /hextra/hero-subtitle >}}

<div style="margin-top: 1.5rem; margin-bottom: 2rem">
{{< hextra/hero-button text="Quick start" link="docs/getting-started/quick-start" >}}
</div>

{{< hextra/feature-grid >}}
  {{< hextra/feature-card title="Real scheduler" subtitle="Jobs go through real Slurm with sbatch: backfill, priorities and limits behave as on a real system." >}}
  {{< hextra/feature-card title="Declarative experiments" subtitle="A ReplayScenario names the trace, the window and the actions of the experiment, each at a moment of the trace." >}}
  {{< hextra/feature-card title="Measured" subtitle="Every run records its submissions, queue samples and Slurm accounting, with Prometheus metrics and a Grafana dashboard." >}}
{{< /hextra/feature-grid >}}
