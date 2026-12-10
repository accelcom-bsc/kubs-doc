---
title: "Quick start: hello world"
weight: 1
---

This guide runs the smallest useful kubs experiment on a local test cluster:

- a Slurm cluster of 4 nodes in Kind, with Slinky,
- a 30 s trace of short background jobs that arrive every few seconds,
- one job of our own, `hello`, that enters at second 15, takes 1 node and
  prints `hello world`.

At the end you get a figure of the run and, if you install the monitoring,
the same run in Grafana. It takes about 15 minutes, most of it bringing the
cluster up.

## Requirements

- Docker, with some 8 GB of free memory.
- [Nix](https://nixos.org/download/), which brings the rest of the tools
  (`kind`, `helm`, `kubectl`, Go, `just`). Without Nix, install those by hand.

Clone the [kubs repository](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs)
and run every command from its root, inside `nix develop`. The test
cluster has its own kubeconfig, so `~/.kube/config` is not touched:

```sh
nix develop
export KUBECONFIG=$PWD/.kube/kind-kubs
```

## 1. Bring the cluster up

```sh
just cluster-up 4          # Kind, cert-manager and Slinky with 4 compute nodes (minutes)
just cluster-monitoring    # optional: Prometheus and Grafana (minutes)
just cluster-deploy        # builds the kubs images and installs the chart
```

The testbed is the Slurm cluster as kubs sees it. Check it sees the 4 nodes:

```console
$ kubectl -n kubs get replaytestbed kubs
NAME   ACTIVE   ALLOC   IDLE   PENDING   AGE
kubs            0       4      0         1m
```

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

The scenario waits for the testbed, which empties Slurm, then replays the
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

`sacct` in the Slurm login pod shows it among the background jobs (`bg0`,
`bg1`...). The ids grow from one run to the next:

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
the submission. Node `compute-3` is the pod `slurm-compute-compute-3`:

```console
$ kubectl -n slurm exec slurm-compute-compute-3 -c slurmd -- cat /tmp/slurm-27.out
hello world from compute-3
```

## 5. The figure of the run

Copy the results of the run and draw them:

```sh
just cluster-fetch hello-world runs/hello-world
just plot runs/hello-world        # writes runs/hello-world/queue.png
```

![Nodes allocated and nodes requested by pending jobs over the 40 s of the run](hello-world.png)

The top panel is the nodes allocated, the bottom one the nodes requested by
pending jobs. The 4 nodes are full from second 11, so `hello` waits about 4 s
in the queue (light blue) before it runs for 10 s on 1 node (dark blue).

`runs/hello-world` also has the raw data: `submit-log.jsonl` (each
submission), `triggers.jsonl`, `queue.jsonl` (queue samples) and the `sacct`
of the background jobs and of the other jobs.

## 6. Grafana (optional)

With `just cluster-monitoring` installed before `just cluster-deploy`, kubs
also exports its metrics and a dashboard. By default the testbed samples the
queue every 15 s, which is too slow for a 30 s run. Sample every 2 s:

```sh
helm upgrade kubs charts/kubs -n kubs --reuse-values \
  --set testbed.queueInterval=2s \
  --set serviceMonitor.interval=2s --set serviceMonitor.scrapeTimeout=2s
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80
```

Open <http://localhost:3000> (user `admin`, password `admin`), dashboard
"kubs: Slurm queue", and run the scenario again (step 3, after
`kubectl -n kubs delete replayscenario hello-world`).

![The kubs dashboard in Grafana after the run](hello-world-grafana.png)

## 7. Clean up

```sh
kubectl -n kubs delete replayscenario hello-world
kubectl -n kubs delete configmap hello-world
just cluster-down                 # deletes the Kind cluster
```

## Next

- [`examples/scenario.yaml`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/scenario.yaml) lists every field of
  a scenario: `from`, `startAt`, `replace`, and `shell` triggers.
- [Concepts](../../concepts) explains how kubs works, and
  [Install](../../install) how to install it next to an existing Slinky
  cluster.
- `scripts/synth_trace.py` writes synthetic traces of any size, to replay
  instead of the hello world trace.
