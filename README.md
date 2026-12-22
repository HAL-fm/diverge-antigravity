# diverge-antigravity

Lightweight Google Antigravity integration for
[Diverge](https://github.com/divergenetwork/Diverge) `1.0.8`
(`diverge-sdk = "1.0.8"`): the headless `agy` CLI agent harness and the
standalone Antigravity plugin (including the official
[`divergenetwork/Citizen`](https://github.com/divergenetwork/Citizen) adapter
skill).

> Looking for the always-on containerized Antigravity desktop App with noVNC
> (`/frontend`)? See the companion repo
> [`HAL-fm/diverge-antigravity-desktop`](https://github.com/HAL-fm/diverge-antigravity-desktop).

| image / bundle | folder | what it is |
|---|---|---|
| `registry.diverge.network/joeberg/agy` | [`agy`](agy) | First-class headless `agy` CLI (`1.6.0`) agent harness with Postgres-backed OAuth persistence, `gemini_api_key`, and `adc` auth |
| `diverge-antigravity-plugin-1.0.8.zip` | [`plugin`](plugin) | Standalone Antigravity plugin (`plugin.json`, `rules/AGENTS.md`, Diverge `1.0.8` skills, `diverge-host-operations`, `diverge-citizen`, and `package-antigravity-plugin.sh`) |

## Image & Skill Specifications

- **[agy/.diverge/DIVERGE.md](agy/.diverge/DIVERGE.md)** ([`HARNESS.md`](agy/HARNESS.md)) — lazy `agent` image running `agy` in `stream-json` mode.
- **[plugin/skills/diverge-citizen/SKILL.md](plugin/skills/diverge-citizen/SKILL.md)** — connects your local Google Antigravity App or `agy` CLI to an official `registry.diverge.network/diverge/citizen` agent over MCP (full text, image, audio, and file modalities with zero desktop container overhead).

## Folder Map

| Folder | Contents |
|---|---|
| `agy/` | `diverge-agentic-loop-agy` Rust crate, `Containerfile`, `HARNESS.md`, `.diverge/DIVERGE.md` |
| `plugin/` | Antigravity plugin (`plugin.json`, `README.md`, `rules/AGENTS.md`, vendored `skills/`, `package-antigravity-plugin.sh`) |
| `.github/` | OIDC publisher action (`sign-in`), `diverge_version.py`, `release-image.yml`, `release-agy.yml`, and `ci.yml` |

## Releasing

`agy` is built for `linux/amd64` and `linux/arm64` and published to
`registry.diverge.network/joeberg/agy` via GitHub OIDC trusted publishing
(`.github/actions/sign-in`, no static secrets). Before the first release, create
`joeberg/agy` at `registry.diverge.network` and add `HAL-fm/diverge-antigravity`
as a Publisher. Run Actions -> **release agy** (`release-agy.yml`).

## Local Verification & Plugin Packaging

```bash
cargo fmt --check
cargo clippy --locked --workspace --all-targets -- -D warnings
cargo test --locked --workspace

# Package the standalone Antigravity plugin zip + .sha256
./plugin/package-antigravity-plugin.sh dist
```

## License

[Apache-2.0](LICENSE)
