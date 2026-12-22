# Diverge Plugin for Google Antigravity

This plugin bundles Diverge `1.0.8`'s operating skills, guidance rules, and
Antigravity adapters (local `Citizen` integration + `agy` harness docs).

## What Is Included

- **Rules (`rules/AGENTS.md`)**: Directs Antigravity to load the `diverge` index skill first and follow the matching sub-skill before running host or daemon operations.
- **Skills (`skills/`)**:
  - Upstream Diverge `1.0.8` skills (10 folders, including all `references/` and `assets/`): `diverge`, `diverge-access`, `diverge-agents`, `diverge-config`, `diverge-daemons`, `diverge-development`, `diverge-images`, `diverge-logs`, `diverge-storage`, and `diverge-tools`.
  - `diverge-host-operations`: Host checks for provider container readiness.
  - `diverge-citizen`: Connects your local Google Antigravity App or `agy` CLI to an official [`divergenetwork/Citizen`](https://github.com/divergenetwork/Citizen) agent over MCP.

## Ways to Run Antigravity on Diverge

1. **Local Antigravity via Diverge Citizen (`skills/diverge-citizen/SKILL.md`)** — *recommended for local interactive sessions*:
   - Zero container overhead: connects your native Antigravity App or `agy` CLI directly to `registry.diverge.network/diverge/citizen` + `citizen-gateway` (`128 MiB` RAM, full text/image/audio/file modalities).
2. **Headless `agy` CLI harness (`agy/`)**:
   - Containerized lazy agent harness (`registry.diverge.network/joeberg/agy`) with Postgres-backed OAuth persistence, `gemini_api_key`, and `adc` auth, actively woken by Diverge `/run` and `/enqueue`.
   - See [agy/HARNESS.md](../agy/HARNESS.md) for details.
3. **Containerized desktop App (`HAL-fm/diverge-antigravity-desktop`)**:
   - Separate companion repo for the always-on Xvnc/Openbox/noVNC desktop connector (`antigravity-tool` + `antigravity`).

## Building the Release Zip Locally

```bash
./package-antigravity-plugin.sh dist
```

This creates `dist/diverge-antigravity-plugin-<version>.zip` and its `.sha256` checksum without requiring the Diverge monorepo.
