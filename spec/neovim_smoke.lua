vim.opt.runtimepath:prepend(vim.uv.cwd())
vim.opt.runtimepath:prepend(assert(arg[1], "pass the smart-splits.nvim checkout path"))
vim.env.HOLLOW_PANE_ID = nil
vim.env.HOLLOW_TRANSPORT = "osc"

local frames = {}
io.stderr = {
  write = function(_, prefix, json, suffix)
    assert(prefix == "\027]1337;Hollow;" and suffix == "\027\\")
    table.insert(frames, vim.json.decode(json))
    return true
  end,
  flush = function()
    return true
  end,
}

local splits = require("smart-splits")
splits.setup({ mux = { backend = "hollow-smart-splits.backend" } })
assert(require("smart-splits.backend").resolve().name == "Hollow")

vim.cmd("rightbelow vsplit")
local right = vim.api.nvim_get_current_win()
vim.cmd("wincmd h")
splits.move_cursor_right()
assert(vim.api.nvim_get_current_win() == right)
assert(#frames == 0, "a local window move should not send an HTP event")

splits.move_cursor_right()
assert(#frames == 1 and frames[1].name == "hollow-smart-splits:focus")
assert(frames[1].payload.direction == "right")

vim.cmd("only")
splits.resize_up()
assert(#frames == 2 and frames[2].name == "hollow-smart-splits:resize")
assert(frames[2].payload.direction == "up")
print("smart-splits.nvim: local move, edge move, and pane resize passed")
