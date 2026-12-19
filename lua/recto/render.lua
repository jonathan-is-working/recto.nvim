--- The render-markdown.nvim preset and the highlight groups it draws with.
local styles = require("recto.styles")

local M = {}

--- recto's render-markdown options for a heading style.
---@param style string
---@param filetypes string[]
---@return table
function M.preset(style, filetypes)
  local heading, indent = styles.options(style)
  return {
    file_types = filetypes,
    render_modes = true,
    sign = { enabled = false },
    heading = heading,
    indent = indent,
    paragraph = { left_margin = 0 },
    bullet = {
      icons = { "•", "◦", "▪", "‣" },
      highlight = "RenderMarkdownBullet",
    },
    checkbox = {
      unchecked = { icon = "☐ ", highlight = "RenderMarkdownUnchecked" },
      checked = {
        icon = "✓ ",
        highlight = "RenderMarkdownChecked",
        scope_highlight = "@markup.strikethrough",
      },
      custom = {
        todo = { raw = "[-]", rendered = "◐ ", highlight = "RenderMarkdownTodo" },
      },
    },
    code = {
      enabled = true,
      sign = false,
      style = "full",
      position = "right",
      language_pad = 1,
      width = "full",
      min_width = 60,
      left_pad = 2,
      right_pad = 2,
      border = "thin",
      above = "▁",
      below = "▔",
      highlight = "RenderMarkdownCode",
      highlight_border = "RenderMarkdownCodeBorder",
      highlight_inline = "RenderMarkdownCodeInline",
    },
    quote = { icon = "▎", repeat_linebreak = true },
    dash = { icon = "─", width = "full", highlight = "RenderMarkdownDash" },
    pipe_table = { preset = "round", style = "full" },
    link = {
      hyperlink = "↗ ",
      image = "▣ ",
      email = "@ ",
      wiki = { icon = "↔ ", highlight = "RenderMarkdownWikiLink" },
    },
    -- HTML comments are notes to self: hidden while reading.
    html = { comment = { conceal = true } },
    win_options = {
      conceallevel = { default = vim.o.conceallevel, rendered = 3 },
    },
  }
end

--- (Re)configure render-markdown with the preset of `style` and the user's
--- `render_markdown` options on top.
---@param style string
---@param options recto.Config
---@return boolean ok false when render-markdown is not installed
function M.setup(style, options)
  local ok, rm = pcall(require, "render-markdown")
  if not ok then return false end
  local opts =
    vim.tbl_deep_extend("force", M.preset(style, options.filetypes), options.render_markdown or {})
  rm.setup(opts)
  return true
end

--- render-markdown draws heading borders with a group it derives from the
--- heading band. The lines of some styles need another colour than the band,
--- so set that derived group directly and keep render-markdown from
--- recomputing it (also after its own ColorScheme reload).
---@param rule string?
---@param bg string
local function heading_rules(rule, bg)
  local name = "RenderMarkdown_RenderMarkdownH1Bg_bg_as_fg"
  local function apply()
    vim.api.nvim_set_hl(0, name, { fg = rule or bg })
    local ok, colors = pcall(require, "render-markdown.core.colors")
    if ok and type(colors.cache) == "table" and type(colors.cache.bg_as_fg) == "table" then
      colors.cache.bg_as_fg[name] = { hl = "RenderMarkdownH1Bg", visible = true }
    end
  end
  apply()
  vim.schedule(apply)
end

--- Define the highlight groups of a page.
---@param p recto.Palette
---@param style string
function M.highlights(p, style)
  local function set(name, value) vim.api.nvim_set_hl(0, name, value) end
  local heads, rule = styles.highlights(style, p)
  for i = 1, 6 do
    set("RenderMarkdownH" .. i, heads[i].fg)
    set("RenderMarkdownH" .. i .. "Bg", heads[i].bg)
    set("@markup.heading." .. i .. ".markdown", heads[i].fg)
  end
  heading_rules(rule, p.bg)

  set("RenderMarkdownCode", { bg = p.panel })
  set("RenderMarkdownCodeBorder", { bg = p.panel, fg = p.line })
  set("RenderMarkdownCodeInline", { bg = p.panel, fg = p.code })
  set("RenderMarkdownBullet", { fg = p.accent })
  set("RenderMarkdownUnchecked", { fg = p.muted })
  set("RenderMarkdownChecked", { fg = p.done })
  set("RenderMarkdownTodo", { fg = p.todo })
  set("RenderMarkdownLink", { fg = p.accent })
  set("RenderMarkdownWikiLink", { fg = p.accent })
  set("RenderMarkdownLinkTitle", { fg = p.accent })
  set("@markup.link.label.markdown_inline", { fg = p.accent })
  set("@markup.link.url.markdown_inline", { fg = p.faint, italic = true })
  set("@markup.strong.markdown_inline", { fg = p.fg, bold = true })
  set("@markup.italic.markdown_inline", { fg = p.italic, italic = true })
  set("@markup.quote.markdown", { fg = p.muted, italic = true })
  for i = 1, 6 do
    set("RenderMarkdownQuote" .. i, { fg = p.line })
  end
  set("RenderMarkdownDash", { fg = p.line })
  set("RenderMarkdownIndent", { fg = p.panel })
  set("RenderMarkdownTableHead", { fg = p.accent })
  set("RenderMarkdownTableRow", { fg = p.line })
  set("RenderMarkdownTableFill", { fg = p.line })
  set("RenderMarkdownSign", { fg = p.faint })
end

--- Draw every loaded page again.
---@param filetypes string[]
function M.redraw(filetypes)
  local ok, rm = pcall(require, "render-markdown")
  if not ok then return end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.tbl_contains(filetypes, vim.bo[buf].filetype) then
      pcall(rm.render, { buf = buf })
    end
  end
end

return M
