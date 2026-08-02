# «Project»-RS — the contract

> **Contract first** (house doctrine #1). This document is pinned **before** the code it
> describes. Code follows this doc; a PR that changes behaviour updates this doc in the same
> commit. When the two disagree, that is a bug in one of them — find out which, don't guess.

## Scope

«What this contract covers, and explicitly what it does not.»

## The wire / API surface

«The load-bearing part. For an MCP server: every tool, its inputSchema, its result shape.
For an HTTP client: every endpoint, auth, request and response shapes — extracted from the
upstream's real behaviour, with captured JSON where possible. For a daemon: the routes and
the frames.»

| «Tool / endpoint» | «Purpose» | «Shape» |
|---|---|---|
| | | |

## Types

«The shared types and their serialized form. Note anything whose serialization is
load-bearing — a representation swap must be proven byte-equivalent on the wire.»

## Lifecycle / state machine

«Submit → poll → complete → download; or connect → handshake → stream. Name every state,
and say what happens on each failure path. A job must never be able to sit in `pending`
forever — every failure path flips it to `failed` with the real reason (doctrine #3).»

## Environment

| Var | Default | Purpose |
|-----|---------|---------|
| `«NAME»_«KNOB»` | | |

«Say which knobs are seed-only env vs which persist to config and win on restart.»

## Invariants

«The things that must stay true. Each one is a future `docs/gotchas.md` entry waiting to
happen — write them down now, while you still know why.»

## Honest degrades

«What this returns when a key is missing, an upstream is down, a feature is compiled out.
"No key configured" beats a timeout. Never a fake success.»

## Open questions

«Things deliberately unresolved. Better here than silently assumed in code.»
