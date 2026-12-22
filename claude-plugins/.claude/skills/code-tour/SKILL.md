---
name: code-tour
description: Give the user a guided tour of a codebase in a Neovim pane beside the chat - the agent walks them through the code like a senior engineer on their last day, highlighting each stop and pinning notes, while the user steps through with Tab and sends questions back to the chat from the editor. Use when the user asks for "a code tour of X", "walk me through X", "help me understand this repo/pipeline/module", or to continue or answer questions in a tour already open.
---

# Code tour

A tour is a list of stops (file, line range, title, note) shown in a Neovim pane to the right of the agent. The pane runs the user's `mvim` profile with `scripts/tour.lua` on top, so their usual keys still work, Ctrl-h/j/k/l included. Requires a Rex pane (`$REX_BLOCK`).

Driver: `~/.claude/skills/code-tour/scripts/code-tour`. Each tour lives in `~/.cache/code-tour/NAME/` (stops.json, nvim.sock, pane).

## 1. Learn the code, then plan the route

Read the README, any CLAUDE.md or HANDOFF notes, the entry point and the main data flow before writing a stop. Order the stops as the data or control flows (inputs, then entry point, then each stage, then checks and operations), not alphabetically. Aim for 8-15 stops for a repo, fewer for a module. Each stop covers one idea in 5-40 lines.

Write each note as the engineer leaving tomorrow would say it: what this part does, why it is built this way, and the trap they learned the hard way. Two to four plain sentences. Don't paraphrase the code line by line. Check every line range against the file (`grep -n`, `sed -n`) so the highlight lands on the right code.

## 2. Write stops.json and open

```json
{
  "root": "/abs/path/to/repo",
  "title": "short name",
  "stops": [
    {"file": "relative/path.py", "from": 120, "to": 140, "title": "One line", "note": "Two to four sentences."}
  ]
}
```

```sh
T=~/.claude/skills/code-tour/scripts/code-tour
mkdir -p ~/.cache/code-tour/NAME   # write stops.json there
$T open NAME                       # opens the pane, focuses it, shows stop 1
```

Then in chat give the list of stops (one line each) and the keys. Keep the chat short: the notes are in the editor.

## Keys in the tour pane

| Key | Does |
|---|---|
| Tab / Shift-Tab | next / previous stop |
| Space T | pick a stop from the list |
| Space a | ask Claude: the current line (normal mode) or selection (visual) plus a typed question is sent to this chat |
| Esc Esc | clear the highlights |
| `:Tour N` | jump to stop N |
| Ctrl-h/j/k/l | move between Rex panes (back to the chat) |

## 3. Questions from the pane

They arrive as a user message starting `[code-tour] Question from the tour pane about FILE:FROM-TO`, followed by the selected code and the question. Answer in chat. When the answer is about particular lines, also pin it in the editor so the user sees it where they are reading:

```sh
$T note NAME FILE FROM TO "Short title" "The answer, two to four sentences."
```

FILE is relative to the tour's root. A pinned note replaces the current highlight; Tab carries on from the last numbered stop.

## Other commands

`$T go NAME N` show a stop from the chat ("go to stop 7"). After editing stops.json, `$T reload NAME`. `$T status NAME`, `$T close NAME`.

## Notes

- Nothing is written to the repo being toured.
- If `open` says Neovim did not come up, run `rex capture -b <pane>` to see the error. The pane id is in `~/.cache/code-tour/NAME/pane`.
- Set `CODE_TOUR_NVIM_APPNAME` to tour with another Neovim profile.
