# Self-composed stack

[English](./self-hosted.md) | [日本語](./self-hosted.ja.md)

A setup that runs the Collector, Prometheus, Loki, Tempo and Grafana in separate containers. On a MacBook it can run next to the current container, on different ports.

## Layout

| Path          | Contents                                             |
| ------------- | ---------------------------------------------------- |
| `monitoring/` | Compose file and configuration of each component     |
| `ansible/`    | Playbooks that set up the receiver and the senders   |
| `dashboards/` | Dashboards, shared with the current single container |

Actual values go in `monitoring/.env` and `ansible/inventories/`. Both are ignored by git; only the examples are committed.

## Image versions

They match the versions bundled in `grafana/otel-lgtm:0.43.0`, the combination the dashboard was checked with.

| Component  | Image                                  |
| ---------- | -------------------------------------- |
| Collector  | `otel/opentelemetry-collector:0.166.0` |
| Prometheus | `prom/prometheus:v3.16.0`              |
| Loki       | `grafana/loki:3.7.11`                  |
| Tempo      | `grafana/tempo:3.1.1`                  |
| Grafana    | `grafana/grafana:13.3.2`               |

## Usage

```sh
just mon-up
```

Grafana opens at <http://localhost:13000>. Use `just mon-down` to stop it. The data stays in named volumes.

| Port  | Used for  |
| ----- | --------- |
| 14317 | OTLP gRPC |
| 14318 | OTLP HTTP |
| 13000 | Grafana   |

To send from Claude Code, change `OTEL_EXPORTER_OTLP_ENDPOINT` to `http://localhost:14317` and restart it.

With `just mon-up-forward`, received data is also sent to the current container (4317). Restart with `just mon-up` before sending test data, or it will be mixed into the current data.

Change the address, ports and Grafana password in `monitoring/.env` (see `monitoring/.env.example`). The initial username and password are both `admin`.

## Deploying with Ansible

The `lgtm` role in `ansible/` copies `monitoring/` and `dashboards/` to the target host and starts them.

```sh
just ansible-setup
just ansible-lgtm local
```

Before using it, write the actual values in git-ignored files (see `ansible/inventories/example/` for an example).

| File                                             | Contents                                                   |
| ------------------------------------------------ | ---------------------------------------------------------- |
| `ansible/inventories/<env>/hosts.yaml`           | Target host                                                |
| `ansible/inventories/<env>/group_vars/lgtm.yaml` | Address, ports and destination directory                   |
| `ansible/secrets/<env>.yaml`                     | `lgtm_grafana_admin_password` (the Grafana admin password) |

- To see the differences without changing the host, run `just ansible-check <env>`. Configuration files and the environment file are compared. Starting the containers is skipped.
- The `claude_client` role sets the telemetry keys in `env` of `~/.claude/settings.json` on the sending side. Run it with `just ansible-client <env>`, and see only the differences with `just ansible-client-check <env>`.
  - The other settings and other keys in `env` are kept. The previous file is saved next to it as a backup when it changes.
  - Set the destination in `claude_client_otlp_endpoint` in `ansible/inventories/<env>/group_vars/claude_client.yaml`.
- Containers are recreated only when a configuration file changes. If nothing changed, a second run reports no changes.
- The versions of `ansible-core` and `community.docker` are pinned in `ansible/requirements.txt` and `ansible/requirements.yaml`.
- Installing Docker and name resolution (`avahi-daemon`) will be added once the dedicated machine is ready.

## Retention

| Data    | Period  | Set in                       |
| ------- | ------- | ---------------------------- |
| Metrics | 1 year  | `prometheus/prometheus.yaml` |
| Logs    | 1 year  | `loki/config.yaml`           |
| Traces  | 30 days | `tempo/config.yaml`          |
