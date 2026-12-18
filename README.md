# Launchpad-RS — the `*-RS` project launchpad

The distilled setup knowledge of the garden. Drop it into a new project and a cold-start
agent (Antigravity `agy` / Gemini, or legacy Claude Code) — no memory files, no prior sessions
here — can work to house standard from turn one.

Everything in here was **mined from the repos that already work**: ApexOS-RS, CerebroCortex-RS,
Occipital-RS, Enthea-RS, Sonus-RS, Callosum-RS, Prefrontal-RS, ApexOS-RV, Vimana. Nothing is
invented; the conventions here are the ones those repos independently converged on.

---

## Start a project

```sh
~/Projects/Launchpad-RS/new-rs-project.sh Puerperium
```

Stamps `~/Projects/Puerperium-RS/` with `GEMINI.md` (with the built-in self-evolutionary
charter loop; pass `--with-claude` to also stamp legacy `CLAUDE.md`), `README.md`, `BACKLOG.md`,
`docs/CHARTER.md`, `docs/design.md`, `docs/gotchas.md`, `.github/workflows/ci.yml`,
`.gitignore`, a Rust 2024 workspace `Cargo.toml`, and `git init`. Existing files are never
clobbered — re-running on a live repo only adds what's missing.

The script does **mechanical** substitutions (project name, crate name, date). Everything left
in `«guillemets»` is a judgment call for the session that follows. Before the first push:

```sh
grep -rn '«' .        # must come back empty
```

---

## What's in here

```
template/GEMINI.md     THE AGY/Gemini starter charter — lean core, self-evolutionary loop, pointers out
template/CLAUDE.md     Legacy Claude Code starter (stamped optionally via --with-claude)
docs/                  the fat, loaded on demand
  house-doctrine.md      the nine rules, and what each one cost to learn
  stack.md               locked stack, crate defaults, four-face shape, repo scaffold
  sharp-edges.md         cross-project version drift — axum/comrak/gix/tantivy/slint/wgpu/cpal
  deploy.md              Pi + systemd + env files + secrets + hot-swap
  cerebro-protocol.md    session ritual, the tool menu, the grading rule
  assets-pipeline.md     Imaginarium banners, blender-mcp glTF contract
scaffold/              the files the script stamps
new-rs-project.sh      the stamper
```

**The split is deliberate**, and it's the house pattern applied to itself: the starter
`CLAUDE.md` carries **inline** what must never be violated (git discipline, honesty, secrets,
the Cerebro ritual) and **points** at the rest. Fat goes to `docs/`; the auto-loaded file stays
lean.

---

## The nine, at a glance

Full reasoning in [`docs/house-doctrine.md`](docs/house-doctrine.md).

1. **Contract first** — pin it in `docs/design.md` before code. Docs travel with code.
2. **Slices, not marathons** — one branch, one slice, off fresh `origin/main`.
3. **Honesty invariants** — no fake success; degrades stated; failures carry the real reason.
4. **Pure-fn test discipline** — pure logic is the test surface; handlers are glue.
5. **Field truth beats green CI** — done means it ran on a live node.
6. **Secrets hygiene** — never print, never commit. No credentials in CLAUDE.md.
7. **Cerebro is the thread** — `session_recall` in, `session_save` out.
8. **Spend is gated** — paid operations never auto-fire.
9. **Cost the failure** — a paid job outliving its poll window is *pending*, not failed.

Plus the two that sit upstream of everything: **ask Prefrontal first** (before building
anything that might already exist in the garden), and **locked means locked**.

---

## Keeping it true

This is a distillation, so it goes stale the way any doc does. When a house convention actually
changes — in the repos, not in theory — amend the doc here in the same spirit the projects
amend their own: deliberately, with a date.

If a convention here turns out to be wrong or outgrown, the repos are the ground truth. Fix the
launchpad, don't work around it.
