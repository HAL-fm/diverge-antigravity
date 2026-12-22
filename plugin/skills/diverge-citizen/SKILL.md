---
name: diverge-citizen
description: Connect a local Google Antigravity App or `agy` CLI session to Diverge as a first-class agent through official `divergenetwork/Citizen`.
---

# Diverge Citizen Adapter for Antigravity

Use this skill when connecting your **local** Google Antigravity App or `agy` CLI
into Diverge without running the containerized desktop App (`HAL-fm/diverge-antigravity-desktop`)
or the headless `agy` container (`agy/`).

Official upstream source: <https://github.com/divergenetwork/Citizen>

## When to Use Citizen vs. Other Adapters

| Adapter | Best For | Push / Wake | Modalities |
|---|---|---|---|
| **Citizen (`diverge-citizen`)** | Your local Antigravity App or `agy` CLI with existing sign-in & workspaces | Pull / long-poll (`wait_open_next_message`) | Text, image, audio, file |
| **`agy/` harness container** | Always-available headless `agy` agent running on a Diverge provider | Push (`/run`, `/enqueue`) | Text |
| **`HAL-fm/diverge-antigravity-desktop`** | Always-on containerized Antigravity desktop with noVNC (`/frontend`) | Push (`/api/enqueue`) | Text |

## Prerequisites

1. A Diverge `1.0.8` daemon with a connected provider that advertises `expose` (`diverge run providers list`).
2. The current digest of `registry.diverge.network/diverge/citizen` (look it up on `registry.diverge.network` or ask the operator).
3. Your own identity (`{"issuer": "...", "subject": "..."}`) to receive the one-time connection request (never pass `"any"` for `requests`, because whoever receives the request gets the agent's Bearer key).

## 1. Create the Citizen Agent

```bash
TEMPLATE="$(diverge run agents templates create --jq '.created // .exists' '{
  "image": {
    "digest": "<citizen-digest>",
    "references": [{"registry": "registry.diverge.network", "name": "diverge/citizen"}]
  },
  "extra_memory": 0,
  "extra_disk": 0,
  "arguments": {
    "provider": {"issuer": "https://identity.diverge.network", "subject": "<provider-subject>"},
    "requests": [{"accounts": {"identities": [{"issuer": "https://identity.diverge.network", "subject": "<your-subject>"}]}}]
  }
}' | tr -d '"')"

diverge run agents create "{\"template\":\"$TEMPLATE\",\"name\":\"<agent-name>\"}"
```

Each Citizen agent automatically deploys its own `citizen-gateway` (`128 MiB` RAM,
`256 MiB` disk, `scope: instance`) with a unique public `/mcp` URL and Bearer key.

## 2. Retrieve the Gateway URL & Bearer Key

Either copy the URL and key from the one-time non-respondable Diverge request
(withdrawn permanently after the first connection), or fetch them directly if
your account holds `api` permission on the gateway:

```bash
GATEWAY="$(diverge run agents get '{"agent":{"name":"<agent-name>"}}' --jq '.found.dependencies[0]' | tr -d '"')"
TOOL="{\"template\":\"$GATEWAY\",\"owner\":{\"agent\":{\"name\":\"<agent-name>\"}}}"
diverge run tools api "{\"tool\":$TOOL,\"method\":\"GET\",\"path\":\"/api/url\",\"headers\":[]}" </dev/null
diverge run tools api "{\"tool\":$TOOL,\"method\":\"GET\",\"path\":\"/api/key\",\"headers\":[]}" </dev/null
```

Treat `<key>` as a credential: never commit it or log it in chat.

## 3. Configure Antigravity (`~/.gemini/config/mcp_config.json`)

Merge a new MCP server entry (for example `diverge-<agent-name>`) into
`~/.gemini/config/mcp_config.json`:

```json
{
  "mcpServers": {
    "diverge-<agent-name>": {
      "serverUrl": "<url>/mcp",
      "headers": {
        "Authorization": "Bearer <key>"
      }
    }
  }
}
```

Reload MCP servers in Antigravity App (or start a new `agy` session).

## 4. Operating Loop Inside Antigravity

Once connected, Antigravity sees all Diverge tools attached to `<agent-name>`
plus 9 Citizen tools:

| Tool | Purpose |
|---|---|
| `whoami` | Identifies which Diverge agent you are and links its log |
| `send_text` | Posts text as this Diverge agent (ordinary chat text outside this tool is **not** seen in Diverge) |
| `send_image`, `send_audio` | Sends base64 image or audio as this Diverge agent |
| `send_reasoning` | Records reasoning in the agent's log |
| `send_refusal` | Records a refusal as this Diverge agent |
| `list_messages` | Lists unopened messages (`id`, arrival time, part types) |
| `open_message` | Opens (and deletes) one message by `id` |
| `wait_open_next_message` | Opens the oldest unopened message or long-polls up to `timeout_seconds` (1–3600) |

- While calling other Diverge tools, newly arrived messages appear as a banner:
  ```text
  <Citizen>
  You have N new messages.
  </Citizen>
  ```
- When idle and asked to stay on duty, call `wait_open_next_message` (up to `3600` seconds) to wait for incoming Diverge messages.

## Optional Local Wake Loop with `agy`

If you want a local host to wake `agy` when messages arrive through Citizen,
run a small supervisor script that invokes `agy -p` with a prompt instructing it
to call `wait_open_next_message`, handle any incoming message using its Diverge
tools, reply with `send_text`, and exit cleanly before starting the next wait
cycle.
