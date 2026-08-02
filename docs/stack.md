# The locked stack

What a new `*-RS` project starts as, so no session burns time re-deciding. Deviate when the
project genuinely needs it — but deviate *deliberately*, and record it under
`## Locked decisions` in the project's CLAUDE.md.

---

## The four-face shape

The canonical workspace layout, proven by CerebroCortex-RS and mirrored deliberately by
Occipital-RS (its CLAUDE.md says so in as many words: "mirrors `CerebroCortex-RS`"):

```
crates/
  <name>/         # core lib — ALL logic: types, storage, engines. No I/O glue.
  <name>-mcp/     # MCP-over-stdio binary — the agent face
  <name>-cli/     # clap CLI — the human/ops face
  <name>-api/     # axum REST + optional dashboard — the management face
```

**One capability, several faces.** The lib owns the logic; each face is a thin adapter. This is
what makes a project standalone-first: any MCP/CLI/REST consumer can adopt it with zero
dependency on the rest of the colony.

Smaller shapes are fine and common:
- **One binary, subcommand faces** — Callosum-RS: `callosum serve|mcp|pair|send|inbox|wait`.
- **Two crates** — Sonus-RS: `<name>-core` (lib) + `<name>-mcp` (bin).
- **Single crate** — Enthea-RS. A workspace root that's also the app crate (Vimana) is fine when
  future crates are expected as members.

**Standalone is a first-class goal.** ApexOS-RS is the richest consumer, never the owner.
Whether a tool eventually gets assimilated into ApexOS-RS is decided *in that repo's session
thread*, not assumed at bootstrap.

---

## Crate defaults

| Need | Crate | Note |
|------|-------|------|
| Async runtime | `tokio` | multi-thread. **Never `#[tokio::main]` when a UI toolkit owns main** |
| HTTP client | `reqwest` | rustls, not native-tls. One shared client behind any politeness layer |
| HTTP server | `axum` | routes are `/{param}` and `/{*path}` since 0.8 |
| CLI | `clap` | derive API |
| Serialization | `serde` + `serde_json` | `#[serde(default)]` — see the `Default` trap in sharp-edges |
| SQL storage | `rusqlite` + FTS5 | single file; **the DB is truth, indexes/graphs are cache** |
| Vector search | `sqlite-vec` | falls back to FTS5 when the extension won't load — always have the fallback |
| Embeddings | `fastembed` | `BAAI/bge-small-en-v1.5`, 384-dim, ~33 MB ONNX, no GPU. Empty model id → off |
| In-memory graph | `petgraph` | rebuilt from SQLite on init |
| Git | `gix` | not libgit2 — pure Rust, no C linking |
| Markdown | `comrak` | + `ammonia::clean` if the output is ever rendered in a privileged origin |
| Full-text index | `tantivy` | when SQLite FTS5 isn't enough |
| Logging | `tracing` | **to stderr**, always, in anything with an MCP face |
| Const-time compare | `subtle` | token/secret comparison |
| Native UI | `slint` | KMS/DRM on Pi, winit on desktop |
| GPU / shaders | `wgpu` + WGSL | Vulkan/Metal/DX12/GLES |
| Audio capture | `cpal` | ALSA host on Linux — see the PipeWire caveat in sharp-edges |
| FFT | `rustfft` | |
| Game engine | `bevy` | `default-features = false` + feature collections to limit compile scope |
| Physics | `avian3d` | |

**Pure Rust, no C linking** is the standing preference (Prefrontal-RS D7): `gix` not libgit2,
`comrak` not a JS renderer, regex symbol extraction not tree-sitter. Sanctioned exceptions get
named in the project's locked decisions — e.g. shelling out to system `git` to inherit the
user's identity and hooks, or Slint confined to one UI crate.

---

## MCP conventions

- **Hand-rolled**, newline-delimited JSON-RPC over stdio. Protocol `"2024-11-05"`. **No SDK.**
  Lift the dispatch/transport skeleton from `CerebroCortex-RS/crates/cerebro-mcp/`.
