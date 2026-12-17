-- Reading width. Markdown soft-wraps at word boundaries, and <leader>z (or :ZenMode)
-- narrows the window to a centred 90-column page so long lines are easier to read.
-- Wide tables wrap in that view: press <leader>z again to see them at full width.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("mvim-reading", { clear = true }),
  pattern = "markdown",
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
  end,
})

return {
  "folke/zen-mode.nvim",
  cmd = "ZenMode",
  keys = { { "<leader>z", "<cmd>ZenMode<cr>", desc = "Reading width (zen mode)" } },
  opts = {
    window = { width = 90, backdrop = 1, options = { number = false, relativenumber = false, signcolumn = "no" } },
  },
}
