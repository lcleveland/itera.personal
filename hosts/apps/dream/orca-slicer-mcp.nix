# OrcaSlicer MCP build (MaxEllis fork with a Remote API on 127.0.0.1:13130), so
# Claude can drive the slicer through `uvx orcaslicer-mcp`. Replaces stock
# orca-slicer (2.5.3); runs as `orca-slicer-mcp` on ~/.config/OrcaSlicer.
# The launcher turns the Remote API on (localhost only) before each start; the
# connector reads the token from OrcaSlicer.conf by itself.
#
# TODO(orca 2.6.0): OrcaSlicer 2.6.0 ships its own MCP server (Preferences >
# General > AI features) and this fork goes unmaintained. When nixpkgs has
# orca-slicer >= 2.6.0 (scripts/check-pins.sh flags it): switch back to
# pkgs.orca-slicer with the GDK_BACKEND/WEBKIT wrapping below, enable the
# built-in server declaratively (find its conf keys like remote_api_* here),
# point Claude Code at it instead of `uvx orcaslicer-mcp`, drop pkgs.uv if
# nothing else needs it, and delete this module and its check-pins entries.
# Forced onto XWayland: as a native Wayland GTK client on the NVIDIA driver its
# wxWidgets/GL panels and WebKit pages render garbage and blank out on mouse
# movement; WebKit's DMABUF renderer also has to go (tested 2026-12-05, 2.5.3).
{ pkgs, lib, ... }:
let
  version = "2.5.4-mcp.27";
  pname = "orca-slicer-mcp";

  # Keeps the API token out of the repo and the store: reuse the one in
  # OrcaSlicer.conf, or mint one there. No conf yet (very first launch): the app
  # writes it on exit, and the next launch enables the API.
  enableRemoteApi = pkgs.writeShellScript "orca-enable-remote-api" ''
    conf="''${XDG_CONFIG_HOME:-$HOME/.config}/OrcaSlicer/OrcaSlicer.conf"
    [ -f "$conf" ] || exit 0
    jq=${lib.getExe pkgs.jq}
    token=$($jq -r '.app.remote_api_token // empty' "$conf") || exit 0
    [ -n "$token" ] || token=$(${pkgs.coreutils}/bin/od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
    tmp=$(mktemp "$conf.XXXXXX") || exit 0
    if $jq --arg t "$token" \
        '.app += {remote_api_enabled: true, remote_api_bind_lan: false, remote_api_token: $t}' \
        "$conf" > "$tmp"; then
      mv "$tmp" "$conf" # mktemp's 0600 also hides the token from other users
    else
      rm -f "$tmp"
    fi
  '';

  src = pkgs.fetchurl {
    url = "https://github.com/MaxEllis/OrcaSlicer/releases/download/v${version}/OrcaSlicer-MCP-${version}-linux-x64.AppImage";
    hash = "sha256-taRmTURElQdd2Ps5zQqoArJm0SPMSXuG1Z+bglgDD3g=";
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
    extraPkgs = p: [
      p.webkitgtk_4_1
      p.libsoup_3
    ];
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
  # Reads run without a prompt; anything that edits, slices, saves or deletes keeps asking.
  environment.etc."claude-code/managed-settings.d/orcaslicer-mcp.json".text = builtins.toJSON {
    permissions.allow = map (t: "mcp__orcaslicer__${t}") [
      "get_*"
      "list_*"
      "describe_*"
      "check_*"
      "compare_*"
      "search_*"
      "find_*"
      "browse_*"
      "consult"
      "recall_prints"
      "watch_events"
      "wait_for_printer"
      "render_plate"
      "diagnose_plate"
    ];
  };
  itera.users.lcleveland.packages = [
    (pkgs.symlinkJoin {
      name = pname;
      paths = [ pkg ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/${pname} \
          --run ${enableRemoteApi} \
          --set GDK_BACKEND x11 \
          --set WEBKIT_DISABLE_DMABUF_RENDERER 1
      '';
    })
    # uvx runs the orcaslicer-mcp connector (PyPI) for Claude Code.
    pkgs.uv
  ];
}
