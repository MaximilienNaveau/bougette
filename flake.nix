{
  description = "Bougette: local-first app for individual and shared budgets";

  # CI pushes what it builds (dependencies, checks, binaries) to this
  # binary cache, so a machine that trusts it downloads them instead of
  # rebuilding. (Nix asks before using a flake's cache;
  # `--accept-flake-config` says yes.)
  nixConfig = {
    extra-substituters = [ "https://baxter.cachix.org" ];
    extra-trusted-public-keys = [
      "baxter.cachix.org-1:BJW9FafkmcXVDJVK2xL/b0J3bQkn+wdJPNgmHDRfzoQ="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };

        # A check that runs a command over the committed sources and
        # passes if it exits 0 (its output is an empty marker file).
        sourceCheck =
          name: inputs: command:
          pkgs.runCommand "bougette-${name}" { nativeBuildInputs = inputs; } ''
            cd ${./.}
            ${command}
            touch "$out"
          '';

        # Only what Cargo needs, so editing docs doesn't rebuild the Rust.
        rustSrc = pkgs.lib.fileset.toSource {
          root = ./.;
          fileset = pkgs.lib.fileset.unions [
            ./Cargo.toml
            ./Cargo.lock
            ./crates
            ./deny.toml
          ];
        };

        # A Cargo command over the workspace, with the crates of Cargo.lock
        # fetched by Nix (no network inside the build).
        cargoCheck =
          name: inputs: command:
          pkgs.rustPlatform.buildRustPackage {
            pname = "bougette-${name}";
            version = "0.2.0";
            src = rustSrc;
            cargoLock.lockFile = ./Cargo.lock;
            nativeBuildInputs = inputs;
            buildPhase = ''
              runHook preBuild
              # nixpkgs sets this to 1, which makes rusqlite link the
              # system SQLite: build SQLite from its bundled source instead,
              # as everywhere else (F-Droid, Android, Windows).
              export LIBSQLITE3_SYS_USE_PKG_CONFIG=0
              ${command}
              runHook postBuild
            '';
            doCheck = false;
            installPhase = ''touch "$out"'';
          };

        # One executable of the workspace: `pname` built from `crate`.
        binary =
          pname: crate: description:
          pkgs.rustPlatform.buildRustPackage {
            inherit pname;
            version = "0.2.0";
            src = rustSrc;
            cargoLock.lockFile = ./Cargo.lock;
            cargoBuildFlags = [
              "--package"
              crate
            ];
            # The tests run in `checks.tests`.
            doCheck = false;
            # SQLite from its bundled source, as in `cargoCheck` above (a
            # setup hook sets the variable, so override it just before).
            preBuild = "export LIBSQLITE3_SYS_USE_PKG_CONFIG=0";
            meta = {
              inherit description;
              license = with pkgs.lib.licenses; [
                mit
                asl20
              ];
              mainProgram = pname;
            };
          };
      in
      {
        # `nix run .`: the app on Linux, the only system whose app Nix
        # builds for now (nixpkgs has no Flutter build for macOS or
        # Windows); the command-line client elsewhere.
        packages.default =
          if pkgs.stdenv.hostPlatform.isLinux then
            self.packages.${system}.app
          else
            self.packages.${system}.cli;

        # `nix run .#cli -- help`: the command-line client;
        # `nix run .#server -- ...`: the server.
        packages.cli =
          binary "bougette" "bougette-cli"
            "Command-line client of Bougette, a local-first budget app";
        packages.server =
          binary "bougette-server" "bougette-server"
            "Server of Bougette: keeps and passes on the devices' changes";

        # The server for a 64-bit ARM NAS (the user's Synology DS418): one
        # static executable (musl), which runs whatever the NAS's system
        # libraries, and needs no Docker.
        packages.server-arm64 = pkgs.pkgsCross.aarch64-multiplatform-musl.rustPlatform.buildRustPackage {
          pname = "bougette-server";
          version = "0.2.0";
          src = rustSrc;
          cargoLock.lockFile = ./Cargo.lock;
          cargoBuildFlags = [
            "--package"
            "bougette-server"
          ];
          doCheck = false;
          preBuild = "export LIBSQLITE3_SYS_USE_PKG_CONFIG=0";
          # Linked statically, C library included: a file that runs as
          # it is on the NAS.
          RUSTFLAGS = "-C target-feature=+crt-static";
        };

        # That server as a Synology package for DSM 7 (nas/README.md), to
        # install from Package Center: it runs as its own user and starts
        # at boot. Both archives have fixed dates and owners (reproducible).
        packages.server-spk =
          let
            # The server's version, from the workspace's Cargo.toml (the
            # release workflow checks it matches the tag).
            version = (builtins.fromTOML (builtins.readFile ./Cargo.toml)).workspace.package.version;
          in
          pkgs.runCommand "bougette-server-spk-${version}"
            {
              nativeBuildInputs = [
                pkgs.librsvg
                pkgs.gnutar
                pkgs.gzip
              ];
            }
            ''
              work=$(mktemp -d)
              mkdir -p "$work/payload/bin" "$work/spk"
              cp ${self.packages.${system}.server-arm64}/bin/bougette-server "$work/payload/bin/"
              cp -r ${./nas/scripts} "$work/spk/scripts"
              cp -r ${./nas/conf} "$work/spk/conf"
              chmod -R u+w "$work/spk"
              rsvg-convert -w 64 -h 64 ${./app/icon}/icon.svg -o "$work/spk/PACKAGE_ICON.PNG"
              rsvg-convert -w 256 -h 256 ${./app/icon}/icon.svg -o "$work/spk/PACKAGE_ICON_256.PNG"
              flags="--sort=name --owner=0 --group=0 --numeric-owner --mtime=@1"
              tar $flags -C "$work/payload" -cf - . | gzip -n > "$work/spk/package.tgz"
              cat > "$work/spk/INFO" <<EOF
              package="bougette"
              version="${version}-0001"
              os_min_ver="7.0-40000"
              arch="armv8 rtd1296"
              displayname="Bougette"
              description="Server for Bougette, the budget app: keeps the encrypted changes of your devices and passes them on. It can't read your budgets."
              description_fre="Serveur de Bougette, l'app de budgets : garde les modifications chiffrées de vos appareils et les leur transmet. Il ne peut pas lire vos budgets."
              maintainer="Maximilien Naveau"
              maintainer_url="https://github.com/MaximilienNaveau/bougette"
              support_url="https://github.com/MaximilienNaveau/bougette/issues"
              thirdparty="yes"
              ctl_stop="yes"
              EOF
              mkdir -p "$out"
              tar $flags -C "$work/spk" -cf "$out/bougette-${version}.spk" \
                INFO package.tgz scripts conf PACKAGE_ICON.PNG PACKAGE_ICON_256.PNG
            '';

        # The Rust library the app loads (`libbougette_api.so`).
        packages.api = binary "bougette-api" "bougette-api" "Rust core of Bougette's app";

        # The same library for Android phones (64-bit ARM), cross-compiled
        # with the Android NDK. The NDK comes under Google's SDK licence,
        # accepted for this package set only: a build tool, as on F-Droid's
        # build servers; nothing of it is in the app but the C library
        # Android itself provides.
        packages.api-android =
          let
            android =
              (import nixpkgs {
                inherit system;
                config = {
                  android_sdk.accept_license = true;
                  allowUnfree = true;
                };
              }).pkgsCross.aarch64-android-prebuilt;
          in
          android.rustPlatform.buildRustPackage {
            pname = "bougette-api-android";
            version = "0.2.0";
            src = rustSrc;
            cargoLock.lockFile = ./Cargo.lock;
            cargoBuildFlags = [
              "--package"
              "bougette-api"
            ];
            doCheck = false;
            preBuild = "export LIBSQLITE3_SYS_USE_PKG_CONFIG=0";
          };

        # `nix run .#app` (or `nix run .` on Linux): the Flutter app. Nix builds the Rust
        # library above and the app separately, and puts the library in the
        # app's `lib/`, where it looks for it (app/lib/main.dart): no Rust
        # build inside the Flutter build.
        packages.app = pkgs.flutter.buildFlutterApplication {
          pname = "bougette";
          version = "0.2.0";
          src = pkgs.lib.fileset.toSource {
            root = ./app;
            fileset = pkgs.lib.fileset.unions [
              ./app/pubspec.yaml
              ./app/pubspec.lock
              ./app/analysis_options.yaml
              ./app/l10n.yaml
              ./app/lib
              ./app/linux
            ];
          };
          # The Dart packages, pinned by pubspec.lock (read at evaluation:
          # nixpkgs itself would want it converted to JSON first).
          autoPubspecLock = ./app/pubspec.lock;
          postInstall = ''
            cp ${self.packages.${system}.api}/lib/libbougette_api.so \
              "$out/app/bougette/lib/"
            # The icon (app/icon/), and a menu entry using it, under the
            # application's identifier (app/linux/CMakeLists.txt).
            install -Dm644 ${./fastlane/metadata/android/en-US/images/icon.png} \
              "$out/share/icons/hicolor/512x512/apps/com.magamajo.bougette.png"
          '';
          nativeBuildInputs = [ pkgs.copyDesktopItems ];
          desktopItems = [
            (pkgs.makeDesktopItem {
              name = "com.magamajo.bougette";
              desktopName = "Bougette";
              comment = "Individual and shared budgets";
              exec = "bougette";
              icon = "com.magamajo.bougette";
              categories = [
                "Office"
                "Finance"
              ];
            })
          ];
          meta = {
            description = "Local-first app for individual and shared budgets";
            license = with pkgs.lib.licenses; [
              mit
              asl20
            ];
            mainProgram = "bougette";
          };
        };

        # `nix develop`: the Rust toolchain and Flutter from nixpkgs, pinned
        # by flake.lock. The Android targets come later.
        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.cargo
            pkgs.rustc
            pkgs.clippy
            pkgs.rustfmt
            pkgs.rust-analyzer
            pkgs.nixfmt
            pkgs.cargo-deny
            pkgs.flutter
            # The same version as the `flutter_rust_bridge` crate and Dart
            # package.
            pkgs.flutter_rust_bridge_codegen
          ];
        };

        # `nix develop .#android`: the same, plus Java and the Android SDK
        # (Google's licence accepted, as for the NDK above) to build the
        # Android app: SDK 36, as Flutter 3.47 expects.
        devShells.android =
          let
            android = import nixpkgs {
              inherit system;
              config = {
                android_sdk.accept_license = true;
                allowUnfree = true;
              };
            };
            sdk =
              (android.androidenv.composeAndroidPackages {
                platformVersions = [ "36" ];
                buildToolsVersions = [ "36.0.0" ];
                # Flutter's Gradle plugin insists on its NDK, even with the
                # Rust library built apart (it strips it with it).
                includeNDK = true;
                ndkVersions = [ "28.2.13676358" ];
              }).androidsdk;
          in
          pkgs.mkShell {
            inputsFrom = [ self.devShells.${system}.default ];
            packages = [ pkgs.jdk21 ];
            ANDROID_HOME = "${sdk}/libexec/android-sdk";
            JAVA_HOME = pkgs.jdk21.home;
          };

        # `nix fmt`: format the Nix files.
        formatter = pkgs.nixfmt;

        # `nix flake check -L`: everything CI runs.
        checks = {
          nix-format = sourceCheck "nix-format" [ pkgs.nixfmt ] ''
            nixfmt --check $(find . -name '*.nix')
          '';
          rust-format = sourceCheck "rust-format" [ pkgs.rustfmt ] ''
            rustfmt --check --edition 2024 $(find crates -name '*.rs')
          '';
          clippy = cargoCheck "clippy" [ pkgs.clippy ] ''
            cargo clippy --offline --all-targets -- -D warnings
          '';
          # The dependencies' licences and sources (deny.toml). Offline:
          # the security advisories need the network, CI checks them.
          licenses = cargoCheck "licenses" [ pkgs.cargo-deny ] ''
            cargo deny --offline check licenses bans sources
          '';
          # The Flutter app builds (its analysis and tests run in CI, which
          # has the network to fetch the Dart packages).
          app = self.packages.${system}.app;
          tests = cargoCheck "tests" [ ] ''
            cargo test --offline
          '';
        };
      }
    );
}
