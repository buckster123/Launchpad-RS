# CLAUDE.md — Launchpad-RS

You are working **on the launchpad itself**, not on a project using it. Read
[README.md](README.md) first — it's short and it's the map.

## What this is

The distilled setup knowledge of the `*-RS` garden: a starter `CLAUDE.md` plus the house
reference docs behind it, so a cold-start Claude can bootstrap a new project to house standard
without any prior context here. Not a Rust project despite the `-RS` suffix — it's named for the
family it serves.

## The one structural rule

**The starter template carries inline what must never be violated; everything else is a
pointer.** Git discipline, honesty invariants, secrets hygiene and the Cerebro ritual stay
*in* `template/CLAUDE.md` because a session must not have to choose to load them. Crate
defaults, version-drift edges, deploy recipes and asset pipelines live in `docs/` and get
loaded on demand.

If you're about to add something to `template/CLAUDE.md`, ask: *would a session doing the wrong
thing here cause real damage, or just cost a lookup?* Damage → inline. Lookup → `docs/`.

The template is also bound by the same size rule it preaches: **under ~250 lines**.

## Provenance

Every convention here was mined from repos that already work — ApexOS-RS, CerebroCortex-RS,
Occipital-RS, Enthea-RS, Sonus-RS, Callosum-RS, Prefrontal-RS, ApexOS-RV, Vimana. **Nothing
here is invented.** If you add a rule, it should be because a repo in the garden actually
demonstrates it, and it's worth naming which one — the specificity is what makes these docs
persuasive rather than generic advice.

Corollary: **the repos are ground truth.** If the launchpad and a working repo disagree, the
repo is right and the launchpad needs fixing.

## Placeholders

`«guillemets»` mark judgment calls left for the bootstrapping session. They're greppable on
purpose:

```sh
grep -rn '«' .        # in a stamped project: must come back empty before first push
```

`new-rs-project.sh` substitutes only the mechanical ones (`«Project»`, `«name»`, `«NAME»`,
`«YYYY-MM-DD»`, `«FORGE»`). Don't extend it to guess at the others.

## Working on it

```sh
./new-rs-project.sh TestName --into /tmp/scratch-test   # smoke the stamper
grep -rn '«' template/ scaffold/                        # placeholders are intentional HERE
```

The script must stay **idempotent and non-clobbering** — re-running it on a live repo may only
add missing files, never overwrite. That property is what makes it safe to run on an existing
project to pick up a new scaffold file.
