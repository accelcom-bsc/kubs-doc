---
title: Install
weight: 4
---

## Requirements

- A Kubernetes cluster where kubs runs.
- A Slurm cluster with accounting (each run records `sacct`), and an SSH
  host for it that the pods reach: a login node, or the login pod of
  [Slinky](https://github.com/SlinkyProject). kubs has been tested on Slinky
  only.
- The SSH key and host keys of kubs in a Secret, and the `testbed.ssh`
  values. See [Set up the connection](../how-it-works#set-up-the-connection).
- Helm 3 or later.

## Install the chart

kubs has two Helm charts with the same version: `kubs-crds`, the CRDs, and
`kubs`, the operator and the testbed. The CRDs have their own chart so that
`helm upgrade` updates them and `helm uninstall kubs` keeps them, with every
scenario. Both are in the Helm repository of the kubs project. Install the
CRDs first:

```sh
helm repo add kubs https://gitlab.bsc.es/api/v4/projects/7435/packages/helm/stable
helm repo update
helm install kubs-crds kubs/kubs-crds --version 0.8.0 --namespace kubs --create-namespace
helm install kubs kubs/kubs --version 0.8.0 --namespace kubs -f my-values.yaml
kubectl -n kubs get replaytestbed kubs    # wait for READY True
```

`helm search repo kubs --versions` lists the releases. Use the same version
for both charts.

`my-values.yaml` holds at least the `testbed` values: the SSH access to
Slurm, the partition and the job name prefix. `helm show values kubs/kubs`
prints every value with its comment, `helm show readme kubs/kubs` the
requirements and permissions, and [Helm values](../reference/helm-values)
explains them. To keep the results of the runs, give the replay a PVC with
`replay.resultsPVC`.

### Images

The chart runs two images, `operator` and `replay`, from the public registry
`registry.gitlab.bsc.es/accelcom/releases/dmr/tools/kubs`. Their tag is the
`appVersion` of the chart, so the chart of a release runs the images of that
release. To pull them from a mirror, set `image.registry`, and
`imagePullSecrets` if it needs credentials. Leave `image.tag` empty unless
you test another build: the operator and the replay of an install must be of
the same version.

## One install per Slurm cluster

Install kubs once per namespace, each install for its own Slurm cluster:
the chart refuses a second install in a namespace that has one. To drive two
Slurm clusters, install kubs twice, in two namespaces. Do not point two
installs at the same Slurm cluster: their jobs share the nodes, and with the
same SSH user and job prefix each cancels the other's background jobs.

## Uninstall

`helm uninstall kubs` first ends the scenarios that have not finished and
waits up to 4 minutes until their teardown has run and their replays have
cancelled their background jobs (`uninstallHook`). If a replay left
background jobs, the hook waits for you to cancel them, and fails at the
timeout. Then it deletes the operator and the testbed.

`helm uninstall kubs-crds` keeps the CRDs and every scenario: delete them by
hand with
`kubectl delete crd replaytestbeds.kubs.bsc.es replayscenarios.kubs.bsc.es`.

## A local test cluster

The repository brings up Kind with Slinky and installs kubs from the working
tree:

```sh
nix develop
just cluster-up 4          # Kind, cert-manager and Slinky with 4 compute nodes
just cluster-monitoring    # optional: Prometheus and Grafana
just cluster-deploy        # builds kubs from the working tree
# or: just cluster-deploy VERSION  # the published images of a release,
#                                  # from a checkout of that release
```

[Hello world on Kubernetes](../getting-started/kubernetes) runs a first scenario on it.

## Upgrading

Upgrade `kubs-crds` first and `kubs` second, to the same version:

```sh
helm repo update
helm upgrade kubs-crds kubs/kubs-crds --version 0.8.0 --namespace kubs
helm upgrade kubs kubs/kubs --version 0.8.0 --namespace kubs --reuse-values
```

### From 0.6

{{< callout type="warning" >}}
In 0.6 the `kubs` release owned the CRDs and the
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
