-- xvim keymaps — execution-focused
local map = vim.keymap.set

-- ─── Tmux pane execution ─────────────────────────────────────────

-- Target pane for REPL (default: right pane in current window)
-- Format: "{session}:{window}.{pane}" or just ".1" for pane 1
vim.g.xvim_repl_pane = nil     -- set on first use
vim.g.xvim_run_command = nil   -- remembered run command

-- Send selection or current line to REPL pane
local function get_repl_pane()
	if not vim.g.xvim_repl_pane then
		-- Default: pane to the right (.1 = second pane in current window)
		local pane_count = tonumber(vim.fn.system("tmux list-panes | wc -l"):gsub("%s+", ""))
		if pane_count and pane_count > 1 then
			vim.g.xvim_repl_pane = ".1"
		else
			-- No second pane — create one
			vim.fn.system("tmux split-window -h -p 40")
			vim.fn.system("tmux select-pane -t .0") -- go back to editor
			vim.g.xvim_repl_pane = ".1"
		end
	end
	return vim.g.xvim_repl_pane
end

-- Send text to tmux pane
local function send_to_pane(text, pane)
	-- Escape for tmux
	text = text:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("%%", "%%%%")
	-- Send each line
	for line in text:gmatch("[^\n]+") do
		vim.fn.system(string.format('tmux send-keys -t %s "%s" Enter', pane, line))
	end
end

-- Send current line to REPL
local function send_line_to_repl()
	local line = vim.api.nvim_get_current_line()
	send_to_pane(line, get_repl_pane())
	-- Move to next line
	local row = vim.api.nvim_win_get_cursor(0)[1]
	local total = vim.api.nvim_buf_line_count(0)
	if row < total then
		vim.api.nvim_win_set_cursor(0, { row + 1, 0 })
	end
end

-- Send visual selection to REPL
local function send_selection_to_repl()
	local start_pos = vim.fn.getpos("'<")
	local end_pos = vim.fn.getpos("'>")
	local lines = vim.api.nvim_buf_get_lines(0, start_pos[2] - 1, end_pos[2], false)
	local text = table.concat(lines, "\n")
	send_to_pane(text, get_repl_pane())
end

-- Send current cell (between # %% markers) to REPL
local function send_cell_to_repl()
	local cursor = vim.api.nvim_win_get_cursor(0)[1]
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local cell_start = 1
	local cell_end = #lines

	-- Find cell boundaries
	for i = cursor, 1, -1 do
		if lines[i]:match("^# %%%%") then
			cell_start = i + 1
			break
		end
	end
	for i = cursor + 1, #lines do
		if lines[i]:match("^# %%%%") then
			cell_end = i - 1
			break
		end
	end

	-- Collect non-empty, non-marker lines
	local cell_lines = {}
	for i = cell_start, cell_end do
		local line = lines[i]
		if not line:match("^# %%%%") and line:match("%S") then
			table.insert(cell_lines, line)
		end
	end

	if #cell_lines > 0 then
		send_to_pane(table.concat(cell_lines, "\n"), get_repl_pane())
	end

	-- Jump to next cell
	for i = cell_end + 1, #lines do
		if lines[i]:match("^# %%%%") then
			vim.api.nvim_win_set_cursor(0, { i, 0 })
			break
		end
	end
end

-- Execute entire file in terminal pane
local function execute_file()
	local file = vim.fn.expand("%:p")
	local ext = vim.fn.expand("%:e")

	if not vim.g.xvim_run_command then
		-- Suggest a default based on filetype
		local defaults = {
			py = "python3 " .. file,
			zig = "zig build run",
			c = "gcc -o /tmp/a.out " .. file .. " && /tmp/a.out",
		}
		local default = defaults[ext] or file
		vim.ui.input({ prompt = "Run command: ", default = default }, function(cmd)
			if cmd and cmd ~= "" then
				vim.g.xvim_run_command = cmd
				send_to_pane(cmd, get_repl_pane())
			end
		end)
	else
		send_to_pane(vim.g.xvim_run_command, get_repl_pane())
	end
end

-- Reset remembered run command
local function reset_run_command()
	vim.g.xvim_run_command = nil
	vim.notify("Run command cleared — will prompt on next <leader>x", vim.log.levels.INFO)
end

-- Change REPL target pane
local function set_repl_pane()
	vim.ui.input({ prompt = "REPL pane (e.g. .1, .2): ", default = vim.g.xvim_repl_pane or ".1" }, function(pane)
		if pane and pane ~= "" then
			vim.g.xvim_repl_pane = pane
			vim.notify("REPL target: " .. pane, vim.log.levels.INFO)
		end
	end)
end

-- ─── Keybindings ─────────────────────────────────────────────────

-- REPL interaction
map("n", "<leader>s", send_line_to_repl, { desc = "Send line to REPL" })
map("v", "<leader>s", send_selection_to_repl, { desc = "Send selection to REPL" })
map("n", "<leader>c", send_cell_to_repl, { desc = "Send cell (# %%) to REPL" })

-- File execution
map("n", "<leader>x", execute_file, { desc = "Execute file (prompts first time)" })
map("n", "<leader>X", reset_run_command, { desc = "Reset run command" })

-- Pane management
map("n", "<leader>tp", set_repl_pane, { desc = "Set REPL target pane" })

-- Cell navigation (Jupytext)
map("n", "]c", "/^# %%<CR>:nohl<CR>", { desc = "Next cell", silent = true })
map("n", "[c", "?^# %%<CR>:nohl<CR>", { desc = "Previous cell", silent = true })

-- Quick REPL launchers
map("n", "<leader>rp", function()
	send_to_pane("python3", get_repl_pane())
	vim.notify("Python REPL started", vim.log.levels.INFO)
end, { desc = "Start Python REPL" })

map("n", "<leader>ri", function()
	send_to_pane("ipython", get_repl_pane())
	vim.notify("IPython REPL started", vim.log.levels.INFO)
end, { desc = "Start IPython REPL" })
