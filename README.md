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
| `RUNYARD_MACHINE_ID` | Id of this machine, 1 to 128 characters from `A-Z a-z 0-9 . _ : -`; any other value stops the runner at start. Needed only if the enroll token is tied to one machine. Sent only at enrollment, so setting or changing it later has no effect. Needs runner 1.9.0 or later. |
| `RUNYARD_MEMORY_MB` | Memory in MB the runner offers for runs. Defaults to the machine's total memory. |
| `RUNYARD_SLOTS` | Runs this machine executes at once. Defaults to 0: the runner enrolls and stays online but takes no runs. Above 0 it needs the Docker socket mounted and writable (`--group-add`, above). |
| `RUNYARD_CPUS` | CPUs shared among runs. Defaults to the machine's CPUs. |
| `RUNYARD_PIDS_LIMIT` | Process limit for each Actor container. Defaults to 1024. |
| `RUNYARD_PULL_TIMEOUT_SECS` | The longest one image pull may take, in seconds. Defaults to 1800. |
| `RUNYARD_DATA_DIR` | Where keys are kept. Defaults to `/data`. |
| `RUNYARD_SELF_CONTAINER` | This runner's own container name or id, for the proxy gateway. Detected on its own; set it only if detection fails. |
| `RUNYARD_API_URL` | Only for testing against another Runyard environment. |

## Proxies

Actors that call `Actor.createProxyConfiguration()` get a proxy from the runner itself: each run has its own small
gateway, reachable only from that run's container. By default traffic leaves from this machine's own IP. To send it
through your own proxies, add them under **Settings → Proxy** in the dashboard (needs runner 1.7.0 or later).

Actors that use Apify Proxy (`useApifyProxy: true`) work unchanged once you choose **Apify Proxy** in the same place
and paste your Apify Proxy password (Apify Console → Proxy, not your API token); needs runner 1.8.0 or later. The
password stays on this machine's runner and is sent only to Apify; the Actor's container never sees it. Apify bills
that proxy usage to your Apify account.

The gateway refuses private, loopback and cloud-metadata addresses, and this machine's own addresses.

Each proxied run uses one Docker network. A default Docker daemon has room for about 31, so with many slots give it
more address space in `/etc/docker/daemon.json`, then restart Docker:

```json
{ "default-address-pools": [{ "base": "10.200.0.0/16", "size": 28 }] }
```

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

The runner image and this repository are licensed under the [Runyard Runner License](LICENSE): free to run with your Runyard account, not for redistribution or use with other services.

Open-source parts of the image, including the MIT-licensed [Crawlee Cloud runner](https://github.com/crawlee-cloud/crawlee-cloud), keep their own licenses: see [NOTICE](NOTICE).
