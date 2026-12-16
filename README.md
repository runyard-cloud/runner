# Runyard runner

The runner connects your own machines to [Runyard](https://runyard.cloud) and runs your Actors on them. It is the
open-source [Crawlee Cloud](https://github.com/crawlee-cloud/crawlee-cloud) runner (`packages/runner-v2`), built at a
pinned commit, with Runyard's API as the default.

The runner only opens outbound connections. Your machine needs no open ports.

> **Not open yet.** Running Actors opens with the Runyard beta. Until then a runner enrolls and shows as online in
> the dashboard, but takes no runs.

## Start a runner

Create an enroll token in the dashboard (**Runners → Enroll a runner**), then on the machine:

```sh
docker run -d --name runyard-runner --restart unless-stopped \
  -v /var/run/docker.sock:/var/run/docker.sock \
  --group-add "$(stat -c %g /var/run/docker.sock)" \
  -v runyard-data:/data \
  -e RUNYARD_ENROLL_TOKEN=<token from the dashboard> \
  -e RUNYARD_ALLOWED_IMAGES=ghcr.io/<your-org>/* \
  ghcr.io/runyard-cloud/runner:<version>
```

The token is used once. The runner keeps its keys in the `/data` volume, so restarts and upgrades need no new token.
Start as many runners as you like, on one machine or many: runs are spread across every runner that is online.

## Settings

| Variable | Meaning |
|---|---|
| `RUNYARD_ENROLL_TOKEN` | One-time token from the dashboard. Only needed the first time. |
| `RUNYARD_ALLOWED_IMAGES` | Comma-separated image patterns this machine may run, such as `ghcr.io/acme/*`. The machine decides, not the server. |
| `RUNYARD_RUNNER_NAME` | Name shown in the dashboard. Defaults to the host name. |
| `RUNYARD_MEMORY_MB` | Memory in MB the runner offers for runs. Defaults to the machine's total memory. |
| `RUNYARD_SLOTS` | Runs this machine executes at once. Defaults to 0: the runner enrolls and stays online but takes no runs. Above 0 it needs the Docker socket mounted and writable (`--group-add`, above). |
| `RUNYARD_CPUS` | CPUs shared among runs. Defaults to the machine's CPUs. |
| `RUNYARD_PIDS_LIMIT` | Process limit for each Actor container. Defaults to 1024. |
| `RUNYARD_PULL_TIMEOUT_SECS` | The longest one image pull may take, in seconds. Defaults to 1800. |
| `RUNYARD_DATA_DIR` | Where keys are kept. Defaults to `/data`. |
| `RUNYARD_API_URL` | Only for testing against another Runyard environment. |

## Actor images

Actor images can come from a public registry, a private registry the machine is logged in to (`docker login`), or
exist only on the machine. Images are always run by digest. With several machines, push images to a registry or
load them on every machine.

## Build it yourself

```sh
docker build -t runyard-runner .
```

`VERSION` sets the published tag. Pushing to `main` publishes `:<VERSION>`, `:latest` and `:sha-<commit>` for
linux/amd64 and linux/arm64.

## License

MIT
