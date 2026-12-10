---
title: Install
weight: 3
---

## Requirements

- A Kubernetes cluster where kubs runs.
- A Slurm cluster with accounting (each run records `sacct`), and a login pod
  for it in that Kubernetes cluster: a pod where kubs runs `sbatch`, `squeue`,
  `sinfo`, `sacct`, `scancel` and `scontrol`, set up for the Slurm cluster.
  - With [Slinky](https://github.com/SlinkyProject), Slurm runs in the same
    Kubernetes cluster and its login set is the login pod.
  - For a Slurm outside Kubernetes, run a pod with the Slurm client, the
    `slurm.conf` of the cluster and its munge key (or the auth it uses), that
    reaches the controller. kubs has been tested on Slinky only.

  Point kubs at the pod with `testbed.login.namespace` and
  `testbed.login.selector`.
- Helm 3 or later.

## Install the chart

From a checkout of the
[kubs repository](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs):

```sh
helm install kubs charts/kubs --namespace kubs --create-namespace
kubectl -n kubs get replaytestbed kubs    # wait for READY True
```

The `testbed` values name the Slurm cluster: the namespace and selector of
its login pod, the partition and the job name prefix. To drive two Slurm
clusters, install kubs twice, in two namespaces.

The chart README (`charts/kubs/README.md`) lists the requirements,
permissions and values. To keep the results of the runs, give the replay a
PVC with `replay.resultsPVC`.

## A local test cluster

The repository brings up Kind with Slinky and installs kubs from the working
tree:

```sh
nix develop
just cluster-up 4          # Kind, cert-manager and Slinky with 4 compute nodes
just cluster-monitoring    # optional: Prometheus and Grafana
just cluster-deploy 0.6.1  # kubs 0.6.1 from the published images
# or: just cluster-deploy  # builds kubs from the working tree
```

The [quick start](../getting-started/quick-start) runs a first scenario on it.
