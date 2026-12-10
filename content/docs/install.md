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

kubs has two charts with the same version: `kubs-crds`, the CRDs, and
`kubs`, the operator and the testbed. Install the CRDs first:

```sh
helm install kubs-crds charts/kubs-crds --namespace kubs --create-namespace
helm install kubs charts/kubs --namespace kubs
kubectl -n kubs get replaytestbed kubs    # wait for READY True
```

Install kubs once per namespace, each install for its own Slurm cluster:
the chart refuses a second install in a namespace that has one. Do not point
two installs at the same Slurm cluster, since each empties it before its
scenarios.

To upgrade, upgrade `kubs-crds` first, then `kubs`. `helm uninstall kubs`
first ends the scenarios that have not finished and waits up to 4 minutes
until their teardown has run and Slurm is empty (`uninstallHook`). Then it
deletes the operator and the testbed. `helm uninstall kubs-crds` keeps the
CRDs and every scenario: delete them by hand with
`kubectl delete crd replaytestbeds.kubs.bsc.es replayscenarios.kubs.bsc.es`.

{{< callout type="warning" >}}
**Upgrading from 0.6.** In 0.6 the `kubs` release owned the CRDs and the
operator created the testbed. Upgrading `kubs` as is would delete the CRDs
with every scenario. Hand them over first:

```sh
for crd in replaytestbeds.kubs.bsc.es replayscenarios.kubs.bsc.es; do
  kubectl annotate crd $crd --overwrite helm.sh/resource-policy=keep \
    meta.helm.sh/release-name=kubs-crds meta.helm.sh/release-namespace=kubs
done
kubectl -n kubs annotate replaytestbed kubs meta.helm.sh/release-name=kubs meta.helm.sh/release-namespace=kubs
kubectl -n kubs label replaytestbed kubs app.kubernetes.io/managed-by=Helm
```

Then install `kubs-crds` and upgrade `kubs`. Use the namespace and release
name of your install in place of `kubs`.
{{< /callout >}}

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
