# blender-forge skill — versioned backup

> Canonical live copy: `~/.claude/skills/blender-forge/` (SKILL.md +
> scripts/bforge.py + scripts/run_in_blender.py). That folder is NOT a git
> repo, so this doc is the recovery copy. To restore: split the three
> fenced sections below back into those paths.
> Backed up 2026-08-22 after the Limen-RS gold orb drop proved the pipeline.

## SKILL.md

````markdown
---
name: blender-forge
description: Build engine-ready 3D assets programmatically in a running Blender (glb/glTF with PBR materials, baked textures, named animation clips, morph targets) — USE when asked to create/model/generate a 3D asset, prop, orb, ribbon, plate, game or XR asset, export a glb, bake textures, author animation clips, render look-dev stills or turntables, or drive Blender from code/CLI/MCP. Includes the agentic render-and-look iteration loop, Blender 5.x API gotchas, and a live viewport showcase mode for screen recordings.
---

# Blender Forge — agentic asset pipeline

Drive a running Blender over the blender-mcp addon socket (JSON/TCP,
`127.0.0.1:9876` — no MCP registration needed) and ship engine-ready glTF.
Expression comes from raw `bpy`; `scripts/bforge.py` owns the pipeline
chokepoints so output is always importable: scene hygiene, procedural→texture
bakes, glTF-safe PBR, named clips, export + verification, look-check renders.

Battle-tested: Limen-RS gold orb drop (Blender 5.0.1, 2026-08-22) — reference
implementation at `~/Projects/Limen-RS/art/blender/` (pushed to GitHub).
For Godot/Quest specifics + addon install: `~/Projects/Hermes/hermes-vr-devkit/`
(`skills/blender-godot-pipeline`, `references/blender-mcp-install.md`).

## Connection check (always first)

```sh
python3 ~/.claude/skills/blender-forge/scripts/run_in_blender.py -c \
  'import bpy; print(bpy.app.version_string)'
```

No listener → ask the user to start Blender with the blender-mcp addon
enabled. Do not install anything silently. GUI Blender = live viewport;
headless renders also work via `blender -b file.blend -P script.py -- args`.

## The loop (this is the skill)

1. **Write a deterministic build script** — wipes and rebuilds from scratch
   (`ensure_scene()`), never mutates whatever is in the scene. Keep it in the
   project repo next to the exported asset.
2. **Run it**: `run_in_blender.py --lib myscript.py` (`--lib` preloads bforge).
3. **Render a small look-check** (`preview()`, ~8 s) and **READ the image**.
   Critique against the brief: silhouette, palette, material read, scale.
4. **Adjust parameters, rebuild, re-look.** Expect 3–5 rounds before a
   material reads right. Never ship a look you haven't seen.
5. **Diagnose by isolation**: hide objects (`hide_render`) and render parts
   alone to find which object causes an artifact.
6. **Export + verify**: `export_glb()` → `verify_glb()` (JSON summary) →
   `reimport_check()` (round-trip: real dimensions + clip names).
7. Field truth: "imports in the engine" is only done when the engine loads
   it. Until then say "verified by Blender round-trip".

## Quick start (inside your build script, after --lib)

```python
ensure_scene()                                   # clean, metric, Cycles GPU
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.045, segments=48, ring_count=24)
obj = bpy.context.active_object; smooth(obj)

assign(obj, emission_mat("_tmp", my_node_builder))          # any node graph
tex = bake_emit(obj, "hero_base_1k", OUT_TEX_DIR, size=1024)  # -> texture
assign(obj, pbr_mat("hero", base_tex=tex, rough=0.3, coat=0.5))

crumple_key(obj)                                  # morph target preset
push_clip(obj, "idle", lambda o: (key_scale(o, 1, 1.0),
                                  key_scale(o, 120, 1.02),
                                  key_scale(o, 240, 1.0)))
push_shape_clip(obj, "deny", lambda o: (key_shape(o, "crumple", 1, 0),
                                        key_shape(o, "crumple", 18, 1)))
report([obj], budget=8000)
export_glb("/abs/path/asset.glb", [obj]); verify_glb("/abs/path/asset.glb")
preview("/tmp/look.png", subject_radius=0.05)
```

## The contract (what makes output engine-ready)

- **Metres, real scale.** Author meshes at final size; `export_glb` forces
  unit rest transforms — never "apply scale" onto keyframed objects.
