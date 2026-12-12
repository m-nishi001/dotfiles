# dotfiles

Public dotfiles for VS Code / Codespaces dev containers (Debian/Ubuntu). Contains no secrets.

Set `dotfiles.repository` in VS Code; `install.sh` runs on container creation and:

- creates `~/.persist` (mount a volume there to keep state)
- installs Claude Code (`curl -fsSL https://claude.ai/install.sh | bash`) and Antigravity CLI `agy` (`https://antigravity.google/cli/install.sh`); failures only warn
- exports `CLAUDE_CONFIG_DIR=~/.persist/claude` in `~/.bashrc` / `~/.zshrc`
- symlinks `~/.gemini/antigravity-cli` to `~/.persist/agy`

Skip installs with `DOTFILES_SKIP_CLAUDE=1` / `DOTFILES_SKIP_AGY=1` or `--no-claude` / `--no-agy`.
Credentials are never copied; sign in inside each container (`claude`, `agy login`).
