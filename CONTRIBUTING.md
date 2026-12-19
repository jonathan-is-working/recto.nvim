# Contributing to recto.nvim

Issues and pull requests are welcome. Keep changes small and focused.

## Local setup

```sh
mise install        # StyLua and Selene, pinned in mise.toml
make deps           # fetch the test dependencies
make test           # run the tests
make lint           # lint the code
make fmt            # format the code
make screenshots    # regenerate assets/ with headless chromium
```

Run `make fmt`, `make lint` and `make test` before opening a pull request.
The tests pin render-markdown.nvim v8.15.0 and no-neck-pain.nvim v3.0.8 in
the `Makefile`.

## Module map

| Module | Owns |
| :--- | :--- |
| `lua/recto/init.lua` | Public API: `setup`, `set_style`, `get_style`, `pick_style`, `toggle_center`, `refresh`, `get_palette`, `is_setup` |
| `lua/recto/config.lua` | Options, defaults and validation |
| `lua/recto/palette.lua` | Colours: derived from highlight groups, then overridden by the `palette` option |
| `lua/recto/styles.lua` | The four heading styles, and the remembered choice in `stdpath("state")/recto/style` |
| `lua/recto/render.lua` | The render-markdown preset and the highlight groups |
| `lua/recto/page.lua` | Window and buffer options of a page |
| `lua/recto/center.lua` | The no-neck-pain follow logic |
| `lua/recto/menu.lua` | The heading style picker |
| `lua/recto/health.lua` | `:checkhealth recto` |
| `plugin/recto.lua` | The `:Recto` command |

## Invariants

- `page.lua` sets local options only (`vim.opt_local`), never global options.
- recto owns the render-markdown and no-neck-pain setup. It calls both
  `setup()` functions itself, and `center.no_neck_pain = false` is the opt-out
  for no-neck-pain.
- recto re-applies its highlight groups on `ColorScheme`.
- `render.lua` touches render-markdown's internal `core.colors` cache only
  inside `pcall` guards. Re-check it whenever the pinned render-markdown
  version changes.
- no-neck-pain is optional. Without it, recto must keep working with no
  centering.
- Floats, special buffers and ignored filetypes never change the centering.

## Bug reports

Open an issue with:

- your Neovim version (`nvim --version`);
- the output of `:checkhealth recto`;
- a minimal reproduction using `tests/minimal_init.lua`.

## License

By contributing, you agree that your contributions are licensed under the project's terms (MIT OR Apache-2.0).
