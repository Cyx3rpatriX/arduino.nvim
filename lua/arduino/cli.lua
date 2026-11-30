-- Thin async wrapper around arduino-cli
local config = require("arduino.config")
local M = {}

function M.available()
  return vim.fn.executable(config.options.cli) == 1
end

--- Run arduino-cli asynchronously.
--- handlers: { on_stdout(str), on_stderr(str), on_exit(result) }
function M.run(args, handlers)
  handlers = handlers or {}
  local cmd = { config.options.cli }
  vim.list_extend(cmd, args)

  local function pipe(cb)
    if not cb then return nil end
    return function(_, data)
      if data then vim.schedule(function() cb(data) end) end
    end
  end

  return vim.system(cmd, {
    text = true,
    stdout = pipe(handlers.on_stdout),
    stderr = pipe(handlers.on_stderr),
  }, function(res)
    vim.schedule(function()
      if handlers.on_exit then handlers.on_exit(res) end
    end)
  end)
end

--- Run a command with --format json and hand back the decoded table.
function M.json(args, cb)
  local full = vim.list_extend({}, args)
  vim.list_extend(full, { "--format", "json" })
  M.run(full, {
    on_exit = function(res)
      if res.code ~= 0 then
        return cb(nil, (res.stderr and res.stderr ~= "") and res.stderr or "arduino-cli failed")
      end
      local ok, data = pcall(vim.json.decode, res.stdout or "")
      if not ok then return cb(nil, "could not parse arduino-cli output") end
      cb(data)
    end,
  })
end

function M.list_ports(cb)
  M.json({ "board", "list" }, function(data, err)
    if err then return cb(nil, err) end
    -- newer CLI: { detected_ports = [...] }, older CLI: plain array
    local list = (data and data.detected_ports) or data or {}
    local ports = {}
    for _, p in ipairs(list) do
      local port = p.port or {}
      local board = (p.matching_boards and p.matching_boards[1]) or (p.boards and p.boards[1])
      if port.address then
        table.insert(ports, {
          address = port.address,
          label = port.protocol_label or port.label or "",
          board = board and board.name or nil,
          fqbn = board and board.fqbn or nil,
        })
      end
    end
    cb(ports)
  end)
end

function M.list_boards(cb)
  M.json({ "board", "listall" }, function(data, err)
    if err then return cb(nil, err) end
    local boards = (data and data.boards) or {}
    table.sort(boards, function(a, b) return (a.name or "") < (b.name or "") end)
    cb(boards)
  end)
end

return M
