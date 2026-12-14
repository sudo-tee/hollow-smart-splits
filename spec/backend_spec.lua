describe("Neovim smart-splits backend", function()
  local backend, env, encode, written
  local previous_vim, previous_stderr, previous_backend

  before_each(function()
    previous_vim = _G.vim
    previous_stderr = io.stderr
    previous_backend = package.loaded["hollow-smart-splits.backend"]
    env, written = {}, {}
    encode = spy.new(function()
      return "{}"
    end)
    _G.vim = {
      env = env,
      fn = {
        getpid = function()
          return 123
        end,
      },
      json = {
        encode = encode,
      },
    }
    io.stderr = {
      write = function(_, ...)
        table.insert(written, table.concat({ ... }))
        return true
      end,
      flush = function()
        return true
      end,
    }
    package.loaded["hollow-smart-splits.backend"] = nil
    backend = require("hollow-smart-splits.backend")
  end)

  after_each(function()
    _G.vim = previous_vim
    io.stderr = previous_stderr
    package.loaded["hollow-smart-splits.backend"] = previous_backend
  end)

  it("supports ordinary and persistent panes, and stays idle outside Hollow", function()
    env.HOLLOW_PANE_ID = ""
    assert.is_false(backend.detect())
    assert.is_false(backend.move("left"))
    assert.same({}, written)
    env.HOLLOW_PANE_ID = "7"
    assert.is_true(backend.detect())
    env.HOLLOW_PANE_ID = nil
    env.HOLLOW_TRANSPORT = "osc"
    assert.is_true(backend.detect())
  end)

  it("sends a uniquely identified event for each operation", function()
    env.HOLLOW_PANE_ID = "7"
    assert.is_true(backend.move("left"))
    assert.is_true(backend.resize("down"))
    assert.spy(encode).was.called_with({
      kind = "event",
      id = "123:1",
      name = "hollow-smart-splits:focus",
      payload = { direction = "left" },
    })
    assert.spy(encode).was.called_with({
      kind = "event",
      id = "123:2",
      name = "hollow-smart-splits:resize",
      payload = { direction = "down" },
    })
    assert.same({ "\027]1337;Hollow;{}\027\\", "\027]1337;Hollow;{}\027\\" }, written)
  end)

  it("declines invalid directions and failed writes", function()
    env.HOLLOW_PANE_ID = "7"
    assert.is_false(backend.resize("diagonal"))
    assert.same({}, written)
    io.stderr.write = function()
      return nil, "closed"
    end
    assert.is_false(backend.move("left"))
  end)
end)
