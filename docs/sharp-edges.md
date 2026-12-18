# Sharp edges — cross-project version drift ledger

Edges already met and filed down elsewhere in the garden. **Don't rediscover these.**

The meta-rule first, because it's the one that keeps this file from being needed:

> **Read the pinned crate's docs for the exact version — never memory of an older API.**
> These crates move fast (`riscv-rt` 0.18 ≠ the 0.12-era tutorials; axum 0.8 ≠ 0.7). Pin exact
> versions. When reality differs from a plan snippet, follow the pinned crate's docs and log
> one dated line in the project's changelog. **Version drift is recorded, not fought silently.**
> — ApexOS-RV hard rule 6

Project-specific invariants belong in that project's `docs/gotchas.md`. This file is only for
edges that generalize across repos.

---

## Rust / serde

- **`#[derive(Default)]` silently shadows `#[serde(default = "…")]` field defaults.** If a
  struct is `#[serde(default)]` and the whole sub-table is *absent* from the config file, serde
  calls `Default::default()` — **not** the per-field default fns (those fire only when the table
  is present but a field is omitted). A derived `Default` therefore gave `max_depth = 0` in
  ApexOS-RS, and the guard `parent_depth >= max_depth` rejected *every* local sub-agent spawn.
  **Rule: any `#[serde(default)]` struct whose fields carry `#[serde(default = "…")]` must
  `impl Default` manually to match.**

## axum / web

- **axum 0.8**: routes are `/{param}` and `/{*path}` — not `:param`. Silent 404s otherwise.
- **`ServeDir` fails under systemd `ProtectSystem=strict`** — use a custom `tokio::fs` handler.
- **Rendered markdown in a privileged origin must be sanitized.** `comrak` with
  `render.r#unsafe = true` piped through `ammonia::clean`: banners/img/div survive, scripts and
  event handlers must not. A dashboard origin that can write files must never execute a hostile
  README.
- **comrak 0.54**: the field is `render.r#unsafe` — a raw identifier.
- **tantivy 0.26**: `TopDocs::with_limit(n).order_by_score()`.
- **gix 0.86**: an unborn HEAD makes `head_commit()` err — that *is* your `never_committed`
  signal, not a bug. Dirty count via `status(...).into_index_worktree_iter(Vec::new())`.

## SQLite

- **The DB is truth; graph and vector indexes are cache.** Write to SQLite first; rebuild
  derived structures from it on init. A schema mismatch should wipe and rebuild the cache
  (making schema changes safe, at the cost of a rebuild), never corrupt truth.
- **`sqlite-vec` may not load** — always keep the FTS5 keyword fallback wired and automatic.
- **`fastembed` first run downloads ~33 MB** to the model cache. Allow extra time on first
  deploy; pre-warm with a trivial call before anything user-facing.
- **BM25 scores are not similarities.** A FTS5-only (Nano) path can't do cosine dedup — use a
  prefix/exact dedup there instead of pretending the scores are comparable.

## Slint / native UI

- **Never `#[tokio::main]`.** Slint requires the main thread; `#[tokio::main]` hijacks it. Build
  the runtime manually with `Builder::new_multi_thread()`, `rt.spawn()` the async work, then
  `ui.run()`.
- **Cross-thread UI updates only via `slint::invoke_from_event_loop()`** — and it's
  **fire-and-forget**: it queues a closure and returns immediately. Never assume immediate effect,
  never touch UI handles from a tokio task directly.
- **Slint strings are `SharedString`** — convert with `.into()`.
- **Dynamic lists** are `Rc<VecModel<T>>` behind a `ModelRc`.
- **A bare `Rectangle` is not a layout** — it won't lay children out.
- **Build deps (link-time, not check-time):** `libfontconfig1-dev libxkbcommon-dev libinput-dev
  libgbm-dev libegl-dev libudev-dev libssl-dev`. `cargo check` passes without them; `cargo build`
  fails at link. On a headless dev box, `--exclude <ui-crate>` to test the rest.
- **`slint = "1"` only compiles winit by default** — add
  `features = ["backend-linuxkms-noseat", "backend-winit"]` for KMS.
- **On `linuxkms` there is no key-repeat and no wheel-scroll** — use the `ScrollView` pattern.

## wgpu / GLSL → WGSL

- **`mod(x,y)` in GLSL is `x - y*floor(x/y)`; WGSL `%` is a truncated remainder.** Write an
  explicit fmod helper — this silently corrupts anything periodic.
