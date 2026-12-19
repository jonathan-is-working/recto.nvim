<div align="center">

# 📖 recto.nvim

**Markdown notes that read like a page.**
_A centered, styled reading layout for Neovim, built on render-markdown.nvim and no-neck-pain.nvim_

[![CI](https://img.shields.io/github/actions/workflow/status/jonathan-is-working/recto.nvim/ci.yml?branch=main&style=for-the-badge&logo=githubactions&logoColor=white&label=CI)](https://github.com/jonathan-is-working/recto.nvim/actions/workflows/ci.yml)
[![Neovim](https://img.shields.io/badge/Neovim-0.10%2B-57A143?style=for-the-badge&logo=neovim&logoColor=white)](https://neovim.io)
[![Lua](https://img.shields.io/badge/Lua-2C2D72?style=for-the-badge&logo=lua&logoColor=white)](https://www.lua.org)
[![License](https://img.shields.io/badge/License-MIT%20%2F%20Apache--2.0-blue?style=for-the-badge)](#-license)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen?style=for-the-badge)](CONTRIBUTING.md)

<p align="center">
  <a href="#%EF%B8%8F-preview">Preview</a> •
  <a href="#-features">Features</a> •
  <a href="#-quick-start">Quick Start</a> •
  <a href="#%EF%B8%8F-configuration">Configuration</a> •
  <a href="#%EF%B8%8F-commands">Commands</a> •
  <a href="#-license">License</a>
</p>

</div>

---

## 🖼️ Preview

<div align="center">
  <img src="assets/preview-dark.png" width="820" alt="recto.nvim, dark colorscheme" />
  <br />
  <sub>Dark colorscheme</sub>
  <br /><br />
  <img src="assets/preview-light.png" width="820" alt="recto.nvim, light colorscheme" />
  <br />
  <sub>Light colorscheme</sub>
  <br /><br />
  <img src="assets/styles.png" width="820" alt="The four heading styles" />
  <br />
  <sub>Heading styles - Book, Staircase, Outline, Minimal</sub>
</div>

---

## ✨ Features

- **Page layout** - Markdown buffers drop line numbers and gutters, and wrap softly.
- **Centered text** - the note stays centered, and other files are left alone.
- **Clean styling** - headings, bullets, checkboxes, links, code panels, quotes and tables.
- **Four heading styles** - preview them live with `:Recto style`, and the choice is remembered.
- **Your colours** - they follow the colorscheme, and you can override any of them.

---

## 🚀 Quick Start

**Prerequisites:** Neovim 0.10+, [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim), and optionally [no-neck-pain.nvim](https://github.com/shortcuts/no-neck-pain.nvim) for centering.

```lua
{
  "jonathan-is-working/recto.nvim",
  ft = "markdown",
  cmd = "Recto",
  dependencies = {
    "MeanderingProgrammer/render-markdown.nvim",
    "shortcuts/no-neck-pain.nvim", -- optional: without it, no centering
  },
  keys = {
    { "<leader>mh", "<cmd>Recto style<cr>", desc = "Heading style" },
  },
  opts = {},
}
```

recto sets no keymaps. It calls `require("render-markdown").setup()` and `require("no-neck-pain").setup()` itself, so do not configure those two plugins separately.

---

## ⚙️ Configuration

Defaults:

```lua
{
  filetypes = { "markdown" },
  style = "book", -- "book", "staircase", "outline" or "minimal"
  remember_style = true, -- a style picked with :Recto style wins over `style`
  palette = nil, -- table or function, see below
  page = { -- set locally on the windows and buffers of pages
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
    enabled = true,
    width = 96, -- columns
    ignore_filetypes = { -- entering these leaves the centering as it is
      "neo-tree", "NvimTree", "alpha", "dashboard", "snacks_dashboard", "ministarter",
    },
    no_neck_pain = {}, -- options for no-neck-pain.nvim, or false
  },
  render_markdown = {}, -- options merged over recto's render-markdown preset
}
```

Colours come from the active colorscheme and follow `:colorscheme` changes. Override some of them with a table, or with a function that is called again after every colorscheme change:

```lua
palette = function()
  return { accent = "#d98c5f", headings = { "#d98c5f", "#c4a35a" } }
end
```

Keys are `bg fg panel line muted faint accent headings done todo italic code`; values are `#rrggbb` strings. Options for the two dependencies go through `render_markdown` and `center.no_neck_pain`. Set `center.no_neck_pain = false` to keep your own no-neck-pain setup. See `:help recto-options`.

---

## ⌨️ Commands

| Command | Description |
| :--- | :--- |
| `:Recto style` | Open the heading style picker: move to preview, `<CR>` to keep, `<Esc>` to cancel |
| `:Recto style {name}` | Set `book`, `staircase`, `outline` or `minimal` directly |
| `:Recto center` | Toggle the centering |
| `:Recto refresh` | Read the palette again and redraw open pages |
| `:checkhealth recto` | Check Neovim, dependencies and treesitter parsers |
| `make test` | Run the tests (development) |
| `make lint` | Run the linters (development) |
| `make fmt` | Format the code (development) |
| `make screenshots` | Regenerate `assets/` with headless chromium (development) |

---

## 🤝 Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for local checks and guidelines.

---

## 📜 License

Dual-licensed under [MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), at your option.
