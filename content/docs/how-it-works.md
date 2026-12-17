---
title: How it works
weight: 3
---

kubs replays a workload trace on a real Slurm cluster. It does not run the
applications of the trace: it submits jobs with the same size, arrival time
and runtime, and lets the real Slurm scheduler decide where and when they
run.

```text
                 Kubernetes                               Slurm
 ┌──────────────────────────────────────┐
 │ ReplayScenario ─▶ operator ─▶ replay │── SSH ──▶ login node ──▶ slurmctld ──▶ nodes
 │                   (queue of   Job    │          (sbatch, squeue,
 │                    scenarios,        │           sacct, scancel)
 │                    samples)          │
 └──────────────────────────────────────┘
```

## The connection

kubs talks to Slurm only over SSH, as a user would. The operator and the
replay Jobs connect to a host where the Slurm commands work, and run
`sbatch`, `squeue`, `sinfo`, `sacct`, `scancel` and `scontrol` there. That
host can be the login node of an HPC cluster, or the login pod of
[Slinky](https://github.com/SlinkyProject), which runs sshd behind a Service.
kubs needs nothing else from the cluster: no Slurm client, no munge key and
no access to the Slurm pods. See [Set up the connection](#set-up-the-connection).

## How it submits the jobs

When a scenario holds the testbed, the operator starts a replay Job. The
Job runs the setup steps, then reads the trace and submits each row at its
arrival time, counted from `from`: a job that arrived 90 s after `from` in
the trace is submitted 90 s after the replay starts. It stops after
`duration`.

When the replay ends, after the teardown, it cancels its background jobs,
the tail of the trace still running or pending, and only those: the jobs of
its SSH user named `<prefix><row index>`. Before the next scenario starts,
the testbed checks that none is left. If a killed replay left some, the
testbed holds the next scenario and says so in its `Cleaning` condition,
until you cancel them. It never cancels anything itself.

Each row becomes one `sbatch` command:

```sh
sbatch --parsable --job-name=bg1234 --nodes=4 --time=02:00:00 \
  --partition=compute --chdir=/tmp --exclusive --wrap='sleep 3600'
```

- `--job-name` is the job prefix and the row of the trace, which tells the
  replayed jobs from any other job.
- `--nodes` is the number of nodes of the job in the trace.
- `--time` is the time limit: the runtime times a margin (2 by default), or
  the time the user requested in the trace.
- `--partition` is the partition of the testbed. The scenario adds its own
  options: `--chdir`, extra `sbatch` arguments and `--exclusive`.

The same trace and configuration always give the same commands.

## What the jobs are

Each job is `sleep <runtime>`: it holds its nodes for as long as the real job
ran, and does nothing else. Slurm sees a job of the right size and length,
and schedules it with its real policy: priorities, backfill, limits. So the
queue behaves like it did under the real workload, without the cost of
running the real applications. The experiment then adds its own jobs or
actions (triggers, setup and teardown steps) on top of that background load.

Because the scheduler is real and works on real time, two runs of the same
trace are not identical: compare repetitions, not single runs.

## What it records

While a scenario runs, the replay writes when each job was planned and when
it was submitted, samples the queue (pending and running jobs, busy and idle
nodes), and at the end saves the `sacct` of its jobs. The testbed also
samples the partition all the time and exports it as Prometheus metrics. See
[Results](../results).

## Set up the connection

### What the SSH host needs

- The Slurm commands on the `PATH` of the user, set up for the cluster, with
  `bash` and `timeout`.
- A user that may submit jobs. kubs cancels only the background jobs of this
  user, so it needs no admin level.
- The public key of kubs in that user's `authorized_keys`.

### The Secret

kubs reads the private key and the host keys from a Secret of type
`kubernetes.io/ssh-auth` in its namespace:

- `ssh-privatekey`: the private key, without a passphrase.
- `known_hosts`: the host keys of the SSH host, as `ssh-keyscan` writes them.
  kubs does not connect to a host whose key is not there.

```sh
ssh-keygen -t ed25519 -N '' -C kubs -f kubs_ed25519
ssh-keyscan -p 22 login.example.org > known_hosts   # check the keys
kubectl -n kubs create secret generic kubs-ssh --type=kubernetes.io/ssh-auth \
  --from-file=ssh-privatekey=kubs_ed25519 --from-file=known_hosts
```

Then point the testbed at the host:

```yaml
testbed:
  ssh:
    host: login.example.org
    port: 22
    user: kubs
    secretName: kubs-ssh
```

### Slinky

Slinky's login pod runs sshd, behind the Service `slurm-login` on port 2222.
Its host keys are kept in a Secret, so they survive a replaced pod.

1. Add the public key of kubs to the Slinky values and upgrade the `slurm`
   release:

   ```yaml
   login:
     rootSshAuthorizedKeys:
       - ssh-ed25519 AAAA... kubs
   ```

   Slinky mounts `authorized_keys` with `subPath`, so a running login pod
   does not see the change: restart it with
   `kubectl -n slurm rollout restart deployment/slurm-login`.

2. Take the host keys from inside the login pod, where no one in between can
   answer, under the name kubs dials:

   ```sh
   kubectl -n slurm exec deployment/slurm-login -- ssh-keyscan 127.0.0.1 2>/dev/null \
     | sed 's|^127\.0\.0\.1 |[slurm-login.slurm.svc.cluster.local]:2222 |' > known_hosts
   ```

3. Create the Secret as above, and set `testbed.ssh.host` to
   `slurm-login.slurm.svc.cluster.local`, `port` to `2222` and `user` to
   `root`.

### Keep the key safe

A Kubernetes Secret is only base64, not encrypted. Where the key lives
depends on the cluster:

- **Development:** create the Secret by hand, as above. The local test
  cluster does so with a throwaway key.
- **Production:** keep the key in a secret manager (Vault, a cloud secret
  manager) and let [External Secrets](https://external-secrets.io) write the
  Secret, or keep it encrypted in git with
  [Sealed Secrets](https://github.com/bitnami-labs/sealed-secrets). Turn on
  encryption at rest in the Kubernetes cluster.

In any case, use a key only for kubs and one per Slurm cluster. On the SSH
host you can limit it in `authorized_keys`, for example
`from="10.0.0.0/8",restrict ssh-ed25519 AAAA... kubs`: kubs only runs
commands. The operator may read only this Secret, and the replay Jobs mount
it read-only.

To rotate it, add the new public key, update the Secret, and remove the old
key: kubs connects again with the new one.