- **Origin at the interaction point** (grab/poke centroid). glTF exporter
  handles Z-up→Y-up; forward is −Z for Bevy.
- **Clips are NLA tracks.** `push_clip`/`push_shape_clip` + export mode
  `NLA_TRACKS`: same-named tracks across objects merge into ONE named glTF
  animation — name tracks identically on every object of an asset. glTF has
  no loop flag; looping is the engine's job. Seamless rotation loops = full
  360° with LINEAR interpolation (`linearize`).
- **Morph targets** for deforms (crumple, swell, flutter) — engines play
  them; armatures are overkill for props.
- **Bake everything procedural.** Build nodes in OBJECT space, bake to the
  mesh's own UVs (`bake_emit`/`bake_normal`) = seamless. glTF carries only:
  base/metallic/roughness/normal/emissive textures + scalar transmission,
  ior, clearcoat, emissive_strength. Cycles-only node graphs die at export.
- **`alpha_from_emis=True`** = glowing-filament trick (emissive luminance as
  alpha mask, BLEND mode). Costs a duplicated texture in the glb.
- **Budgets in the brief are law** — `report(objects, budget=...)` raises.

## Gotchas (each cost real debugging time)

- **Blender 5.x slotted actions**: `action.fcurves` is GONE — iterate
  `action.layers[].strips[].channelbags[].fcurves` (`action_fcurves`).
  After keying a fresh action, bind `ad.action_slot = action.slots[0]`.
- **Never `bpy.ops.wm.read_homefile` through the socket** — it kills the
  addon server. `ensure_scene()` purges datablocks instead.
- **Procedural scale intuition**: feature size ≈ 1/Scale metres in object
  space. Visible detail on an object of radius r needs Scale ≈ 2/r … 10/r
  (apple-sized 0.045 m → 44…220; below ~30 nothing shows).
- **AgX view transform washes bright ambers to cream** — fix in the material
  (ramp contrast, lower emissive strength), not by exposure.
- **Square area lights reflect as squares** in glass/metal → `shape="DISK"`.
- **Metals in a void look dull** — they live off image lighting. Judge them
  on a backdrop (wood plane) or in-engine with a probe.
- **EEVEE cannot show BLENDED surfaces behind refractive ones** — for live
  viewport with glass-over-emissive, swap the shell to a thin alpha ghost
  (scene-local; the exported glb keeps real transmission).
- **Silhouette stills**: bright world + lights near-off. A rim light floods
  through transmission and nukes glass to white.
- **Camera framing**: `frame_distance(radius, lens, fill)` — eyeballing it
  wastes render rounds.
- **16-bit normal PNGs** (float buffer) avoid banding but dominate glb size.
- **glTF exporter flags** (verified 5.0): `export_animation_mode` in
  {ACTIONS, ACTIVE_ACTIONS, BROADCAST, NLA_TRACKS, SCENE}; `use_selection`
  (not `export_use_selection`). Introspect before trusting memory:
  `bpy.ops.export_scene.gltf.get_rna_type().properties`.

## Recipes (proven patterns)

- **Glass + inner fire**: transmission shell (Transmission 1, IOR 1.45) over
  emissive-web inner meshes (`alpha_from_emis`), counter-rotating in idle.
  Sparse beats dense: gate Voronoi `DISTANCE_TO_EDGE` filaments with a soft
  noise mask; warp coordinates with low-freq noise so edges curve organically.
- **Liquid/wet metal**: metallic 1.0 + baked lump normal (strength 2.5–3) +
  roughness smudge + colour swirl + clearcoat; the "roll" is a real slow
  360° rotation so lumps crawl under the highlight.
- **Organic/pearl**: freckled base ramp (squeeze positions ~0.32/0.68 for
  contrast — noise Fac clusters near 0.5), dusty roughness patches, faint
  uniform emissive as fake SSS (flag it — glTF has no SSS).
- **Ribbons/strips**: curve with `extrude`, convert to mesh (UV runs along
  length), baked gradient + `alpha_from_emis`; flutter = morph key.
- **Thin plates**: keep the display face a clean quad so the engine can swap
  its texture at runtime.
- **Look-dev stills**: 3 angles (front / 3-4 / silhouette) × 2 backdrops
  (mid-grey / warm-wood) per variant; headless per .blend file — see
  `render_lookdev.py` in the Limen reference (has a `quick` low-res mode:
  always test framing cheap before the full run).
