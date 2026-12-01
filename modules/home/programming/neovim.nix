{
  pkgs,
  lib,
  config,
  ...
}:
{
  options.j.programming.neovim = {
    enable = lib.mkEnableOption "Neovim (LazyVim)" // {
      default = config.j.programming.enable;
    };
  };

  config = lib.mkIf config.j.programming.neovim.enable {
    programs.neovim = {
      enable = true;
      withPython3 = false;
      withRuby = false;
      # Any generated init.lua would collide with the symlinked config dir below
      sideloadInitLua = true;
      # Appended to PATH, so a project's dev shell toolchain takes precedence
      extraPackages = with pkgs; [
        # lazy.nvim / LazyVim runtime deps
        git
        curl
        gcc
        tree-sitter
        ripgrep
        fd
        fzf
        lazygit
        # LSPs and formatters for the enabled extras
        lua-language-server
        stylua
        shfmt
        clang-tools
        rust-analyzer
        pyright
        ruff
        nil
        statix
        nixfmt
      ];
    };

    # Out-of-store so lazy.nvim can write lazy-lock.json back into the repo
    xdg.configFile.nvim.source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixcfg/dotfiles/nvim";
  };
}
