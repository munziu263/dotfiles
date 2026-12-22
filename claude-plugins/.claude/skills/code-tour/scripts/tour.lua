-- code-tour overlay for Neovim. Loaded on top of the mvim profile by
-- `code-tour open`, so the user's own keys (Ctrl-h/j/k/l into Rex panes, LSP,
-- theme) still work. Reads:
--   TOUR_DIR          folder holding stops.json (and note.json for ad-hoc notes)
--   TOUR_AGENT_BLOCK  Rex block of the agent that opened the tour; questions go there
local M = {}
_G.Tour = M

local ns = vim.api.nvim_create_namespace("code_tour")
M.dir = vim.env.TOUR_DIR
M.agent = vim.env.TOUR_AGENT_BLOCK
M.i = 0
M.stops, M.root, M.name = {}, vim.fn.getcwd(), "tour"
local gen = 0 -- bumps to cancel an animation still running

local function set_hl()
  vim.api.nvim_set_hl(0, "TourSweep", { bg = "#5a4a14" })
  vim.api.nvim_set_hl(0, "TourRange", { bg = "#2a3040" })
  vim.api.nvim_set_hl(0, "TourTitle", { fg = "#1e1e2e", bg = "#f9e2af", bold = true })
  vim.api.nvim_set_hl(0, "TourNote", { fg = "#f9e2af", italic = true })
  vim.api.nvim_set_hl(0, "TourBar", { fg = "#f9e2af" })
  vim.api.nvim_set_hl(0, "TourHelp", { fg = "#7f849c" })
end
set_hl()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_hl })

