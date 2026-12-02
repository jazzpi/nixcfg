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
    end,
  },
}
