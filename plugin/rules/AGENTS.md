# Diverge Operator Rules

When asked to install, configure, inspect, or operate Diverge:

1. Read the `diverge` index skill first (`skills/diverge/SKILL.md`), then load the specific Diverge skill (`diverge-citizen`, `diverge-civilizations`, `diverge-agents`, `diverge-tools`, `diverge-host-operations`, `diverge-images`, `diverge-access`, `diverge-storage`, `diverge-logs`, `diverge-config`, `diverge-development`) for each task before acting.
2. When executing HAL-fm stories or work orders dispatched through Diverge, load `hal-fm-story-worker` (`skills/hal-fm-story-worker/SKILL.md`): use the async ack + follow-up contract via `send_text`, open draft PRs by default, and follow HAL-fm doctrine/security boundaries.
3. Never guess CLI flags, request frames, or template schemas; verify them against the loaded skill or `diverge --help`.
4. Ask the operator before making choices marked as operator decisions (account selection, identity, providers, image digests, or grants).
