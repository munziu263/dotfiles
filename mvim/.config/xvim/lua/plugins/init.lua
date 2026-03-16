return {
	-- Colorscheme
	{
		"catppuccin/nvim",
		name = "catppuccin",
		priority = 1000,
		config = function()
			vim.cmd.colorscheme("catppuccin-mocha")
		end,
	},

	-- Treesitter
	{
		"nvim-treesitter/nvim-treesitter",
		build = ":TSUpdate",
		config = function()
			local langs = { "python", "zig", "c", "lua", "bash", "markdown", "vimdoc" }
			require("nvim-treesitter").install(langs)
			vim.api.nvim_create_autocmd("FileType", {
				pattern = langs,
				callback = function()
					vim.treesitter.start()
					vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},

	-- Tmux navigator (C-h/j/k/l between vim and tmux panes)
	{ "christoomey/vim-tmux-navigator" },

	-- Mini files (lightweight file browser)
	{
		"echasnovski/mini.files",
		version = false,
		keys = {
			{ "-", function() require("mini.files").open(vim.fn.expand("%:p:h")) end, desc = "Browse files" },
		},
		opts = {},
	},

	-- DAP (debugger) — for stepping through code
	{
		"mfussenegger/nvim-dap",
		dependencies = {
			"mfussenegger/nvim-dap-python",
			"theHamsta/nvim-dap-virtual-text",
		},
		keys = {
			{ "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
			{ "<leader>dc", function() require("dap").continue() end, desc = "Continue" },
			{ "<leader>dn", function() require("dap").step_over() end, desc = "Step over" },
			{ "<leader>di", function() require("dap").step_into() end, desc = "Step into" },
			{ "<leader>do", function() require("dap").step_out() end, desc = "Step out" },
			{ "<leader>dr", function() require("dap").repl.open() end, desc = "DAP REPL" },
			{ "<leader>dl", function() require("dap").run_last() end, desc = "Run last" },
		},
		config = function()
			local dap = require("dap")
			
			-- Python
			require("dap-python").setup("python3")

			-- C (via GDB)
			dap.adapters.gdb = {
				type = "executable",
				command = "gdb",
				args = { "-i", "dap" },
			}
			dap.configurations.c = {
				{
					name = "Launch",
					type = "gdb",
					request = "launch",
					program = function()
						return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
					end,
					cwd = "${workspaceFolder}",
				},
			}

			-- Virtual text
			require("nvim-dap-virtual-text").setup()
		end,
	},

	-- DAP UI (minimal, sidebar view)
	{
		"igorlfs/nvim-dap-view",
		keys = {
			{ "<leader>dv", function() require("dap-view").toggle() end, desc = "Toggle DAP view" },
		},
		opts = {},
	},
}