- `uniform sampler2D` → `var<uniform>` + `@binding` textures · `gl_FragCoord` →
  `@builtin(position)` · `texture(s,uv)` → `textureSample(tex,smp,uv)` · `out vec4 frag` →
  `@location(0)` · no version pragma.
- **WebGL2 transform feedback** has no direct equivalent — port as a compute shader writing to a
  storage buffer, drawn as a point list.
- **Float textures**: check `Rgba16Float` via `adapter.get_texture_format_features()` rather than
  assuming `EXT_color_buffer_float` parity.
- **egui-wgpu 0.29**: `Renderer::render()` wants `&mut RenderPass<'static>` but
  `begin_render_pass()` returns `RenderPass<'encoder>`. Scoped `unsafe { transmute(...) }` with
  the pass dropped before `enc.finish()`.
- **winit 0.30 has no KMS backend** (removed in 0.29). `WINIT_UNIX_BACKEND=kms` does nothing. For
  headless kiosk, run under `cage` (a minimal Wayland compositor that sits directly on KMS).

## Audio

- **cpal 0.15 uses the ALSA host and does NOT enumerate PipeWire/PulseAudio monitor sources.**
  Create a virtual capture source with `pw-loopback`, then pin it by name substring. Always ship
  a `--list-devices` flag so what cpal can actually see is inspectable.
- **The cpal callback is a real-time thread** — no allocations, and never block on a mutex the
  render thread may hold. Ring buffer or `try_lock`.

## CSS / frontend

- **An author `display:` beats the `hidden` attribute.** Every element that toggles `hidden` and
  declares its own `display` needs a `[hidden] { display: none }` guard.
- **Render-test UI changes; `curl` is not enough.** A 200 with correct HTML tells you nothing
  about whether the thing is visible.

## Filesystem / config

- **Config dirs that a service self-writes need file-level chown, not dir-level.** Keeping the
  dir root-owned (so a `600 root:root` env file stays safe) means atomic temp+rename writes fail
  for lack of dir-write — so either chown the specific files to the service user and fall back to
  in-place writes, or write elsewhere.
- **Path inputs are hostile.** Every caller-supplied relative path: no `..` (check by component),
  extension allow-listed, resolved to canonical form (so symlink escapes are caught), and
  compared against the confinement root *after* canonicalization — that also closes the
  delete-path TOCTOU. Address resources by *name* through a cache; never let a client hand you a
  filesystem path.
- **Confinement belongs in the tool, not the approval layer.** Anything policy-`allow` has no
  approval gate, so the tool process is the only gate there is.

## Python neighbours

- **Debian trixie / Ubuntu 26.04 enforce PEP 668** — `pip install` outside a venv is refused. Relevant whenever a Rust port has a Python reference implementation whose fixture scripts you need to run.
- **Python 3.14 broke the `vastai` pip CLI** (`ModuleNotFoundError: No module named 'vastai'`). Drive Vast.ai directly via its REST API (`https://console.vast.ai/api/v0/...` with `Bearer $(cat ~/.config/vastai/vast_api_key)`).

## MCP & Antigravity CLI (`agy`)

- **Handle `initialize` and `ping` inside the main stdio loop with an `initialized: bool` guard.** Antigravity CLI probes `server/discover` before falling back to `initialize`. Servers that block-read a single `initialize` frame outside the main loop fail handshake.
- **MCP binaries in `~/.gemini/config/mcp_config.json` and `~/Projects/.mcp.json` point at release builds.** After changing an MCP tool surface, rebuild `--release` (and reload MCPs / restart daemon) or agents run a stale binary.

## Video / Audio Pipelines (`ffmpeg`, `LTX-2.5`, `Suno`)

- **Never use `ffmpeg` `xfade=transition=dissolve` for cinema cross-fades** — ffmpeg's `dissolve` is a noisy random pixel-stipple dither. Always use `fade` (optical cross-dissolve), `dip_black`, or `cut`.
- **`LTX2DistilledOneStagePipeline` (`vllm-omni 0.34.0`) uses positive-only guidance (`guidance_scale=1.0`)** and rejects `negative_prompt` with HTTP 500 `ValueError`.
- **Suno `upload_cover` audio hosting:** Avoid `catbox.moe` / `litterbox` (intermittent HTTP 500 / `Content-Length: 0`). Upload 44.1 kHz MP3s via SunoAPI's native File Upload API (`POST https://sunoapiorg.redpandaai.co/api/file-stream-upload` with `Authorization: Bearer $SUNO_API_KEY`).
