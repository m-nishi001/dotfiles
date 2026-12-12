#!/usr/bin/env bash
# Dotfiles installer for dev containers / Codespaces. Idempotent, no secrets.
# Opt-out: DOTFILES_SKIP_CLAUDE=1, DOTFILES_SKIP_AGY=1 (or args --no-claude / --no-agy)
set -eu

for a in "$@"; do
  case "$a" in
    --no-claude) DOTFILES_SKIP_CLAUDE=1 ;;
    --no-agy) DOTFILES_SKIP_AGY=1 ;;
  esac
done
SKIP_CLAUDE="${DOTFILES_SKIP_CLAUDE:-0}"
SKIP_AGY="${DOTFILES_SKIP_AGY:-0}"

warn() { printf 'WARN: %s\n' "$*" >&2; }
info() { printf '==> %s\n' "$*"; }

PERSIST="$HOME/.persist"
mkdir -p "$PERSIST/claude" "$PERSIST/agy"
export PATH="$HOME/.local/bin:$PATH"

# --- 1. Install CLIs (each step non-fatal) ---
if [ "$SKIP_CLAUDE" != "1" ] && ! command -v claude >/dev/null 2>&1; then
  info "Installing Claude Code (https://claude.ai/install.sh)"
  curl -fsSL https://claude.ai/install.sh | bash || warn "Claude Code install failed; continuing"
fi

if [ "$SKIP_AGY" != "1" ] && ! command -v agy >/dev/null 2>&1; then
  info "Installing Antigravity CLI (agy)"
  curl -fsSL https://antigravity.google/cli/install.sh | bash \
    || warn "agy install failed (verify the official install URL); continuing"
fi

# --- 2. Claude config dir -> persist volume (marker-guarded, idempotent) ---
MARK_BEGIN="# >>> dotfiles persist >>>"
MARK_END="# <<< dotfiles persist <<<"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  [ -f "$rc" ] || : > "$rc" || { warn "cannot create $rc"; continue; }
  if ! grep -qF "$MARK_BEGIN" "$rc"; then
    {
      printf '\n%s\n' "$MARK_BEGIN"
      printf '%s\n' 'export CLAUDE_CONFIG_DIR="$HOME/.persist/claude"'
      printf '%s\n' 'case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac'
      printf '%s\n' "$MARK_END"
    } >> "$rc" || warn "failed to update $rc"
  fi
done

# --- 3. agy config dir -> persist volume ---
# Per official docs (antigravity.google/docs/cli/install) CLI settings live in
# ~/.gemini/antigravity-cli/settings.json. Auth tokens are kept in the OS keyring
# (absent in the container): run `agy login` per container, or use GEMINI_API_KEY.
# Credentials are NEVER copied between machines (terms forbid reuse).
# TODO: no documented env var overrides the agy config dir, so a symlink is used.
AGY_DIR="$HOME/.gemini/antigravity-cli"
mkdir -p "$HOME/.gemini"
if [ -L "$AGY_DIR" ]; then
  :
elif [ -d "$AGY_DIR" ]; then
  # Seed persist from an existing local dir only when persist is empty.
  if [ -z "$(ls -A "$PERSIST/agy" 2>/dev/null)" ]; then
    cp -a "$AGY_DIR/." "$PERSIST/agy/" 2>/dev/null || true
  fi
  mv "$AGY_DIR" "$AGY_DIR.bak.$$" && ln -s "$PERSIST/agy" "$AGY_DIR" || warn "could not link agy config"
else
  ln -s "$PERSIST/agy" "$AGY_DIR" || warn "could not link agy config"
fi

# --- 4. git identity (GitHub noreply address; set only if unset) ---
git config --global user.name  >/dev/null 2>&1 || git config --global user.name  "m-nishi001"
git config --global user.email >/dev/null 2>&1 || git config --global user.email "72640984+m-nishi001@users.noreply.github.com"

info "dotfiles done"
exit 0
