---
title: "Hello world on Kubernetes"
weight: 2
---

This guide runs the experiment of the [Quick start](../quick-start) with the
kubs operator instead of the binary:

- a Slurm cluster of 4 nodes,
- a 30 s trace of short background jobs that arrive every few seconds,
- one job of our own, `hello`, that enters at second 15, takes 1 node and
  prints `hello world`.

The operator adds what the binary does not have: a queue of scenarios, one
at a time on the cluster, their `status` in Kubernetes, and Prometheus
metrics with a Grafana dashboard.

The charts, examples and scripts of this guide are in the
[kubs repository](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs).
Clone the tag of a release, listed in
[Tags](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/tags), and
run every command from its root:

```sh
export VERSION=0.8.1         # nix develop below keeps it
git clone --branch v$VERSION https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs.git
cd kubs
```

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
just cluster-up 4             # Kind, cert-manager and Slinky with 4 compute nodes (minutes)
just cluster-monitoring       # optional: Prometheus and Grafana (minutes)
just cluster-deploy $VERSION  # installs kubs with the published images of the release
```

The test cluster has its own kubeconfig, in the repository, so
`~/.kube/config` is not touched. `just` finds it alone, but `kubectl` needs
it:

```sh
export KUBECONFIG=$PWD/.kube/kind-kubs
```

{{< callout type="warning" >}}
The `export` lasts only in this terminal. In a new one, `cd` to the
repository and run it again. Without it `kubectl` fails with
`The connection to the server localhost:8080 was refused`.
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

The trace and the scenario are those of the Quick start, explained in
[The experiment](../quick-start/#3-the-experiment):
[`examples/hello-world/trace.csv`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/hello-world/trace.csv)
and [`examples/hello-world/scenario.yaml`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/hello-world/scenario.yaml).
On Kubernetes the trace goes in the ConfigMap that `spec.trace` names.

## 3. Run it

Put the trace in a ConfigMap and create the scenario:

```sh
kubectl -n kubs create configmap hello-world --from-file=trace.csv=examples/hello-world/trace.csv
kubectl -n kubs apply -f examples/hello-world/scenario.yaml
kubectl -n kubs get replayscenario hello-world -w
```

The scenario waits until it holds the testbed, then replays the trace.
`SUBMITTED` counts the background jobs:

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

Its output is on the node that ran it, in `slurm-<job id>.out` in the home
directory of the SSH user: Slurm writes it in the directory the job was
submitted from, and the trigger sets no `--chdir`. On the local test
cluster the user is `root`, and node `compute-3` is the pod
`slurm-compute-compute-3`. The job id and the node change from run to run:
take them from the scenario and from `sacct`.

```sh
id=$(kubectl -n kubs get replayscenario hello-world -o jsonpath='{.status.triggers[0].jobId}')
node=$(kubectl -n slurm exec deployment/slurm-login -- sacct -n -X -j $id -o NodeList%30 | tr -d ' ')
kubectl -n slurm exec slurm-compute-$node -c slurmd -- cat /root/slurm-$id.out
```

```console
hello world from compute-3
```

The other `slurm-<id>.out` files, in `/tmp` of the nodes, are those of the
background jobs. They are empty: those jobs only sleep.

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

Run the scenario again to see it live. Delete the results of the first run
first: the new run writes in the same folder, and the queue samples of both
runs would mix.

```sh
rm -rf runs/hello-world
kubectl -n kubs delete replayscenario hello-world
kubectl -n kubs apply -f examples/hello-world/scenario.yaml
```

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
