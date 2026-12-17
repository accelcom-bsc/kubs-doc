---
title: Metrics
weight: 5
---

The operator serves Prometheus metrics on port 8080 at `/metrics`. The chart
value `serviceMonitor.enabled` creates a ServiceMonitor for them (see
[Helm values](../helm-values)). The queue metrics are updated at each sample
of the queue, every `testbed.queueInterval`, whether a scenario runs or not.

| Metric | Labels | Type | Meaning |
|---|---|---|---|
| `kubs_job_nodes` | `state`, `kind` | gauge | Nodes held by running jobs, or asked for by pending ones. |
| `kubs_jobs` | `state`, `kind` | gauge | Jobs of the partition. |
| `kubs_job_detail_nodes` | `name`, `state`, `kind` | gauge | Nodes of each job that is not background, by job name. |
| `kubs_partition_nodes` | `state` | gauge | Nodes of the partition: `allocated`, `idle` or `other` (down, drained...). |
| `kubs_last_sample_timestamp_seconds` | | gauge | Unix time of the last successful sample of the queue. |
| `kubs_active_scenario` | `scenario` | gauge | 1 for the scenario that holds the testbed. |
| `kubs_trace_time_seconds` | `scenario` | gauge | Trace time the active scenario has reached. |
| `kubs_scenario_submitted_jobs` | `scenario` | gauge | Jobs of the active scenario that Slurm accepted. |
| `kubs_cleanings_total` | | counter | Times the testbed found Slurm without background jobs before a scenario. |
| `kubs_leftover_background_jobs` | | gauge | Background jobs a replay left in Slurm. Above 0, the next scenario waits until someone cancels them. |
| `kubs_slurm_errors_total` | `command` | counter | Slurm commands of the operator that failed or exited non-zero. |

- `state` is `running` or `pending` for jobs.
- `kind` is `background` for the jobs of the trace and `user` for any other
  job.
- The metrics of the active scenario come from what its replay last
  reported, every 10 s.
- A job that starts and ends between two samples is not seen. For waits and
  throughput, use the `sacct` files of the run (see [Results](../../results)).
