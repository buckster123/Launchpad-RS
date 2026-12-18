---
description: "Project operating charter for «Project»-RS — locked decisions, architecture map, verification gate, CerebroCortex loop, and self-evolutionary maintenance rules."
---

# GEMINI.md — «Project»-RS Agent & Developer Guide

> **Agent Identity:** `«FORGE»` («emoji» — «Project»-RS Agent)
> **Repository:** `buckster123/«Project»-RS`
> **Core Mission:** «One crisp sentence: what this capability does and who consumes it (standalone-first?).»

Bootstrapped `«YYYY-MM-DD»` from `~/Projects/Launchpad-RS/`. Machine-wide rules (`~/.gemini/GEMINI.md`) and modular domain rules (`~/.gemini/config/rules/*.md`) are already active in Antigravity (`agy`).

**Read [`docs/CHARTER.md`](docs/CHARTER.md) before any non-trivial change — its decisions log (`D1`–`Dn`) is binding.** Amend it with a dated entry when a decision changes, never silently. Where the charter and this file disagree, the charter wins.

Siblings: «../Sibling-RS (role)» · Read-only reference: «../Upstream (do NOT modify)».

---

## 1. What This Is

«2–4 sentences describing the capability, runtime shape (binary / daemon / MCP / CLI / lib), and whether standalone operation is a first-class goal.»

```text
crates/
  «name»/         # core lib — pure logic, types, storage, engines (no I/O glue)
  «name»-mcp/     # MCP-over-stdio server (the agent face)
  «name»-cli/     # clap CLI (the human/ops face)
  «name»-api/     # axum REST + optional UI (optional)
docs/CHARTER.md   # binding decisions D1–Dn, scope fence, phases
docs/design.md    # THE wire/API/schema contract — pinned before code
docs/gotchas.md   # failure-earned invariant ledger — grep BEFORE touching a subsystem
BACKLOG.md        # slice ledger S0–Sn + post-v1 parking
```

---

## 2. Locked Decisions

Summary of load-bearing locks (`docs/CHARTER.md` `D1`–`Dn` holds full rationale). **Locked means locked — do not re-litigate mid-session; amend `docs/CHARTER.md` with a date first.**

- **Language & Baseline:** Rust (`edition = "2024"`), one Cargo workspace, `rustfmt`-clean and `clippy -D warnings` clean from commit 0.
- **Pure Rust Preference:** Prefer pure-Rust crates (no C linking) where viable (`reqwest` `rustls-tls`, `rusqlite` + FTS5, `gix`, `axum`, `clap`, `serde`, `subtle`). Name any sanctioned C/external escape hatch explicitly here.
- **MCP Face (if present):** Hand-rolled newline-delimited JSON-RPC (`"2024-11-05"`), `stdout` sacred (all `tracing` → `stderr`), `initialize` & `ping` handled inside the main loop with an `initialized: bool` guard (for `agy` CLI `server/discover` fallback).
- **Nano-First / Honest Degrades:** «Keep or cut» — no assumption of fast inference or present API keys; embeddings opt-in; no timeout under 30s; degrades stated clearly, never masked.
- **License Discipline:** Zero copyleft (GPL/AGPL/LGPL) or noncommercial-only dependencies inside the Rust core without explicit approval.
- **Project-Specific Locks:** «upstream APIs, ports, wire formats, thread model, storage paths».

---

## 3. House Playbook & Git Discipline

Full rationale: `~/Projects/Launchpad-RS/docs/house-doctrine.md`.

1. **Ask Prefrontal first** (`prefrontal` `search` / `colony_status`) before reinventing something that exists in `~/Projects/`.
2. **Contract first; docs travel with code.** Pin wire/API/schema in `docs/design.md` before coding; update docs and `docs/gotchas.md` in the same PR.
3. **Slices, not marathons.** Never commit to `main` after bootstrap. Branch off freshly-fetched `origin/main` (`feat/…`, `fix/…`, `chore/…`, `docs/…`). Never stack PRs onto feature branches. Ship via `gh pr create` and let André merge unless he explicitly says to merge. Never amend pushed commits or force-push.
4. **Pure-fn tests + field truth.** Unit-test pure cores with real captured upstream JSON fixtures; mark a `BACKLOG.md` slice `✅` only after live verification on real binaries/outputs.
5. **Secrets & spend hygiene.** Never print secret values (lengths/heads only) or commit credentials/untracked scratch notes. Paid API/GPU calls never auto-fire from tests or default flows.

