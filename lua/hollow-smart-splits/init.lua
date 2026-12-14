local directions = require("hollow-smart-splits.directions")
local hollow = require("hollow")
local M = {}

---@alias HollowSmartSplitsDirection "left"|"down"|"up"|"right"
---@alias HollowSmartSplitsOperation "focus"|"resize"

---@class HollowSmartSplitsMapping
---@field type HollowSmartSplitsOperation
---@field direction HollowSmartSplitsDirection
---@field vim_key string

---@class HollowSmartSplitsOpts
---@field resize_amount? number Fraction of the split to move per resize.
---@field keys? table<string, HollowSmartSplitsMapping> Replaces the default bindings.

local function default_keys()
  local keys = {}
  for direction, motion in pairs(directions) do
    local arrow = direction:sub(1, 1):upper() .. direction:sub(2)
    for _, key in ipairs({ motion.key, arrow }) do
      keys["<C-" .. key .. ">"] = { type = "focus", direction = direction, vim_key = key }
      keys["<C-A-" .. key .. ">"] = { type = "resize", direction = direction, vim_key = key }
    end
  end
  return keys
end

local function is_neovim(pane)
  local command = (pane.foreground_process or ""):lower()
  local executable = command:match('^%s*"([^"]+)"')
    or command:match("^%s*'([^']+)'")
    or command:match("^%s*(%S+)")
  local process = executable and executable:match("[^/\\]+$")
  return process == "nvim" or process == "nvim.exe"
end

---@param opts? HollowSmartSplitsOpts
function M.setup(opts)
  opts = opts or {}
  local amount = opts.resize_amount or 0.05
  assert(type(amount) == "number" and amount > 0 and amount <= 1, "resize_amount must be in (0, 1]")

  local operations = {
    focus = function(direction)
      hollow.term.focus_pane(direction)
    end,
    resize = function(direction)
      local motion = directions[direction]
      hollow.term.resize_pane(motion.axis, motion.sign * amount)
    end,
  }

  for operation, perform in pairs(operations) do
    hollow.htp.on_emit("hollow-smart-splits:" .. operation, function(ctx)
      local active = hollow.term.current_pane()
      local direction = type(ctx.payload) == "table" and ctx.payload.direction
      if active and ctx.pane and ctx.pane.id == active.id and directions[direction] then
        perform(direction)
      end
    end)
  end

  for chord, mapping in pairs(opts.keys or default_keys()) do
    local perform = operations[mapping.type]
    assert(perform and directions[mapping.direction], "invalid smart-splits mapping for " .. chord)
    local prefix = mapping.type == "focus" and "<C-" or "<C-A-"
    local key = prefix .. mapping.vim_key .. ">"
    hollow.keymap.set(chord, function()
      local active = hollow.term.current_pane()
      if not active then
        return
      end
      if is_neovim(active) then
        hollow.term.send_key(key, active.id)
      else
        perform(mapping.direction)
      end
    end, { desc = mapping.type .. " " .. mapping.direction .. " pane" })
  end
end

return M
