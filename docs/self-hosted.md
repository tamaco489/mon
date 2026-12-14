# Self-composed stack

[English](./self-hosted.md) | [日本語](./self-hosted.ja.md)

A setup that runs the Collector, Prometheus, Loki, Tempo and Grafana in separate containers. Only the layout and versions are decided so far; it cannot be started yet.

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
