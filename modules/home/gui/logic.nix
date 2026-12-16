{
  lib,
  config,
  pkgs,
  ...
}:
{
  config = lib.mkIf config.j.gui.logic.enable {
    home.packages = with pkgs; [
      saleae-logic-2
    ];

    # Served by Logic itself, so it's only reachable while the app is running with
    # Settings > Automation > MCP Server turned on.
    programs.claude-code.mcpServers.logic2 = {
      type = "http";
      url = "http://127.0.0.1:10530";
    };
  };
}
