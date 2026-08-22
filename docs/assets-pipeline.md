# Assets pipeline

House conventions for the visual side of a project: repo banners, and 3D assets.

Deep operational knowledge already lives in the skills — **`~/.claude/skills/imaginarium/`**
and **`~/.claude/skills/athanor/`** (prompt compiling). This file is the house *convention*,
not a duplicate of those.

---

## Repo banners — Imaginarium is the house standard

Every `*-RS` repo gets a generated banner at `assets/banner.jpg`, referenced from the README.

```sh
imaginarium image gen -p "…" --model quality --ar 16:9
```

or the `mcp__imaginarium__imaginarium_image_generate` tool. Results land in
`~/.local/share/imaginarium/library/YYYY/MM/DD/<job_id>/NN.png`.

**Conventions:**

- **Credit the banner by `job_id`** in the commit that ships it. Prefrontal-RS does this and it
  makes an asset's provenance recoverable months later.
- **End the prompt with "no text, no letters."** Image models garble type. The README supplies
  the real title — the banner supplies the mood. For a masthead look, ask for a *blank* masthead
  banner shape.
- **Name the palette and mood explicitly.** "Deep charcoal, electric blue" beats "nice colors."
- **Generation costs real money** (~$0.02 image, ~$0.05 quality, ~$0.05–0.08/sec video).
  Doctrine #8 applies: don't auto-fire generations, and mention the total when you do.

**README header shape** (see `scaffold/README.md`):

```html
<div align="center">
<img src="assets/banner.jpg" alt="<Project>-RS" width="100%">
<h1><Project>-RS</h1>
<p><strong>One bold line.</strong><br>Two lines of what and why.</p>
<p>badges: license · rust · ci · status</p>
</div>
```

---

## 3D assets — blender-mcp

For projects that generate geometry (Vimana; ApexAurum-Quest; Limen-RS).

Deep operational knowledge lives in **`~/.claude/skills/blender-forge/`** —
the agentic pipeline (socket driver, `bforge.py` helper library, bake→PBR→
named-clips→glb-verify loop, Blender 5.x gotchas). Versioned recovery copy:
[`blender-forge-skill-backup.md`](blender-forge-skill-backup.md). Reference
implementation: `~/Projects/Limen-RS/art/blender/` (gold orb drop).

- **Drive Blender through the blender-mcp addon socket: JSON over TCP on `127.0.0.1:9876`.**
  This works **without any MCP server registration** — you can talk to it directly. Registration
  (`claude mcp add blender -- uvx blender-mcp`) is optional convenience.
- **Build scripts are deterministic and idempotent.** `design/blender/build_<id>.py` wipes the
  scene and rebuilds the asset from scratch, so **re-running one is always safe**. Never write a
  build script that mutates whatever happens to be in the scene.
- Note for ApexAurum-Quest specifically: Blender runs on Windows, Claude Code on WSL2, over the
  same TCP port; models are exported as GLB and served over HTTP on port 9880.

### The glTF naming contract (Vimana §12 — copy it, it's good)

Determinism is the whole point: a fixed naming scheme means the importing engine needs no
per-asset special-casing.

| Convention | Meaning |
|-----------|---------|
| 1 unit = 1 m, transforms applied | scale/rotation baked before export |
| `CRAFT_<id>` | root empty |
| `PART_<name>` | mesh |
| `SOCKET_<name>` | empty, with `size_class` / `tags` custom props |
| `COL_<part>` | hidden convex collision mesh |
| `explode_dir` / `explode_dist` | custom props driving exploded view |
| `_LOD0/1/2` | LOD suffixes |
| `M_<craft>_<slot>` | PBR material, 2K default |

Per-asset deliverable: `<id>.glb` + `<id>.ron` (data) + `codex_<id>.md` (the human-readable
provenance). Generic pipeline for AI-generated geometry: *Rodin/Tripo → Blender (retopo,
optimize) → GLB → engine*.

---

## Seeing your work

Doctrine #5 in visual form — **give every visual project a headless screenshot escape hatch**:

```bash
VIMANA_SHOT=<path> cargo run   # render ~90 frames, save a screenshot, exit
```

Use it to *see* a visual change instead of guessing at it. Vimana also binds F12 in-app to save
to a gitignored `screenshots/`, with milestone frames promoted into `design/milestones/`.

Same lesson from the web side: **render-test UI changes; `curl` is not enough.**
