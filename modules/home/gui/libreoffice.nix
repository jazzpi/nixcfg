{
  lib,
  config,
  pkgs,
  ...
}:
{
  options.j.gui.libreoffice = {
    enable = lib.mkEnableOption "LibreOffice" // {
      default = false;
    };
  };
  config = lib.mkIf config.j.gui.libreoffice.enable {
    home.packages = with pkgs; [
      libreoffice
      hunspell
      hunspellDicts.en_US
      hunspellDicts.de_DE
    ];
    j.gui.mime.defaults =
      let
        openWith = app: types: lib.genAttrs types (_: [ "${app}.desktop" ]);
      in
      openWith "writer" [
        "application/msword"
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
        "application/vnd.ms-word.document.macroEnabled.12"
        "application/vnd.ms-word.template.macroEnabled.12"
        "application/vnd.oasis.opendocument.text"
        "application/vnd.oasis.opendocument.text-template"
      ]
      // openWith "calc" [
        "application/vnd.ms-excel"
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
        "application/vnd.ms-excel.sheet.macroEnabled.12"
        "application/vnd.ms-excel.sheet.binary.macroEnabled.12"
        "application/vnd.ms-excel.template.macroEnabled.12"
        "application/vnd.oasis.opendocument.spreadsheet"
        "application/vnd.oasis.opendocument.spreadsheet-template"
      ]
      // openWith "impress" [
        "application/vnd.ms-powerpoint"
        "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        "application/vnd.openxmlformats-officedocument.presentationml.template"
        "application/vnd.openxmlformats-officedocument.presentationml.slideshow"
        "application/vnd.ms-powerpoint.presentation.macroEnabled.12"
        "application/vnd.ms-powerpoint.template.macroEnabled.12"
        "application/vnd.ms-powerpoint.slideshow.macroEnabled.12"
        "application/vnd.oasis.opendocument.presentation"
        "application/vnd.oasis.opendocument.presentation-template"
      ];
  };
}
