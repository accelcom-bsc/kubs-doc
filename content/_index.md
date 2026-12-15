---
title: kubs
layout: hextra-home
---

{{< hextra/hero-badge >}}
  <span>Alpha</span>
  <span>·</span>
  <span>kubs.bsc.es/v1alpha1</span>
{{< /hextra/hero-badge >}}

<div class="hx:mt-6 hx:mb-6">
{{< hextra/hero-headline >}}
  Replay real HPC workloads&nbsp;<br class="hx:sm:block hx:hidden" />on a real Slurm scheduler
{{< /hextra/hero-headline >}}
</div>

<div class="hx:mb-12">
{{< hextra/hero-subtitle >}}
  kubs replays a workload trace by submitting its jobs to a Slurm cluster
  at their times.&nbsp;<br class="hx:sm:block hx:hidden" />Run your own
  jobs in that queue and watch how Slurm treats them.
{{< /hextra/hero-subtitle >}}
</div>

<div class="hx:mb-6">
{{< hextra/hero-button text="Quick start" link="docs/getting-started/quick-start" >}}
{{< hextra/hero-button text="Documentation" link="docs" style="background: transparent; border: 1px solid currentColor; color: inherit;" >}}
</div>

<figure class="hx:mt-6 hx:mb-12">
  <img src="images/kubs-dashboard.gif" alt="The kubs Grafana dashboard during a replay on a 6-node partition." style="width: 100%; border-radius: 0.75rem; border: 1px solid rgba(127,127,127,0.25);" />
  <figcaption class="hx:mt-4 hx:text-sm hx:text-gray-500 hx:dark:text-gray-400">
    A replay on a 6-node partition, in the Grafana dashboard of kubs. Grey:
    the jobs of the trace. Dotted line: the partition size. In colour: jobs
    submitted by hand, which wait in the queue and then run.
  </figcaption>
</figure>

<div class="content hx:mb-6">

kubs replays workload traces on a real Slurm cluster. It recreates the jobs
of the trace, with their nodes, runtime and submit time, and Slurm schedules
them with its backfill, priorities and limits. kubs runs on Kubernetes and
reaches Slurm over SSH, as a user would: on a login node of an HPC cluster,
or on the login pod of a [Slinky](https://github.com/SlinkyProject) cluster.

The replay technique comes from *MPI Malleability Validation under Replayed
Real-World HPC Conditions* (Iserte et al.,
[arXiv 2604.26576](https://arxiv.org/abs/2604.26576)).

</div>
