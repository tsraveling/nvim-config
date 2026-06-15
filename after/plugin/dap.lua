local dap = require("dap")
dap.adapters.godot = {
  type = "server",
  host = "127.0.0.1",
  port = 6006,
}

dap.configurations.gdscript = {
  {
    type = "godot",
    request = "launch",
    name = "Launch scene",
    project = "${workspaceFolder}",
    -- launch_scene = true,
    port = 6007,
    debugServer = 6006
  },
}

-- Attach config — run TUI app in your own terminal pane, then F5 → pick PID.
dap.configurations.cpp = dap.configurations.cpp or {}
table.insert(dap.configurations.cpp, {
  name = "Attach to running process",
  type = "codelldb",
  request = "attach",
  pid = function()
    return require("dap.utils").pick_process()
  end,
})
dap.configurations.c = dap.configurations.cpp
