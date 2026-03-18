{
  description = "A Firefox-based browser with a focus on customization";
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs =
    inputs:
    let
      inherit (inputs) nixpkgs self;
      inherit (nixpkgs) lib;
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = lib.genAttrs platforms;
      versionData = builtins.fromJSON (builtins.readFile ./zen-versions.json);
      version = versionData.version;
      linuxHashes = versionData.linuxHashes;
      mkZenLinux =
        pkgs:
        let
          system = pkgs.stdenv.hostPlatform.system;
        in
          pkgs.stdenv.mkDerivation {
            pname = "zen-browser";
            inherit version;
            src = pkgs.fetchurl {
              url = "https://github.com/zen-browser/desktop/releases/download/${version}/zen.linux-${
                if system == "aarch64-linux" then "arm64" else "x86_64"
              }.tar.xz";
              sha256 = linuxHashes.${system};
            };
            dontAutoPatchelf = true;
            dontWrapQtApps = true;
            nativeBuildInputs = with pkgs; [
              makeWrapper
              patchelf
              wrapGAppsHook3
            ];
            buildInputs = with pkgs; [
              glib
              gdk-pixbuf
              gtk3
              nspr
              nss
              dbus
              dbus-glib
              atk
              at-spi2-atk
              cups
              expat
              libxcb
              libxkbcommon
              at-spi2-core
              libx11
              libxcomposite
              libxdamage
              libxext
              libxfixes
              libxrandr
              mesa
              cairo
              pango
              systemd
              alsa-lib
              libdrm
              ffmpeg
              libvpx
              libevent
              libffi
              fontconfig
              freetype
              zlib
              icu
              libjpeg
              libpng
              libwebp
              qt6.qtbase
              gsettings-desktop-schemas
              glib-networking
              hicolor-icon-theme
              adwaita-icon-theme
              libXcursor
              libXi
              libXtst
              libXt
              libXScrnSaver
            ];
            installPhase = ''
              runHook preInstall

              mkdir -p $out/bin $out/opt/zen-browser
              cp -r ./* $out/opt/zen-browser/

              for bin in zen zen-browser zen-browser-bin crashhelper glxtest pingsender vaapitest; do
                if [ -f "$out/opt/zen-browser/$bin" ]; then
                  patchelf --set-interpreter "${pkgs.stdenv.cc.bintools.dynamicLinker}" \
                    $out/opt/zen-browser/$bin
                fi
              done

              makeWrapper $out/opt/zen-browser/zen $out/bin/zen \
                --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath (with pkgs; [
                  glib
                  gdk-pixbuf
                  gtk3
                  nspr
                  nss
                  dbus
                  dbus-glib
                  atk
                  at-spi2-atk
                  cups
                  expat
                  libxcb
                  libxkbcommon
                  at-spi2-core
                  libx11
                  libxcomposite
                  libxdamage
                  libxext
                  libxfixes
                  libxrandr
                  mesa
                  cairo
                  pango
                  systemd
                  alsa-lib
                  libdrm
                  ffmpeg
                  libvpx
                  libevent
                  libffi
                  fontconfig
                  freetype
                  zlib
                  icu
                  libjpeg
                  libpng
                  libwebp
                  qt6.qtbase
                  stdenv.cc.cc.lib
                  libGL
                  libva
                  pipewire
                  libpulseaudio
                  gsettings-desktop-schemas
                  glib-networking
                  libXcursor
                  libXi
                  libXtst
                  libXt
                  libXScrnSaver
                ])}" \
                --prefix LD_LIBRARY_PATH : "$out/opt/zen-browser" \
                --prefix XDG_DATA_DIRS : "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}" \
                --prefix XDG_DATA_DIRS : "${pkgs.gtk3}/share" \
                --prefix XDG_DATA_DIRS : "${pkgs.hicolor-icon-theme}/share" \
                --prefix XDG_DATA_DIRS : "${pkgs.adwaita-icon-theme}/share" \
                --set GDK_PIXBUF_MODULE_FILE "${pkgs.librsvg}/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" \
                --set GTK_PATH "${pkgs.gtk3}/lib/gtk-3.0" \ 
                --set GSETTINGS_SCHEMA_DIR "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}/glib-2.0/schemas" \


              mkdir -p $out/share/applications
              cat > $out/share/applications/zen-browser.desktop << EOF
              [Desktop Entry]
              Name=Zen Browser
              Exec=$out/bin/zen %u
              Icon=zen-browser
              Type=Application
              Categories=Network;WebBrowser;
              MimeType=text/html;text/xml;application/xhtml+xml;application/xml;application/rss+xml;application/rdf+xml;x-scheme-handler/http;x-scheme-handler/https;
              EOF

              mkdir -p $out/share/pixmaps
              cp $out/opt/zen-browser/browser/chrome/icons/default/default128.png $out/share/pixmaps/zen-browser.png

              runHook postInstall
            '';
            meta = {
              inherit platforms;
              description = "A Firefox-based browser with a focus on customization.";
              homepage = "https://github.com/zen-browser/desktop";
              license = lib.licenses.mpl20;
              mainProgram = "zen";
            };
          };
    in
      {
        packages = forAllSystems (
          system:
          let
            pkgs = nixpkgs.legacyPackages.${system};
          in
            {
              zen-browser = mkZenLinux pkgs;
              default = self.packages.${system}.zen-browser;
            }
        );
      };
}