---

## 4. Verification & Dev Commands

Every commit/PR must pass offline with zero warnings:

```bash
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
cargo build --release --workspace
```

Live smoke / ops commands:
```bash
# «CLI smoke: cargo run -p «name»-cli -- status»
# «MCP smoke: printf '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}\n{"jsonrpc":"2.0","id":2,"method":"tools/list"}\n' | cargo run -p «name»-mcp»
```
*(Remember: after changing an MCP or installed daemon binary, rebuild `--release` and refresh the running binary/MCP so agents don't hit stale code.)*

---

## 5. Dynamic CerebroCortex Exo-Brain Protocol

All Cerebro calls in this repo use **`agent_id="«FORGE»"`** (keeps memories cleanly scoped while sharing colony-wide procedures).

1. **Session Boot:** `cognitive_bootstrap(query="«Project»-RS build status slice progress", agent_id="«FORGE»", mode="standard")` before touching code.
2. **During Work:** Record architectural *why*/*how* via `remember(..., visibility="shared", tags=["project:«name»", ...])` and link related nodes via `associate()`.
3. **Procedures & Grading:** Save reusable workflows via `store_procedure(...)` and **grade every exercised procedure** via `record_procedure_outcome(...)`.
4. **Milestones & Wrap-Up:** Call `session_save(agent_id="«FORGE»", priority="HIGH", session_type="technical", ...)` with `key_discoveries`, `unfinished_business`, and `if_disoriented` pointers. Park concrete follow-ups with `store_intention(...)` and close finished ones with `resolve_intention(...)`.

---

## 6. Gotchas & Invariants

Project invariants live in **[`docs/gotchas.md`](docs/gotchas.md)** — **grep it for your subsystem before modifying it.** Cross-project Rust/GPU/media edges live in `~/.gemini/config/rules/` and `~/Projects/Launchpad-RS/docs/sharp-edges.md`.

---

## 7. Docs Map (Load On Demand)

| File | Load when working on |
|---|---|
| [`docs/CHARTER.md`](docs/CHARTER.md) | **Binding decisions `D1`–`Dn`, scope fence, phases — read before non-trivial work** |
| [`docs/design.md`](docs/design.md) | **The contract** — wire format, API surface, storage schema |
| [`docs/gotchas.md`](docs/gotchas.md) | **Any subsystem change — grep it first** |
| [`BACKLOG.md`](BACKLOG.md) | Slice ledger `S0`–`Sn` and post-v1 parking |

---

## 8. Self-Evolutionary Charter Loop (MANDATORY — Unprompted)

This `GEMINI.md` is a **living system** designed to evolve automatically alongside the codebase — do not wait for André to ask:

1. **Decision Locked or Amended** → Record a dated entry in `docs/CHARTER.md`, then sync `## 2. Locked Decisions` here in the same PR.
2. **Failure / Sharp Edge Encountered** → Immediately append a bold-lead **"don't do X"** invariant to `docs/gotchas.md` in the same PR. If the lesson generalizes across repos, also promote it into `~/.gemini/config/rules/` (or `~/Projects/Launchpad-RS/docs/sharp-edges.md`) and CerebroCortex.
3. **Architecture / Command / Doc Drift** → Whenever a crate, binary, port, env var, build step, or doc file is added/changed/removed, update `## 1`, `## 4`, or `## 7` here in the same commit (**docs travel with code**).
4. **Milestone Charter Diff** → At the end of every shipped slice or phase, run a quick 30-second self-audit: does every path, command, port, and lock in this file still match ground truth? Patch any drift before opening the PR.
5. **Anti-Bloat Governor (Self-Pruning):**
   - Keep this file **under ~180 lines / 12 KB** (well under AGY's 24 KB per-file cap and 20K-token aggregate rules budget).
   - When any section exceeds ~25 lines, extract the deep spec into `docs/<topic>.md` and leave a 1-line row in `## 7. Docs Map`.
   - **Never put in `GEMINI.md` or `docs/*.md`:** session progress logs or completed-work diaries (→ Cerebro `session_save`), transient commit SHAs or version pins (→ git history), or credentials of any kind (→ `0600` env files).
   - Before publishing this repo publicly, inline any critical rule it depends on from `Launchpad-RS/` so outside readers have full standalone context.
