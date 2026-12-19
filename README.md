# diverge-antigravity

Google Antigravity agents, tool container, and operating plugin for
[Diverge](https://github.com/divergenetwork/Diverge), built for Diverge `1.0.7`
(`diverge-sdk = "1.0.7"`).

| image | folder | what it is |
|---|---|---|
| `registry.diverge.network/joeberg/agy` | [`agy`](agy) | First-class `agy` CLI (`1.6.0`) agent harness with Postgres-backed OAuth persistence, `gemini_api_key`, and `adc` auth |
| `registry.diverge.network/joeberg/antigravity-tool` | [`antigravity-tool`](antigravity-tool) | Template-scoped desktop tool hosting Antigravity App (`2.42.0`) + `agy` (`1.6.0`), Xvnc/Openbox + noVNC (`/frontend`), and exposed MCP proxy (`/api/mcp`) |
| `registry.diverge.network/joeberg/antigravity` | [`antigravity`](antigravity) | Eager connector agent that attaches to `antigravity-tool`, gates runs on Google sign-in, relays turns, and forwards GUI approval prompts |
| — | [`plugin`](plugin) | Standalone Antigravity plugin (`plugin.json`, `rules/AGENTS.md`, vendored `skills/`, and `package-antigravity-plugin.sh`) |

## Image Specifications

Each image folder holds its own `Cargo.toml`, `Containerfile`, `src/`, and Diverge metadata document:

- **[agy/.diverge/DIVERGE.md](agy/.diverge/DIVERGE.md)** ([`HARNESS.md`](agy/HARNESS.md)) — lazy `agent` image running `agy` in `stream-json` mode.
- **[antigravity-tool/.diverge/DIVERGE.md](antigravity-tool/.diverge/DIVERGE.md)** — eager `template`-scoped `tool` image exposing `/frontend` (noVNC) and `/api` (`/api/mcp`, `/api/ping`, `/api/watch`, `/api/enqueue`).
- **[antigravity/.diverge/DIVERGE.md](antigravity/.diverge/DIVERGE.md)** — eager `agent` image declaring `antigravity-tool` as a template dependency.

## Folder Map

| Folder | Contents |
|---|---|
| `agy/` | `diverge-agentic-loop-agy` Rust crate, `Containerfile`, `HARNESS.md`, `.diverge/DIVERGE.md` |
| `antigravity-tool/` | `diverge-tool-antigravity` Rust crate, X11/Openbox configs, `Containerfile`, `.diverge/DIVERGE.md` |
| `antigravity/` | `diverge-agent-antigravity` Rust crate, `Containerfile`, `.diverge/DIVERGE.md` |
| `plugin/` | Antigravity plugin (`plugin.json`, `README.md`, `rules/AGENTS.md`, `skills/`, `package-antigravity-plugin.sh`) |
| `.github/` | OIDC publisher action (`sign-in`), `diverge_version.py`, `release-image.yml`, per-image release workflows, and `ci.yml` |

## Releasing (Two-Step Order for Digest-Coupled Images)

Each image is built for `linux/amd64` and `linux/arm64` and published to
`registry.diverge.network/joeberg/` using GitHub OIDC trusted publishing
(`.github/actions/sign-in`, no static secrets). Before the first release, create
the target repositories (`joeberg/agy`, `joeberg/antigravity-tool`,
`joeberg/antigravity`) at `registry.diverge.network` and add
`HAL-fm/diverge-antigravity` as a Publisher on each.

1. **`agy`** can be released independently via Actions -> **release agy**.
2. **`antigravity-tool` and `antigravity` must be released in two steps**:
   1. Run Actions -> **release antigravity-tool** (`release-antigravity-tool.yml`) first and copy the emitted multi-platform manifest digest (`sha256:...`).
   2. Record that digest in `antigravity/src/register.rs` (`DEFAULT_TOOL_DIGEST`) and document it in `antigravity/.diverge/DIVERGE.md`, commit, and push to `main`.
   3. Run Actions -> **release antigravity** (`release-antigravity.yml`). (Until `DEFAULT_TOOL_DIGEST` is set, `antigravity` requires either `tool_image` in agent arguments or `TOOL_IMAGE_DIGEST` at build time.)

## Local Verification & Plugin Packaging

```bash
# Run all workspace unit and DIVERGE.md schema tests
cargo test --workspace

# Package the standalone Antigravity plugin zip + .sha256
./plugin/package-antigravity-plugin.sh dist
```

## License

[Apache-2.0](LICENSE)
