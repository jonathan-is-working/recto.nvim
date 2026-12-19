--- Options of recto.nvim and their defaults.
local M = {}

---@class recto.Config
M.defaults = {
  --- Filetypes shown as a page.
  filetypes = { "markdown" },
  --- Heading style: "book", "staircase", "outline" or "minimal".
  style = "book",
  --- Remember the style picked with `:Recto style` across sessions (it then
  --- wins over `style`).
  remember_style = true,
  --- Colours of the page. nil derives them from the colorscheme, a table
  --- overrides some of them, and a function returning such a table is called
  --- again after every colorscheme change.
  ---@type table|fun(): table|nil
  palette = nil,
  --- Options set locally on the windows and buffers of pages. `false` sets
  --- none of them.
  page = {
    number = false,
    relativenumber = false,
    signcolumn = "no",
    foldcolumn = "0",
    colorcolumn = "",
    wrap = true,
    linebreak = true,
    breakindent = true,
    spell = false,
    textwidth = 0,
    scrolloff = 6,
    fillchars = "eob: ,fold: ,vert: ",
  },
  center = {
    --- Center pages with no-neck-pain.nvim (skipped when it is not installed).
    enabled = true,
    --- Width of the page, in columns.
    width = 96,
    --- Entering a buffer of these filetypes leaves the centering as it is.
    ignore_filetypes = {
      "neo-tree",
      "NvimTree",
      "alpha",
      "dashboard",
      "snacks_dashboard",
      "ministarter",
    },
    --- Extra options for require("no-neck-pain").setup(), or false to leave
    --- no-neck-pain's setup to you.
    ---@type table|false
    no_neck_pain = {},
  },
  --- Options merged over recto's render-markdown.nvim preset.
  render_markdown = {},
}

---@type recto.Config
M.options = vim.deepcopy(M.defaults)

local function warn(msg) vim.notify("recto: " .. msg, vim.log.levels.WARN) end

--- Merge user options over the defaults. Lists replace the default list.
---@param opts? table
---@return recto.Config
function M.set(opts)
  opts = opts or {}
  if type(opts) ~= "table" then
    warn("setup() expects a table, got " .. type(opts))
    opts = {}
  end
  opts = vim.deepcopy(opts)
  -- Boolean shorthands: `true` means the defaults, `false` turns a section off.
  if opts.center == true then
    opts.center = nil
  elseif opts.center == false then
    opts.center = { enabled = false }
  end
  local no_page = opts.page == false
  if opts.page == true or no_page then opts.page = nil end
  for _, key in ipairs({ "center", "page", "render_markdown" }) do
    if opts[key] ~= nil and type(opts[key]) ~= "table" then
      warn(("`%s` must be a table, using the defaults"):format(key))
      opts[key] = nil
    end
  end
  local o = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts)
  if no_page then o.page = {} end
  if opts.filetypes then o.filetypes = opts.filetypes end
  if opts.center and opts.center.ignore_filetypes then
    o.center.ignore_filetypes = opts.center.ignore_filetypes
  end

  local palette = o.palette
  if palette ~= nil and type(palette) ~= "table" and type(palette) ~= "function" then
    warn("`palette` must be a table or a function, ignoring it")
    o.palette = nil
  end
  if type(o.center.width) ~= "number" or o.center.width < 1 then
    warn("`center.width` must be a positive number, using 96")
    o.center.width = M.defaults.center.width
  end
  if type(o.filetypes) ~= "table" or #o.filetypes == 0 then
    warn("`filetypes` must be a non-empty list, using { 'markdown' }")
    o.filetypes = { "markdown" }
  end
  M.options = o
  return o
end

return M
