# Deploy & ops conventions

The Pi/systemd pattern every deployed `*-RS` node follows.

> **No credentials in this file, or in any tracked file.** Host and user are recorded; secrets
> live in your password manager and in root-owned `0600` env files on the node. See doctrine #6.

---

## The cardinal rule

**Always build on the target — never cross-compile.**

The Pi is Cortex-A76 (arm64). An x86 binary gives `Exec format error`, which reads like a
corrupt file and wastes an hour. A Pi 5 builds a workspace in ~2 minutes; there is no reason to
cross-compile. Same rule stated independently in ApexOS-RS, CerebroCortex-RS and Enthea-RS.

---

## Deploy workflow

```bash
# 1. Dev machine
cargo test --workspace          # --exclude <ui-crate> on a headless box
git add -p && git commit -m "short imperative description"
git push

# 2. On the node
cd ~/<Project>-RS && git pull && cargo build --release --workspace

# 3. Hot-swap the binary — stop, copy, start
sudo systemctl stop <svc>
sudo cp target/release/<bin> /usr/local/bin/<bin>
sudo systemctl start <svc>

# 4. Verify
sudo journalctl -u <svc> -n 20 --no-pager
```

**One-liner for a code-only change:**

```bash
sudo systemctl stop <svc> && \
cargo build --release -p <crate> && \
sudo cp target/release/<bin> /usr/local/bin/<bin> && \
sudo systemctl start <svc> && \
sudo journalctl -u <svc> -n 10 --no-pager
```

- **`text file busy` means you skipped the stop.** A running binary cannot be overwritten.
- **Verify a deploy by the *running commit*** (e.g. a `health.json` or a version endpoint that
  reports the build's SHA), not by the fact that `cp` succeeded.
- On a low-RAM board, guard the build against the OOM killer (limit `-j`, add swap) — a build
  killed at link looks exactly like a compile error that isn't there.

---

## systemd

Units live in the repo under `deploy/<name>.service` and are installed by `install.sh`.

- **`WantedBy=multi-user.target`** — a headless Pi boots to `multi-user.target`, not
  `graphical.target`. A unit wanted by the latter simply never starts.
- **`Wants=` + `After=`, not `Requires=`, for a dependent UI/companion service.** `Requires=`
  cascade-**stops** the dependent whenever the dependency stops — including during a routine
  binary swap — and does *not* bring it back. In ApexOS-RS every self-update killed the kiosk
  until this was found. Use `Wants` + `After` for ordering without teardown coupling; let the
  dependent reconnect on its own.
- **`ProtectSystem=strict`** breaks `ServeDir`-style static file serving — use a custom async
  file handler.
- Ejecting/mounting removable media needs a **root systemd unit**, never `sudo` from a service
  running with `NoNewPrivileges`.
- Group membership is a one-time `usermod` and is easy to forget: KMS/DRM needs
  `render,video,input`; audio needs `audio`; GPIO/SPI need `gpio,spi`.

---

## Env files & secrets

```
/etc/<name>/env      # plain KEY=VALUE, no `export`, chmod 600, root-owned
```

- Referenced from the unit with `EnvironmentFile=`.
- **Key isolation (the Imaginarium invariant):** an integration's API key lives **only** in that
  integration's own env file. The daemon that proxies to it and the UI that triggers it never
  see the key — the MCP child process reads it from its own environment.
- **`INSTALLED ≠ ACTIVE`.** Provisioning installs the binary and seeds the env file; the
  integration stays inert until its key is present, and reports that honestly rather than
  timing out.
- Tokens are minted from `/dev/urandom` on first run and stored `0600` in the state dir. Compare
  them in constant time (`subtle`). **Never print a token value** — lengths and heads only.
- A token in a query string is a token in every log. Bearer headers only.

---

## Standard paths

| Purpose | Path |
|---------|------|
| Binary | `/usr/local/bin/<name>` |
| Config + env | `/etc/<name>/` |
| Service data | `/var/lib/<name>/` |
| Per-user state | `~/.local/share/<name>/` |
| Unit file | `/etc/systemd/system/<name>.service` |

Every path is overridable by env var (`<NAME>_DATA_DIR`, `<NAME>_STATE_DIR`, `<NAME>_BIND`) so
the same binary runs off-node for development without touching system paths.

**Config vs env precedence:** in ApexOS-RS most behaviour knobs are *seed-only* env — a choice
made through the Settings UI or API persists to a config file and **wins on restart**. Decide
this explicitly per project and write it down; a knob whose precedence is ambiguous is a bug
waiting for a reboot.

---

## Installer

One idempotent `install.sh` that can be re-run to upgrade (`<name>-update` re-runs it). It
records what it did in an `install.conf` so re-runs are cheap and non-destructive. Config
syncing into an already-deployed node should be **additive and validated before persist** —
never blow away hand-edited local config.

---

## The garden

`~/Projects/.mcp.json` registers garden-wide MCP servers (`prefrontal`, `imaginarium`,
`callosum`). It points at **`target/release/…`** binaries — after changing a CLI/MCP surface,
`cargo build --release`, or every agent in the garden runs your stale binary.
