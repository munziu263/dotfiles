#!/usr/bin/env bash
# workspaces.sh — project workspace launcher
# Each workspace = tmux session with predefined windows
# Each window = nvim left | terminal/REPL right
#
# Usage:
#   workspaces.sh              # fzf picker
#   workspaces.sh aeg          # launch directly
#   workspaces.sh --list       # list available workspaces

set -euo pipefail

WORKSPACE_DIR="${WORKSPACE_DIR:-$HOME/.config/tmux/workspaces}"

# ─── Workspace definitions ───────────────────────────────────────
# Each function defines: session name, working directory, and windows
# Window format: name:path (path relative to project root)

declare -A WORKSPACES
WORKSPACES=(
    [aeg]="AEG work — xFactor, FABLE, Rosetta"
    [helium-blue]="Helium Blue — loan book CLI + agent"
    [dotfiles]="Dotfiles — neovim, tmux, shell config"
    [biblestories]="BibleStories — web app for church group"
    [chipo-voice]="Chipo voice call server"
    [vault]="Obsidian vault — notes and writing"
)

workspace_aeg() {
    local root="$HOME/work/aeg"  # adjust to your AEG path
    local session="aeg"
    setup_session "$session" "$root" \
        "optimizer:." \
        "rosetta:." \
        "repl:."
}

workspace_helium-blue() {
    local root="$HOME/helium-blue-agent"
    local session="helium-blue"
    setup_session "$session" "$root" \
        "cli:." \
        "tests:."
}

workspace_dotfiles() {
    local root="$HOME/dotfiles"
    local session="dotfiles"
    setup_session "$session" "$root" \
        "config:."
}

workspace_biblestories() {
    local root="$HOME/biblestories"
    local session="biblestories"
    setup_session "$session" "$root" \
        "app:." \
        "server:."
}

workspace_chipo-voice() {
    local root="$HOME/clawd/projects/chipo-voice-call"
    local session="chipo-voice"
    setup_session "$session" "$root" \
        "server:."
}

workspace_vault() {
    local root="$HOME/vault-munatsi"
    local session="vault"
    setup_session "$session" "$root" \
        "notes:."
}

# ─── Engine ───────────────────────────────────────────────────────

setup_session() {
    local session="$1"
    local root="$2"
    shift 2

    # If session exists, just switch to it
    if tmux has-session -t="$session" 2>/dev/null; then
        tmux switch-client -t "$session"
        return
    fi

    # Create session with first window
    local first_window="${1%%:*}"
    local first_path="${1#*:}"
    [[ "$first_path" == "." ]] && first_path="$root" || first_path="$root/$first_path"
    
    tmux new-session -ds "$session" -n "$first_window" -c "$first_path"
    
    # Split: editor left (60%), terminal right (40%)
    tmux split-window -t "$session:$first_window" -h -p 40 -c "$first_path"
    # Select left pane (editor)
    tmux select-pane -t "$session:$first_window.0"

    shift
    # Create additional windows
    for win_spec in "$@"; do
        local win_name="${win_spec%%:*}"
        local win_path="${win_spec#*:}"
        [[ "$win_path" == "." ]] && win_path="$root" || win_path="$root/$win_path"
        
        tmux new-window -t "$session" -n "$win_name" -c "$win_path"
        tmux split-window -t "$session:$win_name" -h -p 40 -c "$win_path"
        tmux select-pane -t "$session:$win_name.0"
    done

    # Go to first window
    tmux select-window -t "$session:$first_window"
    tmux switch-client -t "$session"
}

# ─── Interface ────────────────────────────────────────────────────

list_workspaces() {
    for key in "${!WORKSPACES[@]}"; do
        printf "%-16s %s\n" "$key" "${WORKSPACES[$key]}"
    done | sort
}

pick_workspace() {
    selected=$(list_workspaces | fzf --reverse --prompt="workspace > " | awk '{print $1}')
    [[ -z "$selected" ]] && exit 0
    launch_workspace "$selected"
}

launch_workspace() {
    local name="$1"
    local fn="workspace_${name}"
    if declare -f "$fn" > /dev/null 2>&1; then
        "$fn"
    else
        echo "Unknown workspace: $name" >&2
        exit 1
    fi
}

# ─── Main ─────────────────────────────────────────────────────────

case "${1:-}" in
    --list|-l) list_workspaces ;;
    "")        pick_workspace ;;
    *)         launch_workspace "$1" ;;
esac
