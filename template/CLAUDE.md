# «Project»-RS — Agent & Developer Guide

> «One line: what this is.»
> «One line: the shape — binary? plugin? daemon? library?»
> «One line: who consumes it, and whether standalone is a first-class goal.»

Bootstrapped «YYYY-MM-DD». House conventions come from `~/Projects/Launchpad-RS/`
— load a doc from there when you need the detail behind a rule below.

**Read `docs/CHARTER.md` before any non-trivial change — its decisions log (D1–Dn) is
binding.** Amend it with a dated entry when a decision changes, never silently. Where the
charter and this file disagree, the charter wins.

Siblings: «../Sibling-RS (what it does)». Reference/read-only source: «../Upstream (do NOT modify)».

---

## What this is

«2–5 sentences. The capability, not the feature list.»

```
crates/
  «name»/         # core lib — all logic, no I/O
  «name»-mcp/     # MCP stdio server (the agent face)
  «name»-cli/     # clap CLI (the human face)
  «name»-api/     # axum REST (optional — dashboards/management)
docs/design.md    # THE contract — pinned before code
BACKLOG.md        # slice ledger S0–Sn + post-v1 parking
```

---

## Locked decisions

The load-bearing summary; **`docs/CHARTER.md` D1–Dn is the binding long form.** House defaults
are pre-filled — delete what doesn't apply, add what's yours.
**Locked means locked — do not re-litigate these mid-session; amend deliberately, with a date.**

- **Language**: Rust — one Cargo workspace, every binary in it
- **Pure Rust, no C linking** where a Rust crate exists (see `Launchpad-RS/docs/stack.md`)
- **MCP**: hand-rolled newline-delimited JSON-RPC over stdio, protocol `2024-11-05`, no SDK
- **Storage**: SQLite + FTS5 (+ sqlite-vec if semantic search is needed)
- **HTTP**: `reqwest` (rustls) out, `axum` in; `clap` for CLI; `serde` everywhere
- **CI from commit 0**: fmt `--check` + clippy `-D warnings` + test + build
- **rustfmt-clean baseline from commit 0** — so `cargo fmt --all` is always safe here
- **Nano-first**: «keep or cut» — build for the smallest tier (Pi Zero 2W class): no fast
  inference assumed, graceful when embeddings/keys are absent, no timeout under 30s
- «your project-specific locks — upstream API, wire format, licence, port, thread model»

---

## The playbook (the house method — read once, then live it)

Full rationale: `~/Projects/Launchpad-RS/docs/house-doctrine.md`. The nine, condensed:

1. **Contract first.** Pin the wire/API/format in `docs/design.md` before code. Code follows
   docs; a PR updates both. **Docs travel with code.**
2. **Slices, not marathons.** One branch = one reviewable slice off freshly-fetched
   `origin/main`. Never open a PR whose base is another branch.
3. **Honesty invariants.** Never a fake success. Degrades are *stated* ("no key configured"
   beats a timeout). Failures carry the real reason. Check the response body, not just the
   HTTP status. Never silently clamp what you can honestly reject.
4. **Pure-fn test discipline.** Pure functions (parsers, builders, state mappers, ranking,
   formatting) are the unit-test surface; handlers are thin I/O glue. Upstream parsers get a
   fixture test built from real captured JSON. Effectful e2e tests skip *loudly*.
5. **Field truth beats green CI.** A slice is done when it runs on a live node — screenshots,
   real jobs, real output — not when tests pass. The ledger row gets its ✅ only then.
6. **Secrets hygiene.** Never print a key or token (lengths and heads only). Never write one
   into a repo, a transcript, a doc, or a non-0600 file. **No credentials in CLAUDE.md** —
   these files get committed, and repos go public.
7. **Cerebro is the thread.** `session_recall` at start, `session_save` at milestones and end.
8. **Spend is gated.** Paid operations (API credits, GPU rental, image/music generation) never
   auto-fire from a default flow. Live-fire runs are explicit, counted, and André's call.
9. **Cost the failure, not the happy path.** A paid job that outlives its poll window is
   *pending*, not failed — leave it recoverable (resumable ids), never orphan spend.

---

## Git discipline

- **Never commit to `main`.** Feature branch off freshly-fetched `origin/main`: `feat/…`,
  `fix/…`, `chore/…`, `docs/…`. One branch = one slice.
