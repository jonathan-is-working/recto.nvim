--- Window and buffer options that turn a note into a page.
local M = {}

local warned = {}

--- A normal buffer of one of the page filetypes.
---@param buf integer
---@param filetypes string[]
---@return boolean
function M.is_page(buf, filetypes)
  return vim.api.nvim_buf_is_valid(buf)
    and vim.bo[buf].buftype == ""
    and vim.tbl_contains(filetypes, vim.bo[buf].filetype)
end

--- A window that is not floating.
---@param win integer
---@return boolean
function M.is_normal_window(win)
  return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_config(win).relative == ""
end

--- A heading border on line 1 is a virtual line above the buffer, shown only
--- with 'topfill': scroll it into view when the window is at the top.
---@param win integer
function M.show_top_border(win)
  if not vim.api.nvim_win_is_valid(win) then return end
  vim.api.nvim_win_call(win, function()
    local view = vim.fn.winsaveview()
    if view.topline == 1 then
      view.topfill = 1
      vim.fn.winrestview(view)
    end
  end)
end

--- Set the page options on the current window and its buffer.
---@param options table<string, any>
function M.apply(options)
  for name, value in pairs(options) do
    local ok, err = pcall(function() vim.opt_local[name] = value end)
    if not ok and not warned[name] then
      warned[name] = true
      vim.notify(("recto: cannot set page option %q: %s"):format(name, err), vim.log.levels.WARN)
    end
  end
  local win = vim.api.nvim_get_current_win()
  vim.schedule(function() M.show_top_border(win) end)
end

return M
