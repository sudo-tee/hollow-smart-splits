local directions = require("hollow-smart-splits.directions")
local M = { name = "Hollow", protocol_version = "3.0.0" }
local sequence = 0

function M.detect()
  local pane_id = vim.env.HOLLOW_PANE_ID
  return (pane_id ~= nil and pane_id ~= "") or vim.env.HOLLOW_TRANSPORT == "osc"
end

local function emit(operation, direction)
  if not M.detect() or not directions[direction] then
    return false
  end

  sequence = sequence + 1
  local json = vim.json.encode({
    kind = "event",
    id = ("%d:%d"):format(vim.fn.getpid(), sequence),
    name = "hollow-smart-splits:" .. operation,
    payload = { direction = direction },
  })
  return not not (io.stderr:write("\027]1337;Hollow;", json, "\027\\") and io.stderr:flush())
end

function M.move(direction)
  return emit("focus", direction)
end

function M.resize(direction)
  return emit("resize", direction)
end

return M
