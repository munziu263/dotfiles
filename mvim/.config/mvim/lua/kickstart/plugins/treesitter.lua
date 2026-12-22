-- Treesitter: parser installer + highlighting/indentation via Neovim builtins
-- New API (nvim-treesitter main branch) — no more `configs` module.
-- Which parsers: lua/languages.lua (core ones now, the rest when first needed).

return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main", -- the rewrite; `master` is archived and lacks install()
		-- Pinned: later commits need Neovim 0.12 (vim.list). Unpin after upgrading Neovim.
		commit = "fcd51bbe9245aa9b79a3930ed9ac42e16e1cf33f",
		build = ":TSUpdate",
		config = function()
			local languages = require("languages")
			local ts = require("nvim-treesitter")
			ts.install(languages.parsers_now())

			local function start(buf, lang)
				if vim.api.nvim_buf_is_valid(buf) and pcall(vim.treesitter.start, buf, lang) then
					vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end

			-- Highlight any file whose parser is installed; install the parsers of
			-- an on-demand language the first time one of its files is opened.
			vim.api.nvim_create_autocmd("FileType", {
				callback = function(ev)
					local lang = vim.treesitter.language.get_lang(ev.match)
					if not lang then
						return
					end
					-- Ready only with its highlight queries too: a parser left over from
					-- the old master branch (lazy/nvim-treesitter/parser/*.so) loads
					-- fine but colours nothing, since main installs queries per language.
					local has_parser = pcall(vim.treesitter.language.add, lang) and vim.treesitter.language.add(lang)
					if has_parser and #vim.api.nvim_get_runtime_file("queries/" .. lang .. "/highlights.scm", true) > 0 then
						return start(ev.buf, lang)
					end
					local wanted = languages.parsers_for(ev.match)
					if not wanted and vim.tbl_contains(ts.get_available(), lang) then
						wanted = { lang } -- any other language nvim-treesitter knows: install it on first open
					end
					if wanted then
						ts.install(wanted):await(vim.schedule_wrap(function()
							start(ev.buf, lang)
						end))
					end
				end,
			})
		end,
	},
}
-- vim: ts=2 sts=2 sw=2 et