- **Ship via PR** (`gh pr create`). **Do NOT merge it yourself** — André reviews and merges,
  or explicitly tells you to. (Pre-publication bootstrap commits are the sanctioned exception.)
- **Commit format:** imperative, lowercase. End with the `Co-Authored-By` trailer.
- **Never amend a pushed commit. Never force-push.**
- **Push after every commit.** Local git is the floor of resilience: if Cerebro is
  unavailable, the repo + its docs must be enough to reconstruct full project context.

---

## Cerebro session protocol (mandatory)

All Cerebro MCP calls use agent «FORGE» (`agent_id="«FORGE»"`) — memories stay isolated per project.
Full tool menu + grading discipline: `~/Projects/Launchpad-RS/docs/cerebro-protocol.md`.

**Session START** — before touching any code:
```
session_recall(query="«Project»-RS build status step progress", agent_id="«FORGE»")
```

**Session END** (and at milestones on long sessions):
```
session_save(session_summary="what was built, what broke, what was learned",
             key_discoveries=[...], unfinished_business=[...],
             agent_id="«FORGE»", priority="HIGH")
```
Then as needed: `store_procedure` · `record_procedure_outcome` (**grade every procedure you
exercised** — ungraded ones are invisible to the dream engine) · `store_intention` (parked
ideas, salience 0.8–0.95) · `episode_*` (multi-step sequences).

**The vaults:** CLAUDE.md = lean core + pointers · `docs/gotchas.md` = invariants ·
`docs/*.md` = per-topic detail · Cerebro = session memory, survives compaction · git = code truth.

---

## Dev commands

```bash
cargo test --workspace
cargo fmt --all && cargo clippy --workspace -- -D warnings   # clippy-zero policy
cargo build --release --workspace
«cargo run -p «name»-cli -- «verb»»
«MCP smoke: echo '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | cargo run -p «name»-mcp»
```

«Deploy recipe — see `~/Projects/Launchpad-RS/docs/deploy.md` for the Pi/systemd/env-file pattern.»

---

## Gotchas

Project invariants live in **`docs/gotchas.md`** — grep it for your subsystem **before**
modifying it. Most entries were written after something broke on a live node; each ends with
an explicit "don't do X". **A new gotcha goes THERE, not here.** Cross-project version drift
(axum/comrak/gix/tantivy/slint/wgpu/…) is in `~/Projects/Launchpad-RS/docs/sharp-edges.md`.

Two that bite every project in this garden:

- **MCP stdout is sacred.** All `tracing`/log output goes to **stderr**. A stray `println!`
  corrupts the JSON-RPC stream.
- **Read the pinned crate's docs for the exact version** — not memory of an older API.
  Version drift gets recorded in a dated changelog line, never fought silently.

---

## Docs

Load only the relevant doc when entering a subsystem — do not load all of them.

| File | Load when working on |
|------|----------------------|
| `docs/CHARTER.md` | **Binding decisions D1–Dn, phases, scope fence — read before non-trivial work** |
| `docs/design.md` | **The contract** — wire format, API, invariants |
| `docs/gotchas.md` | **Any subsystem change — grep it first** |
| `BACKLOG.md` | Outstanding work — slice ledger + parked items |
| «`docs/…`» | «…» |

---

## Meta — when to update this file

- A locked decision changes → **`docs/CHARTER.md` first** (dated amendment), then the summary here
- A gotcha is discovered → **`docs/gotchas.md`**, not here
- A slice completes → tick it in `BACKLOG.md`
- A doc file is created → add a row to `## Docs`
- **Keep this file under ~250 lines / ~20 KB.** Claude Code warns on oversized CLAUDE.md and
  it loads into every session's context. Fat goes to `docs/`; this file points.
- Before publishing the repo, inline anything it truly depends on from `Launchpad-RS/` so the
  repo stands alone for outside readers.

### What never goes in CLAUDE.md or docs/*.md

- Task progress, session logs, completed-work summaries → Cerebro (`session_save`)
- Git SHAs, version pins → stale in days, belong in git history
- Commentary on what you just did → belongs in commit messages
- **Credentials of any kind** → env files (0600, root-owned), never a tracked file
