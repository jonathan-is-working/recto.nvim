-- Plain-Lua test runner: no framework, one `test(name, fn)` per case.
local recto_dir = vim.fn.stdpath("state") .. "/recto"
local style_file = recto_dir .. "/style"
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, "p")

local tests, failed = {}, 0
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end

local function eq(actual, expected, msg)
  if not vim.deep_equal(actual, expected) then
    error(
      ("%s: expected %s, got %s"):format(
        msg or "mismatch",
        vim.inspect(expected),
        vim.inspect(actual)
      ),
      2
    )
  end
end

local function truthy(value, msg)
  if not value then error(msg or "expected a truthy value", 2) end
end

local function wait(cond, msg) truthy(vim.wait(2000, cond, 10), msg or "timed out") end

-- no-neck-pain keeps its state in a global table.
-- selene: allow(global_usage)
local function nnp_enabled()
  local global = rawget(_G, "NoNeckPain")
  return type(global) == "table" and type(global.state) == "table" and global.state.enabled == true
end

local function write(name, lines)
  local path = tmp .. "/" .. name
  vim.fn.writefile(lines, path)
  return path
end

local NOTE =
  { "# Title", "", "Some *text* with `code`.", "", "## Section", "", "- item", "- [ ] todo" }
local md = write("note.md", NOTE)
local lua_file = write("script.lua", { "local x = 1", "return x" })

local function wo(win, name) return vim.api.nvim_get_option_value(name, { win = win }) end