local function read_json(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local ok, data = pcall(vim.json.decode, f:read("*a"))
  f:close()
  return ok and data or nil
end

function M.reload()
  local data = M.dir and read_json(M.dir .. "/stops.json")
  if data then
    M.stops = data.stops or {}
    M.root = data.root or M.root
    M.name = data.title or M.name
  end
  return #M.stops
end

local function wrap(text, width)
  local out = {}
  for para in (text .. "\n"):gmatch("(.-)\n") do
    local line = ""
    for word in para:gmatch("%S+") do
      if #line + #word + 1 > width and #line > 0 then
        table.insert(out, line)
        line = word
      else
        line = (#line > 0) and (line .. " " .. word) or word
      end
    end
    table.insert(out, line)
  end
  return out
end

function M.clear()
  gen = gen + 1
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(b) then vim.api.nvim_buf_clear_namespace(b, ns, 0, -1) end
  end
end

local HELP = "Tab next · S-Tab back · Space a ask Claude · Space T stops · Esc Esc clear · Ctrl-h back to chat"

-- Open the file, sweep a highlight down the range, pin the note above it.
function M.show(s, label)
  M.clear()
  local my = gen
  local path = s.file:sub(1, 1) == "/" and s.file or (M.root .. "/" .. s.file)
  if vim.fn.filereadable(path) == 0 then
    vim.notify("code-tour: no file " .. path, vim.log.levels.WARN)
    return "missing file"
  end
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  local buf = vim.api.nvim_get_current_buf()
  local last = vim.api.nvim_buf_line_count(buf)
  local from = math.max(1, math.min(last, tonumber(s.from) or 1))
  local to = math.max(from, math.min(last, tonumber(s.to) or from))

  local width = math.max(40, math.min(90, vim.api.nvim_win_get_width(0) - 12))
  local vl = { { { " " .. (label or "") .. (s.title or "") .. " ", "TourTitle" } } }
  for _, l in ipairs(wrap(s.note or "", width)) do
    table.insert(vl, { { "│ ", "TourBar" }, { l, "TourNote" } })
  end
  table.insert(vl, { { "  " .. HELP, "TourHelp" } })
  vim.api.nvim_buf_set_extmark(buf, ns, from - 1, 0, { virt_lines = vl, virt_lines_above = true })

  vim.api.nvim_win_set_cursor(0, { from, 0 })
  vim.cmd("normal! zt")
  vim.fn.winrestview({ topfill = #vl })

  local n = 0
  local step = math.max(12, math.floor(600 / (to - from + 1)))
  local function tick()
    if my ~= gen or not vim.api.nvim_buf_is_valid(buf) then return end
    local ln = from + n
    if ln > to then return end
    vim.api.nvim_buf_set_extmark(buf, ns, ln - 1, 0,
      { line_hl_group = "TourRange", sign_text = "▎", sign_hl_group = "TourBar", priority = 10 })
    local flash = vim.api.nvim_buf_set_extmark(buf, ns, ln - 1, 0, { line_hl_group = "TourSweep", priority = 20 })
    vim.defer_fn(function()
      if vim.api.nvim_buf_is_valid(buf) then pcall(vim.api.nvim_buf_del_extmark, buf, ns, flash) end
    end, 160)
    n = n + 1
    vim.defer_fn(tick, step)
  end
  tick()
  return s.title or ""
end

function M.go(i)
  M.reload()
  i = tonumber(i)
  if not i or i < 1 or i > #M.stops then return "no such stop" end
  M.i = i
  return M.show(M.stops[i], string.format("%d/%d  ", i, #M.stops))
end

function M.next() return M.go(math.min(M.i + 1, #M.stops)) end
function M.prev() return M.go(math.max(M.i - 1, 1)) end

-- Ad-hoc note written by `code-tour note` to TOUR_DIR/note.json.
function M.note_file(path)
  local s = read_json(path or (M.dir .. "/note.json"))
  if not s then return "bad note" end
  return M.show(s, "✱ ")
end

function M.pick()
  M.reload()
  local items = {}
  for i, s in ipairs(M.stops) do items[i] = string.format("%2d  %s", i, s.title) end
  vim.ui.select(items, { prompt = M.name .. " — stops" }, function(_, idx)
    if idx then M.go(idx) end
  end)
end

-- Send "file:from-to + the selected text + a question" to the agent's pane.
function M.ask(from, to)
  if not M.agent or M.agent == "" then
    vim.notify("code-tour: no agent pane recorded (TOUR_AGENT_BLOCK)", vim.log.levels.ERROR)
    return
  end
  local buf = vim.api.nvim_get_current_buf()
  local abs = vim.api.nvim_buf_get_name(buf)
  local rel = vim.fs.relpath and vim.fs.relpath(M.root, abs) or nil
  local where = string.format("%s:%d-%d", rel or abs, from, to)
  local lines = vim.api.nvim_buf_get_lines(buf, from - 1, to, false)
  local cut = #lines > 60
  if cut then lines = vim.list_slice(lines, 1, 60) end
  vim.ui.input({ prompt = "Ask Claude about " .. where .. ": " }, function(q)
    if not q or q:match("^%s*$") then return end
    local msg = table.concat({
      "[code-tour] Question from the tour pane about " .. where .. " (root " .. M.root .. ")",
      "```" .. (vim.bo[buf].filetype or ""),
      table.concat(lines, "\n") .. (cut and "\n… (selection cut at 60 lines)" or ""),
      "```",
      q,
    }, "\n")
    local rex = vim.env.REX_BIN_DIR and (vim.env.REX_BIN_DIR .. "/rex") or "rex"
    local function failed(what, r)
      vim.notify("code-tour: " .. what .. " failed: " .. (r.stderr or ""), vim.log.levels.ERROR)
    end
    -- Rex 1.0.1 (optimizer1-dev, Dec 2026) has no `rex send --submit`: paste the text
    -- as one bracketed paste, so its newlines stay inside one message, then press Enter.
    local function paste_then_enter()
      local paste = "\27[200~" .. msg .. "\27[201~"
      vim.system({ rex, "send", "-b", M.agent, paste }, { text = true }, vim.schedule_wrap(function(r)
        if r.code ~= 0 then return failed("rex send", r) end
        vim.defer_fn(function()
          vim.system({ rex, "send-key", "-b", M.agent, "enter" }, { text = true }, vim.schedule_wrap(function(k)
            if k.code ~= 0 then return failed("rex send-key", k) end
            vim.notify("Sent to Claude: " .. where)
          end))
        end, 300)
      end))
    end
    vim.system({ rex, "send", "--submit", "-b", M.agent, msg }, { text = true }, vim.schedule_wrap(function(r)
      if r.code == 0 then
        vim.notify("Sent to Claude: " .. where)
      elseif (r.stderr or ""):find("unknown flag") then
        paste_then_enter()
      else
        failed("rex send", r)
      end
    end))
  end)
end

local map = vim.keymap.set
map("n", "<Tab>", M.next, { desc = "Tour: next stop" })
map("n", "<S-Tab>", M.prev, { desc = "Tour: previous stop" })
map("n", "<Esc><Esc>", M.clear, { desc = "Tour: clear annotations" })
map("n", "<leader>T", M.pick, { desc = "Tour: list stops" })
map("n", "<leader>a", function()
  local l = vim.fn.line(".")
  M.ask(l, l)
end, { desc = "Tour: ask Claude about this line" })
map("x", "<leader>a", function()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  if a > b then a, b = b, a end
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
  M.ask(a, b)
end, { desc = "Tour: ask Claude about the selection" })
vim.api.nvim_create_user_command("Tour", function(o) M.go(o.args) end, { nargs = 1 })
vim.api.nvim_create_user_command("TourAsk", function(o) M.ask(o.line1, o.line2) end, { range = true })

vim.opt.signcolumn = "yes"
M.reload()
return M
