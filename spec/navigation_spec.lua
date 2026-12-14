describe("Hollow smart-splits plugin", function()
  local plugin, active, bindings, channels, calls
  local previous_hollow, previous_plugin

  before_each(function()
    previous_hollow = package.loaded.hollow
    previous_plugin = package.loaded["hollow-smart-splits"]
    active, bindings, channels, calls = { id = 7, foreground_process = "bash" }, {}, {}, {}
    package.loaded.hollow = {
      term = {
        current_pane = function()
          return active
        end,
        focus_pane = function(direction)
          table.insert(calls, { "focus", direction })
        end,
        resize_pane = function(axis, delta)
          table.insert(calls, { "resize", axis, delta })
        end,
        send_key = function(key, pane_id)
          table.insert(calls, { "send", key, pane_id })
        end,
      },
      keymap = {
        set = function(chord, handler)
          bindings[chord] = handler
        end,
      },
      htp = {
        on_emit = function(channel, handler)
          channels[channel] = handler
        end,
      },
    }
    package.loaded["hollow-smart-splits"] = nil
    plugin = require("hollow-smart-splits")
  end)

  after_each(function()
    package.loaded.hollow = previous_hollow
    package.loaded["hollow-smart-splits"] = previous_plugin
  end)

  it("moves native pane focus and resizes on the correct axis", function()
    plugin.setup()
    bindings["<C-h>"]()
    bindings["<C-A-Right>"]()
    bindings["<C-A-k>"]()
    assert.same(
      { { "focus", "left" }, { "resize", "vertical", 0.05 }, { "resize", "horizontal", -0.05 } },
      calls
    )
  end)

  it("passes the key through to the active Neovim pane", function()
    plugin.setup()
    active.foreground_process = "nvim -u NORC README.md"
    bindings["<C-Left>"]()
    active.foreground_process = [["C:\Program Files\Neovim\bin\NVIM.EXE" README.md]]
    bindings["<C-A-l>"]()
    assert.same({ { "send", "<C-Left>", 7 }, { "send", "<C-A-l>", 7 } }, calls)
  end)

  it("does not mistake a different command with an nvim path argument for Neovim", function()
    plugin.setup()
    active.foreground_process = "cat /usr/bin/nvim"
    bindings["<C-h>"]()
    assert.same({ { "focus", "left" } }, calls)
  end)

  it("accepts events from the active pane and shares resize settings with the adapter", function()
    plugin.setup({ resize_amount = 0.1, keys = {} })
    assert.same({}, bindings)
    channels["hollow-smart-splits:focus"]({ pane = active, payload = { direction = "up" } })
    channels["hollow-smart-splits:resize"]({ pane = active, payload = { direction = "left" } })
    assert.same({ { "focus", "up" }, { "resize", "vertical", -0.1 } }, calls)
  end)

  it("ignores stale and malformed HTP events", function()
    plugin.setup()
    local focus = channels["hollow-smart-splits:focus"]
    focus({ pane = { id = 8 }, payload = { direction = "left" } })
    focus({ payload = { direction = "left" } })
    focus({ pane = active, payload = { direction = "diagonal" } })
    focus({ pane = active })
    active = nil
    bindings["<C-h>"]()
    assert.same({}, calls)
  end)
end)
