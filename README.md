# Hollow smart-splits

Move between Neovim windows and Hollow panes with the same keys.
Hollow forwards navigation and resize keys to the focused Neovim pane.
At a Neovim window edge, [smart-splits.nvim] can hand the move back to Hollow.
When a window fills the resize axis, smart-splits.nvim resizes the Hollow pane.

## Install in Hollow

Requires [Hollow] v0.4.2+, Neovim 0.11+, and smart-splits.nvim v3.0.0.

Add it to the `plugins` list in your Hollow `init.lua` and reload the config:

```lua
local hollow = require("hollow")

hollow.plugins.setup({
  plugins = {
    { "sudo-tee/hollow-smart-splits", opts = { resize_amount = 0.05 } },
  },
})
```

Move focus with `Ctrl+h/j/k/l` or `Ctrl+Arrow`.
Move the split divider with `Ctrl+Alt+h/j/k/l` or `Ctrl+Alt+Arrow`.
Use `resize_amount` to set the fraction the Hollow divider moves per keypress.
Pass `keys` to replace the defaults with mappings keyed by Hollow chords:

```lua
keys = {
  ["<C-h>"] = { type = "focus", direction = "left", vim_key = "h" },
}
```

## Install in Neovim

Install `sudo-tee/hollow-smart-splits` with your Neovim plugin manager,
including on any WSL or remote hosts where you run Neovim.
If you manage Neovim plugins manually, clone the repo and add it to `runtimepath`:

```lua
vim.opt.rtp:prepend(vim.fn.expand("~/hollow-smart-splits"))
```

Install `mrjones2014/smart-splits.nvim`.
Once both repositories are on `runtimepath`, configure the backend:

```lua
local splits = require("smart-splits")
splits.setup({
  mux = {
    backend = "hollow-smart-splits.backend",
    warn_if_unusable = false,
  },
})

for direction, keys in pairs({
  left = { "h", "Left" },
  down = { "j", "Down" },
  up = { "k", "Up" },
  right = { "l", "Right" },
}) do
  for _, key in ipairs(keys) do
    vim.keymap.set("n", "<C-" .. key .. ">", splits["move_cursor_" .. direction])
    vim.keymap.set("n", "<C-M-" .. key .. ">", splits["resize_" .. direction])
  end
end
```

The backend detects ordinary panes via `HOLLOW_PANE_ID`.
It detects persistent panes via `HOLLOW_TRANSPORT=osc`.
Run `:checkhealth smart-splits` inside Hollow to check backend selection.
Keep Hollow's shell integration enabled so it can recognize `nvim` commands.
The backend sends the requested direction through the pane's terminal via HTP.
Hollow uses `resize_amount` independently of Neovim's cell-based resize amount.

## Test

Run `busted --lua=luajit` from the repository root.
To verify against smart-splits.nvim itself, run:

```sh
nvim --headless -u NONE -l spec/neovim_smoke.lua /path/to/smart-splits.nvim
```

For LuaLS completions, copy `types/hollow.lua` from your Hollow version into `types/`.

[Hollow]: https://github.com/sudo-tee/hollow
[smart-splits.nvim]: https://github.com/mrjones2014/smart-splits.nvim