local function read_style()
  local f = io.open(style_file, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return vim.trim(s)
end

--- Capture vim.notify calls while running fn.
local function capture_notify(fn)
  local seen, orig = {}, vim.notify
  vim.notify = function(msg, level) seen[#seen + 1] = { msg = msg, level = level } end
  local ok, err = pcall(fn)
  vim.notify = orig
  if not ok then error(err, 0) end
  return seen
end

local function hl_bg(name)
  local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
  return hl.bg and string.format("#%06x", hl.bg)
end

--- Back to a clean editor: one empty window, no centering, no saved style.
local function reset()
  pcall(vim.api.nvim_feedkeys, vim.keycode("<Esc>"), "x", false)
  if nnp_enabled() then pcall(require("no-neck-pain").disable) end
  vim.cmd("silent! only!")
  vim.cmd("enew!")
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if b ~= vim.api.nvim_get_current_buf() and vim.api.nvim_buf_is_valid(b) then
      pcall(vim.cmd, "silent! bwipeout! " .. b)
    end
  end
  vim.cmd("silent! only!")
  vim.fn.delete(recto_dir, "rf")
  vim.o.number = true
  pcall(vim.cmd, "colorscheme default")
  -- no-neck-pain tears its windows down asynchronously.
  vim.wait(100)
end

local function setup(opts) require("recto").setup(opts or {}) end

--- Open a file in the current window and wait for the scheduled work.
local function edit(path)
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  vim.wait(50)
  return vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
end

-- Setup and command ----------------------------------------------------------

test("setup({}) runs and marks the plugin ready", function()
  setup({})
  truthy(require("recto").is_setup(), "is_setup")
end)

test(":Recto command exists with completion", function()
  eq(vim.fn.exists(":Recto"), 2, "command")
  eq(vim.fn.getcompletion("Recto st", "cmdline"), { "style" }, "subcommand")
  truthy(vim.tbl_contains(vim.fn.getcompletion("Recto style s", "cmdline"), "staircase"), "style")
  eq(vim.fn.getcompletion("Recto ce", "cmdline"), { "center" }, "center")
end)

-- Page options ---------------------------------------------------------------

test("markdown gets page options, other files get them back", function()
  setup({ center = { enabled = false } })
  local win = edit(md)
  eq(wo(win, "number"), false, "number")
  eq(wo(win, "wrap"), true, "wrap")
  eq(wo(win, "linebreak"), true, "linebreak")
  eq(wo(win, "signcolumn"), "no", "signcolumn")
  eq(vim.go.number, true, "global number untouched")
  edit(lua_file)
  eq(wo(win, "number"), true, "number after leaving the page")
end)

test("setup() while a markdown buffer is current applies the page options", function()
  vim.cmd("edit " .. vim.fn.fnameescape(md))
  local win = vim.api.nvim_get_current_win()
  vim.wo[win].number = true
  setup({ center = { enabled = false } })
  eq(wo(win, "number"), false, "number")
  eq(wo(win, "signcolumn"), "no", "signcolumn")
end)

-- Centering ------------------------------------------------------------------

test("opening markdown centers, opening a lua file uncenters", function()
  setup({})
  edit(md)
  wait(nnp_enabled, "centering enabled")
  wait(function() return #vim.api.nvim_list_wins() == 3 end, "3 windows")
  edit(lua_file)
  wait(function() return not nnp_enabled() end, "centering disabled")
  wait(function() return #vim.api.nvim_list_wins() == 1 end, "1 window")
end)

test("center.enabled = false never centers", function()
  setup({ center = { enabled = false } })
  edit(md)
  vim.wait(300)
  eq(nnp_enabled(), false, "enabled")
  eq(#vim.api.nvim_list_wins(), 1, "windows")
end)

test("toggle_center() flips the centering", function()
  setup({})
  edit(md)
  wait(nnp_enabled, "initially centered")
  require("recto").toggle_center()
  wait(function() return not nnp_enabled() end, "toggled off")
  require("recto").toggle_center()
  wait(nnp_enabled, "toggled on")
end)

test("centering follows each tab on its own", function()
  setup({})
  local md2 = write("note2.md", NOTE)
  edit(md)
  wait(nnp_enabled, "tab 1 centered")
  local tab1 = vim.api.nvim_get_current_tabpage()
  vim.cmd("tabnew")
  edit(md2)
  local tab2 = vim.api.nvim_get_current_tabpage()
  wait(function() return require("recto.center").is_active() end, "tab 2 centered")
  edit(lua_file)
  wait(function() return not require("recto.center").is_active() end, "tab 2 uncentered")
  vim.api.nvim_set_current_tabpage(tab1)
  vim.wait(100)
  truthy(require("recto.center").is_active(), "tab 1 still centered")
  eq(#vim.api.nvim_tabpage_list_wins(tab1), 3, "tab 1 windows")
  eq(#vim.api.nvim_tabpage_list_wins(tab2), 1, "tab 2 windows")
end)

test("center = false never centers", function()
  setup({ center = false })
  edit(md)
  vim.wait(300)
  eq(nnp_enabled(), false, "enabled")
  eq(#vim.api.nvim_list_wins(), 1, "windows")
end)

test("page = false leaves the window options alone", function()
  setup({ page = false, center = false })
  local win = edit(md)
  eq(wo(win, "number"), true, "number")
  eq(wo(win, "wrap"), vim.go.wrap, "wrap")
end)

test("a section of the wrong type warns and falls back to the defaults", function()
  local seen = capture_notify(function() setup({ render_markdown = 42, center = false }) end)
  eq(#seen, 1, "one warning")
  truthy(seen[1].msg:find("render_markdown", 1, true), "names the option")
  eq(require("recto.config").options.render_markdown, {}, "defaults")
end)

test("every style gives a valid render-markdown config", function()
  setup({ center = false })
  for _, name in ipairs(require("recto.styles").names) do
    truthy(require("recto").set_style(name, { save = false }), name)
    eq(require("render-markdown.state").validate(), {}, name)
  end
end)

test("ignored filetypes and special buffers keep the centering", function()
  setup({})
  edit(md)
  wait(nnp_enabled, "centered")
  local center_win = vim.api.nvim_get_current_win()

  local ignored = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_win_set_buf(center_win, ignored)
  vim.bo[ignored].filetype = "neo-tree"
  vim.wait(300)
  eq(nnp_enabled(), true, "after neo-tree")

  local special = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_win_set_buf(center_win, special)
  vim.bo[special].buftype = "nofile"
  vim.bo[special].filetype = "help"
  vim.wait(300)
  eq(nnp_enabled(), true, "after nofile buffer")
end)

-- Palette --------------------------------------------------------------------

local KEYS =
  { "bg", "fg", "panel", "line", "muted", "faint", "accent", "done", "todo", "italic", "code" }

test("get_palette() has every key as #rrggbb", function()
  setup({ center = { enabled = false } })
  local p = require("recto").get_palette()
  for _, key in ipairs(KEYS) do
    truthy(type(p[key]) == "string" and p[key]:match("^#%x%x%x%x%x%x$"), "bad colour for " .. key)
  end
  eq(#p.headings, 6, "headings")
  for i = 1, 6 do
    truthy(p.headings[i]:match("^#%x%x%x%x%x%x$"), "bad heading " .. i)
  end
end)

test("a table palette overrides only the given keys", function()
  setup({ center = { enabled = false } })
  local base = require("recto").get_palette()
  setup({
    center = { enabled = false },
    palette = { bg = "#101010", headings = { [2] = "#abcdef" } },
  })
  local p = require("recto").get_palette()
  eq(p.bg, "#101010", "bg")
  eq(p.headings[2], "#abcdef", "heading 2")
  eq(p.headings[1], base.headings[1], "heading 1 kept")
  eq(p.fg, base.fg, "fg kept")
end)

test("an invalid palette colour is dropped with a warning", function()
  setup({ center = { enabled = false } })
  local base = require("recto").get_palette()
  local seen = capture_notify(
    function() setup({ center = { enabled = false }, palette = { bg = "red", fg = "#222222" } }) end
  )
  local p = require("recto").get_palette()
  eq(p.bg, base.bg, "invalid bg dropped")
  eq(p.fg, "#222222", "valid fg kept")
  eq(#seen, 1, "one warning")
  eq(seen[1].level, vim.log.levels.WARN, "level")
  truthy(seen[1].msg:find("bg", 1, true), "warning names the key")
end)

test("a function palette is called again on :colorscheme", function()
  local calls = 0
  setup({
    center = { enabled = false },
    palette = function()
      calls = calls + 1
      return { bg = "#111111" }
    end,
  })
  local before = calls
  truthy(before >= 1, "called by setup")
  vim.cmd("colorscheme default")
  truthy(calls > before, "called again after :colorscheme")
  eq(require("recto").get_palette().bg, "#111111", "bg")
end)

-- Styles ---------------------------------------------------------------------

test("set_style('minimal') applies the style and the palette bg", function()
  setup({ center = { enabled = false } })
  eq(require("recto").set_style("minimal"), true, "result")
  eq(require("recto").get_style(), "minimal", "style")
  eq(hl_bg("RenderMarkdownH1Bg"), require("recto").get_palette().bg, "H1Bg")
end)

test("set_style('book') mixes the heading colour into the bg", function()
  setup({ center = { enabled = false } })
  require("recto").set_style("minimal")
  eq(require("recto").set_style("book"), true, "result")
  local p = require("recto").get_palette()
  eq(hl_bg("RenderMarkdownH1Bg"), require("recto.palette").mix(p.headings[1], p.bg, 0.22), "H1Bg")
end)

test("set_style('nope') fails and keeps the style", function()
  setup({ center = { enabled = false } })
  require("recto").set_style("staircase")
  local seen = capture_notify(
    function() eq(require("recto").set_style("nope"), false, "result") end
  )
  eq(require("recto").get_style(), "staircase", "style kept")
  eq(#seen, 1, "one warning")
end)

test("set_style saves unless save = false", function()
  setup({ center = { enabled = false } })
  require("recto").set_style("outline", { save = false })
  eq(read_style(), nil, "nothing written")
  require("recto").set_style("staircase")
  eq(read_style(), "staircase", "written")
end)

test("remember_style = true picks the saved style up", function()
  setup({ center = { enabled = false } })
  require("recto").set_style("outline")
  setup({ center = { enabled = false }, style = "minimal" })
  eq(require("recto").get_style(), "outline", "style")
end)

test("remember_style = false uses opts.style", function()
  setup({ center = { enabled = false } })
  require("recto").set_style("outline")
  setup({ center = { enabled = false }, remember_style = false, style = "minimal" })
  eq(require("recto").get_style(), "minimal", "style")
  require("recto").set_style("staircase")
  eq(read_style(), "outline", "file untouched")
end)

test("outline icons are padded section numbers", function()
  local heading = require("recto.styles").options("outline")
  local icon = heading.icons({ level = 2, sections = { 1, 2 } })
  eq(icon, "1.2     ", "icon")
  eq(#icon, 8, "width")
end)

-- Menu -----------------------------------------------------------------------

local function press(keys) vim.api.nvim_feedkeys(vim.keycode(keys), "mx", false) end

test("menu previews on move, <Esc> restores the style", function()
  setup({ center = { enabled = false } })
  require("recto").set_style("book")
  local win, buf = require("recto.menu").open()
  eq(
    vim.api.nvim_buf_get_lines(buf, 0, -1, false),
    { "  Book", "  Staircase", "  Outline", "  Minimal" },
    "lines"
  )
  eq(vim.api.nvim_win_get_config(win).relative, "editor", "float")
  vim.api.nvim_win_set_cursor(win, { 4, 0 })
  vim.api.nvim_exec_autocmds("CursorMoved", { buffer = buf })
  eq(require("recto").get_style(), "minimal", "preview")
  eq(read_style(), "book", "preview not saved")
  press("<Esc>")
  eq(vim.api.nvim_win_is_valid(win), false, "closed")
  eq(require("recto").get_style(), "book", "restored")
end)

test("menu <CR> keeps and saves the style under the cursor", function()
  setup({ center = { enabled = false } })
  require("recto").set_style("book")
  local win, buf = require("recto.menu").open()
  vim.api.nvim_win_set_cursor(win, { 3, 0 })
  vim.api.nvim_exec_autocmds("CursorMoved", { buffer = buf })
  press("<CR>")
  eq(vim.api.nvim_win_is_valid(win), false, "closed")
  eq(require("recto").get_style(), "outline", "style")
  eq(read_style(), "outline", "saved")
end)

-- Render ---------------------------------------------------------------------

test("a markdown buffer gets render-markdown extmarks", function()
  setup({ center = { enabled = false } })
  local win, buf = edit(md)
  require("render-markdown").render({ buf = buf, win = win })
  local ns = vim.api.nvim_get_namespaces()["render-markdown.nvim"]
  truthy(ns, "namespace")
  wait(function() return #vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {}) > 0 end, "no extmarks")
end)

-- Health ---------------------------------------------------------------------

test("health check reports render-markdown and no-neck-pain as ok", function()
  setup({})
  local calls, orig = {}, {}
  for _, fn in ipairs({ "start", "ok", "info", "warn", "error" }) do
    orig[fn] = vim.health[fn]
    vim.health[fn] = function(msg) calls[#calls + 1] = { fn = fn, msg = msg } end
  end
  local ok, err = pcall(require("recto.health").check)
  for fn, f in pairs(orig) do
    vim.health[fn] = f
  end
  truthy(ok, tostring(err))
  local function has(fn, text)
    for _, c in ipairs(calls) do
      if c.fn == fn and c.msg:find(text, 1, true) then return true end
    end
    return false
  end
  truthy(has("ok", "render-markdown"), "ok render-markdown")
  truthy(has("ok", "no-neck-pain"), "ok no-neck-pain")
  for _, c in ipairs(calls) do
    truthy(c.fn ~= "error", "unexpected error: " .. tostring(c.msg))
  end
end)

-- Run ------------------------------------------------------------------------

for _, t in ipairs(tests) do
  reset()
  local ok, err = pcall(t.fn)
  if ok then
    print("ok " .. t.name)
  else
    failed = failed + 1
    print("FAIL " .. t.name .. ": " .. tostring(err))
  end
end
vim.fn.delete(tmp, "rf")
print(("%d tests, %d failed"):format(#tests, failed))
if failed > 0 then
  vim.cmd("cquit 1")
else
  vim.cmd("qa!")
end
