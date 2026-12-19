-- Renders a Neovim screen to a standalone HTML page, without a terminal emulator.
--
-- A child Neovim (--embed) is driven over msgpack-RPC, its UI grid is rebuilt from the
-- `redraw` notifications, then written as HTML with an exact cell grid.
--
--   nvim -l scripts/screenshots.lua <out.html> <colorscheme> <dark|light> <style> <cols> <rows>
--                                   <center 0|1> [margin]
--
-- Writes <out.html> and <out.html>.size ("<width> <height>" in CSS pixels, for the screenshot).
local uv = vim.uv

local out, scheme, background, style, cols, rows, center, margin =
  arg[1],
  arg[2],
  arg[3],
  arg[4],
  tonumber(arg[5]),
  tonumber(arg[6]),
  arg[7] == "1",
  tonumber(arg[8])
if not (out and scheme and background and style and cols and rows) then
  vim.api.nvim_err_writeln(
    "usage: screenshots.lua out.html colorscheme dark|light style cols rows center [margin]"
  )
  os.exit(2)
end
margin = margin or 40

local script = debug.getinfo(1, "S").source:sub(2)
local root = vim.fs.dirname(vim.fs.dirname(vim.fn.fnamemodify(script, ":p")))
local work = vim.fs.joinpath(root, ".tests", "screenshots")
local deps = vim.fs.joinpath(root, ".tests", "deps")
vim.fn.mkdir(work, "p")

-- Child init -----------------------------------------------------------------------------------

local init = vim.fs.joinpath(work, "init.lua")
local init_lines = {
  ("vim.opt.rtp:prepend(%q)"):format(root),
  ("vim.opt.rtp:prepend(%q)"):format(vim.fs.joinpath(deps, "render-markdown.nvim")),
  ("vim.opt.rtp:prepend(%q)"):format(vim.fs.joinpath(deps, "no-neck-pain.nvim")),
  ("vim.opt.rtp:prepend(%q)"):format(vim.fs.joinpath(deps, "kanso.nvim")),
  "vim.o.termguicolors = true",
  ("vim.o.background = %q"):format(background),
  ("vim.cmd.colorscheme(%q)"):format(scheme),
  "vim.o.laststatus = 0",
  "vim.o.cmdheight = 0",
  "vim.o.showmode = false",
  "vim.o.ruler = false",
  "vim.o.showcmd = false",
  "vim.o.shortmess = 'aoOstTWIcCFS'",
  "vim.o.swapfile = false",
  "vim.o.mouse = ''",
  "vim.o.fillchars = 'eob: ,vert: '",
  (
    "require('recto').setup({ style = %q, remember_style = false, center = { enabled = %s }, "
    .. "render_markdown = { anti_conceal = { enabled = false } } })"
  ):format(style, tostring(center)),
}
vim.fn.writefile(init_lines, init)

-- RPC client -----------------------------------------------------------------------------------

