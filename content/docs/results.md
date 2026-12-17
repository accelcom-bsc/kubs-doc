---
title: Results
weight: 7
---

Each run leaves its results as files, which you can draw as a figure. While
it runs, the queue is also visible live in Grafana.

## Files of a run

Each scenario writes its results in a folder named after it:

- **With the operator,** in `/out/<scenario>` of the PVC named in the chart
  value `replay.resultsPVC`. Without that value, the results are lost with
  the replay pod.
- **With the `replay` binary,** in the folder given with `--out`.
- **On the local test cluster,** in `runs/<scenario>` of the repository: the
  test cluster writes them to your machine as the scenario runs.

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
`JobID|JobName|State|Submit|Start|End|NNodes|NodeList`. They are the source
for waits and run times: the queue samples miss a job that starts and ends
between two samples.

## The figure

`scripts/plot_run.py` draws one figure per results folder, `queue.png`
inside it (Python 3 with matplotlib and numpy):

```sh
python3 scripts/plot_run.py runs/hello-world        # or: just plot runs/hello-world
```

The top panel shows the nodes allocated, the bottom one the nodes requested
by pending jobs, over trace time. Each job that is not part of the trace,
such as a trigger's job, has its own colour. `--out DIR` writes the figures
elsewhere. See the [quick start](../getting-started/quick-start) for an
example.

## Live in Grafana

The operator exports the queue as Prometheus metrics, and the chart can add
the Grafana dashboard "kubs: Slurm queue": the active scenario, its trace
time, the nodes and jobs running and queued, and the user jobs. It needs the
Prometheus Operator and a Grafana with the dashboard sidecar:

```sh
helm upgrade kubs charts/kubs -n kubs --reuse-values \
  --set serviceMonitor.enabled=true --set grafanaDashboard.enabled=true
```

The testbed samples the queue every `testbed.queueInterval`, 15 s by
default. For short runs, sample faster, and scrape as often:

```sh
helm upgrade kubs charts/kubs -n kubs --reuse-values \
  --set testbed.queueInterval=2s \
  --set serviceMonitor.interval=2s --set serviceMonitor.scrapeTimeout=2s
```

`serviceMonitor.scrapeTimeout` must not exceed `serviceMonitor.interval`,
or Prometheus drops the target. The `replay` binary run by hand exports no
metrics. [Metrics](../reference/metrics) lists every metric.
