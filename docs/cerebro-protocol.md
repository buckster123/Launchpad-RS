# The Cerebro session protocol

Cerebro (CerebroCortex-RS, MCP `mcp__cerebro-cortex__*`) is the vault that survives compaction,
context resets, OOMs and reboots. CLAUDE.md holds the blueprint, git holds the code, **Cerebro
holds what happened and what was learned.**

---

## Agent identity

All Cerebro calls in a project use **one** `agent_id`, so memories stay isolated per project.
The garden's Claude Code default is **`FORGE`** (⚒, `#B7410E`) — used by ApexOS-RS,
CerebroCortex-RS, Enthea-RS, Occipital-RS, Sonus-RS and Callosum-RS.

Pass `agent_id` explicitly to **every** tool that accepts it. Other identities in the colony:
`APEX` (the node agent), `CLAUDE-APEX`, `HART`, `EMBER` (Inference workspace), `ATHANOR`.

A new project inherits `FORGE` unless it has a reason not to — and that reason goes in
`## Locked decisions`.

---

## The ritual

**Session START — before touching any code:**

```
session_recall(query="<Project>-RS build status step progress", agent_id="FORGE")
```

Pulls prior session summaries, unfinished business, and stored procedures. Instant hotstart
after a context reset, reboot, or compaction. Also worth calling `check_inbox` if the project
participates in the mesh.

**Session END — and at milestones on long sessions:**

```
session_save(
  session_summary="one paragraph: what was built, what broke, what was learned",
  key_discoveries=["the non-obvious thing", "the API that behaves unlike its docs"],
  unfinished_business=["S3 half done — the parser needs the new field"],
  agent_id="FORGE",
  priority="HIGH")
```

**Save before risky operations too, not just at the end.** The session that dies is never the
one that expected to. Deep windows checkpoint per-slice.

---

## The supporting saves

| Tool | Use for |
|------|---------|
| `store_procedure` | Non-obvious implementation patterns, gotchas, workarounds — the reusable *how* |
| `record_procedure_outcome` | **Grade every procedure you exercised this session** (success/failure) |
| `store_intention` | Next concrete action / parked idea. Salience 0.8–0.95, one per deferred item |
| `create_schema` | Architectural insight derived from several memories |
| `episode_start` / `_add_step` / `_end` | Wrap any multi-step implementation sequence |
| `memory_store` | A phase-gate checkpoint: tags `<project>`, `checkpoint`, `phase-N`, with gate evidence |

**On grading — the rule most sessions skip:** ungraded procedures are invisible to the dream
engine's skill competition. The fitness ledger only exists if we feed it. `record_procedure_outcome`
writes `metadata.outcomes:{successes,failures}`; the `skill_competition` dream phase ranks
same-niche procedures by Wilson lower-bound, crowns a `skill_champion`, and decays the losers
toward the prune floor. Retrieval then prefers the champion. Skipping the grade doesn't just lose
a data point — it keeps the whole selection loop dark for that niche.

**On intentions:** they are for ideas André voices mid-session, or work explicitly parked. They
are **not** a phase-todo mechanism — `BACKLOG.md` (or `PLAN.md`) checklists are the todo list,
and on any conflict **the checklist file is ground truth**.

---

## Why the ritual pays

Consistent use is the only requirement — the graph compounds. Nightly `dream_run` consolidates
across sessions: SWS replay, pattern extraction, schema formation, emotional reprocessing,
pruning, REM recombination, plus the two exo-evolution phases (`variation`, `skill_competition`).
That's how a lesson learned in one session becomes a procedure that surfaces unprompted in
another, months later.

Semantic dedup is live: a candidate ≥0.86 cosine to an existing procedural memory **reinforces**
it rather than minting a duplicate fragment — so re-saving a lesson you already stored is
cheap and correct, not noise.

---

## The vaults, and what goes where

| Vault | Holds | Survives |
|-------|-------|----------|
| **CLAUDE.md** | Lean core: locked decisions, playbook, pointers | Everything — loads every session |
| **`docs/gotchas.md`** | Invariants, each written after something broke | Everything |
| **`docs/*.md`** | Per-topic detail, loaded on demand | Everything |
| **Cerebro** | Session memory, discoveries, intentions, procedures | Compaction, resets, reboots |
| **git** | Code truth; commit messages are the implementation log | Everything |

**Never put in CLAUDE.md or `docs/*.md`:** task progress, session logs, completed-work summaries
(→ `session_save`) · git SHAs and version pins (stale in days, → git history) · commentary on
what you just did (→ commit messages) · credentials (→ env files).

**Local git is the floor of resilience.** If Cerebro is unavailable, the repo plus its docs must
still be enough to reconstruct full project context. Never let the two vaults become
co-dependent.
