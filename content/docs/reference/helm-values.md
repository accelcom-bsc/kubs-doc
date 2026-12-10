---
title: Helm values
weight: 3
---

The values of the `charts/kubs` chart, by group, with their defaults.

## CRDs

```yaml
installCRDs: true
```

- `installCRDs`: install the ReplayTestbed and ReplayScenario CRDs. Turn it
  off when they are managed apart. With it on, `helm uninstall` deletes them
  and every testbed and scenario.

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

The Slurm cluster of the install. The operator creates one ReplayTestbed,
named after the release, with these values. See
[ReplayTestbed](../replaytestbed).

```yaml
testbed:
  login:
    namespace: slurm
    selector: app.kubernetes.io/component=login
  partition: compute
  jobPrefix: bg
  queueInterval: 15s
```

- `testbed.login.namespace`: namespace of the Slinky login pod. The operator
  and the replay Jobs may list pods and exec into them there, and nothing
  else.
- `testbed.login.selector`: label selector of the login pod. It must match
  the login pod of a single Slurm cluster.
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
