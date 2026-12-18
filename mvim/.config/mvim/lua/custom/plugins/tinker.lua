return {
  "munziu263/tinker-nvim",
  name = "tinker",
  -- Parked 2026-12-18: not working well enough, being rethought. Working copy
  -- (with an uncommitted change) is at ~/tinker-nvim. Do not run :Lazy clean
  -- or sync on the old checkout before that copy is safe.
  enabled = false,
  event = "VeryLazy",
  dependencies = { "akinsho/toggleterm.nvim" },
  config = function()
    require("tinker").setup({
      -- Open the REPL and runner terminals along the bottom rather than
      -- down the right-hand side, so code keeps the full window width.
      -- size is in rows here; omit it for a third of the screen height.
      layout = {
        direction = "horizontal",
      },
    })
  end,
}
