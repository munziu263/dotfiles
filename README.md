# dotfiles

My development environment. Neovim + tmux + starship.

## Quick Start

```bash
git clone https://github.com/munziu263/dotfiles.git ~/dotfiles
cd ~/dotfiles
./bootstrap.sh
```

## What's Inside

| Package | What |
|---------|------|
| `mvim` | Neovim config — Lazy.nvim, Catppuccin Mocha, Telescope, Treesitter, LSP |
| `tmux` | tmux config — Catppuccin, sessionx, OSC 52 clipboard |
| `starship` | Starship prompt — Catppuccin Mocha palette |
| `shell` | Shell aliases |

## Neovim

One config, `mvim` (`NVIM_APPNAME=mvim`, at `~/.config/mvim/`), kept small.

Languages live in `mvim/.config/mvim/lua/languages.lua`:

- **Core** (set up on every machine): Lua, Python, Zig, C and C++.
- **On demand** (nothing installed or started until a file of that type is first
  opened): TypeScript/JavaScript, Swift, Mojo.

Ctrl-h/j/k/l move between Neovim windows and on to the neighbouring Rex pane.
Earlier per-language profiles (pvim, tvim, ...) and the xvim profile were dropped
in December 2026; see git history.

## Structure

Uses [GNU Stow](https://www.gnu.org/software/stow/) for symlink management:

```
dotfiles/
├── mvim/.config/mvim/      → ~/.config/mvim/
├── tmux/.config/tmux/      → ~/.config/tmux/
├── starship/.config/       → ~/.config/starship.toml
├── claude-plugins/.claude/ → ~/.claude/ (plugins, and skills such as code-tour)
├── shell/.aliases          → ~/.aliases
└── bootstrap.sh
```
