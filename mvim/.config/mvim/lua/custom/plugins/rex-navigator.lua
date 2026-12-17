-- Rex navigator: Ctrl-h/j/k/l move between Neovim windows and, at the edge of
-- Neovim, carry on to the Rex pane on that side. (Until December 2026 this was
-- christoomey/vim-tmux-navigator, doing the same with tmux panes; see git history.)
-- Outside Rex the keys only move between Neovim windows.
local function navigate(key, dir)
  return function()
    local before = vim.fn.winnr()
    vim.cmd("wincmd " .. key)
    if vim.fn.winnr() == before and vim.env.REX_BLOCK then
      local rex = vim.env.REX_BIN_DIR and (vim.env.REX_BIN_DIR .. "/rex") or "rex"
      pcall(vim.fn.jobstart, { rex, "focus", dir }, { detach = true })
    end
  end
end

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  vim.keymap.set("n", "<C-" .. key .. ">", navigate(key, dir), { desc = "Window or Rex pane " .. dir })
end

-- No plugin: this file only sets the keys above.
return {}
