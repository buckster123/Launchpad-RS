# The house doctrine

The nine rules from the starter CLAUDE.md, with the reasoning behind each. These were not
invented — they were **paid for**, one field failure at a time, across ApexOS-RS,
CerebroCortex-RS, Occipital-RS, Imaginarium-RS, Sonus-RS, Callosum-RS and Prefrontal-RS.

Read this once. Then live it from the condensed version in the project CLAUDE.md.

---

## 1. Contract first

Pin the wire format / API surface / file format in `docs/design.md` **before** writing code.
Code follows docs; a PR updates both together.

*Why:* every repo here that skipped this paid for it in rework. The ones that did it —
Sonus-RS (`docs/hermes-parity.md` extracted the full tool×endpoint×env contract before commit 1),
Callosum-RS (`docs/design.md` extracted the mesh wire from agentd's gateway source before
commit 1) — shipped their v1 without a single protocol surprise. A contract doc is also the
thing a future agent reads to reconstruct intent when the code has drifted.

*Corollary — "docs travel with code":* a change that alters behaviour and doesn't update its
doc in the same commit has created drift that someone (probably a future you, mid-debug) pays
for later. This is a hard rule, not a nicety.

## 2. Slices, not marathons

One branch = one reviewable slice, cut off freshly-fetched `origin/main`.

*Why:* a slice is a unit André can actually review. A marathon branch is a unit he can only
rubber-stamp or reject wholesale, which means it doesn't get reviewed — it gets trusted, which
is how bad decisions land in `main`.

*The stacked-PR trap:* **never open a PR whose base is another branch.** With squash-merge plus
kept branches, the stacked PR merges into its base and never reaches `main`. Found the hard way
in ApexOS-RS. After a merge, always branch fresh — and check whether the repo squash-merges or
merge-commits before reusing a branch name.

## 3. Honesty invariants

- Never report a fake success. `{ok: false}` with a real reason beats a 200 that means nothing.
- **Degrades are stated, not masked.** "No key configured" is a better failure than a timeout
  that leaves the caller guessing.
- **Check the body, not just the HTTP status.** Delivery confirmed by `ok`, not by `200`.
- Never silently clamp a value you could honestly reject.
- A job is never stuck `pending` — every failure path flips it to `failed` with the reason.

*Why:* an agent's model of its own situation has to match reality, or it confabulates across
the gap. This is the same principle as ApexOS-RS's welfare seams (trim markers, substrate
notices, honest tool-failure signals): those are filed as **correctness fixes**, not kindnesses.
Silent context divergence and false attribution are what make models hallucinate. Applies just
as much to a REST handler as to a system prompt.

## 4. Pure-fn test discipline

The unit-test surface is **pure functions**: request builders, response parsers, state mappers,
ranking math, digest formatting, cursor arithmetic, politeness math. Handlers are thin I/O glue
over those.

- Upstream response parsers get a **fixture test built from real captured JSON** — so the parser
  is tested against truth, not against your idea of the upstream's shape.
- Network paths sit behind a trait (`Fetcher`, `Provider`) with a mock.
- Side-effectful e2e tests gate on tool availability and **skip loudly** — a silently-skipped
  test is a test that doesn't exist.

*Why:* it's the only test discipline that survives a rewrite of the glue, and it makes the tests
double as usage examples. ApexOS-RS's `PATTERNS.md` observes the honest pattern across the whole
garden: the pure cores lift cleanly, the orchestration glue is where coupling lives. Put the
logic where it can be tested and lifted.

## 5. Field truth beats green CI

A slice is done when it works on a live node — real job, real output, screenshot — not when
tests pass. The ledger row in `BACKLOG.md` gets its ✅ only then.

*Why:* CI proves the code does what you told it to. The field proves you told it the right
thing. Every genuinely expensive bug in this garden — the wedged session JSONL, the depth-0
spawn guard, the kiosk dying on every self-update — passed CI green.

*Corollary:* give visual projects a headless way to **see** the result instead of guessing.
Vimana's `VIMANA_SHOT=<path> cargo run` renders ~90 frames, saves a screenshot, exits. Prefrontal
learned the same lesson as a rule: **render-test UI changes; curl is not enough.**

## 6. Secrets hygiene

- Never print a key or token — lengths and heads only.
- Never write a secret into a repo, a transcript, a doc, or a non-0600 file.
- Minted/seeded secrets go to **root-owned env files** (`/etc/<name>/env`, 0600).
- **No credentials in CLAUDE.md.** These files are committed and repos go public.

*Why:* this rule is in the doctrine precisely because the garden broke it — `ApexOS-RS` and
`CerebroCortex-RS` are both public on GitHub with an SSH password in their tracked `CLAUDE.md`.
LAN-only limits the blast radius; it doesn't make it not a credential in public git history.
Reference the env file path in docs, never the value.

*Key isolation (the Imaginarium invariant):* a sibling node's API key lives **only** in that
node's own env file. The daemon that proxies to it and the UI that triggers it never see the
key — the MCP child reads it from its own env. And **INSTALLED ≠ ACTIVE**: a provisioned
integration stays inert until its key is present, and says so honestly.

## 7. Cerebro is the thread

`session_recall` at start, `session_save` at milestones and at end. Detail in
[`cerebro-protocol.md`](cerebro-protocol.md).

*Why:* it is the only vault that survives compaction, a context reset, an OOM, or a reboot.
CLAUDE.md holds the blueprint, git holds the code, Cerebro holds *what happened and what was
learned*. Deep sessions checkpoint per-slice, not just at the end — the session that dies is
never the one that expected to.

## 8. Spend is gated

Paid operations — API credits, GPU rental, image/video/music generation, fine-tuning runs —
**never auto-fire from a default flow**. Tests mock upstream. Live-fire runs are explicit,
counted, and André's call. Free preflight checks (`check_credits`, `estimate`) run first.

*Why:* an agent with a credit card and an autonomous loop is a bug with a budget. Sonus-RS,
Imaginarium-RS and the ApexRouter/vast.ai bridge all encode this as a locked decision.

## 9. Cost the failure, not the happy path

Design the failure path around what it costs. A paid job that outlives its poll window is
**pending, not failed** — leave it recoverable via a resumable task id. Never orphan spend.

*Why:* Imaginarium's B1 lesson. The happy path is easy and cheap to get right; the timeout path
is where money actually disappears.

---

## Two more that aren't numbered because they're upstream of everything

**Ask Prefrontal first.** Before writing any function, tool, or setup that might already exist
somewhere in the ~47-project garden: `mcp__prefrontal__search`, or `prefrontal find <terms>`.
The garden is large enough that rediscovery is a real cost.

**Locked means locked.** A `## Locked decisions` entry is not a suggestion to be re-derived at
the start of every session. Amend it deliberately, with a date, when reality changes — never
silently, and never by drifting away from it in code.