- **stdout is sacred.** It carries JSON-RPC and nothing else. All logging → stderr.
- Handle `notifications/*` by skipping the response entirely; echo request `id` exactly.
- Per-frame parse isolation + a frame size cap (Cerebro uses 32 MiB) — one malformed frame must
  not kill the server.
- Tool failures are MCP `isError` **results** with helpful text. JSON-RPC *errors* are for
  protocol breakage only.
- Advertise capabilities honestly. An unimplemented surface returns an honest "not yet",
  never a fake success.
- Register in the garden's `~/Projects/.mcp.json`. **It points at `target/release/…`** — after
  changing a CLI/MCP surface, `cargo build --release` or agents run a stale binary.

---

## Tiers — the Nano-first design rule

Inherited from ApexOS-RS, mirrored by Cerebro and Occipital. **Build UI and defaults for the
smallest tier**; faster tiers get the same behaviour, just faster.

| Tier | Hardware | Embeddings | Search |
|------|----------|-----------|--------|
| Nano | Pi Zero 2W, any 512 MB board | off (`*_EMBED_MODEL=""`) — ~23 MB RSS | FTS5 keyword only |
| Micro+ | Pi 4, older ARM64, x86 | `bge-small` — ~275 MB RSS | cosine ANN + FTS5 |
| Standard / Pro | Pi 5, x86, x86+GPU | same | same, plus local LLM |

Concretely: no assumption of fast inference · graceful when embeddings are disabled · **no
timeout shorter than 30s** · never assume an API key is present.

Occipital sharpened this into a build-level rule worth copying: make embeddings an **opt-in
cargo feature**, not just a runtime toggle, so the default build excludes the ONNX runtime
entirely — smaller binary, no build-time download.

---

## Repo scaffold

What a new repo has before slice S1:

```
CLAUDE.md                    # from Launchpad-RS/template/
README.md                    # banner div + badges + what/why (see scaffold/README.md)
BACKLOG.md                   # slice ledger S0–Sn + post-v1 parking
LICENSE                      # MIT or Apache-2.0
.gitignore                   # /target, *.swp, .env
.github/workflows/ci.yml     # fmt + clippy -D warnings + test + build
Cargo.toml                   # workspace root
crates/…
docs/CHARTER.md              # binding decisions D1–Dn + phases + scope fence + amendments log
docs/design.md               # THE contract — before code
docs/gotchas.md              # the invariant ledger — starts empty, grows on every field break
deploy/<name>.service        # if it's a daemon
assets/banner.jpg            # Imaginarium-generated, credited by job id
```

**CI from commit 0**, and a **rustfmt-clean baseline from commit 0**. That second one is a real
lesson: ApexOS-RS's baseline was already dirty when CI arrived, so `cargo fmt --all` is
permanently unsafe there (it would bury real changes in noise). Sonus-RS and Callosum-RS
started clean and say so explicitly in their CLAUDE.md — `cargo fmt --all` freely. Start clean.

---

## BACKLOG.md — the slice ledger

```markdown
# <Project>-RS backlog — slice ledger

## v1 (<the goal in five words>)

- [x] **S0 — bootstrap**: repo, CLAUDE.md, docs/design.md (contract), workspace, CI
- [x] **S1 — core**: <pure logic, N unit tests>
- [ ] **S2 — <face>**: <what it exposes>

## Post-v1 parking

- <idea that is explicitly not v1>
```

A row gets its ✅ when it's **merged, deployed, and verified live** — not when tests pass
(doctrine #5). Notes in the row carry the date and the evidence.

---

## docs/gotchas.md — the invariant ledger

Start it at bootstrap, even empty, with this header:

```markdown
# Gotchas — the invariant ledger

> **RULE: before modifying ANY subsystem, grep this file for it and read the matching
> entries.** These are load-bearing invariants — most were written after something broke
> on a live node, and many end with an explicit "don't do X" that a future change would
> otherwise walk straight into.
>
> **A newly discovered gotcha goes HERE**, not in CLAUDE.md. Docs travel with code —
> update this file in the same PR as the change that discovered or altered an invariant.
```

One bullet per invariant, **bold lead naming the invariant**, ending with the explicit
"don't do X". This file is why ApexOS-RS's CLAUDE.md could shrink to a lean core.
