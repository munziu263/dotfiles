-- Git: change markers in the gutter (gitsigns), :Git (fugitive), side-by-side
-- diffs and file history (diffview), and lazygit in a floating terminal.
-- The SVN navigator and vim-signify that used to live here were removed in
-- December 2026 (SVN codebases are worked on through git now); see git history.
local function lazygit()
	local Terminal = require("toggleterm.terminal").Terminal
	Terminal:new({
		cmd = "lazygit",
		dir = vim.fn.expand("%:p:h"),
		direction = "float",
		hidden = true,
		close_on_exit = true,
		float_opts = { border = "curved" },
	}):toggle()
end

return {
	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		opts = {
			on_attach = function(buf)
				local gs = require("gitsigns")
				local function map(keys, fn, desc)
					vim.keymap.set("n", keys, fn, { buffer = buf, desc = "Git: " .. desc })
				end
				map("]c", function()
					if vim.wo.diff then
						vim.cmd.normal({ "]c", bang = true })
					else
						gs.nav_hunk("next")
					end
				end, "next change")
				map("[c", function()
					if vim.wo.diff then
						vim.cmd.normal({ "[c", bang = true })
					else
						gs.nav_hunk("prev")
					end
				end, "previous change")
				map("<leader>gp", gs.preview_hunk, "[P]review this change")
				map("<leader>ga", gs.stage_hunk, "st[a]ge this change")
				map("<leader>gr", gs.reset_hunk, "[R]evert this change")
				map("<leader>gb", function()
					gs.blame_line({ full = true })
				end, "[B]lame this line")
			end,
		},
	},
	{
		"tpope/vim-fugitive",
		cmd = { "Git", "G", "Gdiffsplit", "Gvdiffsplit", "Gread", "Gwrite", "Gblame" },
		keys = { { "<leader>gs", "<cmd>Git<cr>", desc = "[G]it [S]tatus (fugitive)" } },
	},
	{
		"sindrets/diffview.nvim",
		cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
		keys = {
			{ "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "[G]it [D]iff of everything changed" },
			{ "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "[G]it [H]istory of this file" },
			{ "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "[G]it diff [Q]uit" },
		},
	},
	{
		"akinsho/toggleterm.nvim",
		keys = { { "<leader>gg", lazygit, desc = "Lazy[g]it" } },
	},
}
