# Documentation index

[English](./README.md) | [日本語](./README.ja.md)

## About this repository

A repository for receiving Claude Code telemetry on your own server and visualizing it in Grafana.

Claude Code can send metrics, logs (events) and traces in the OpenTelemetry format. This repository runs everything needed to receive, store and display them as five containers with Docker Compose.

```text
Claude Code --OTLP--> Collector --> Prometheus / Loki / Tempo --> Grafana
```

References:

- [Claude Code monitoring (official)](https://code.claude.com/docs/en/monitoring-usage)
- [grafana/otel-lgtm (GitHub)](https://github.com/grafana/docker-otel-lgtm)

The monitoring containers run on a dedicated server, separate from the machine where Claude Code is used. They are deployed to the server with Ansible.

## Goals

- **Understand usage**: view cost, tokens and session counts per day, model and repository
- **Notice waste**: view how well the cache works, tool failure rates and durations, and API errors
- **Check that the numbers are right**: compare the dashboard values with what actually happened in the sessions

## Out of scope

- Use by several people or from several machines. The dashboard does not separate users or machines
- Long-term storage and backups
- Checking bills. The cost shown is an estimate calculated by Claude Code and may differ from the actual charge

## Tools

The container image is pinned in `monitoring/compose.yaml` and the Ansible tools in `ansible/` and `justfile`. The others are not pinned; the versions shown are the ones confirmed to work.

| Tool              | Version | Used for                                                                                       |
| ----------------- | ------- | ---------------------------------------------------------------------------------------------- |
| Claude Code       | 2.1.347 | The source of the telemetry                                                                    |
| Docker            | 29.8.2  | Running the container                                                                          |
| Docker Compose    | 5.5.0   | Defining the containers (`monitoring/compose.yaml`)                                            |
| grafana/otel-lgtm | 0.43.0  | The reference for the versions of each component (this image itself is not run)                |
| just              | 1.46.0  | Task recipes (`just ansible-lgtm`, ...; run `just` alone to list them)                         |
| uv                | 0.9.26  | Runs the Ansible tools at a given version (`uvx`)                                              |
| ansible-core      | 2.22.1  | Ansible, which deploys the individual setup (pinned in `ansible/requirements.txt`)             |
| community.docker  | 5.4.2   | The collection that drives Docker Compose from Ansible (pinned in `ansible/requirements.yaml`) |
| ansible-lint      | 26.11.1 | Static checks of `ansible/` (pinned; `just ansible-lint` and CI)                               |

## Usage

### 1. Deploy to the server and start

```sh
just ansible-setup
just ansible-lgtm <env>
```

`<env>` is the name of a directory you create in `ansible/inventories/`. Write the server's host name, address, ports and password in files first. See [Monitoring stack](./self-hosted.md) for how to write them and how to operate the server.

Grafana opens at `http://<server>:<Grafana port>`. The username is `admin` and the password is the value written in `ansible/secrets/<env>.yaml`.

### 2. Send telemetry from Claude Code

```sh
just ansible-client <env>
```

This adds the following to `env` in `~/.claude/settings.json` on the machine where Claude Code is used. Writing it by hand has the same effect. Telemetry from all of your projects will then be sent.

```json
{
  "env": {
    "CLAUDE_CODE_ENABLE_TELEMETRY": "1",
    "CLAUDE_CODE_ENHANCED_TELEMETRY_BETA": "1",
    "OTEL_METRICS_EXPORTER": "otlp",
    "OTEL_LOGS_EXPORTER": "otlp",
    "OTEL_TRACES_EXPORTER": "otlp",
    "OTEL_EXPORTER_OTLP_PROTOCOL": "grpc",
    "OTEL_EXPORTER_OTLP_ENDPOINT": "http://<server>:<OTLP gRPC port>",
    "OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE": "cumulative",
    "OTEL_LOG_TOOL_DETAILS": "1",
    "OTEL_METRICS_INCLUDE_REPOSITORY": "true"
  }
}
```

The settings take effect the next time Claude Code starts.

> [!WARNING]
> The telemetry contains your email address and account IDs. With `OTEL_LOG_TOOL_DETAILS` enabled, what is passed to tools, such as the commands that were run, is sent as well. Take care when publishing screenshots or data.

### 3. View the dashboard

Open "Claude Code Usage" from Dashboards in Grafana. The dashboard name and tab names are in English, and the panel titles and descriptions are in Japanese.

| Tab              | What it shows                                                                                                                                                               |
| ---------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Overview         | Cost, tokens, cache rate, session count, tool failure rate, API errors                                                                                                      |
| Cost and tokens  | Daily cost by model, cost by repository, cost per request, cost breakdown, daily tokens by type, tokens by model                                                            |
| Cache            | Daily input breakdown (cache rate), cache rate by caller, cache rate by model, requests with a low cache rate                                                               |
| Usage            | Daily session count, active time, daily maximum context size, daily compaction count, and three effort panels (daily requests, summary by effort level, effort per request) |
| Tools and errors | Failure rate and duration per tool, API errors by status, blocked tools                                                                                                     |
| Extensions       | Subagents by type and model, hook runs by event and target, MCP server connections                                                                                          |

The dashboard cannot be saved from the Grafana UI. To change it, edit `dashboards/claude-code.json` and deploy it to the server with `just ansible-lgtm <env>`.

## Documents

- [Monitoring stack](./self-hosted.md): layout, versions and Ansible deployment of the stack
