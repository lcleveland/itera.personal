# OrcaSlicer MCP build (MaxEllis fork with a Remote API on 127.0.0.1:13130), so
# Claude can drive the slicer through `uvx orcaslicer-mcp`. Installed next to
# stock orca-slicer as `orca-slicer-mcp`; both share ~/.config/OrcaSlicer.
# Enable it in Preferences > Remote API. Upstream plans a built-in MCP server in
# OrcaSlicer 2.6.0; drop this module once that ships.
# Same XWayland/DMABUF wrapping as orca-slicer.nix, for the same NVIDIA bugs.
{ pkgs, lib, ... }:
let
  version = "2.5.0-mcp.20";
  pname = "orca-slicer-mcp";

  src = pkgs.fetchurl {
    url = "https://github.com/MaxEllis/OrcaSlicer/releases/download/v${version}/OrcaSlicer-MCP-${version}-linux-x64.AppImage";
    hash = "sha256-5KzRkJ6N+6MiziRL413GerWtI+Sr3mgt30NRNdDP7jk=";
  };

  appimageContents = pkgs.appimageTools.extract { inherit pname version src; };

  desktopItem = pkgs.makeDesktopItem {
    name = pname;
    exec = "${pname} %F";
    icon = pname;
    type = "Application";
    desktopName = "OrcaSlicer (MCP)";
    categories = [ "Utility" ];
    mimeTypes = [
      "model/stl"
      "application/vnd.ms-3mfdocument"
      "application/prs.wavefront-obj"
      "application/x-amf"
    ];
  };

  pkg = pkgs.appimageTools.wrapType2 {
    inherit pname version src;
    # The AppImage expects WebKitGTK 4.1 from the host.
    extraPkgs = p: [ p.webkitgtk_4_1 p.libsoup_3 ];
    extraInstallCommands = ''
      install -m 444 -D ${desktopItem}/share/applications/${pname}.desktop \
        $out/share/applications/${pname}.desktop
      install -m 444 -D ${appimageContents}/OrcaSlicer.png \
        $out/share/icons/hicolor/512x512/apps/${pname}.png
    '';
    meta = {
      mainProgram = pname;
      homepage = "https://github.com/MaxEllis/OrcaSlicer";
      license = lib.licenses.agpl3Only;
      platforms = [ "x86_64-linux" ];
    };
  };
in
{
  itera.users.lcleveland.packages = [
    (pkgs.symlinkJoin {
      name = pname;
      paths = [ pkg ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/${pname} \
          --set GDK_BACKEND x11 \
          --set WEBKIT_DISABLE_DMABUF_RENDERER 1
      '';
    })
    # uvx runs the orcaslicer-mcp connector (PyPI) for Claude Code.
    pkgs.uv
  ];
}
