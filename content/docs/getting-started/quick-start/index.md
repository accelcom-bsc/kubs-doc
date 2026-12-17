---
title: "Quick start: hello world"
weight: 1
---

This guide runs the smallest useful kubs experiment with the `replay`
binary, without Kubernetes:

- a Slurm partition of 4 nodes,
- a 30 s trace of short background jobs that arrive every few seconds,
- one job of our own, `hello`, that enters at second 15, takes 1 node and
  prints `hello world`.

At the end you get the accounting of every job and a figure of the run.

## 0. Dependencies

This guide needs a few tools and the `replay` binary. The quickest way to get
them all is the [Nix](https://nixos.org/download/) environment of kubs: this
command opens a shell with every tool at the versions the guide was validated
with, and the `replay` binary of the release.

```sh
nix develop 'git+https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs?ref=refs/tags/v0.8.1#quickstart'
```

Without Nix, install them by hand:

- `curl`, `ssh` and `ssh-keyscan`.
- Python 3 with matplotlib, to draw the figure.
- For the local Slurm only: Docker with some 8 GB of free memory, `git`,
  [kind](https://kind.sigs.k8s.io/), [Helm](https://helm.sh/) and
  [kubectl](https://kubernetes.io/docs/tasks/tools/).

## 1. Get the binary and the example

Make a folder for the guide and run every command from there:

```sh
export VERSION=0.8.1
mkdir kubs-hello && cd kubs-hello
```

{{< tabs >}}

{{< tab name="With Nix" >}}
The shell of step 0 already has the binary:

```sh
replay -h
```
{{< /tab >}}

{{< tab name="Without Nix" >}}
Download the binary of your platform, `linux-amd64`, `linux-arm64`,
`darwin-amd64` or `darwin-arm64`, and check it against the hashes of the
release:

```sh
platform=linux-amd64
bin=https://gitlab.bsc.es/api/v4/projects/7435/packages/generic/replay/$VERSION
curl -fLO $bin/replay-$platform
curl -fLO $bin/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS    # shasum -a 256 -c on macOS
chmod +x replay-$platform && mv replay-$platform replay
export PATH="$PWD:$PATH"
replay -h
```

If a new terminal says `replay: command not found`, run the `export` again
there.
{{< /tab >}}

{{< /tabs >}}

The binary is static, so you can copy it to a login node as it is.

The guide needs three files of the
[kubs repository](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs):
the trace, the scenario and the plot script:

```sh
base=https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/raw/v$VERSION
curl -fLO $base/examples/hello-world/trace.csv
curl -fLO $base/examples/hello-world/scenario.yaml
curl -fLO $base/scripts/plot_run.py
```

## 2. A Slurm cluster to run on

The replay submits jobs to a real Slurm. It needs a partition of at least 3
nodes, 4 for the results of this guide, with accounting.

{{< tabs >}}

{{< tab name="I have a Slurm cluster" >}}
Any Slurm where you can submit jobs works. The guide uses the partition
`compute`: if yours has another name, add `--partition <name>` to the
`replay` commands.
{{< /tab >}}

{{< tab name="I have no Slurm" >}}
The kubs repository brings up a local Slurm of 4 nodes: Kind with
[Slinky](https://github.com/SlinkyProject), Slurm on Kubernetes in Docker.
It takes about 15 minutes. Clone the repository inside `kubs-hello/`:

```sh
git clone --branch v$VERSION https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs.git
kubs/scripts/cluster.sh up 4    # Kind, cert-manager and Slinky with 4 compute nodes
export KUBECONFIG=$PWD/kubs/.kube/kind-kubs
```

{{< callout type="warning" >}}
The `export` lasts only in this terminal. In a new one, `cd` to
`kubs-hello/` and run it again. Without it `kubectl` fails with
`The connection to the server localhost:8080 was refused`.
{{< /callout >}}

The login node of this Slurm is a pod. Check that it sees the 4 nodes:

```console
$ kubectl -n slurm exec deployment/slurm-login -- sinfo
PARTITION AVAIL  TIMELIMIT  NODES  STATE NODELIST
compute      up   infinite      4   idle compute-[0-3]
```
{{< /tab >}}

{{< /tabs >}}

## 3. The experiment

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
It is the manifest you would apply on Kubernetes, and the binary reads its
`spec`: how to submit the trace, and a trigger, our job, submitted at second
15 of the trace on the same clock as the background jobs.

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

`spec.trace` names a ConfigMap, which only exists on Kubernetes, so the
binary takes the trace file as its first argument.

## 4. Run it

First, check what the replay would send. `--dry-run` writes the commands at
once, without a cluster:

```sh
replay trace.csv \
  --scenario-file scenario.yaml --out dry-run --dry-run
```

`dry-run/submit-log.jsonl` has one line per job of the trace, with its
planned time and its `sbatch` command:

```json
{"idx":0,"planned":0,"nodes":2,"runtime":8,"cmd":["sbatch","--parsable","--job-name=bg0","--nodes=2","--time=00:01:00","--partition=compute","--chdir=/tmp","--exclusive","--wrap=sleep 8"], ...}
{"idx":1,"planned":2.5,"nodes":1,"runtime":12,"cmd":["sbatch","--parsable","--job-name=bg1","--nodes=1","--time=00:01:00","--partition=compute","--chdir=/tmp","--exclusive","--wrap=sleep 12"], ...}
```

and `dry-run/triggers.jsonl` has our job, planned at second 15.

Then run it on Slurm. The replay runs the Slurm commands on the login node
over SSH, and writes the results on your machine, in `hello-world/`.
`--queue-interval 2` samples the queue every 2 s, often enough for a 30 s
run.

{{< tabs >}}

{{< tab name="Local test cluster" >}}
The login pod runs sshd behind the Service `slurm-login`, and
`cluster.sh up` made a throwaway key for this cluster,
`kubs/.ssh/kubs_ed25519`, and let it in as `root`. Forward the Service to your machine, put the key and the host
keys in a folder, and run:

```sh
kubectl -n slurm port-forward svc/slurm-login 2222:2222 >/dev/null &
sleep 3                    # let the port-forward start
mkdir -p ssh
cp kubs/.ssh/kubs_ed25519 ssh/ssh-privatekey
ssh-keyscan -p 2222 127.0.0.1 > ssh/known_hosts
replay trace.csv \
  --scenario-file scenario.yaml --out hello-world \
  --queue-interval 2 \
  --ssh-host 127.0.0.1 --ssh-port 2222 --ssh-user root --ssh-dir ssh
```
{{< /tab >}}

{{< tab name="Your Slurm cluster" >}}
`--ssh-dir` is a folder with two files: the private key in
`ssh-privatekey`, without a passphrase, and the host keys of the login node
in `known_hosts`. Make a key for kubs, send it to the login node as your
user, and take the host keys of the login node:

```sh
mkdir -p ssh
ssh-keygen -t ed25519 -N '' -C kubs -f ssh/ssh-privatekey
ssh-copy-id -i ssh/ssh-privatekey.pub alice@login.example.org
ssh-keyscan login.example.org > ssh/known_hosts
```

Check that the keys are those of your login node: the fingerprints of
`ssh-keygen -lf ssh/known_hosts` must appear in
`ssh-keygen -lF login.example.org`, which reads the keys your `ssh` saved
the first time you logged in. If the login node listens on another port
than 22, add `-p <port>` to `ssh-keyscan` and `--ssh-port <port>` to
`replay`.

Then run, with your login node and user:

```sh
replay trace.csv \
  --scenario-file scenario.yaml --out hello-world \
  --queue-interval 2 \
  --ssh-host login.example.org --ssh-user alice --ssh-dir ssh
```

The login node needs `bash` and `timeout`, and the Slurm commands on the
`PATH` of the user. See [SSH setup](../../how-it-works/#ssh-setup)
for the details.
{{< /tab >}}

{{< /tabs >}}

The replay logs each step as a JSON line. It submits the jobs of the trace
at their times and our job at second 15, and stops at second 40. Then it
cancels its own background jobs if any is left, waits until Slurm no longer
lists them, and writes the accounting. Ctrl-C stops it early, with the same
cleanup.

Do not run two replays at once with the same user and job prefix
(`--job-prefix`, `bg` by default): each one cancels the background jobs of
the other when it ends.

## 5. Our job

`hello-world/triggers.jsonl` records the id Slurm gave our job, and
`hello-world/sacct-others.txt` its accounting. The background jobs, `bg0`,
`bg1`..., are in `hello-world/sacct-background.txt`:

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
take them from `triggers.jsonl` and from `sacct`.

```sh
id=$(grep -o '"job_id":"[0-9]*"' hello-world/triggers.jsonl | grep -o '[0-9]*')
node=$(kubectl -n slurm exec deployment/slurm-login -- sacct -n -X -j $id -o NodeList%30 | tr -d ' ')
kubectl -n slurm exec slurm-compute-$node -c slurmd -- cat /root/slurm-$id.out
```

```console
hello world from compute-3
```

The other `slurm-<id>.out` files, in `/tmp` of the nodes, are those of the
background jobs. They are empty: those jobs only sleep.

## 6. The figure of the run

The folder `hello-world/` has the files of [Results](../../results/): the
submissions, the triggers, the queue samples, the accounting and the
configuration of the run. Draw it with the plot script you downloaded
(Python 3 with matplotlib and numpy):

```sh
python3 plot_run.py hello-world/   # writes hello-world/queue.png
```

![Nodes allocated and nodes requested by pending jobs over the 40 s of the run](hello-world.png)

The top panel is the nodes allocated, the bottom one the nodes requested by
pending jobs. The 4 nodes are full from second 11, so `hello` waits about 4 s
in the queue (light blue) before it runs for 10 s on 1 node (dark blue).

Run it again and the figure changes a little: the scheduler is the real
Slurm and runs in real time. Compare repetitions, not single runs.

## 7. Clean up

The replay cancels its own background jobs when it ends, so Slurm is left
as it was. On your machine, `hello-world/` keeps the results: delete it
before you run the scenario again, or the queue samples of both runs mix.
`ssh/` holds a copy of the private key: delete it when you no longer need
it.

{{< tabs >}}

{{< tab name="Local test cluster" >}}
Stop the port-forward and delete the cluster:

```sh
pkill -f "port-forward svc/slurm-login"   # the port-forward of step 4
kubs/scripts/cluster.sh down
```
{{< /tab >}}

{{< tab name="Your Slurm cluster" >}}
To revoke the key of kubs, remove its line, the one that ends in `kubs`,
from `~/.ssh/authorized_keys` on the login node.
{{< /tab >}}

{{< /tabs >}}

## Next

- [Hello world on Kubernetes](../kubernetes) runs the same scenario with the
  operator: a queue of scenarios, their `status`, Prometheus metrics and a
  Grafana dashboard.
- [Run without Kubernetes](../../run-without-kubernetes) lists what the
  binary does and what it does not.
- [`examples/scenario.yaml`](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs/-/blob/master/examples/scenario.yaml) lists every field of
  a scenario: `from`, `startAt`, and `shell` triggers, setup and teardown.
- `scripts/synth_trace.py` writes synthetic traces of any size, to replay
  instead of the hello world trace.
