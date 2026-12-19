--- A small centered picker of the heading styles. Moving the cursor previews
--- a style live, <CR> keeps it, <Esc> or q goes back to the previous one.
local styles = require("recto.styles")

local M = {}

---@return integer win, integer buf
function M.open()
  local recto = require("recto")
  local order = styles.names
  local start = recto.get_style()

  local buf = vim.api.nvim_create_buf(false, true)
  local lines = {}
  for _, name in ipairs(order) do
    lines[#lines + 1] = "  " .. styles.labels[name]
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "recto_menu"

  local width = 20
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - #order) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    width = width,
    height = #order,
    style = "minimal",
    border = "rounded",
    title = " Headings ",
    title_pos = "center",
  })
  vim.wo[win].cursorline = true
  for i, name in ipairs(order) do
    if name == start then vim.api.nvim_win_set_cursor(win, { i, 0 }) end
  end

  local function selected()
    if not vim.api.nvim_win_is_valid(win) then return start end
    return order[vim.api.nvim_win_get_cursor(win)[1]] or start
  end

  local done = false
  local function close(keep)
    if done then return end
    done = true
    local pick = selected()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
    if keep then
      recto.set_style(pick)
    else
      recto.set_style(start, { save = false })
    end
  end

  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      if not done then recto.set_style(selected(), { save = false }) end
    end,
  })
  vim.api.nvim_create_autocmd("WinLeave", {
    buffer = buf,
    once = true,
    callback = function() close(false) end,
  })

  local function step(delta)
    local n = (vim.api.nvim_win_get_cursor(win)[1] - 1 + delta) % #order + 1
    vim.api.nvim_win_set_cursor(win, { n, 0 })
  end
  local function map(lhs, fn) vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true }) end
  map("<Tab>", function() step(1) end)
  map("<S-Tab>", function() step(-1) end)
  map("<CR>", function() close(true) end)
  map("<Esc>", function() close(false) end)
  map("q", function() close(false) end)
  return win, buf
end

return M
