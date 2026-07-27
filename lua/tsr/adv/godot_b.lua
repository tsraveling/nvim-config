-- :GodotB — repoint LSP/DAP at the alternate Godot ports (gd_b in .zshrc).
-- Persists for the whole session: overwrites the gdscript LSP config so newly
-- opened .gd buffers connect to the B ports instead of resetting to 6005.

local B = { lsp = 6035, dap = 6036, dbg = 6037 }

local capabilities = require('cmp_nvim_lsp').default_capabilities()

local function apply()
  -- LSP: overwrite config so every future gdscript buffer uses the B port.
  vim.lsp.config('gdscript', {
    name = "godot",
    cmd = vim.lsp.rpc.connect("127.0.0.1", B.lsp),
    capabilities = capabilities,
    on_attach = function(client, bufnr)
      vim.notify(
        string.format("Godot LSP connected successfully (client: %s)", client.name),
        vim.log.levels.INFO,
        { title = "LSP" }
      )
    end,
  })

  -- Restart any live gdscript clients so open buffers reconnect to B port.
  for _, client in ipairs(vim.lsp.get_clients({ name = "godot" })) do
    client:stop()
  end
  vim.defer_fn(function()
    vim.lsp.enable('gdscript', false)
    vim.lsp.enable('gdscript')
  end, 200)

  -- DAP: repoint adapter + gdscript launch config.
  local ok, dap = pcall(require, "dap")
  if ok then
    dap.adapters.godot = { type = "server", host = "127.0.0.1", port = B.dap }
    dap.configurations.gdscript = {
      {
        type = "godot",
        request = "launch",
        name = "Launch scene",
        project = "${workspaceFolder}",
        port = B.dbg,
        debugServer = B.dap,
      },
    }
  end

  vim.notify(
    string.format("Godot repointed to B ports: lsp=%d dap=%d dbg=%d", B.lsp, B.dap, B.dbg),
    vim.log.levels.INFO,
    { title = "GodotB" }
  )
end

vim.api.nvim_create_user_command("GodotB", apply, { desc = "Repoint Godot LSP/DAP to alternate (B) ports" })
