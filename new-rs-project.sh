#!/usr/bin/env bash
# Stamp a new *-RS project from the launchpad.
#
#   ./new-rs-project.sh Puerperium            # -> ~/Projects/Puerperium-RS
#   ./new-rs-project.sh Puerperium --into ~/Projects/Puerperium-RS   # existing dir is fine
#   ./new-rs-project.sh Puerperium --with-claude                     # also stamp legacy CLAUDE.md
#
# Mechanical substitutions only (name, crate name, date). Every remaining «guillemet»
# placeholder is a judgment call for the session that follows — that's deliberate.
set -euo pipefail

LAUNCHPAD="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() { echo "usage: $(basename "$0") <Name> [--into <dir>] [--with-claude]  # 'Name', not 'Name-RS'" >&2; exit 2; }

[ $# -ge 1 ] || usage
NAME="$1"; shift
case "$NAME" in -*|"") usage ;; *-RS|*-rs) NAME="${NAME%-[Rr][Ss]}" ;; esac

DEST="$HOME/Projects/${NAME}-RS"
WITH_CLAUDE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --into) [ $# -ge 2 ] || usage; DEST="$2"; shift 2 ;;
    --with-claude) WITH_CLAUDE=1; shift ;;
    *) usage ;;
  esac
done

LOWER="$(printf '%s' "$NAME" | tr '[:upper:]' '[:lower:]')"
TODAY="$(date +%F)"

echo "==> ${NAME}-RS  ->  $DEST"

mkdir -p "$DEST"/{crates,docs,deploy,assets,.github/workflows}

# Never clobber. Anything that already exists is left alone and reported.
place() { # place <src> <dest-relative>
  local src="$1" rel="$2" dst="$DEST/$2"
  if [ -e "$dst" ]; then echo "    skip (exists)  $rel"; return; fi
  install -m "$( [ "${rel##*.}" = sh ] && echo 755 || echo 644 )" "$src" "$dst"
  # Mechanical substitutions only.
  sed -i \
    -e "s/«Project»/${NAME}/g" \
    -e "s/«name»/${LOWER}/g" \
    -e "s/«NAME»/$(printf '%s' "$LOWER" | tr '[:lower:]' '[:upper:]')/g" \
    -e "s/«YYYY-MM-DD»/${TODAY}/g" \
    -e "s/«FORGE»/FORGE/g" \
    "$dst"
  echo "    +  $rel"
}

place "$LAUNCHPAD/template/GEMINI.md"  "GEMINI.md"
if [ "$WITH_CLAUDE" -eq 1 ]; then
  place "$LAUNCHPAD/template/CLAUDE.md"  "CLAUDE.md"
fi
place "$LAUNCHPAD/scaffold/README.md"  "README.md"
place "$LAUNCHPAD/scaffold/BACKLOG.md" "BACKLOG.md"
place "$LAUNCHPAD/scaffold/gitignore"  ".gitignore"
place "$LAUNCHPAD/scaffold/ci.yml"     ".github/workflows/ci.yml"
place "$LAUNCHPAD/scaffold/CHARTER.md" "docs/CHARTER.md"
place "$LAUNCHPAD/scaffold/design.md"  "docs/design.md"
place "$LAUNCHPAD/scaffold/gotchas.md" "docs/gotchas.md"

if [ ! -e "$DEST/Cargo.toml" ]; then
  cat > "$DEST/Cargo.toml" <<EOF
[workspace]
resolver = "2"
members = ["crates/*"]

[workspace.package]
edition = "2024"
license = "MIT"
repository = "https://github.com/buckster123/${NAME}-RS"

[workspace.dependencies]
anyhow = "1"
serde = { version = "1", features = ["derive"] }
serde_json = "1"
tokio = { version = "1", features = ["rt-multi-thread", "macros", "sync", "time"] }
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter"] }
EOF
  echo "    +  Cargo.toml"
else
  echo "    skip (exists)  Cargo.toml"
fi

# The core lib crate. Without at least one member the workspace does not resolve and CI is
# red on the very first push — which would make "CI from commit 0" a lie.
if [ ! -e "$DEST/crates/$LOWER/Cargo.toml" ]; then
  mkdir -p "$DEST/crates/$LOWER/src"
  cat > "$DEST/crates/$LOWER/Cargo.toml" <<EOF
[package]
name = "${LOWER}"
version = "0.1.0"
edition.workspace = true
license.workspace = true
repository.workspace = true

[dependencies]
EOF
  cat > "$DEST/crates/$LOWER/src/lib.rs" <<EOF
//! ${NAME}-RS core library.
//!
//! All logic lives here; the -mcp / -cli / -api crates are thin faces over it.
//! See \`docs/design.md\` for the contract and \`docs/CHARTER.md\` for the binding decisions.
EOF
  echo "    +  crates/$LOWER/{Cargo.toml,src/lib.rs}"
else
  echo "    skip (exists)  crates/$LOWER/"
fi

# Name the branch explicitly. `git init` still defaults to `master` on this box, and a
# later "git checkout main || git branch -m main" fallback then renames whatever branch you
# happen to be standing on — which once turned a feature branch into main and pushed an
# unreviewed slice straight past the PR gate. Set it at birth instead.
[ -d "$DEST/.git" ] || {
  git -C "$DEST" init -q --initial-branch=main 2>/dev/null ||
    { git -C "$DEST" init -q && git -C "$DEST" symbolic-ref HEAD refs/heads/main; }
  echo "    +  .git (branch: main)"
}

cat <<EOF

Stamped. Before the first push:

  1. Fill the «guillemet» placeholders — they mark every judgment call.
       grep -rn '«' "$DEST"      # must come back empty
  2. Write docs/design.md FIRST. The contract precedes the code (doctrine #1).
  3. Generate a banner:  imaginarium image gen -p "…" --model quality --ar 16:9
     -> assets/banner.jpg, credited by job id in the commit.
  4. Baseline must be rustfmt-clean from commit 0:  cargo fmt --all
  5. Add a LICENSE (house: MIT, or Apache-2.0 / AGPL where upstream requires it).
  6. cognitive_bootstrap(query="${NAME}-RS bootstrap", agent_id="FORGE", mode="standard")

House docs (loaded on demand, referenced from GEMINI.md):
  $LAUNCHPAD/docs/{house-doctrine,stack,sharp-edges,deploy,cerebro-protocol,assets-pipeline}.md
EOF
