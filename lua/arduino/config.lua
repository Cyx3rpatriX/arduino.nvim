local M = {}

M.defaults = {
  cli = "arduino-cli",   -- path to arduino-cli
  fqbn = nil,            -- default board, e.g. "arduino:avr:uno"
  port = nil,            -- default port, e.g. "/dev/ttyACM0" or "COM3"
  baudrate = 9600,       -- serial monitor baud
  open_log = true,       -- pop the log window automatically
  qf_on_error = true,    -- open quickfix when compile errors are found
  glitch = true,         -- glitch flash on failed jobs
  glitch_ms = 450,       -- how long the glitch lasts
  sketchbook = nil,      -- where :ArduinoNew creates sketches (default "~/Arduino")
  colors = {
    primary = "#1f51ff", -- neon blue
    accent = "#00f0ff",  -- cyan
    ok = "#39ff14",      -- neon green
    err = "#ff2a6d",     -- neon pink/red
    -- bg = "#0a0a12",   -- optional popup background
  },
}

M.options = vim.deepcopy(M.defaults)

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

return M
