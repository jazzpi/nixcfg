{
  lib,
  config,
  pkgs,
  inputs,
  paths,
  templateFile,
  ...
}:
with lib;
{
  options.j.programming.llm = {
    enable = mkEnableOption "LLM utilities";
    plugins = mkOption {
      type = types.listOf types.str;
      default = [
        "superpowers@claude-plugins-official"
      ] ++ lib.optional config.j.work.enable "atlassian@claude-plugins-official";
      description = "List of Claude Code plugins to install";
    };
    devtools = {
      enable = mkEnableOption "claude-devtools session viewer" // {
        default = true;
      };
      port = mkOption {
        type = types.port;
        default = 3456;
        description = "Localhost port the claude-devtools web UI listens on";
      };
    };
  };

  config =
    let
      cfg = config.j.programming.llm;
      llmPkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

      home = config.home.homeDirectory;
      # Source checkouts the research subagents grep. Read-only; kept as stable clones
      # (not nix-store inputs, whose paths change on every ./update).
      nixpkgsSrc = "${home}/dev/nixpkgs";
      hmSrc = "${home}/dev/home-manager";
      # Writable, git-tracked knowledge base the researchers append to (see llm/knowledge).
      knowledgeDir = "${home}/nixcfg/llm/knowledge";

      # The claude-code module's `agents` option only treats a literal `path` as a file
      # source; a derivation falls through to its `text` branch. So we render with
      # templateFile and read the result back as a string (IFD).
      renderAgent =
        name: data:
        builtins.readFile (templateFile {
          name = "${name}.md";
          template = "${paths.store.llm}/agents/${name}.md.mustache";
          inherit data;
        });

      # Shared, read-only substrate of cross-cutting Nix/flake/lib semantics. Owned by the
      # orchestrator; the research subagents read it but never write to it.
      nixKnowledgeDir = "${knowledgeDir}/nix";

      # JSON config files that are declared via home-manager (so they start life as
      # symlinks into the nix store) but that their own program also writes to at
      # runtime. Dereferenced into real, writable copies below.
      mergedSettingsFiles = [
        "${config.programs.claude-code.configDir}/settings.json"
        "${config.xdg.configHome}/ccstatusline/settings.json"
      ];

      # There is no "entered plan mode" hook event, so inject on every prompt submitted
      # while the session's permission mode is `plan`.
      planModeContext = ''
        The user has two main use cases for plan mode:
        a) Brainstorming and producing specs/plans.
        b) Asking questions that should simply be answered, without the agent performing any changes.
        In use case (b), no plan should be produced. Figure out from the prompt which of these two use cases applies and act accordingly.
      '';
      planModeContextHook = pkgs.writeShellScript "plan-mode-context" ''
        ${pkgs.jq}/bin/jq -c --arg ctx ${lib.escapeShellArg planModeContext} '
          select(.permission_mode == "plan")
          | { hookSpecificOutput: { hookEventName: "UserPromptSubmit", additionalContext: $ctx } }
        '
      '';

      researchAgents = {
        home-manager-researcher = renderAgent "home-manager-researcher" {
          inherit hmSrc nixKnowledgeDir;
          knowledgeDir = "${knowledgeDir}/home-manager";
        };
        nixpkgs-researcher = renderAgent "nixpkgs-researcher" {
          inherit nixpkgsSrc nixKnowledgeDir;
          knowledgeDir = "${knowledgeDir}/nixpkgs";
        };
      };
    in
    mkIf cfg.enable {
      home.packages = [
        llmPkgs.ccstatusline
        # Global nodejs so hooks/tools invoked via a bare `node` (e.g. notify.js) work
        pkgs.nodejs
        # Claude Code's Read tool shells out to pdftoppm for PDF page ranges; manual-index
        # needs pdftotext.
        pkgs.poppler-utils
        (pkgs.writers.writePython3Bin "manual-index" {
          libraries = with pkgs.python3Packages; [
            pypdf
            openpyxl
          ];
          flakeIgnore = [ "E501" ];
        } (builtins.readFile "${paths.store.llm}/skills/manuals/manual-index.py"))
      ];

      systemd.user.services.claude-devtools = mkIf cfg.devtools.enable {
        Unit.Description = "claude-devtools session viewer";
        Service = {
          ExecStart = lib.getExe (pkgs.callPackage "${paths.store.pkgs}/claude-devtools" { });
          # The server binds to all interfaces by default.
          Environment = [
            "HOST=127.0.0.1"
            "PORT=${toString cfg.devtools.port}"
          ];
          Restart = "on-failure";
        };
        Install.WantedBy = [ "default.target" ];
      };

      programs.claude-code = {
        enable = true;
        package = llmPkgs.claude-code;
        # An attrset rather than the directory, so other modules can add skills too.
        skills = lib.mapAttrs (name: _: "${paths.store.llm}/skills/${name}") (
          lib.filterAttrs (_: type: type == "directory") (builtins.readDir "${paths.store.llm}/skills")
        );
        agents = researchAgents;
        rules = lib.genAttrs [ "code-style" "behavior" ] (
          name: builtins.readFile "${paths.store.llm}/rules/${name}.md"
        );

        # Options/package search — the cheap path for "does this option exist / what's its
        # type". When the docs are too shallow to implement something, hand off to the
        # home-manager-researcher / nixpkgs-researcher subagents instead.
        mcpServers.nixos = {
          type = "stdio";
          command =
            let
              # fastmcp-slim is marked broken against mcp >= 2
              python3 = pkgs.python3.override {
                packageOverrides = self: super: { mcp = self.mcp_1; };
              };
            in
            "${pkgs.mcp-nixos.override { python3Packages = python3.pkgs; }}/bin/mcp-nixos";
        };
        settings = {
          tui = "fullscreen";
          # Vendor manuals for the `manuals` skill. Not in this repo since they can't be
          # redistributed; they arrive via the GDrive sync.
          permissions.allow = [ "Read(~/GDrive/Manuals/**)" ];
          statusLine = {
            type = "command";
            command = "${llmPkgs.ccstatusline}/bin/ccstatusline";
            refreshInterval = 10;
          };
          hooks.UserPromptSubmit = [
            {
              hooks = [
                {
                  type = "command";
                  command = "${planModeContextHook}";
                }
              ];
            }
          ];
        };
      };

      xdg.configFile."ccstatusline/settings.json".text = builtins.toJSON {
        version = 3;
        lines = [
          [
            {
              id = "1";
              type = "model";
              color = "cyan";
              rawValue = true;
            }
            {
              id = "2";
              type = "thinking-effort";
              backgroundColor = "bgBrightBlack";
              rawValue = true;
            }
            {
              id = "3";
              type = "context-bar";
              color = "brightBlack";
              rawValue = false;
              metadata = {
                display = "slider";
              };
            }
            {
              id = "5";
              type = "session-usage";
              color = "magenta";
              metadata = {
                display = "slider";
              };
            }
            {
              id = "7";
              type = "reset-timer";
              color = "yellow";
            }
            {
              id = "a504f78d-2b75-4058-bd3e-956e8298c828";
              type = "session-cost";
              backgroundColor = "bgBrightRed";
              rawValue = true;
            }
          ]
        ];
        flexMode = "full-minus-40";
        compactThreshold = 60;
        colorLevel = 2;
        inheritSeparatorColors = false;
        globalBold = false;
        minimalistMode = false;
        powerline = {
          enabled = true;
          separators = [
            ""
          ];
          separatorInvertBackground = [ false ];
          startCaps = [ ];
          endCaps = [ ];
          autoAlign = false;
          continueThemeAcrossLines = false;
          theme = "nord-aurora";
        };
        defaultPadding = " ";
      };

      # Normally, the SKILLS.md files and settings.json are created as symlinks to the nix
      # store. That works fine on the host, but if I mount ~/.claude into a devcontainer,
      # the symlinks break of course. Their target store paths are also read-only, which
      # breaks any of these programs (Claude Code, ccstatusline) writing back to their own
      # settings file at runtime. So instead, we copy/merge the files fully.

      # Delete the copied files so home-manager can create its symlinks.
      # For the settings files in mergedSettingsFiles, save the existing file so we can
      # merge it back later.
      home.activation.prepareClaude = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
        # Which entries under skills/ and rules/ belong to home-manager? Read it out of
        # the generations: everything this generation is about to place, plus everything
        # the previous one placed.
        configDirHome="home-files/${lib.removePrefix "${config.home.homeDirectory}/" config.programs.claude-code.configDir}"
        for managedSubdir in skills rules; do
          subdirPath="${config.programs.claude-code.configDir}/$managedSubdir"
          genSubdir="$configDirHome/$managedSubdir"

          managedEntries=""
          for gen in "$newGenPath" "''${oldGenPath:-}"; do
            [ -n "$gen" ] && [ -d "$gen/$genSubdir" ] || continue
            managedEntries+="$(find "$gen/$genSubdir" -mindepth 1 -maxdepth 1 -printf '%f\n')"$'\n'
          done

          # Wipe each one wholesale.
          while IFS= read -r entryName; do
            [ -n "$entryName" ] || continue
            rm -rf "$subdirPath/$entryName"
          done < <(printf '%s' "$managedEntries" | sort -u)
        done

        for settingsFile in ${lib.concatMapStringsSep " " lib.escapeShellArg mergedSettingsFiles}; do
          if [ -f "$settingsFile" ] && [ ! -L "$settingsFile" ]; then
            cp "$settingsFile" "$settingsFile.pre-hm"
            rm "$settingsFile"
          fi
        done
      '';

      # Turn the symlinks into full copies.
      # For each file in mergedSettingsFiles, merge the saved user settings with the
      # nix-generated ones (nix wins on conflicting keys), then write back as a regular file.
      home.activation.dereferenceClaude = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        # home-manager's activation script hardcodes PATH to a minimal toolset that
        # doesn't include git; `claude plugin install` (below) shells out to a bare
        # `git` to clone plugin repos, so put it back on PATH for this whole script.
        export PATH="${lib.makeBinPath [ pkgs.git ]}:$PATH"

        # Collect the links up front: we replace directory symlinks with real
        # directories as we go, which would otherwise give `find` a new subtree to
        # descend into mid-traversal.
        for managedSubdir in skills rules; do
          subdirPath="${config.programs.claude-code.configDir}/$managedSubdir"
          mapfile -t subdirLinks < <(find "$subdirPath" -type l 2>/dev/null)
          for link in ''${subdirLinks+"''${subdirLinks[@]}"}; do
            real="$(readlink -f "$link")"
            if [ -d "$real" ]; then
              # A whole-plugin directory symlink (the MCP integration). Copy the tree;
              # a real directory of real files is also what Claude Code's plugin
              # discovery wants, since it only accepts regular files.
              rm "$link"
              cp -rL --no-preserve=mode "$real" "$link.new"
              chmod -R u+rwX "$link.new"
              mv "$link.new" "$link"
            elif [ -f "$real" ]; then
              cp --no-preserve=mode "$real" "$link.new" && mv "$link.new" "$link"
            fi
          done
        done

        for settingsFile in ${lib.concatMapStringsSep " " lib.escapeShellArg mergedSettingsFiles}; do
          if [ -L "$settingsFile" ]; then
            nixSettings="$(readlink -f "$settingsFile")"
            if [ -f "$settingsFile.pre-hm" ]; then
              merged="$(${pkgs.jq}/bin/jq -s '.[0] * .[1]' "$settingsFile.pre-hm" "$nixSettings")"
              rm "$settingsFile.pre-hm"
            else
              merged="$(cat "$nixSettings")"
            fi
            printf '%s\n' "$merged" > "$settingsFile.new"
            mv "$settingsFile.new" "$settingsFile"
          fi
        done

        # Install Claude Code plugins imperatively rather than via the module's
        # `plugins`/`marketplaces` options, which only inject session-only
        # `--plugin-dir` flags into the wrapped binary and are invisible to a
        # `claude` running inside a devcontainer that mounts ~/.claude but ships
        # its own install. Refresh each plugin's marketplace first so a stale
        # local catalog can't fail the install (the failure mode that aborted a
        # rebuild after `./update` bumped the marketplace), and never let a
        # plugin hiccup abort activation.
        claudeBin="${config.programs.claude-code.package}/bin/claude"
        for plugin in ${lib.concatStringsSep " " cfg.plugins}; do
          marketplace="''${plugin##*@}"
          if [ "$marketplace" != "$plugin" ]; then
            "$claudeBin" plugin marketplace update "$marketplace" >/dev/null 2>&1 || true
          fi
          "$claudeBin" plugin install "$plugin" >/dev/null \
            || echo "Warning: failed to install Claude Code plugin $plugin" >&2
        done
      '';
    };
}
