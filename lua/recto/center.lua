--- Centering with no-neck-pain.nvim: on for pages, off for other files.
local page = require("recto.page")

local M = {}

---@type table?
local nnp = nil

--- Centering is on for the current tab. no-neck-pain registers each centered
--- tab in `state.tabs`, so the global `enabled` flag is not enough.
local function active()
  -- no-neck-pain keeps its state in a global table.
  -- selene: allow(global_usage)
  local global = rawget(_G, "NoNeckPain")
  if type(global) ~= "table" or type(global.state) ~= "table" then return false end
  local tabs = global.state.tabs
  return global.state.enabled == true
    and type(tabs) == "table"
    and tabs[vim.api.nvim_get_current_tabpage()] ~= nil
end

--- no-neck-pain is installed and centering is enabled.
---@return boolean
function M.available() return nnp ~= nil end

--- Centering is currently on.
---@return boolean
function M.is_active() return active() end

---@param options recto.Config
function M.setup(options)
  nnp = nil
  if not options.center.enabled then return end
  local ok, mod = pcall(require, "no-neck-pain")
  if not ok then return end
  nnp = mod
  if options.center.no_neck_pain == false then return end
  local defaults = {
    width = options.center.width,
    minSideBufferWidth = 0,
    buffers = {
      scratchPad = { enabled = false },
      wo = {
        -- Plain margins: no separators, no ~ after the end of the buffer, and
        -- the page background even with colorschemes that dim inactive windows.
        fillchars = "eob: ,vert: ,horiz: ,verthoriz: ,vertleft: ,vertright: ",
        winhighlight = "NormalNC:Normal",
      },
    },
    autocmds = { skipEnteringNoNeckPainBuffer = true },
  }
  nnp.setup(vim.tbl_deep_extend("force", defaults, options.center.no_neck_pain or {}))
end

--- Follow the buffer shown in the current window: center a page, uncenter
--- other files. Floats, special buffers and ignored filetypes change nothing.
---@param buf integer
---@param options recto.Config
function M.follow(buf, options)
  if not nnp or not vim.api.nvim_buf_is_valid(buf) then return end
  local win = vim.api.nvim_get_current_win()
  if vim.api.nvim_win_get_buf(win) ~= buf or not page.is_normal_window(win) then return end
  if page.is_page(buf, options.filetypes) then
    if not active() then pcall(nnp.enable) end
    return
  end
  local ft = vim.bo[buf].filetype
  if
    vim.bo[buf].buftype == ""
    and ft ~= ""
    and ft ~= "no-neck-pain"
    and not vim.tbl_contains(options.center.ignore_filetypes, ft)
    and active()
  then
    pcall(nnp.disable)
  end
end

--- Turn the centering on or off by hand.
function M.toggle()
  if not nnp then
    vim.notify(
      "recto: centering needs no-neck-pain.nvim (and `center.enabled`)",
      vim.log.levels.WARN
    )
    return
  end
  pcall(nnp.toggle)
end

return M
