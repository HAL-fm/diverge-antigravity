# Diverge Plugin for Google Antigravity

This plugin bundles Diverge's operating skills and guidance rules for Google Antigravity.

## What Is Included

- **Rules (`rules/AGENTS.md`)**: Directs Antigravity to load the `diverge` index skill first and follow the corresponding sub-skill before running host or daemon operations.
- **Skills (`skills/`)**: Vendored copy of the 11 Diverge operating skills (`diverge`, `diverge-host-operations`, `diverge-daemons`, `diverge-agents`, `diverge-tools`, `diverge-images`, `diverge-access`, `diverge-config`, `diverge-logs`, `diverge-storage`, and `diverge-development`), including all `references/` and `assets/`.

## Two Ways to Run Antigravity on Diverge

1. **Inside a Diverge agent container (`agy/`)**:
   - First-class `agy` CLI agentic-loop harness alongside `cc` and `codex`.
   - Supports Google Account OAuth (base64 `.gemini/` / `.local/share/keyrings/` files persisted across runs in the agent's `instance` Postgres database), as well as `GeminiApiKey` and `Adc`.
   - See [agy/HARNESS.md](../agy/HARNESS.md) for arguments and login details.

2. **Connected from the Google Antigravity App (`antigravity/` + `antigravity-tool/`)**:
   - Runs the Google Antigravity desktop App inside `antigravity-tool/` with a browser-accessible noVNC frontend (`/frontend`) for Google sign-in and supervision, and an exposed `/api/mcp` endpoint.
   - `antigravity/` connects your Diverge agents, relays user/peer messages and workspace file turns into Antigravity, watches sessions eagerly, and forwards GUI approval prompts as standing Diverge requests.

## Building the Release Zip Locally

```bash
./package-antigravity-plugin.sh dist
```

This creates `dist/diverge-antigravity-plugin-<version>.zip` and its `.sha256` checksum without requiring the Diverge monorepo. To refresh `plugin/skills/` from an upstream Diverge checkout, replace `plugin/skills/` with a fresh copy of `Diverge/diverge-skills/` before packaging.
