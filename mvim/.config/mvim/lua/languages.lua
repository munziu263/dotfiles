-- The languages mvim looks after, in one place.
--
--   core      set up on every machine: tools are installed in the background at start
--   on demand nothing is installed or started until a file of that type is first opened
--
-- Each entry: ft (filetypes), servers (LSP config names from nvim-lspconfig),
-- mason (packages Mason installs), parsers (treesitter parsers).
-- A server whose program is missing is skipped quietly, so a language that is
-- not set up on a machine costs nothing there.
local M = {}

M.core = {
	{ ft = { "lua" }, servers = { "lua_ls" }, mason = { "lua-language-server", "stylua" }, parsers = { "lua", "luadoc" } },
	-- ty comes from brew (deps.txt); ruff formats through conform
	{ ft = { "python" }, servers = { "ty" }, mason = { "ruff" }, parsers = { "python" } },
	{ ft = { "zig", "zir" }, servers = { "zls" }, mason = { "zls" }, parsers = { "zig" } },
	{ ft = { "c", "cpp", "objc", "objcpp" }, servers = { "clangd" }, mason = { "clangd" }, parsers = { "c", "cpp" } },
	-- (clang-format is not installed here: Mason builds LLVM from source where pip has
	-- no wheel for it. conform uses it when it is on PATH.)
}

M.on_demand = {
	{
		ft = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
		servers = { "ts_ls" },
		mason = { "typescript-language-server", "prettier" },
		parsers = { "typescript", "tsx", "javascript" },
	},
	-- sourcekit-lsp ships with the Swift toolchain
	{ ft = { "swift" }, servers = { "sourcekit" }, parsers = { "swift" } },
	-- mojo-lsp-server ships with Mojo; there is no Mojo parser, Python's is close enough
	{ ft = { "mojo" }, servers = { "mojo" } },
}

-- Parsers every machine gets, beyond the core languages' own.
M.base_parsers = { "bash", "diff", "markdown", "markdown_inline", "query", "vim", "vimdoc" }

vim.filetype.add({ extension = { mojo = "mojo", ["🔥"] = "mojo" } })
vim.treesitter.language.register("python", "mojo")

function M.parsers_now()
	local out = vim.list_extend({}, M.base_parsers)
	for _, lang in ipairs(M.core) do
		vim.list_extend(out, lang.parsers or {})
	end
	return out
end

-- The on-demand parsers that go with a filetype, if any.
function M.parsers_for(ft)
	for _, lang in ipairs(M.on_demand) do
		if vim.tbl_contains(lang.ft, ft) then
			return lang.parsers
		end
	end
end

-- Install the Mason packages that are missing, then call done.
local function mason_install(pkgs, done)
	local registry = require("mason-registry")
	local missing = {}
	for _, name in ipairs(pkgs or {}) do
		if not registry.is_installed(name) then
			missing[#missing + 1] = name
		end
	end
	if #missing == 0 then
		return done()
	end
	registry.refresh(function()
		local pending = #missing
		local function one_done()
			pending = pending - 1
			if pending == 0 then
				vim.schedule(done)
			end
		end
		for _, name in ipairs(missing) do
			local ok, pkg = pcall(registry.get_package, name)
			if not ok or pkg:is_installing() then
				one_done()
			else
				vim.schedule(function()
					vim.notify("mvim: installing " .. name)
				end)
				pkg:install({}, function(success)
					if not success then
						vim.schedule(function()
							vim.notify("mvim: could not install " .. name .. " (see :Mason)", vim.log.levels.WARN)
						end)
					end
					one_done()
				end)
			end
		end
	end)
end

local function program_exists(server)
	local cfg = vim.lsp.config[server]
	local cmd = cfg and cfg.cmd
	if type(cmd) == "table" then
		return vim.fn.executable(cmd[1]) == 1
	end
	return cmd ~= nil
end

-- Enable the language's servers, then attach them to files of that type that
-- are already open (the file that triggered this, or one named on the command
-- line): enabling alone only covers files opened afterwards.
local function start(lang)
	mason_install(lang.mason, function()
		for _, server in ipairs(lang.servers or {}) do
			if program_exists(server) then
				vim.lsp.enable(server)
			end
		end
		vim.schedule(function()
			for _, buf in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_loaded(buf) and vim.tbl_contains(lang.ft, vim.bo[buf].filetype) then
					pcall(vim.api.nvim_exec_autocmds, "FileType", { group = "nvim.lsp.enable", buffer = buf, modeline = false })
				end
			end
		end)
	end)
end

-- Called once from the LSP plugin's config.
function M.setup_lsp()
	for _, lang in ipairs(M.core) do
		start(lang)
	end
	local group = vim.api.nvim_create_augroup("mvim-languages", { clear = true })
	for _, lang in ipairs(M.on_demand) do
		vim.api.nvim_create_autocmd("FileType", {
			group = group,
			pattern = lang.ft,
			once = true,
			callback = function()
				start(lang)
			end,
		})
	end
end

return M
