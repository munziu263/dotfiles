-- Treesitter: parser installer + highlighting/indentation via Neovim builtins
-- New API (nvim-treesitter v1.x) — no more `configs` module

local langs = {
	"bash",
	"c",
	"diff",
	"html",
	"java",
	"javascript",
	"lua",
	"luadoc",
	"markdown",
	"markdown_inline",
	"python",
	"query",
	"typescript",
	"vim",
	"vimdoc",
	"zig",
}

return {
	{
		"nvim-treesitter/nvim-treesitter",
		build = ":TSUpdate",
		config = function()
			-- Install parsers
			require("nvim-treesitter").install(langs)

			-- Enable treesitter highlighting + indentation for installed languages
			vim.api.nvim_create_autocmd("FileType", {
				pattern = langs,
				callback = function()
					vim.treesitter.start()
					vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},
}
-- vim: ts=2 sts=2 sw=2 et
