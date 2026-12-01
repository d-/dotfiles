# dotfiles

Dotfile sync via chezmoi.  For personal use only - don't push.

```
chezmoi init
chezmoi add ~/.bashrc
chezmoi edit ~/.bashrc
chezmoi -v apply

chezmoi cd
git add .
git commit -m "Initial commit"

git remote add origin https://github.com/d-/dotfiles.git
git branch -M main
git push -u origin main

# New Node
chezmoi init --apply d-
```

## Rex

Rex (superlogical.com/rex) is the terminal multiplexer on every Mac, and the
iPhone app connects to the same sessions. What is synced:

- `dot_config/rex/init.lua`: tmux-style keys (prefix ctrl+b, ctrl+h/j/k/l
  pane navigation that leaves vim, fzf and ssh alone), a resize mode, and an
  ssh resume rule. `rex config reload` after `chezmoi apply`.
- `~/.config/rex/local.lua` is unmanaged: per-machine `rex.host{}` entries.
- fish: `rex` kept first on PATH inside Rex, and long commands report
  done/error to Rex (`functions/rex_status.fish`).
- `~/.local/bin/rex` links to the CLI inside the app bundle, for ssh:// clients.
- Claude Code: the Rex session hook in `dot_claude/settings.json.tmpl`.
- `.zshrc` execs fish only for interactive shells, so Rex can run programs
  through the login shell.

App-side settings are not files: Settings > Server > Tailscale (serve over the
tailnet, pair the iPhone with the QR code) and Settings > Integrations >
Coding Agents.
