{
  lib,
  config,
  inputs,
  ...
}:
let
  inherit (lib) mkOption types;
  # Pure eval can't read the clock. The locked nixpkgs' date stands in for "now", which also means
  # nothing nags until an update could actually have brought the fix.
  nixpkgsDate = builtins.substring 0 8 inputs.nixpkgs.lastModifiedDate;

  workaroundType = types.submodule {
    options = {
      reason = mkOption {
        type = types.str;
        description = "What the workaround does, why, and what to do once it's obsolete.";
      };
      reviewBy = mkOption {
        type = types.strMatching "[0-9]{8}";
        description = "YYYYMMDD. Warn once the locked nixpkgs is at least this new; bump to snooze.";
      };
      link = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Where to check whether the workaround is still needed.";
      };
      whileVersion = mkOption {
        type = types.nullOr (
          types.submodule {
            options = {
              package = mkOption { type = types.package; };
              version = mkOption { type = types.str; };
            };
          }
        );
        default = null;
        description = "Also warn once `package` is no longer at `version`, since a new release may make the workaround obsolete.";
      };
    };
  };

  warningFor =
    name: w:
    let
      due = nixpkgsDate >= w.reviewBy;
      newVersion = if w.whileVersion == null then null else lib.getVersion w.whileVersion.package;
      versionChanged = newVersion != null && newVersion != w.whileVersion.version;
      triggers =
        lib.optional due "locked nixpkgs (${nixpkgsDate}) reached reviewBy ${w.reviewBy}"
        ++ lib.optional versionChanged "${lib.getName w.whileVersion.package} is now ${newVersion}, not ${w.whileVersion.version}";
    in
    lib.optional (triggers != [ ]) (
      "Workaround j.workarounds.${name} is due for review: ${lib.concatStringsSep "; " triggers}.\n"
      + "  ${w.reason}"
      + lib.optionalString (w.link != null) "\n  ${w.link}"
    );
in
{
  options.j.workarounds = mkOption {
    type = types.attrsOf workaroundType;
    default = { };
    description = "Temporary workarounds, each of which warns at build time once it's due for review.";
  };

  config.warnings = lib.concatLists (lib.mapAttrsToList warningFor config.j.workarounds);
}
