-- Mason's prebuilt binaries don't run on NixOS; LSPs, formatters and debug
-- adapters come from the PATH of the home-manager neovim wrapper instead.
return {
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },
  { "jay-babu/mason-nvim-dap.nvim", enabled = false },
  {
    "mfussenegger/nvim-dap",
    optional = true,
    opts = function()
      -- codelldb listens on IPv4 only, but "localhost" may resolve to ::1
      require("dap").adapters.codelldb = {
        type = "server",
        host = "127.0.0.1",
        port = "${port}",
        executable = { command = "codelldb", args = { "--port", "${port}" } },
      }
      -- codelldb sends no `thread` events, and nvim-dap only learns about threads from those or
      -- from a stop, so pausing a process that never stopped finds no thread to pause. Asking
      -- once while running yields a placeholder thread 0, which codelldb accepts for `pause`.
      require("dap").listeners.after.configurationDone["codelldb-threads"] = function(session)
        if session.config.type == "codelldb" then
          session:update_threads(function() end)
        end
      end
    end,
  },
}