- **Live showcase for screen recording**: import the shipped glbs, `vp_stage()`
  (EEVEE, no overlays, camera view, maximized), `vp_solo_clip(clip, range)`
  per beat with sleeps between socket calls, `vp_screenshot()` to check what
  the recorder sees. Give one-shot clips a settle-hold range (11-frame strike
  → range (1, 40)).

## Performance (Ryzen AI 5 340 / Radeon 840M iGPU, HIP)

1K bakes: seconds. 640² look-check @32–64 samples: ~8 s. 1080p @128 samples:
glass ~4.5 min/frame, opaque ~1–2 min. Long renders: run headless in a
background shell, never through the socket (600 s timeout). Variants that
share a rig: one .blend each, loop headless.

## Honesty rules

- Never fake a clip (no scale-up pretending to be a "grant"); if a variant
  can't support a clip honestly, omit it and say so in the folder README.
- Ship per-asset README (intent, tri count, clip list, WGSL/engine-shader
  leftovers) and SHADER.md when glTF can't carry part of the look.
- Deliver `.blend` + generation script next to the `.glb` — regeneration
  beats archaeology.

````

## scripts/bforge.py

````python
# bforge — agentic Blender asset pipeline library (Blender 4.4+/5.x)
#
# exec this file INSIDE Blender (via run_in_blender.py --lib, or manually:
#   exec(compile(open(PATH).read(), PATH, 'exec'))
# ), then call the helpers from your build script.
#
# Design: expression comes from raw bpy — model whatever you want. This
# library owns the pipeline chokepoints so the output is always engine-ready:
# scene hygiene, procedural->texture bakes, glTF-safe PBR materials, named
# animation clips, export + verification, and the look-check render loop.
#
# Battle-tested on the Limen-RS gold orb drop (2026-08-22), Blender 5.0.1.

import json
import math
import os
import struct

import bpy
from mathutils import Vector, noise

# ----------------------------------------------------------------- scene

def ensure_scene(fps=30, samples=64, gpu_backend="HIP"):
    """Wipe to a clean, metric, Cycles-GPU scene. Deterministic + idempotent.

    NEVER use bpy.ops.wm.read_homefile through the MCP socket — it tears the
    addon's server down. Purge datablocks by hand instead (this).
    """
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials,
                 bpy.data.images, bpy.data.actions, bpy.data.cameras,
                 bpy.data.lights, bpy.data.curves, bpy.data.worlds):
        for block in list(coll):
            try:
                coll.remove(block)
            except Exception:
                pass
    sc = bpy.context.scene
    sc.render.fps = fps
    sc.unit_settings.system = "METRIC"
    sc.unit_settings.scale_length = 1.0
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        prefs.compute_device_type = gpu_backend
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception:
        sc.cycles.device = "CPU"
    return sc


