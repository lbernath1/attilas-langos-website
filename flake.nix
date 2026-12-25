{
  description = "attilas-langos.de, a Hugo site";

  inputs = {
    # Same channel as nixos-config, so the server build and `nix develop` use the same Hugo.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # The theme, pinned to one commit in flake.lock; `nix flake update syna` moves it forward.
    # Syna is still at 0.x and changes quickly, so look at the site after every update.
    syna = {
      url = "github:okkur/syna";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, syna }:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};

    # A themes folder in the Nix store holding only the pinned Syna. The build and `nix develop` both use it.
    themes = pkgs.runCommand "hugo-themes" { } ''
      mkdir -p $out
      cp -r ${syna} $out/syna
    '';
  in {
    # `nix build` produces the finished site in ./result.
    packages.${system}.default = pkgs.stdenv.mkDerivation {
      pname = "attilas-langos-de";
      version = self.shortRev or "dirty";

      # Only files tracked by git end up here.
      src = self;

      nativeBuildInputs = [ pkgs.hugo pkgs.librsvg ];

      buildPhase = ''
        runHook preBuild
        hugo build --minify --themesDir ${themes}

        # PNG icon for browsers without SVG favicons and for the iOS home screen, which fills transparent corners with black, hence the square corners.
        # It also replaces the theme's own favicon.png; favicon.ico is Syna's logo, so it goes.
        sed 's/rx="120"//' static/favicon.svg | rsvg-convert -w 180 -h 180 -o public/favicon.png
        rm public/favicon.ico
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        cp -r public $out
        runHook postInstall
      '';
    };

    # `nix develop` gives a shell with Hugo; HUGO_THEMESDIR makes `hugo server` use the pinned theme.
    devShells.${system}.default = pkgs.mkShell {
      packages = [ pkgs.hugo ];
      HUGO_THEMESDIR = "${themes}";
    };
  };
}
