{ gpredict, fetchFromGitHub }:
gpredict.overrideAttrs {
  pname = "gpredict-git";
  # 2.7 lacks Alpha-5 catalog number support; track master until a release ships it.
  version = "2.7-unstable-2026-11-15";

  src = fetchFromGitHub {
    owner = "csete";
    repo = "gpredict";
    rev = "dec7694dd6789a06cf251bf50a6d1aa4f5440807";
    hash = "sha256-vkx9TYxC12B9keWOB6RZ+sc3Wm6KxeegOnduaii/GxQ=";
  };
}
