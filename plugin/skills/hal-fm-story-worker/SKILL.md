---
name: hal-fm-story-worker
description: Execute HAL-fm stories and work orders dispatched through Diverge (`antigravity-smsg-gbook` or `agy-worker`), using async ack + follow-up replies via `send_text`, draft PRs by default, Copilot verdict translator review gates, and Story Factory boundaries.
---

# HAL-fm Story Worker

Use this skill whenever a HAL-fm story, work order, or onboarding task arrives
through Diverge (`open_message` / `list_messages` / `wait_open_next_message`) or
when asked to work a HAL-fm issue on behalf of the Story Factory.

For HAL-fm ontology, doctrine, authority boundaries, and the canonical lookup
procedure, read [references/hal-fm-doctrine.md](references/hal-fm-doctrine.md)
(distilled from `HAL-fm/hal-fm/docs/AGENT-INDEX.md`).

> **Visibility rule:** Ordinary chat text is **not** seen in Diverge. Every
> acknowledgement, status update, blocker, reasoning note, refusal, and final
> report that must reach the caller or `paperclip-diverge-bridge` must go
> through `send_text` (or `send_reasoning` / `send_refusal`).

## 1. Intake & Precondition Check

1. Check and open incoming messages with `list_messages` and `open_message`
   (note: `open_message` deletes the message from the inbox once read).
2. Extract the work-order contract:
   - Story / issue ID (e.g., `SM-###` or `owner/repo#N`)
   - Target repository and base branch
   - Acceptance criteria and required evidence
   - Explicit constraints (private vs. public repos, time windows, review gates,
     prohibited targets)
3. Verify preconditions **before** mutating anything:
   - Tool/credential availability (`gh auth status`, `git --version`, target repo
     access, local runtime dependencies).
   - If a required precondition fails, stop and report the exact blocker via
     `send_text` with `STATUS: blocked` and an `unblockDescriptor`. Do not
     improvise around missing authority or credentials.

## 2. Async Ack + Follow-Up Contract

Long builds, test runs, and PR flows can exceed synchronous bridge timeouts.
Always use the two-message async pattern:

### A. Immediate Acknowledgement (right after precondition check)

Send a concise claim message via `send_text`:

```text
STATUS: claimed
STORY: <story-or-issue-id>
REPO: <owner/repo> (base: <base-branch>)
PLAN: <1-3 short bullets describing the steps>
BLOCKERS: none | <short description>
```

### B. Terminal Follow-Up Report (after execution & verification)

Send a structured report via `send_text`:

```text
STATUS: in_review | blocked
STORY: <story-or-issue-id>
REPO: <owner/repo>
BRANCH: <feature-branch>
PR: <draft-pr-url>
COMMITS:
- <sha> <headline>
VERIFICATION:
- `<command>`: <exact observed summary / pass-fail counts>
UNBLOCK_DESCRIPTOR: <required when STATUS is blocked; omit otherwise>
NOT_DONE_OR_UNCERTAINTY:
- <explicit list of gaps, skipped checks, or open questions>
```

File existence is not verification: report only outputs you actually ran and
observed, and distinguish observation from inference.

## 3. Git, Draft PR, and Review Rules

- **Draft PRs by default:** Always open pull requests as drafts
  (`gh pr create --draft`) against the requested base branch unless the work
  order explicitly asks for a ready-for-review PR.
- **Branch discipline:** Never push directly to default, upstream, or
  protected branches. Work on a scoped feature branch and push only to the
  designated repo or fork.
- **Review gates:** When a story expects `copilot-verdict-translator`
  (`PERSONA: Alice` / `VERDICT: APPROVE|REDIRECT`), request `@copilot` review
  on the PR once checks are ready (if allowed by policy/org settings).
- **No silent merge:** Do not merge PRs unless the delegated grant for the task
  explicitly authorizes merging.

## 4. Story Factory & Diverge Tool Boundaries

- **Story Factory door:** Creating `Task` records in the Story Factory ledger
  is restricted to the `Story Author` role (the Captain and `story-writer`).
  Worker agents validate and draft candidate story payloads against the schema
  and return them for Captain ratification rather than bypassing the door.
- **Attached Diverge MCP tools:** When tools are attached to this agent via
  `diverge run agents edit` (including tools extracted in
  `HAL-fm/diverge-tools`), they appear directly in your toolset as
  `<server>_<tool>` and every call/result is recorded in Diverge's agent log.
  Prefer those delegated tools over ambient host credentials when available.
- **Security exclusions:** Never commit, print, echo, or store passwords,
  tokens, private keys, recovery shares, Nebula certificates, private LAN
  topology, personal data, or secret configuration. Honor time-window and
  visibility guardrails named in the story.

## 5. Short-Term Local Wake Options (Workstation Citizen)

External Citizen agents are pull-only (Diverge does not push-wake a closed
desktop session). On a local Windows workstation:

- **Event-driven watcher:** Run `plugin/scripts/watch-diverge-inbox.ps1` (watches
  `diverge run logs` for `user_*` entries with `"last":0` and `"watch":true`,
  deduplicates by `logs_index` and message `key`, and wakes Antigravity via
  `ConversationService/CreateConversation`, `agy -p`, or a desktop notification).
- **Recurring check:** Alternatively, schedule periodic inbox checks using
  Antigravity's `/schedule` command calling `list_messages`.

For unattended always-on execution, route `runner:agy` stories to the
containerized `agy-worker` harness (`diverge-agentic-loop-agy`) on the work
server once upgraded to Diverge `1.1.2`.
