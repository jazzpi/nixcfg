{
  lib,
  python313,
  fetchPypi,
  fetchFromGitLab,
  runCommand,
  kicad,
}:
let
  python = python313.override {
    self = python;
    packageOverrides = pyself: pysuper: {
      kicad-python = pysuper.kicad-python.overridePythonAttrs (old: {
        version = "0.9.3";
        src = fetchFromGitLab {
          owner = "kicad/code";
          repo = "kicad-python";
          tag = "0.9.3";
          hash = "sha256-CwC2zXa5bx7lp+LAo7gDoj9xJWQ7mOC7bqelf9pU91k=";
          fetchSubmodules = true;
        };
        patches = (old.patches or [ ]) ++ [ ./kipy-serialize-send.patch ];
        dependencies = old.dependencies ++ [
          pyself.jsonschema
          pyself.zstandard
        ];
        # The protos are regenerated with nixpkgs' protoc, so the protobuf pin doesn't apply.
        pythonRelaxDeps = [
          "protobuf"
          "pynng"
        ];
        # build.py stamps the API version from `git describe` in the kicad submodule, which the
        # fetched source lacks; without it kipy reports its API as KiCad 0.0.0.
        preBuild = old.preBuild + ''
          apiVersion=$(sed -n 's/^set( KICAD_SEMANTIC_VERSION "\(.*\)" )$/\1/p' kicad/cmake/KiCadVersion.cmake)
          [ -n "$apiVersion" ] || { echo "KICAD_SEMANTIC_VERSION not found" >&2; exit 1; }
          echo "KICAD_API_VERSION = \"$apiVersion\"" > kipy/kicad_api_version.py
        '';
      });

      kicad-sch-api = pyself.buildPythonPackage rec {
        pname = "kicad-sch-api";
        version = "0.5.6";
        pyproject = true;
        src = fetchPypi {
          pname = "kicad_sch_api";
          inherit version;
          hash = "sha256-8AH6/98XRdelLpBja+K8SuNGOQlJH/+fnUD+H3hC024=";
        };
        build-system = with pyself; [
          setuptools
          wheel
        ];
        dependencies = with pyself; [
          sexpdata
          pydantic
          mcp
          jinja2
        ];
        # Only its bundled MCP server uses fastmcp, and nixpkgs' fastmcp is broken against mcp 2.
        pythonRemoveDeps = [ "fastmcp" ];
        pythonImportsCheck = [ "kicad_sch_api" ];
        meta.license = lib.licenses.mit;
      };
    };
  };
in
python.pkgs.buildPythonApplication rec {
  pname = "kicad-mcp-pro";
  version = "4.28.2";
  pyproject = true;

  src = fetchPypi {
    pname = "kicad_mcp_pro";
    inherit version;
    hash = "sha256-uQ+RXJXFXba3yPpZc7lU+5Uz2yhYFqpcOx6B9hK9pRM=";
  };

  build-system = [ python.pkgs.hatchling ];

  dependencies =
    with python.pkgs;
    [
      authlib
      anyio
      cryptography
      defusedxml
      websockets
      idna
      kicad-sch-api
      kicad-python
      mcp
      opentelemetry-exporter-otlp
      opentelemetry-sdk
      packaging
      pillow
      pydantic
      pydantic-settings
      pyjwt
      python-dotenv
      resvg-py
      rich
      sexpdata
      starlette
      structlog
      typer
      urllib3
    ]
    ++ mcp.optional-dependencies.cli;

  pythonRelaxDeps = [
    "opentelemetry-exporter-otlp"
    "opentelemetry-sdk"
    "urllib3"
  ];

  # Fallback for kicad-cli when the caller's PATH doesn't provide one.
  makeWrapperArgs = [
    "--suffix"
    "PATH"
    ":"
    (lib.makeBinPath [ kicad ])
  ];

  # The test suite needs the large `dev` extra.
  doCheck = false;
  pythonImportsCheck = [ "kicad_mcp" ];

  passthru.skills = runCommand "kicad-mcp-pro-skills-${version}" { } ''
    tar -xzf ${src} --strip-components=4 'kicad_mcp_pro-${version}/src/kicad_mcp/data/agent_skills'
    mv agent_skills $out
  '';

  meta = {
    description = "MCP server for KiCad project, schematic and PCB workflows";
    homepage = "https://github.com/oaslananka/kicad-mcp-pro";
    license = lib.licenses.agpl3Only;
    mainProgram = "kicad-mcp-pro";
  };
}
