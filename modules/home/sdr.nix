{
  config,
  pkgs,
  lib,
  paths,
  ...
}:
with lib;
{
  options.j.sdr = {
    enable = mkEnableOption "Software Defined Radio" // {
      default = false;
    };
  };

  config = mkIf config.j.sdr.enable (
    let
      grPkgs = pkgs;
      gr-satellites = grPkgs.callPackage "${paths.store.pkgs}/gr-satellites" { };
      gnuradioWithDeps = pkgs.symlinkJoin {
        name = "gnuradio-with-gr-satellites";
        paths = [
          (grPkgs.gnuradio.override {
            extraPackages = with grPkgs; [
              soapysdr-with-plugins
            ];
          })
          grPkgs.soapysdr-with-plugins
          gr-satellites
        ];
        buildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          for prog in $out/bin/*; do
            if [ -f "$prog" ] && [ -x "$prog" ]; then
              wrapProgram "$prog" \
                --prefix PYTHONPATH : "${gr-satellites}/${gr-satellites.python3.sitePackages}" \
                --prefix PYTHONPATH : "${gr-satellites.pythonEnv}/${gr-satellites.python3.sitePackages}" \
                --prefix GRC_BLOCKS_PATH : "${gr-satellites}/share/gnuradio/grc/blocks" \
                --prefix LD_LIBRARY_PATH : "${gr-satellites}/lib" \
                --prefix LD_LIBRARY_PATH : "${grPkgs.soapysdr-with-plugins}/lib" \
                --set PYTHON "${gr-satellites.pythonEnv}/bin/python${gr-satellites.python3.pythonVersion}"
            fi
          done
        '';
      };
      strf = pkgs.callPackage "${paths.store.pkgs}/strf" { };
    in
    {
      home.packages = with pkgs; [
        gnuradioWithDeps
        sdrpp
        gqrx
        gpredict
        sox
        (writeShellScriptBin "iq-convert" (builtins.readFile "${paths.store.bin}/iq-convert"))
        strf
      ];
    }
  );
}
