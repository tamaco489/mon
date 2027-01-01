# Monitoring stack

[English](./self-hosted.md) | [日本語](./self-hosted.ja.md)

The setup that runs the Collector, Prometheus, Loki, Tempo and Grafana in separate containers. Ansible deploys it to a server and starts it from `monitoring/compose.yaml`.

## Layout

| Path          | Contents                                             |
| ------------- | ---------------------------------------------------- |
| `monitoring/` | Compose file and configuration of each component     |
| `ansible/`    | Playbooks that set up the receiver and the senders   |
| `dashboards/` | Dashboards loaded by Grafana                         |

Actual values go in `ansible/inventories/` and `ansible/secrets/`. Both are ignored by git; only the example inventory is committed.

## Image versions

They match the versions bundled in `grafana/otel-lgtm:0.43.0`, the combination the dashboard was checked with.

| Component  | Image                                  |
| ---------- | -------------------------------------- |
| Collector  | `otel/opentelemetry-collector:0.166.0` |
| Prometheus | `prom/prometheus:v3.16.0`              |
| Loki       | `grafana/loki:3.7.11`                  |
| Tempo      | `grafana/tempo:3.1.1`                  |
| Grafana    | `grafana/grafana:13.3.2`               |

## Deploying with Ansible

The `lgtm` role in `ansible/` copies `monitoring/` and `dashboards/` to the target host and starts them.

```sh
just ansible-setup
just ansible-lgtm <env>
```

Before using it, write the actual values in git-ignored files (see `ansible/inventories/example/` for an example).

| File                                             | Contents                                                   |
| ------------------------------------------------ | ---------------------------------------------------------- |
| `ansible/inventories/<env>/hosts.yaml`           | Target host                                                |
| `ansible/inventories/<env>/group_vars/lgtm.yaml` | Address, ports and destination directory                   |
| `ansible/secrets/<env>.yaml`                     | `lgtm_grafana_admin_password` (the Grafana admin password) and `lgtm_slack_webhook_url` (the Slack webhook URL) |

- To see the differences without changing the host, run `just ansible-check <env>`. Configuration files and the environment file are compared. Starting the containers is skipped.
- For a host that needs sudo, set `ansible_become: true` in `group_vars/lgtm.yaml` and run `just ansible-lgtm <env> --ask-become-pass`. The same applies to `just ansible-check`.
- To listen for OTLP HTTP on a different address, change `lgtm_otlp_http_bind_address`. Set it to `127.0.0.1` when unused so that it is not reachable from outside the host.
- Change the host name in message links with `lgtm_grafana_host`.
- The `claude_client` role sets the telemetry keys in `env` of `~/.claude/settings.json` on the sending side. Run it with `just ansible-client <env>`, and see only the differences with `just ansible-client-check <env>`.
  - The other settings and other keys in `env` are kept. The previous file is saved next to it as a backup when it changes.
  - Set the destination in `claude_client_otlp_endpoint` in `ansible/inventories/<env>/group_vars/claude_client.yaml`.
- Containers are recreated only when a configuration file changes. If nothing changed, a second run reports no changes.
- The versions of `ansible-core` and `community.docker` are pinned in `ansible/requirements.txt` and `ansible/requirements.yaml`.
- Docker and the Compose plugin are not installed. Install them on the target host beforehand.
- The Grafana username is `admin`. The password takes effect only on the first start.

## Operating the server

Log in to the server to see the state and logs of the containers. The path assumes the default `lgtm_dest` (`/opt/mon`).

```sh
sudo docker compose -f /opt/mon/monitoring/compose.yaml ps
sudo docker compose -f /opt/mon/monitoring/compose.yaml logs -f
```

- The containers start automatically when the server restarts.
- The data stays in named volumes. Be careful with `docker compose down -v`, which deletes the data as well.

## Alerts

API errors of Claude Code are sent to Slack. The settings are in `monitoring/grafana/alerting/` and cannot be edited in the UI.

| Target                             | When it fires                  | Resolved message |
| ---------------------------------- | ------------------------------ | ---------------- |
| 429                                | Any event in the last 15 minutes; keeps firing until a later request succeeds | Yes |
| Other than 429 (connection errors) | Any event in the last 15 minutes | Yes            |

- Create an Incoming Webhook in a Slack app and put its URL in `lgtm_slack_webhook_url` in `ansible/secrets/<env>.yaml`. The stack does not start if it is empty.
- While an alert keeps firing, it is sent again about every 24 hours for 429 and every 4 hours for the others.
- The 429 alert resolves when there has been no 429 for 15 minutes and a later request succeeded. It also resolves once the last 429 is older than 24 hours.
- Links in messages are built from `lgtm_grafana_host` and `lgtm_grafana_port`.
- Apply configuration changes with `just ansible-lgtm <env>`.
- Removing a definition from the files does not remove it from Grafana. Use `deleteRules` and similar keys.

## Retention

| Data    | Period  | Set in                       |
| ------- | ------- | ---------------------------- |
| Metrics | 1 year  | `prometheus/prometheus.yaml` |
| Logs    | 1 year  | `loki/config.yaml`           |
| Traces  | 30 days | `tempo/config.yaml`          |