local stdin, stdout = uv.new_pipe(false), uv.new_pipe(false)
local env = {}
for _, name in ipairs({ "HOME", "PATH", "LANG", "TERM" }) do
  if os.getenv(name) then env[#env + 1] = name .. "=" .. os.getenv(name) end
end
for _, name in ipairs({ "config", "data", "state", "cache" }) do
  local dir = vim.fs.joinpath(work, "xdg-" .. name)
  vim.fn.mkdir(dir, "p")
  env[#env + 1] = ("XDG_%s_HOME=%s"):format(name:upper(), dir)
end

local exited = false
local handle = uv.spawn(vim.v.progpath, {
  args = { "--embed", "--clean", "-n", "-i", "NONE", "-u", init },
  stdio = { stdin, stdout, nil },
  env = env,
}, function() exited = true end)
assert(handle, "could not start the child Neovim")

local unpacker = vim.mpack.Unpacker()
local next_id, responses = 0, {}
local grid = { w = 0, h = 0, txt = {}, hl = {} }
local attrs = {}
local defaults = { fg = 0xffffff, bg = 0x000000, sp = 0xff0000 }
local last_flush, flushes = 0, 0

local function blank_row(width)
  local t, h = {}, {}
  for c = 1, width do
    t[c], h[c] = " ", 0
  end
  return t, h
end

local function resize(w, h)
  grid.w, grid.h = w, h
  grid.txt, grid.hl = {}, {}
  for r = 1, h do
    grid.txt[r], grid.hl[r] = blank_row(w)
  end
end

local function grid_line(args)
  local row, col = args[2] + 1, args[3] + 1
  local hl = 0
  for _, cell in ipairs(args[4]) do
    if cell[2] ~= nil then hl = cell[2] end
    for _ = 1, cell[3] or 1 do
      if grid.txt[row] and col <= grid.w then
        grid.txt[row][col], grid.hl[row][col] = cell[1], hl
      end
      col = col + 1
    end
  end
end

local function grid_scroll(args)
  local top, bot, left, right, n = args[2] + 1, args[3], args[4] + 1, args[5], args[6]
  if n == 0 then return end
  local from, to, step = top, bot, 1
  if n < 0 then
    from, to, step = bot, top, -1
  end
  for r = from, to, step do
    local src = r + n
    if src >= top and src <= bot then
      for c = left, right do
        grid.txt[r][c], grid.hl[r][c] = grid.txt[src][c], grid.hl[src][c]
      end
    end
  end
end

local function redraw(events)
  for _, ev in ipairs(events) do
    local name = ev[1]
    for i = 2, #ev do
      local a = ev[i]
      if name == "default_colors_set" then
        defaults = { fg = a[1], bg = a[2], sp = a[3] }
      elseif name == "hl_attr_define" then
        attrs[a[1]] = a[2]
      elseif name == "grid_resize" then
        if a[1] == 1 then resize(a[2], a[3]) end
      elseif name == "grid_clear" then
        if a[1] == 1 then resize(grid.w, grid.h) end
      elseif name == "grid_line" then
        if a[1] == 1 then grid_line(a) end
      elseif name == "grid_scroll" then
        if a[1] == 1 then grid_scroll(a) end
      end
    end
    if name == "flush" then
      flushes = flushes + 1
      last_flush = uv.hrtime() / 1e6
    end
  end
end

local function handle_message(msg)
  if msg[1] == 1 then
    responses[msg[2]] = msg
  elseif msg[1] == 2 and msg[2] == "redraw" then
    redraw(msg[3])
  elseif msg[1] == 0 then
    -- Requests from the child (none expected): answer with nil.
    uv.write(stdin, vim.mpack.encode({ 1, msg[2], vim.NIL, vim.NIL }))
  end
end

stdout:read_start(function(err, data)
  assert(not err, err)
  if not data then return end
  local pos = 1
  while pos <= #data do
    local msg, new = unpacker(data, pos)
    if msg ~= nil then handle_message(msg) end
    if not new or new <= pos then break end
    pos = new
  end
end)

local function request(method, params)
  next_id = next_id + 1
  local id = next_id
  uv.write(stdin, vim.mpack.encode({ 0, id, method, params }))
  vim.wait(20000, function() return responses[id] ~= nil or exited end, 5)
  local res = responses[id]
  assert(res, "no response to " .. method)
  if res[3] ~= nil and res[3] ~= vim.NIL then error(method .. ": " .. vim.inspect(res[3])) end
  return res[4]
end

-- Drive the child -------------------------------------------------------------------------------

request("nvim_ui_attach", { cols, rows, { rgb = true, ext_linegrid = true } })
request(
  "nvim_command",
  { "edit " .. vim.fn.fnameescape(vim.fs.joinpath(root, "scripts", "sample.md")) }
)
request("nvim_exec_lua", {
  "pcall(function() require('render-markdown').render({ buf = 0 }) end)",
  {},
})

local function stable()
  local start = uv.hrtime() / 1e6
  -- Wait for at least one flush, then 300 ms without any redraw.
  vim.wait(30000, function()
    local now = uv.hrtime() / 1e6
    return flushes > 0 and now - last_flush > 300 and now - start > 1500
  end, 20)
end

stable()
-- A second pass lets deferred work (centering, rendering) settle.
request("nvim_command", { "redraw!" })
stable()

-- Make sure the cursor line of the note is not scrolled and nothing is left in the cmdline.
request("nvim_command", { "echo ''" })
stable()

-- HTML -----------------------------------------------------------------------------------------

local CELL_W, CELL_H, PAD = 9, 20, 14

local function hex(n) return ("#%06x"):format(n) end

local function esc(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end

-- Resolve a highlight id to { fg, bg, bold, italic, underline, undercurl, strike, sp }.
local style_cache = {}
local function resolve(id)
  if style_cache[id] then return style_cache[id] end
  local a = attrs[id] or {}
  local fg, bg = a.foreground or defaults.fg, a.background or defaults.bg
  if a.reverse then
    fg, bg = bg, fg
  end
  local s = {
    fg = fg,
    bg = bg,
    bold = a.bold,
    italic = a.italic,
    strike = a.strikethrough,
    underline = a.underline or a.underdouble or a.underdotted or a.underdashed,
    undercurl = a.undercurl,
    sp = a.special or fg,
  }
  style_cache[id] = s
  return s
end

local function css_of(s)
  local p = { "color:" .. hex(s.fg) }
  if s.bg ~= defaults.bg then p[#p + 1] = "background:" .. hex(s.bg) end
  if s.bold then p[#p + 1] = "font-weight:700" end
  if s.italic then p[#p + 1] = "font-style:italic" end
  local lines = {}
  if s.underline or s.undercurl then lines[#lines + 1] = "underline" end
  if s.strike then lines[#lines + 1] = "line-through" end
  if #lines > 0 then
    p[#p + 1] = "text-decoration:" .. table.concat(lines, " ")
    if s.undercurl then p[#p + 1] = "text-decoration-style:wavy" end
    p[#p + 1] = "text-decoration-color:" .. hex(s.sp)
  end
  return table.concat(p, ";")
end

-- Characters drawn with CSS: block elements and box-drawing lines.
local LINE = "linear-gradient(currentColor,currentColor)"
local drawn = {} ---@type table<integer, string>

local function layer(pos, size) return ("%s %s/%s no-repeat"):format(LINE, pos, size) end

-- Light box-drawing characters as {left, right, up, down}.
local boxes = {
  [0x2500] = { 1, 1, 0, 0 }, -- ─
  [0x2502] = { 0, 0, 1, 1 }, -- │
  [0x250c] = { 0, 1, 0, 1 }, -- ┌
  [0x2510] = { 1, 0, 0, 1 }, -- ┐
  [0x2514] = { 0, 1, 1, 0 }, -- └
  [0x2518] = { 1, 0, 1, 0 }, -- ┘
  [0x251c] = { 0, 1, 1, 1 }, -- ├
  [0x2524] = { 1, 0, 1, 1 }, -- ┤
  [0x252c] = { 1, 1, 0, 1 }, -- ┬
  [0x2534] = { 1, 1, 1, 0 }, -- ┴
  [0x253c] = { 1, 1, 1, 1 }, -- ┼
}

-- Rounded corners: arc box position and border sides.
local arcs = {
  [0x256d] = { "left:4px;top:9.5px", "border-top:1px solid;border-left:1px solid", "6px 0 0 0" }, -- ╭
  [0x256e] = { "left:0;top:9.5px", "border-top:1px solid;border-right:1px solid", "0 6px 0 0" }, -- ╮
  [0x2570] = { "left:4px;top:0", "border-bottom:1px solid;border-left:1px solid", "0 0 0 6px" }, -- ╰
  [0x256f] = { "left:0;top:0", "border-bottom:1px solid;border-right:1px solid", "0 0 6px 0" }, -- ╯
}

local function box_css(l, r, u, d)
  local layers = {}
  if l == 1 and r == 1 then
    layers[#layers + 1] = layer("0 9.5px", "100% 1px")
  else
    if l == 1 then layers[#layers + 1] = layer("0 9.5px", "5px 1px") end
    if r == 1 then layers[#layers + 1] = layer("4px 9.5px", "5px 1px") end
  end
  if u == 1 and d == 1 then
    layers[#layers + 1] = layer("4px 0", "1px 100%")
  else
    if u == 1 then layers[#layers + 1] = layer("4px 0", "1px 10.5px") end
    if d == 1 then layers[#layers + 1] = layer("4px 9.5px", "1px 10.5px") end
  end
  return "background:" .. table.concat(layers, ",")
end

local function drawn_css(cp)
  if boxes[cp] then return box_css(unpack(boxes[cp])) end
  if cp == 0x2580 then return "background:" .. layer("0 0", "100% 50%") end
  if cp == 0x2590 then return "background:" .. layer("100% 0", "50% 100%") end
  if cp == 0x2594 then return "background:" .. layer("0 0", "100% 12.5%") end
  if cp == 0x2595 then return "background:" .. layer("100% 0", "12.5% 100%") end
  if cp >= 0x2581 and cp <= 0x2588 then -- lower n/8 blocks
    return "background:" .. layer("0 100%", ("100%% %s%%"):format((cp - 0x2580) * 12.5))
  end
  if cp >= 0x2589 and cp <= 0x258f then -- left blocks, 7/8 down to 1/8
    return "background:" .. layer("0 0", ("%s%% 100%%"):format((0x2590 - cp) * 12.5))
  end
end

local function cell_html(text, width)
  local cp = vim.fn.char2nr(text)
  if #text == 1 and cp >= 32 and cp < 127 then return esc(text) end
  if text == " " or text == "" then return " " end
  if drawn[cp] == nil then
    local css = drawn_css(cp)
    drawn[cp] = css or false
  end
  if drawn[cp] then return ('<s class="d%x"></s>'):format(cp) end
  if arcs[cp] then return ('<s class="a%x"></s>'):format(cp) end
  return ("<b%s>%s</b>"):format(width == 2 and ' class="w"' or "", esc(text))
end

local body = {}
for r = 1, grid.h do
  local runs, cur = {}, nil
  local c = 1
  while c <= grid.w do
    local text, hl = grid.txt[r][c], grid.hl[r][c]
    local width = 1
    if c < grid.w and grid.txt[r][c + 1] == "" then width = 2 end
    if text == "" then width = 0 end
    if not cur or cur.hl ~= hl then
      cur = { hl = hl, w = 0, parts = {} }
      runs[#runs + 1] = cur
    end
    cur.w = cur.w + math.max(width, 1)
    if text ~= "" then cur.parts[#cur.parts + 1] = cell_html(text, width) end
    c = c + 1
  end
  local line = {}
  for _, run in ipairs(runs) do
    local s = resolve(run.hl)
    line[#line + 1] = ('<span style="width:%dpx;%s">%s</span>'):format(
      run.w * CELL_W,
      css_of(s),
      table.concat(run.parts)
    )
  end
  body[#body + 1] = "<div>" .. table.concat(line) .. "</div>"
end

-- CSS for the drawn characters.
local extra = {}
local cps = vim.tbl_keys(drawn)
table.sort(cps)
for _, cp in ipairs(cps) do
  if drawn[cp] then extra[#extra + 1] = (".d%x{%s}"):format(cp, drawn[cp]) end
end
local arc_cps = vim.tbl_keys(arcs)
table.sort(arc_cps)
for _, cp in ipairs(arc_cps) do
  local a = arcs[cp]
  extra[#extra + 1] = (".a%x::before{content:'';position:absolute;%s;width:5px;height:10.5px;box-sizing:border-box;%s;border-radius:%s}"):format(
    cp,
    a[1],
    a[2],
    a[3]
  )
end

local win_w, win_h = grid.w * CELL_W + 2 * PAD, grid.h * CELL_H + 2 * PAD
local shell_bg = "#e6e8ec"
local html = ([[<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html,body{margin:0;padding:0;background:%s}
body{width:%dpx;height:%dpx;display:flex;align-items:center;justify-content:center}
.win{box-sizing:border-box;width:%dpx;height:%dpx;padding:%dpx;background:%s;border-radius:12px;
  box-shadow:0 0 0 1px rgba(0,0,0,.10),0 8px 24px rgba(20,24,32,.26),0 2px 6px rgba(20,24,32,.16);overflow:hidden}
.g{font-family:"JetBrainsMono Nerd Font Mono","JetBrainsMono Nerd Font","JetBrains Mono",monospace;
  font-size:15px;line-height:%dpx;white-space:pre;font-variant-ligatures:none;font-feature-settings:"liga" 0,"calt" 0;
  font-kerning:none;color:%s}
.g div{height:%dpx;white-space:pre;overflow:visible;font-size:0}
.g span{display:inline-block;height:%dpx;vertical-align:top;overflow:visible;font-size:15px;white-space:pre}
.g b,.g s{display:inline-block;position:relative;width:%dpx;height:%dpx;vertical-align:top;text-align:center;
  font-weight:inherit;text-decoration:inherit;overflow:visible}
.g b.w{width:%dpx}
.g b{font-size:15px}
.g s{text-decoration:none}
%s
</style></head><body><div class="win"><div class="g">
%s
</div></div></body></html>
]]):format(
  shell_bg,
  win_w + 2 * margin,
  win_h + 2 * margin,
  win_w,
  win_h,
  PAD,
  hex(defaults.bg),
  CELL_H,
  hex(defaults.fg),
  CELL_H,
  CELL_H,
  CELL_W,
  CELL_H,
  CELL_W * 2,
  table.concat(extra, "\n"),
  table.concat(body)
)

vim.fn.writefile(vim.split(html, "\n"), out)
vim.fn.writefile({ ("%d %d"):format(win_w + 2 * margin, win_h + 2 * margin) }, out .. ".size")

pcall(request, "nvim_command", { "qa!" })
stdin:close()
stdout:close()
vim.wait(2000, function() return exited end, 10)
os.exit(0)
