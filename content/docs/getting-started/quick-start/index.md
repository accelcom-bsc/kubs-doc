---
title: "Quick start: hello world"
weight: 1
---

This guide runs the smallest useful kubs experiment:

- a Slurm cluster of 4 nodes,
- a 30 s trace of short background jobs that arrive every few seconds,
- one job of our own, `hello`, that enters at second 15, takes 1 node and
  prints `hello world`.

At the end you get a figure of the run and, with monitoring, the same run in
Grafana.

Clone the [kubs repository](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs)
and run every command from its root. The examples and scripts of this guide
are there.

## 1. A cluster with kubs

{{< tabs >}}

{{< tab name="Local cluster" >}}
If you have no cluster, the repository brings up a local test cluster: Kind with Slinky, and kubs. It takes about 15 minutes.

Requirements:

- Docker, with some 8 GB of free memory.
- [Nix](https://nixos.org/download/), which brings the rest of the tools
  (`kind`, `helm`, `kubectl`, Go, `just`). Without Nix, install those by
  hand.

Run every command inside `nix develop`, from the root of the repository:

```sh
nix develop
just cluster-up 4          # Kind, cert-manager and Slinky with 4 compute nodes (minutes)
just cluster-monitoring    # optional: Prometheus and Grafana (minutes)
just cluster-deploy        # builds kubs from this checkout and installs it
```

The test cluster has its own kubeconfig, in the repository, so
`~/.kube/config` is not touched. `just` finds it alone, but `kubectl` needs
it:

```sh
export KUBECONFIG=$PWD/.kube/kind-kubs
```

{{< callout type="info" >}}
Run this `export` again in every new terminal, or `kubectl` tries
`localhost:8080` and fails.
{{< /callout >}}

The testbed is the Slurm cluster as kubs sees it. Check it sees the 4 nodes:

```console
$ kubectl -n kubs get replaytestbed kubs
NAME   ACTIVE   ALLOC   IDLE   PENDING   AGE
kubs            0       4      0         1m
```
{{< /tab >}}

{{< tab name="Your cluster" >}}
If you have a Slurm cluster, kubs needs a Kubernetes cluster to run in, and
an SSH host for Slurm that its pods reach: a login node, or the login pod of
[Slinky](https://github.com/SlinkyProject). Slurm needs accounting and a partition of at least 3 nodes. 4 nodes give the results shown in this guide.

Install kubs as [Install](../../install) explains, then check that the
testbed sees the Slurm nodes:

```console
$ kubectl -n kubs get replaytestbed kubs
NAME   ACTIVE   ALLOC   IDLE   PENDING   AGE
kubs            0       4      0         1m
```

{{< callout type="warning" >}}
Between scenarios kubs cancels only its own background jobs. A `shell` action
runs any script as the SSH user: read [Security](../../security) first.
{{< /callout >}}
{{< /tab >}}

{{< /tabs >}}

## 2. The experiment

The trace is [`examples/hello-world/trace.csv`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/hello-world/trace.csv).
Each row is a job of the original workload: when it arrived (`t`, seconds),
how many nodes it used, how long it ran, its user, and the time it requested.
kubs submits each row to Slurm at its time as a job that sleeps for its
runtime:

```csv
t,nodes,runtime,user,requested
0.0,2,8.0,1,60
2.5,1,12.0,2,60
5.0,1,6.0,3,60
...
26.0,1,4.0,1,60
```

The scenario is [`examples/hello-world/scenario.yaml`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/hello-world/scenario.yaml).
It names the trace, how to submit it, and a trigger: our job, submitted at
second 15 of the trace on the same clock as the background jobs.

```yaml
apiVersion: kubs.bsc.es/v1alpha1
kind: ReplayScenario
metadata:
  name: hello-world
spec:
  trace:
    configMap:
      name: hello-world
  duration: 40s             # keep recording after the last arrival (26 s)
  submission:
    timeFrom: requested     # --time from the requested column
    exclusive: true         # whole nodes, as in the original system
  triggers:
    - name: hello
      at: 15s
      sbatch:
        args: ["--nodes=1", "--time=1"]
        script: |
          #!/bin/bash
          echo "hello world from $(hostname)"
          sleep 10
```

## 3. Run it

Put the trace in a ConfigMap and create the scenario:

```sh
kubectl -n kubs create configmap hello-world --from-file=trace.csv=examples/hello-world/trace.csv
kubectl -n kubs apply -f examples/hello-world/scenario.yaml
kubectl -n kubs get replayscenario hello-world -w
```

The scenario waits for the testbed, which cancels the background jobs left
by a previous scenario, then replays the
trace. `SUBMITTED` counts the background jobs:

```console
NAME          PHASE       TRACE TIME       SUBMITTED   AGE
hello-world   Pending                                  0s
hello-world   Running     10.009573588s    4           11s
hello-world   Running     20.008618406s    7           21s
hello-world   Running     30.010657187s    9           31s
hello-world   Succeeded   40.098384213s    9           44s
```

## 4. Our job

The trigger records the id Slurm gave our job:

```console
$ kubectl -n kubs get replayscenario hello-world -o jsonpath='{.status.triggers}'
[{"jobId":"27","name":"hello","traceTime":"15.000261237s"}]
```

`sacct` on the Slurm login node shows it among the background jobs (`bg0`,
`bg1`...). The ids grow from one run to the next. On the local test cluster
the login node is a pod:

```sh
LOGIN=$(kubectl -n slurm get pod -l app.kubernetes.io/component=login -o name | head -1)
kubectl -n slurm exec $LOGIN -- sacct -X -o JobID,JobName,NNodes,State,Submit,Start,End,NodeList
```

```console
JobID           JobName   NNodes      State              Submit               Start                 End        NodeList
------------ ---------- -------- ---------- ------------------- ------------------- ------------------- ---------------
21                  bg0        2  COMPLETED 2026-12-09T22:35:48 2026-12-09T22:35:48 2026-12-09T22:35:57   compute-[0-1]
22                  bg1        1  COMPLETED 2026-12-09T22:35:51 2026-12-09T22:35:51 2026-12-09T22:36:04       compute-2
23                  bg2        1  COMPLETED 2026-12-09T22:35:53 2026-12-09T22:35:54 2026-12-09T22:36:00       compute-3
24                  bg3        3  COMPLETED 2026-12-09T22:35:56 2026-12-09T22:36:00 2026-12-09T22:36:07 compute-[0-1,3]
25                  bg4        1  COMPLETED 2026-12-09T22:35:59 2026-12-09T22:36:04 2026-12-09T22:36:13       compute-2
26                  bg5        2  COMPLETED 2026-12-09T22:36:02 2026-12-09T22:36:07 2026-12-09T22:36:15   compute-[0-1]
27                hello        1  COMPLETED 2026-12-09T22:36:03 2026-12-09T22:36:07 2026-12-09T22:36:17       compute-3
28                  bg6        1  COMPLETED 2026-12-09T22:36:07 2026-12-09T22:36:13 2026-12-09T22:36:19       compute-2
29                  bg7        2  COMPLETED 2026-12-09T22:36:10 2026-12-09T22:36:15 2026-12-09T22:36:20   compute-[0-1]
30                  bg8        1  COMPLETED 2026-12-09T22:36:14 2026-12-09T22:36:17 2026-12-09T22:36:21       compute-3
```

Its output is on the node that ran it, in `/tmp`, the working directory of
the submission. On the local test cluster, node `compute-3` is the pod
`slurm-compute-compute-3`. On your cluster, read `/tmp/slurm-27.out` on the
node that ran the job, however you reach that node:

```console
$ kubectl -n slurm exec slurm-compute-compute-3 -c slurmd -- cat /tmp/slurm-27.out
hello world from compute-3
```

## 5. The results of the run

Each scenario writes its results in a folder named after it, `hello-world/`:

| File | Content |
|---|---|
| `submit-log.jsonl` | each job of the trace submitted, with its job id |
| `triggers.jsonl` | each trigger, with its job id |
| `queue.jsonl` | the queue samples |
| `sacct-background.txt` | Slurm accounting of the jobs of the trace |
| `sacct-others.txt` | Slurm accounting of the other jobs, `hello` here |
| `meta.json` | the configuration, start and end of the run |

{{< tabs >}}

{{< tab name="Local cluster" >}}
The folder is already on your machine, in `runs/hello-world/` of the
repository: the test cluster writes the results there as the scenario runs,
and the files are yours. Draw the run:

```sh
just plot runs/hello-world        # writes runs/hello-world/queue.png
```
{{< /tab >}}

{{< tab name="Your cluster" >}}
kubs keeps the results in the PVC named in the chart value
`replay.resultsPVC`. The folder is `hello-world/`, at the root of that
volume. Without that value, the results are lost with the replay pod.

Copy the folder `hello-world/` from the volume to your machine, in the way
you reach that storage (a mount of the volume, or a pod that mounts the PVC
and `kubectl cp`). If you read the volume from outside the cluster, set
`replay.runAsUser` to your uid so the files are yours.

Then draw it with the plot script of the repository (Python 3 with
matplotlib and numpy):

```sh
python3 scripts/plot_run.py hello-world/   # writes hello-world/queue.png
```
{{< /tab >}}

{{< /tabs >}}

![Nodes allocated and nodes requested by pending jobs over the 40 s of the run](hello-world.png)

The top panel is the nodes allocated, the bottom one the nodes requested by
pending jobs. The 4 nodes are full from second 11, so `hello` waits about 4 s
in the queue (light blue) before it runs for 10 s on 1 node (dark blue).

## 6. Grafana (optional)

kubs exports Prometheus metrics and a Grafana dashboard. By default the
testbed samples the queue every 15 s, which is too slow for a 30 s run, so
sample every 2 s.

{{< tabs >}}

{{< tab name="Local cluster" >}}
It needs `just cluster-monitoring` before `just cluster-deploy`. Then:

```sh
helm upgrade kubs charts/kubs -n kubs --reuse-values \
  --set testbed.queueInterval=2s \
  --set serviceMonitor.interval=2s --set serviceMonitor.scrapeTimeout=2s
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80
```

Open <http://localhost:3000> (user `admin`, password `admin`), dashboard
"kubs: Slurm queue".
{{< /tab >}}

{{< tab name="Your cluster" >}}
It needs the Prometheus Operator and a Grafana with the dashboard sidecar.
Turn on the ServiceMonitor and the dashboard, with the labels your
Prometheus and Grafana look for (see [Helm values](../../reference/helm-values)):

```sh
helm upgrade kubs charts/kubs -n kubs --reuse-values \
  --set serviceMonitor.enabled=true --set grafanaDashboard.enabled=true \
  --set testbed.queueInterval=2s \
  --set serviceMonitor.interval=2s --set serviceMonitor.scrapeTimeout=2s
```

Open the dashboard "kubs: Slurm queue" in your Grafana.
{{< /tab >}}

{{< /tabs >}}

Run the scenario again to see it live: delete it and apply it again (step 3).
The dashboard after the run:

![The kubs dashboard in Grafana after the run](hello-world-grafana.png)

## 7. Clean up

A finished scenario stays as the record of its run, like a finished Job, and
holds nothing: another scenario can run next to it. Delete it only to run it
again with the same name:

```sh
kubectl -n kubs delete replayscenario hello-world
kubectl -n kubs delete configmap hello-world
```

On the local cluster, delete the whole cluster when you are done. The
results stay in `runs/`:

```sh
just cluster-down
```

## Next

- [`examples/scenario.yaml`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/scenario.yaml) lists every field of
  a scenario: `from`, `startAt`, `replace`, and `shell` triggers.
- [How it works](../../how-it-works) explains how kubs reaches Slurm and
  what the replayed jobs are, and [Install](../../install) how to install it
  next to an existing Slurm cluster.
- `scripts/synth_trace.py` writes synthetic traces of any size, to replay
  instead of the hello world trace.
