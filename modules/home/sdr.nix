{
  config,
  pkgs,
  pkgs-unstable,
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
      grPkgs = pkgs-unstable;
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
      j.workarounds.pyqtgraph-qt-6-12-1 = {
        reason = "gnuradio and gr-satellites come from unstable (grPkgs) because stable's Qt 6.12.1 fails pyqtgraph's test_arrayToQPath (Qt now drops a MoveTo directly followed by another MoveTo; rendering is unaffected), so pyqtgraph isn't cached and gnuradio would have to build locally. Unstable is still on Qt 6.12.0 and fully cached; if it moves to 6.12.1 before pyqtgraph is fixed, disable that test via a pythonPackagesExtensions overlay instead. Switch grPkgs back to pkgs once stable's pyqtgraph is cached again.";
        link = "https://github.com/pyqtgraph/pyqtgraph/issues?q=arrayToQPath";
        reviewBy = "20270108";
        whileVersion = {
          package = pkgs.python3Packages.pyqtgraph;
          version = "0.14.0";
        };
      };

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