def smooth(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.shade_smooth()


def ensure_uv(obj):
    """Guarantee a UV layer (bakes and glTF need UV0)."""
    if obj.data.uv_layers:
        return
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def tri_count(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    m = obj.evaluated_get(dg).to_mesh()
    m.calc_loop_triangles()
    n = len(m.loop_triangles)
    obj.evaluated_get(dg).to_mesh_clear()
    return n


def report(objects, budget=None):
    total = 0
    for o in objects:
        if o.type == "MESH":
            t = tri_count(o)
            total += t
            print(f"  {o.name}: {t} tris, dims {[round(x, 4) for x in o.dimensions]} m")
    print(f"  TOTAL {total} tris" + (f" (budget {budget})" if budget else ""))
    if budget and total > budget:
        raise RuntimeError(f"over budget: {total} > {budget}")
    return total


# ----------------------------------------------------------------- baking

def emission_mat(name, builder):
    """Temp material whose Emission colour comes from builder(node_tree)->socket.
    Use with bake_emit to turn any procedural node setup into a texture."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    nt.links.new(builder(nt), em.inputs["Color"])
    return mat


def assign(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def _bake_target(obj, img):
    nt = obj.active_material.node_tree
    node = nt.nodes.new("ShaderNodeTexImage")
    node.image = img
    nt.nodes.active = node
    return node


def _save_img(img, out_dir, name):
    path = os.path.join(out_dir, f"{name}.png")
    os.makedirs(out_dir, exist_ok=True)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return path


def bake_emit(obj, name, out_dir, size=1024, colorspace="sRGB"):
    """Bake the current (emission) material to a texture on obj's own UVs.
    Building procedurals in OBJECT space + baking per-mesh = seamless."""
    ensure_uv(obj)
    img = bpy.data.images.new(name, size, size, alpha=False)
    img.colorspace_settings.name = colorspace
    node = _bake_target(obj, img)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.bake(type="EMIT", margin=4)
    _save_img(img, out_dir, name)
    obj.active_material.node_tree.nodes.remove(node)
    return img


def bake_normal(obj, name, out_dir, size=1024, height_builder=None,
                bump_strength=2.5):
    """Bake a tangent normal map from a procedural height signal.
    height_builder(node_tree) -> scalar socket; default = soft noise lumps.
    16-bit PNG (float buffer) to avoid banding — halve to 8-bit if size bites."""
    ensure_uv(obj)
    mat = bpy.data.materials.new(f"_bake_{name}")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    if height_builder is None:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = 55.0
        nz.inputs["Detail"].default_value = 4.0
        nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
        height = nz.outputs["Fac"]
    else:
        height = height_builder(nt)
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = bump_strength
    nt.links.new(height, bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    assign(obj, mat)

    img = bpy.data.images.new(name, size, size, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    node = _bake_target(obj, img)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.bake(type="NORMAL", margin=4)
    _save_img(img, out_dir, name)
    nt.nodes.remove(node)
    return img


# ------------------------------------------------- glTF-safe PBR materials

def pbr_mat(name, base_color=None, base_tex=None, metallic=0.0, rough=0.5,
            rough_tex=None, emis_tex=None, emis_color=None, emis_strength=0.0,
            transmission=0.0, ior=1.45, coat=0.0, alpha_from_emis=False,
            normal_tex=None):
    """Principled setup restricted to what the glTF exporter carries:
    base colour (+tex), metallic, roughness (+tex), normal tex, emission
    (+strength -> KHR_materials_emissive_strength), transmission ->
    KHR_materials_transmission, ior -> KHR_materials_ior, coat ->
    KHR_materials_clearcoat. Anything else will NOT survive export."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    if base_color:
        bsdf.inputs["Base Color"].default_value = base_color
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["IOR"].default_value = ior
    if transmission:
        bsdf.inputs["Transmission Weight"].default_value = transmission
    if coat:
        bsdf.inputs["Coat Weight"].default_value = coat

    def img_node(img, non_color=False):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        if non_color:
            n.image.colorspace_settings.name = "Non-Color"
        return n

    if base_tex is not None:
        nt.links.new(img_node(base_tex).outputs["Color"], bsdf.inputs["Base Color"])
    if rough_tex is not None:
        nt.links.new(img_node(rough_tex, True).outputs["Color"], bsdf.inputs["Roughness"])
    if normal_tex is not None:
        n = img_node(normal_tex, True)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if emis_tex is not None:
        n = img_node(emis_tex)
        nt.links.new(n.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emis_strength
        if alpha_from_emis:
            # luminance of the emissive doubles as the alpha mask (glowing
            # filaments / wisps on an otherwise invisible surface)
            tobw = nt.nodes.new("ShaderNodeRGBToBW")
            nt.links.new(n.outputs["Color"], tobw.inputs["Color"])
            mr = nt.nodes.new("ShaderNodeMapRange")
            mr.inputs["From Min"].default_value = 0.05
            mr.inputs["From Max"].default_value = 0.6
            nt.links.new(tobw.outputs["Val"], mr.inputs["Value"])
            nt.links.new(mr.outputs["Result"], bsdf.inputs["Alpha"])
            mat.surface_render_method = "BLENDED"
    elif emis_color is not None:
        bsdf.inputs["Emission Color"].default_value = emis_color
        bsdf.inputs["Emission Strength"].default_value = emis_strength
    return mat


# --------------------------------------------------------------- animation

def action_fcurves(action):
    """All fcurves of a slotted action. Blender 5.0 removed action.fcurves —
    curves live in layers[].strips[].channelbags[]."""
    for layer in action.layers:
        for strip in layer.strips:
            for cb in strip.channelbags:
                yield from cb.fcurves


def linearize(obj, data_path=None):
    """Set LINEAR interpolation on the current action (e.g. seamless 360
    rotations). Call inside the keyer, filtered by data_path."""
    for fc in action_fcurves(obj.animation_data.action):
        if data_path and fc.data_path != data_path:
            continue
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"


def key_prop(obj, data_path, frame, value):
    setattr(obj, data_path, value)
    obj.keyframe_insert(data_path, frame=frame)


def key_scale(obj, frame, s):
    key_prop(obj, "scale", frame, (s, s, s))


def key_rot_z(obj, frame, deg):
    key_prop(obj, "rotation_euler", frame, (0, 0, math.radians(deg)))


def key_shape(obj, key_name, frame, value):
    kb = obj.data.shape_keys.key_blocks[key_name]
    kb.value = value
    kb.keyframe_insert("value", frame=frame)


def push_clip(obj, clip, keyer):
    """Author one named clip on obj: fresh action, keyer(obj) sets keys,
    pushed to an NLA track named `clip`. With export_animation_mode=
    NLA_TRACKS, same-named tracks across objects merge into ONE glTF
    animation — name tracks identically on every object in the asset."""
    ad = obj.animation_data_create()
    action = bpy.data.actions.new(f"{obj.name}.{clip}")
    ad.action = action
    keyer(obj)
    if action.slots and ad.action_slot is None:
        ad.action_slot = action.slots[0]
    track = ad.nla_tracks.new()
    track.name = clip
    track.strips.new(clip, 1, action)
    ad.action = None


def push_shape_clip(obj, clip, keyer):
    """Same, for shape-key (morph target) animation — lives on the Key
    datablock, not the object."""
    keys = obj.data.shape_keys
    ad = keys.animation_data_create()
    action = bpy.data.actions.new(f"{obj.name}.keys.{clip}")
    ad.action = action
    keyer(obj)
    if action.slots and ad.action_slot is None:
        ad.action_slot = action.slots[0]
    track = ad.nla_tracks.new()
    track.name = clip
    track.strips.new(clip, 1, action)
    ad.action = None


def add_shape_key(obj, name, offset_fn):
    """Morph target from a function: offset_fn(co: Vector) -> Vector offset.
    Ensures a Basis key exists first."""
    if not obj.data.shape_keys:
        obj.shape_key_add(name="Basis")
    sk = obj.shape_key_add(name=name)
    for i, v in enumerate(obj.data.vertices):
        sk.data[i].co = v.co + offset_fn(v.co)
    return sk


def crumple_key(obj, depth=0.011, freq=55.0):
    """Preset: noisy inward dents that keep the silhouette (a 'deny', a dent,
    a squeeze). depth in metres, freq ~= 2.5/object_radius."""
    return add_shape_key(
        obj, "crumple",
        lambda co: -co.normalized() * max(0.0, noise.noise(co * freq)) * depth)


# ----------------------------------------------------------------- export

def export_glb(path, objects, rest_frame=1):
    """Export selection as GLB with named NLA clips + morphs. Rest pose is
    forced to unit transforms — author meshes at true metre size so there is
    never a leftover 1,1,1.02 in the node."""
    bpy.context.scene.frame_set(rest_frame)
    for o in objects:
        o.scale = (1, 1, 1)
        o.rotation_euler = (0, 0, 0)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_animation_mode="NLA_TRACKS",
        export_yup=True,
        export_skins=False,
        export_morph=True,
        export_extras=False,
    )
    return path


def verify_glb(path):
    """Parse the GLB JSON chunk and summarise — no engine needed. Check this
    output against your budgets/clip list before calling anything done."""
    d = open(path, "rb").read()
    ln = struct.unpack("<I", d[12:16])[0]
    g = json.loads(d[20:20 + ln])
    info = {
        "kib": len(d) // 1024,
        "nodes": [n.get("name") for n in g.get("nodes", [])],
        "animations": [(a.get("name"), len(a["channels"]))
                       for a in g.get("animations", [])],
        "materials": [(m.get("name"), sorted((m.get("extensions") or {}).keys()),
                       m.get("alphaMode", "OPAQUE")) for m in g.get("materials", [])],
        "extensions": g.get("extensionsUsed", []),
        "morph_targets": [(m.get("name"), len(m["primitives"][0].get("targets", [])))
                          for m in g.get("meshes", [])],
        "images": [(i.get("name"), i.get("mimeType")) for i in g.get("images", [])],
    }
    print(json.dumps(info, indent=1))
    return info


def reimport_check(path):
    """Round-trip the glb through Blender's importer — catches structural
    breakage and reports real-world dimensions + clip names. Destructive to
    the current scene selection; run after saving your .blend."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None and o.type == "MESH"]
    dims = [round(x, 4) for x in roots[0].dimensions] if roots else None
    clips = sorted(
        {t.name for o in new if o.animation_data for t in o.animation_data.nla_tracks} |
        {t.name for o in new if o.type == "MESH" and o.data.shape_keys
         and o.data.shape_keys.animation_data
         for t in o.data.shape_keys.animation_data.nla_tracks})
    print(f"reimport: dims {dims} m, clips {clips}")
    for o in new:
        bpy.data.objects.remove(o)
    return dims, clips


# ------------------------------------------------------------ look checks

def frame_distance(radius, lens=85, fill=0.75, res_y=1080, res_x=1920):
    """Camera distance so a subject of `radius` fills `fill` of the frame's
    short edge (36 mm sensor width)."""
    sensor_h = 36.0 * res_y / res_x
    return radius * lens / (fill * sensor_h / 2)


def preview(path, subject_radius=0.05, angle_deg=45.0, height=0.0,
            res=640, samples=32, world_grey=0.12, lens=85):
    """One-shot look-check render: DISK key + cool fill (square area lights
    reflect as ugly squares in glass/metal), grey world, camera at a 3/4.
    Render, then READ THE IMAGE and iterate — never ship a look unseen."""
    sc = bpy.context.scene
    for name in ("bf_cam", "bf_key", "bf_fill"):
        o = bpy.data.objects.get(name)
        if o:
            bpy.data.objects.remove(o)

    dist = frame_distance(subject_radius, lens=lens, res_y=res, res_x=res)
    a = math.radians(angle_deg)
    cam_data = bpy.data.cameras.new("bf_cam")
    cam_data.lens = lens
    cam = bpy.data.objects.new("bf_cam", cam_data)
    sc.collection.objects.link(cam)
    cam.location = (dist * math.sin(a), -dist * math.cos(a), height + dist * 0.25)
    cam.rotation_euler = (Vector((0, 0, height)) - cam.location).to_track_quat(
        "-Z", "Y").to_euler()
    sc.camera = cam

    key = bpy.data.objects.new("bf_key", bpy.data.lights.new("bf_key", "AREA"))
    key.data.shape = "DISK"
    key.data.energy = 10 * (dist / 0.2) ** 2
    key.data.size = 2 * dist
    key.data.color = (1.0, 0.93, 0.82)
    key.location = (dist, -dist * 0.7, dist * 1.6)
    key.rotation_euler = (math.radians(30), 0, math.radians(60))
    sc.collection.objects.link(key)

    fill = bpy.data.objects.new("bf_fill", bpy.data.lights.new("bf_fill", "AREA"))
    fill.data.shape = "DISK"
    fill.data.energy = 3 * (dist / 0.2) ** 2
    fill.data.size = 3 * dist
    fill.data.color = (0.75, 0.85, 1.0)
    fill.location = (-dist * 1.4, -dist, -dist * 0.4)
    fill.rotation_euler = (math.radians(100), 0, math.radians(-55))
    sc.collection.objects.link(fill)

    w = bpy.data.worlds.get("bf_grey") or bpy.data.worlds.new("bf_grey")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (
        world_grey, world_grey, world_grey, 1)
    sc.world = w

    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


# ----------------------------------------------- live viewport (showcase)

def _view3d():
    for win in bpy.context.window_manager.windows:
        for area in win.screen.areas:
            if area.type == "VIEW_3D":
                region = next(r for r in area.regions if r.type == "WINDOW")
                return win, area, region
    raise RuntimeError("no 3D viewport (headless?)")


def vp_solo_clip(clip, frame_range):
    """Mute every NLA track except `clip` and loop-play its range in the
    viewport. Give one-shots a settle-hold (e.g. an 11-frame strike plays
    well as range (1, 40))."""
    sc = bpy.context.scene
    win, area, region = _view3d()
    with bpy.context.temp_override(window=win, area=area, region=region):
        bpy.ops.screen.animation_cancel(restore_frame=False)
    holders = []
    for o in bpy.data.objects:
        if o.animation_data:
            holders.append(o.animation_data)
        if o.type == "MESH" and o.data.shape_keys and o.data.shape_keys.animation_data:
            holders.append(o.data.shape_keys.animation_data)
    for ad in holders:
        for track in ad.nla_tracks:
            track.mute = track.name != clip
    sc.frame_start, sc.frame_end = frame_range
    sc.frame_set(frame_range[0])
    with bpy.context.temp_override(window=win, area=area, region=region):
        bpy.ops.screen.animation_play()


def vp_stop():
    win, area, region = _view3d()
    with bpy.context.temp_override(window=win, area=area, region=region):
        bpy.ops.screen.animation_cancel(restore_frame=False)


def vp_screenshot(path):
    """What the user (and the screen recorder) actually sees."""
    win, area, region = _view3d()
    with bpy.context.temp_override(window=win, area=area):
        bpy.ops.screen.screenshot(filepath=path)
    return path


def vp_stage(eevee=True, maximize=True, camera=True):
    """Make the viewport presentable: rendered shading, no overlays,
    camera view, maximized area. EEVEE for real-time playback."""
    sc = bpy.context.scene
    if eevee:
        avail = {i.identifier for i in
                 sc.render.bl_rna.properties["engine"].enum_items}
        sc.render.engine = next(iter({"BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"} & avail))
        if hasattr(sc, "eevee") and hasattr(sc.eevee, "use_raytracing"):
            sc.eevee.use_raytracing = True
    sc.sync_mode = "FRAME_DROP"
    win, area, region = _view3d()
    space = area.spaces[0]
    space.shading.type = "RENDERED"
    space.overlay.show_overlays = False
    if camera and sc.camera:
        space.region_3d.view_perspective = "CAMERA"
        sc.camera.data.passepartout_alpha = 1.0
        with bpy.context.temp_override(window=win, area=area, region=region):
            bpy.ops.view3d.view_center_camera()
    if maximize and len(win.screen.areas) > 1:
        with bpy.context.temp_override(window=win, area=area):
            bpy.ops.screen.screen_full_area(use_hide_panels=True)


print("bforge loaded")

````

## scripts/run_in_blender.py

````python
#!/usr/bin/env python3
"""Send python to the running Blender MCP addon socket (127.0.0.1:9876).

Usage:
  python3 run_in_blender.py [--lib] path/to/script.py
  python3 run_in_blender.py [--lib] -c 'import bpy; print(bpy.app.version_string)'

--lib preloads bforge.py (this folder) into Blender first, so your code can
call ensure_scene(), pbr_mat(), push_clip(), export_glb(), preview(), etc.

Scripts are exec'd from disk inside Blender's interpreter (tiny socket
payload); stdout comes back. Dev-time driver only, never part of a runtime.
"""

import json
import os
import socket
import sys

HOST, PORT = "127.0.0.1", 9876
LIB = os.path.join(os.path.dirname(os.path.abspath(__file__)), "bforge.py")


def run(code: str) -> dict:
    payload = json.dumps({"type": "execute_code", "params": {"code": code}})
    s = socket.create_connection((HOST, PORT), timeout=600)
    s.sendall(payload.encode())
    chunks = []
    while True:
        try:
            chunk = s.recv(65536)
        except socket.timeout:
            break
        if not chunk:
            break
        chunks.append(chunk)
        try:
            json.loads(b"".join(chunks).decode())
            break
        except json.JSONDecodeError:
            continue
    s.close()
    return json.loads(b"".join(chunks).decode())


def main() -> int:
    args = sys.argv[1:]
    use_lib = "--lib" in args
    if use_lib:
        args.remove("--lib")

    if len(args) >= 2 and args[0] == "-c":
        code = args[1]
    elif len(args) >= 1:
        path = os.path.abspath(args[0])
        code = f"exec(compile(open({path!r}).read(), {path!r}, 'exec'))"
    else:
        print(__doc__)
        return 2

    if use_lib:
        code = f"exec(compile(open({LIB!r}).read(), {LIB!r}, 'exec'))\n{code}"

    resp = run(code)
    result = resp.get("result", {})
    out = result.get("result", "") if isinstance(result, dict) else result
    if out:
        print(out)
    if resp.get("status") != "success":
        print(f"BLENDER ERROR: {resp.get('message', resp)}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())

````
