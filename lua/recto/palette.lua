--- Colours of a page: derived from the colorscheme, then overridden by the
--- user's `palette` option.
local M = {}

local HEX = "^#%x%x%x%x%x%x$"

--- Mix colour `a` into colour `b`: `amount` 1 gives `a`, 0 gives `b`.
---@param a string "#rrggbb"
---@param b string "#rrggbb"
---@param amount number 0..1
---@return string
function M.mix(a, b, amount)
  local function channel(hex, i) return tonumber(hex:sub(i, i + 1), 16) end
  local function blend(i)
    local x, y = channel(a, i), channel(b, i)
    return math.floor(y + (x - y) * amount + 0.5)
  end
  return string.format("#%02x%02x%02x", blend(2), blend(4), blend(6))
end

---@param name string
---@param attr "fg"|"bg"
---@return string?
local function get(name, attr)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
  if not ok or type(hl) ~= "table" or not hl[attr] then return nil end
  return string.format("#%06x", hl[attr])
end

--- First foreground colour defined among `names`.
---@param names string[]
---@return string?
local function fg_of(names)
  for _, name in ipairs(names) do
    local colour = get(name, "fg")
    if colour then return colour end
  end
end

---@class recto.Palette
---@field bg string page background
---@field fg string body text
---@field panel string code block background
---@field line string rules, table borders, quote bars
---@field muted string quotes, unchecked boxes, minor headings
---@field faint string link targets
---@field accent string bullets, links, table headers
---@field headings string[] colours of H1 to H6
---@field done string checked boxes
---@field todo string in-progress boxes
---@field italic string emphasis
---@field code string inline code

--- Palette derived from the current colorscheme.
---@return recto.Palette
function M.from_colorscheme()
  local light = vim.o.background == "light"
  local bg = get("Normal", "bg") or (light and "#ffffff" or "#000000")
  local fg = get("Normal", "fg") or (light and "#1f1f1f" or "#d0d0d0")
  local muted = fg_of({ "Comment" }) or M.mix(fg, bg, 0.7)
  local accent = fg_of({ "Statement", "Keyword", "Function" }) or fg
  return {
    bg = bg,
    fg = fg,
    panel = M.mix(fg, bg, 0.07),
    line = M.mix(fg, bg, 0.25),
    muted = muted,
    faint = M.mix(fg, bg, 0.45),
    accent = accent,
    headings = {
      accent,
      fg_of({ "Special", "Constant" }) or accent,
      fg_of({ "String" }) or accent,
      fg_of({ "Type", "DiagnosticWarn" }) or accent,
      fg_of({ "Function", "Identifier" }) or accent,
      muted,
    },
    done = fg_of({ "DiagnosticOk", "String" }) or accent,
    todo = fg_of({ "DiagnosticWarn", "WarningMsg" }) or accent,
    italic = fg_of({ "Special", "Constant" }) or fg,
    code = fg_of({ "Constant", "Number", "String" }) or fg,
  }
end

local warned = {}

--- Warn once per distinct message: `:colorscheme` rebuilds the palette often.
---@param msg string
local function warn_once(msg)
  if warned[msg] then return end
  warned[msg] = true
  vim.notify(msg, vim.log.levels.WARN)
end

--- Drop values that are not "#rrggbb" colours, with a warning.
---@param user table
---@return table
local function valid_colours(user)
  local bad = {}
  local function check(t, prefix)
    for key, value in pairs(t) do
      local name = prefix .. tostring(key)
      if type(value) == "table" then
        check(value, name .. ".")
      elseif type(value) ~= "string" or not value:match(HEX) then
        bad[#bad + 1] = name
        t[key] = nil
      end
    end
  end
  user = vim.deepcopy(user)
  check(user, "")
  if #bad > 0 then
    table.sort(bad)
    warn_once(
      "recto: palette colours must be '#rrggbb' strings, ignoring " .. table.concat(bad, ", ")
    )
  end
  return user
end

--- Palette for the `palette` option: nil, a table or a function returning one.
---@param spec table|fun(): table|nil
---@return recto.Palette
function M.resolve(spec)
  local palette = M.from_colorscheme()
  local user = spec
  if type(spec) == "function" then
    local ok, result = pcall(spec)
    if ok and type(result) == "table" then
      user = result
    else
      warn_once("recto: the palette function failed: " .. tostring(result))
      user = nil
    end
  end
  if type(user) == "table" then
    if user.headings ~= nil and type(user.headings) ~= "table" then
      warn_once("recto: palette `headings` must be a list of colours")
      user = vim.deepcopy(user)
      user.headings = nil
    end
    user = valid_colours(user)
    -- Lists are replaced by tbl_deep_extend: merge the headings by index.
    local headings = vim.deepcopy(palette.headings)
    for i, colour in pairs(user.headings or {}) do
      headings[i] = colour
    end
    palette = vim.tbl_deep_extend("force", palette, user)
    palette.headings = headings
  end
  return palette
end

return M
