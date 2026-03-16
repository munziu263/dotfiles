-- Core options for xvim
vim.g.mapleader = " "
vim.g.maplocalleader = " "

local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smartindent = true
opt.wrap = false
opt.signcolumn = "yes"
opt.termguicolors = true
opt.scrolloff = 8
opt.updatetime = 250
opt.splitright = true   -- new vertical splits go right (REPL pane)
opt.splitbelow = true   -- new horizontal splits go below
opt.clipboard = "unnamedplus"
opt.ignorecase = true
opt.smartcase = true
opt.undofile = true

-- Filetype detection
vim.filetype.add({
	extension = {
		["py"] = function(path)
			-- Detect Jupytext py:percent files
			local first_line = vim.fn.readfile(path, "", 1)[1] or ""
			if first_line:match("^# %%") or first_line:match("jupytext") then
				return "python.jupytext"
			end
			return "python"
		end,
	},
})
