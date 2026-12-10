---
title: Results
weight: 7
---

## Files of a run

Each scenario writes its results under `/out/<scenario>` of the results PVC
(chart value `replay.resultsPVC`):

| File | Content |
|---|---|
| `submit-log.jsonl` | one line per `sbatch` of the trace: row, planned and actual trace time, job id, return code |
| `triggers.jsonl` | one line per trigger: trace time, job id or exit code |
| `stages.jsonl` | one line per setup or teardown step: name, duration, exit code, output |
| `queue.jsonl` | the queue samples: allocated and idle nodes, pending jobs and the nodes they request |
| `sacct-background.txt` | Slurm accounting of the jobs of the trace |
| `sacct-others.txt` | Slurm accounting of the other jobs during the run, such as the application under test |
| `meta.json` | the configuration and the start and end of the run |

The `sacct` files have the columns
`JobID|JobName|State|Submit|Start|End|NNodes|NodeList`.

On the local test cluster the results are already on your machine, in
`runs/<scenario>` of the repository. Draw a run:

```sh
just plot runs/hello-world        # writes runs/hello-world/queue.png
```

On another cluster, copy the folder from the PVC first, and draw it with
`python3 scripts/plot_run.py <folder>`.

The figure shows the nodes allocated (top) and the nodes requested by pending
jobs (bottom) over trace time, with each job that is not part of the trace on
its own. See the [quick start](../getting-started/quick-start) for an
example.

## Metrics

The operator serves Prometheus metrics on port 8080 at `/metrics`, updated at
each sample of the queue (`testbed.queueInterval`):

| Metric | Labels | Type |
|---|---|---|
| `kubs_job_nodes`, `kubs_jobs` | `state` (running, pending), `kind` | gauge |
| `kubs_job_detail_nodes` | `name`, `state`, `kind`, only jobs that are not background | gauge |
| `kubs_partition_nodes` | `state` (allocated, idle, other) | gauge |
| `kubs_last_sample_timestamp_seconds` | | gauge |
| `kubs_active_scenario`, `kubs_trace_time_seconds`, `kubs_scenario_submitted_jobs` | `scenario` | gauge |
| `kubs_cleanings_total` | | counter |
| `kubs_leftover_background_jobs` | | gauge |
| `kubs_slurm_errors_total` | `command` | counter |

`kind` is `background` for the jobs of the trace and `user` for any other
job. The queue metrics are exact at each sample, but a job that starts and
ends between two samples is not seen: for waits and throughput, use the
`sacct` files of the run.

## Dashboard

With the Prometheus Operator installed, `serviceMonitor.enabled=true` scrapes
the operator and `grafanaDashboard.enabled=true` adds the "kubs: Slurm queue"
dashboard for the Grafana sidecar: the active scenario, the nodes and jobs
running and queued, and the user jobs.

For short runs, sample faster. `serviceMonitor.scrapeTimeout` must not exceed
`serviceMonitor.interval`, or Prometheus drops the target:

```sh
helm upgrade kubs charts/kubs -n kubs --reuse-values \
  --set testbed.queueInterval=2s \
  --set serviceMonitor.interval=2s --set serviceMonitor.scrapeTimeout=2s
```
