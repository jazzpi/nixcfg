{
  config,
  pkgs,
  lib,
  paths,
  ...
}:
with lib;
let
  kicad-mcp-pro = pkgs.callPackage "${paths.store.pkgs}/kicad-mcp-pro" { };
in
{
  options.j.kicad = {
    enable = mkEnableOption "KiCad" // {
      default = false;
    };
  };

  config = mkIf config.j.kicad.enable {
    home.packages = [ pkgs.kicad ];

    programs.claude-code = mkIf config.j.programming.llm.enable {
      mcpServers.kicad = {
        type = "stdio";
        command = getExe kicad-mcp-pro;
        args = [
          "--transport"
          "stdio"
        ];
        env = {
          KICAD_MCP_TRANSPORT = "stdio";
          KICAD_MCP_PROFILE = "full";
          KICAD_MCP_OPERATING_MODE = "readonly";
        };
      };

      # The skills `kicad-mcp-pro quickstart` would copy into ~/.claude/skills. Reading the
      # skill list at eval time is IFD, but it only builds the small skills derivation.
      skills = mapAttrs (name: _: "${kicad-mcp-pro.skills}/${name}") (
        filterAttrs (_: type: type == "directory") (builtins.readDir kicad-mcp-pro.skills)
      );
    };
  };
}
