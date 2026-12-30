{
  description = "DJI Mic Command Line Tool";

  inputs = {
    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, pyproject-nix, ... }:
    let
      inherit (nixpkgs) lib;
      forAllSystems = lib.genAttrs lib.systems.flakeExposed;

      project = pyproject-nix.lib.project.loadPyproject {
        projectRoot = ./.;
      };

      pythonAttr = "python3";
    in
    {
      devShells = forAllSystems (system: {
        default =
          let
            pkgs = nixpkgs.legacyPackages.${system};
            python = pkgs.${pythonAttr};
            pythonEnv = python.withPackages (project.renderers.withPackages { inherit python; extras = [ "dev" ]; });
          in
          pkgs.mkShell { packages = [ pythonEnv ]; };
      });

      packages = forAllSystems
        (
          system:
          let
            pkgs = nixpkgs.legacyPackages.${system};
            python = pkgs.${pythonAttr};
          in
          {
            default = python.pkgs.buildPythonApplication

              ((project.renderers.buildPythonPackage { inherit python; })
                // {
                propagatedBuildInputs = [ pkgs.libusb1 ];
                makeWrapperArgs = [ "--set" "LD_LIBRARY_PATH" "${lib.makeLibraryPath [pkgs.libusb1]}" ];
                fixupPhase = ''
                  mkdir -p  $out/lib/udev/rules.d
                  $out/bin/dji-mic udev > $out/lib/udev/rules.d/99-dji-mic.rules
                '';
              });
          }
        );
    };

}
