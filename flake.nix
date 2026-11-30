{
  description = "NixOS config flake";

  nixConfig = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    extra-substituters = [
      "https://rstrf.cachix.org"
      "https://cache.numtide.com"
    ];
    extra-trusted-substituters = [
      "https://rstrf.cachix.org"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "rstrf.cachix.org-1:uxjunq8cQ7mGYWxsPnqK2/lWLm7lP+A8EvQP39yYjFY="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    self.submodules = true;
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Pinned before the 20260910 linux-firmware bump (see jasper-gos/sys.nix)
    nixpkgs-old-firmware.url = "github:NixOS/nixpkgs/08beff6c9ffdca5ae00b7e38e1a25ac4e3488e6b";
    # Uncomment to use ashell flake
    # ashell = {
    #   url = "github:MalpenZibo/ashell";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
    home-manager = {
      # TODO: switch to release-26.11 once it's branched off (master is still 26.11)
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    waveforms = {
      url = "github:liff/waveforms-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rstrf.url = "github:jazzpi/rstrf";
    llm-agents.url = "github:numtide/llm-agents.nix";
    nix-doom-emacs-unstraightened = {
      url = "github:marienz/nix-doom-emacs-unstraightened";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      nixpkgs-old-firmware,
      home-manager,
      ...
    }@inputs:
    let
      lib = nixpkgs.lib;

      users_ = {
        jasper = {
          groups = [
            "wheel"
            "dialout"
            "plugdev"
            "networkmanager"
          ];
        };
      };
      getUser =
        name:
        (lib.getAttrFromPath [ name ] users_)
        // {
          inherit name;
        };
      defaultUser = "jasper";

      hosts =
        let
          defaultHost = {
            arch = "x86_64-linux";
            user = getUser defaultUser;
          };
        in
        {
          nixos-vm = defaultHost;
          jasper-gos = defaultHost;
          jasper-desk = defaultHost;
          jasper-fw = defaultHost;
        };

      paths =
        let
          defs = rec {
            shells = "shells";
            dots = "dotfiles";
            dots-repo = "dotfiles-repo";
            bin = "bin";
            pkgs = "packages";
            assets = "assets";
            wallpapers = "${assets}/wallpapers";
            lib = "util";
            llm = "llm";
          };
        in
        {
          store = lib.mapAttrs (name: path: "${./.}/${path}") defs;
          repo = lib.mapAttrs (name: path: "~/nixcfg/${path}") defs;
        };

      mkPkgs = host: import ./util/mk-pkgs.nix nixpkgs host.arch;
      mkPkgsUnstable = host: import ./util/mk-pkgs.nix nixpkgs-unstable host.arch;
      mkPkgsOldFirmware = host: import ./util/mk-pkgs.nix nixpkgs-old-firmware host.arch;
      mkTemplateFile = pkgs: import "${paths.store.lib}/template-file.nix" { inherit pkgs; };

      optionalExists = path: lib.optional (builtins.pathExists path) path;
      mkNixosConfig =
        host:
        lib.nixosSystem {
          specialArgs = {
            inherit
              inputs
              host
              paths
              ;
            pkgs-unstable = mkPkgsUnstable host;
            pkgs-old-firmware = mkPkgsOldFirmware host;
            templateFile = mkTemplateFile (mkPkgs host);
          };
          modules = [
            ./modules/common
            ./modules/sys
            ./private/sys
            ./hosts/${host.name}/sys.nix
          ]
          ++ optionalExists ./hosts/${host.name}/common.nix;
        };
      mkHomeConfig =
        host:
        let
          pkgs_ = mkPkgs host;
        in
        home-manager.lib.homeManagerConfiguration {
          pkgs = pkgs_;
          modules = [
            ./modules/common
            ./modules/home
            ./private/home
            ./hosts/${host.name}/home.nix
          ]
          ++ optionalExists ./hosts/${host.name}/common.nix;
          extraSpecialArgs = {
            inherit
              inputs
              host
              paths
              ;
            pkgs-unstable = mkPkgsUnstable host;
            templateFile = mkTemplateFile pkgs_;
          };
        };
    in
    {
      nixosConfigurations = lib.mapAttrs (
        hostname: host: mkNixosConfig (host // { name = hostname; })
      ) hosts;
      homeConfigurations = lib.mapAttrs' (hostname: host: {
        name = "${host.user.name}@${hostname}";
        value = mkHomeConfig (host // { name = hostname; });
      }) hosts;
      packages.x86_64-linux = import ./default.nix {
        pkgs = mkPkgs { arch = "x86_64-linux"; };
        pkgs-unstable = mkPkgsUnstable { arch = "x86_64-linux"; };
      };
    };
}
