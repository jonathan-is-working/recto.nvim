--- recto.nvim: Markdown notes read like a page, centered and styled.
local config = require("recto.config")
local palette = require("recto.palette")
local styles = require("recto.styles")
local render = require("recto.render")
local page = require("recto.page")
local center = require("recto.center")

local M = {}

local state = {
  ready = false,
  style = "book",
  ---@type recto.Palette?
  palette = nil,
}

local function apply_colours()
  state.palette = palette.resolve(config.options.palette)
  render.highlights(state.palette, state.style)
end

--- Page options and centering for a buffer shown in the current window.
---@param buf integer
local function on_enter(buf)
  local options = config.options
  local win = vim.api.nvim_get_current_win()
  if
    vim.api.nvim_win_get_buf(win) == buf
    and page.is_normal_window(win)
    and page.is_page(buf, options.filetypes)
  then
    page.apply(options.page)
  end
end

---@param opts? recto.Config
function M.setup(opts)
  local options = config.set(opts)
  local style = options.remember_style and styles.load() or options.style
  if not styles.valid(style) then
    vim.notify(
      ("recto: unknown style %q, using 'book' (styles: %s)"):format(
        tostring(style),
        table.concat(styles.names, ", ")
      ),
      vim.log.levels.WARN
    )
    style = "book"
  end
  state.style = style
  apply_colours()
  render.setup(style, options)
  center.setup(options)

  local group = vim.api.nvim_create_augroup("recto", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      apply_colours()
      render.redraw(config.options.filetypes)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter", "FileType" }, {
    group = group,
    callback = function(ev) on_enter(ev.buf) end,
  })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
    group = group,
    callback = function(ev)
      vim.schedule(function() center.follow(ev.buf, config.options) end)
    end,
  })
  state.ready = true

  -- recto may load after the first note opened (lazy-loading on a filetype).
  local buf = vim.api.nvim_get_current_buf()
  if page.is_page(buf, options.filetypes) then
    on_enter(buf)
    vim.schedule(function() center.follow(buf, config.options) end)
  end
end

local function ensure_setup()
  if not state.ready then M.setup(config.options) end
end

--- Whether setup() has run.
---@return boolean
function M.is_setup() return state.ready end

--- The current heading style.
---@return string
function M.get_style()
  ensure_setup()
  return state.style
end

--- Switch the heading style of every open page.
---@param name string "book", "staircase", "outline" or "minimal"
---@param opts? { save?: boolean } save = false previews the style without
---   remembering it or announcing it
---@return boolean ok
function M.set_style(name, opts)
  ensure_setup()
  local save = not (opts and opts.save == false)
  if not styles.valid(name) then
    vim.notify(
      ("recto: unknown style %q (styles: %s)"):format(
        tostring(name),
        table.concat(styles.names, ", ")
      ),
      vim.log.levels.WARN
    )
    return false
  end
  local changed = name ~= state.style
  state.style = name
  if save and config.options.remember_style then styles.save(name) end
  if changed then
    render.highlights(state.palette, name)
    render.setup(name, config.options)
    render.redraw(config.options.filetypes)
    vim.schedule(function()
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        if page.is_normal_window(win) and page.is_page(buf, config.options.filetypes) then
          page.show_top_border(win)
        end
      end
    end)
  end
  if save then
    vim.notify("Headings: " .. styles.labels[name], vim.log.levels.INFO, { title = "recto" })
  end
  return true
end

--- Open the heading style picker.
function M.pick_style()
  ensure_setup()
  require("recto.menu").open()
end

--- Turn the centering on or off.
function M.toggle_center()
  ensure_setup()
  center.toggle()
end

--- Read the palette again (after changing what a palette function returns)
--- and redraw the open pages.
function M.refresh()
  ensure_setup()
  apply_colours()
  render.redraw(config.options.filetypes)
end

--- The colours in use.
---@return recto.Palette
function M.get_palette()
  ensure_setup()
  return vim.deepcopy(state.palette)
end

return M
