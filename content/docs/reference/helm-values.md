---
title: Helm values
weight: 3
---

The values of the `kubs` chart, by group, with their defaults.

## CRDs

The CRDs are not in this chart but in `kubs-crds`, which has no values.
Install and upgrade it first, with the same version. It keeps the CRDs on
`helm uninstall`, since deleting them deletes every testbed and scenario.

## Images

```yaml
image:
  registry: registry.gitlab.bsc.es/accelcom/releases/dmr/tools/kubs
  tag: ""
  pullPolicy: IfNotPresent
imagePullSecrets: []
```

- `image.registry`: registry of the `operator` and `replay` images.
- `image.tag`: tag of both images. Empty: the chart `appVersion`.
- `imagePullSecrets`: secrets of type `kubernetes.io/dockerconfigjson` in the
  release namespace, to pull from a private registry, such as
  `[{name: gitlab-registry}]`. They go to the operator pod and to the replay
  Jobs.

## Testbed

The Slurm cluster of the install. The chart creates one ReplayTestbed,
named after the release, with these values. See
[ReplayTestbed](../replaytestbed).

```yaml
testbed:
  ssh:
    host: slurm-login.slurm.svc.cluster.local
    port: 2222
    user: root
    secretName: kubs-ssh
  partition: compute
  jobPrefix: bg
  queueInterval: 15s
```

- `testbed.ssh.host`, `testbed.ssh.port`: the SSH host where the Slurm
  commands run (port 22 by default).
- `testbed.ssh.user`: the user kubs runs as. It must be able to cancel every
  job.
- `testbed.ssh.secretName`: Secret of type `kubernetes.io/ssh-auth` in the
  release namespace, with `ssh-privatekey` and `known_hosts`. The operator
  may read only this Secret. See
  [Set up the connection](../../how-it-works#set-up-the-connection).
- `testbed.login.namespace`, `testbed.login.selector`: the older access
  through `kubectl exec` into a login pod, used when `testbed.ssh.host` is
  empty. It will be removed.
- `testbed.partition`: partition the scenarios submit to and whose nodes the
  queue state counts.
- `testbed.jobPrefix`: prefix of the names of the replayed jobs.
- `testbed.queueInterval`: how often the testbed records the queue and
  updates the metrics.

## Metrics and dashboard

```yaml
serviceMonitor:
  enabled: false
  labels: {}
  interval: 15s
  scrapeTimeout: 10s
grafanaDashboard:
  enabled: false
  labels:
    grafana_dashboard: "1"
```

- `serviceMonitor.enabled`: create a ServiceMonitor for the operator metrics,
  on port 8080 at `/metrics`. Needs the Prometheus Operator CRDs.
- `serviceMonitor.labels`: labels the Prometheus selector looks for.
- `serviceMonitor.interval`: scrape interval.
- `serviceMonitor.scrapeTimeout`: at most `interval`. Prometheus drops a
  target whose timeout is longer, without an error kubs can see.
- `grafanaDashboard.enabled`: create a ConfigMap with the dashboard, for the
  Grafana dashboard sidecar.
- `grafanaDashboard.labels`: labels the sidecar looks for.

## Replay

```yaml
replay:
  resultsPVC: ""
  runAsUser: null
```

- `replay.resultsPVC`: existing PVC in the release namespace that keeps the
  results of each scenario under `/out/<scenario>`. Empty: an emptyDir, lost
  with the pod. See [Results](../../results).
- `replay.runAsUser`: uid the replay runs as, and so the owner of the result
  files, such as the uid of a user who reads the PVC from outside. Empty: the
  nonroot user of the image (65532). Since 0.6.1.

## Uninstall hook

```yaml
uninstallHook:
  enabled: true
  timeout: 4m
```

- `uninstallHook.enabled`: before `helm uninstall` removes the operator, a
  Job ends the scenarios that have not finished and waits until their
  teardown has run and Slurm is empty. Finished scenarios stay. Without it,
  a running replay loses its permissions, its teardown does not run and its
  jobs stay in Slurm.
- `uninstallHook.timeout`: how long the Job waits. Past it, the uninstall
  stops before removing kubs: run it again, or skip the hook with
  `helm uninstall --no-hooks`. Over 4m, also pass `helm uninstall --timeout`,
  which is 5m by default.

## Operator

```yaml
operator:
  leaderElect: true
  resources:
    requests:
      cpu: 50m
      memory: 64Mi
    limits:
      memory: 256Mi
```

- `operator.leaderElect`: one active replica at a time, so two never empty
  Slurm at once.
- `operator.resources`: resources of the operator pod.
