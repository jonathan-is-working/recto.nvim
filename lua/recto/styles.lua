--- The four heading styles: render-markdown options, highlight groups, and
--- the remembered choice.
local palette = require("recto.palette")

local M = {}

M.names = { "book", "staircase", "outline", "minimal" }

M.labels = {
  book = "Book",
  staircase = "Staircase",
  outline = "Outline",
  minimal = "Minimal",
}

---@param name any
---@return boolean
function M.valid(name) return type(name) == "string" and M.labels[name] ~= nil end

local function levels(suffix)
  local groups = {}
  for i = 1, 6 do
    groups[i] = "RenderMarkdownH" .. i .. suffix
  end
  return groups
end

--- Outline numbers: 1, 1.1, 1.1.1 from the position of the section (leading
--- zeros dropped when a note starts at ## instead of #).
local function outline_number(ctx)
  local parts, started = {}, false
  for i = 1, ctx.level do
    local n = ctx.sections[i] or 0
    if n > 0 or started then
      started = true
      parts[#parts + 1] = tostring(n)
    end
  end
  return string.format("%-8s", table.concat(parts, "."))
end

--- render-markdown `heading` and `indent` options of a style.
---@param name string
---@return table heading, table indent
function M.options(name)
  local heading = {
    enabled = true,
    sign = false,
    -- inline: the #s are hidden and every level starts in the same column.
    position = "inline",
    icons = { "■ ", "▸ ", "◆ ", "● ", "· ", "· " },
    width = "full",
    left_pad = 0,
    right_pad = 2,
    min_width = 0,
    border = false,
    border_virtual = false,
    above = "▄",
    below = "▀",
    backgrounds = levels("Bg"),
    foregrounds = levels(""),
  }
  local indent = { enabled = false }
  if name == "book" then
    heading.icons = { "■ ", "▸ ", "◆ ", "· ", "· ", "· " }
    heading.border = { true, false }
    heading.left_pad = { 1, 0 }
  elseif name == "staircase" then
    heading.width = { "full", "block" }
    heading.left_pad = 1
    heading.right_pad = 3
    indent = {
      enabled = true,
      per_level = 2,
      skip_level = 1,
      skip_heading = false,
      icon = "",
    }
  elseif name == "outline" then
    heading.icons = outline_number
    heading.left_pad = 1
  else -- minimal
    heading.icons = { "", "", "◆ ", "· ", "· ", "· " }
    heading.border = { true, false }
    heading.above, heading.below = "─", "─"
  end
  return heading, indent
end

--- Highlight definitions of the six heading levels of a style, and the colour
--- of the lines drawn above and below H1 (nil when the style draws none).
---@param name string
---@param p recto.Palette
---@return { fg: table, bg: table }[] heads, string? rule
function M.highlights(name, p)
  local function tint(colour, amount) return palette.mix(colour, p.bg, amount) end
  local heads, rule = {}, nil
  for i = 1, 6 do
    local c = p.headings[i] or p.accent
    local fg, bg = { fg = c, bold = true }, { fg = c, bold = true }
    if name == "book" then -- H1 framed band, H2 underlined, H3 bold, H4+ quiet
      if i == 1 then
        bg.bg = tint(c, 0.22)
        rule = bg.bg
      elseif i == 2 then
        bg.underline, bg.sp = true, tint(c, 0.55)
      elseif i >= 4 then
        fg, bg = { fg = p.muted }, { fg = p.muted }
      end
    elseif name == "staircase" then -- deeper levels: narrower, further right
      if i == 1 then
        bg.bg = tint(c, 0.20)
      elseif i == 2 then
        bg.bg = tint(c, 0.12)
      end
    elseif name == "outline" then -- numbered like a table of contents
      if i == 1 then
        bg.bg = tint(c, 0.18)
      elseif i == 2 then
        bg.bg = tint(c, 0.07)
      end
    else -- minimal: H1 between two thin lines, H2 dotted underline
      if i == 1 then
        bg.bg = p.bg
        rule = tint(c, 0.6)
      elseif i == 2 then
        bg.underdotted, bg.sp = true, tint(c, 0.6)
      elseif i >= 4 then
        fg, bg = { fg = p.muted }, { fg = p.muted }
      end
    end
    heads[i] = { fg = fg, bg = bg }
  end
  return heads, rule
end

local function state_file() return vim.fs.joinpath(vim.fn.stdpath("state"), "recto", "style") end

--- The remembered style, if any.
---@return string?
function M.load()
  local f = io.open(state_file(), "r")
  if not f then return nil end
  local name = f:read("*l")
  f:close()
  if M.valid(name) then return name end
end

--- Remember a style for the next sessions.
---@param name string
function M.save(name)
  local file = state_file()
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  local f = io.open(file, "w")
  if not f then return end
  f:write(name .. "\n")
  f:close()
end

return M
