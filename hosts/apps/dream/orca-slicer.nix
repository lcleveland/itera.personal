# OrcaSlicer (FDM/resin 3D-print slicer).
#
# Forced onto XWayland: as a native Wayland GTK client on the NVIDIA driver its
# wxWidgets/GL panels and WebKit pages (home tab, setup wizard) render garbage
# and blank out on mouse movement. XWayland alone was not enough: WebKit's
# DMABUF renderer also has to go (tested 2026-12-05, orca-slicer 2.5.3).
{ pkgs, ... }:
{
  itera.users.lcleveland.packages = [
    (pkgs.symlinkJoin {
      name = "orca-slicer";
      paths = [ pkgs.orca-slicer ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/orca-slicer \
          --set GDK_BACKEND x11 \
          --set WEBKIT_DISABLE_DMABUF_RENDERER 1
      '';
    })
  ];
}
