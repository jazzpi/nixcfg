-- Mason's prebuilt binaries don't run on NixOS; LSPs and formatters come from
-- the PATH of the home-manager neovim wrapper instead.
return {
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },
}
