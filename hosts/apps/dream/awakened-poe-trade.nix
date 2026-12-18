# Awakened PoE Trade (Path of Exile price-check overlay), wrapped to disable the
# GPU and the in-game overlay.
#
# nixpkgs marks 3.30.103 insecure: its AppImage bundles Electron 40.10.6, which
# is EOL. User accepted that on 2026-12-18 (no newer upstream release). The permit
# names the exact version, so the next release fails eval and gets re-checked.
{ pkgs, ... }:
{
  nixpkgs.config.permittedInsecurePackages = [ "awakened-poe-trade-3.30.103" ];

  itera.users.lcleveland.packages = [
    (pkgs.symlinkJoin {
      name = "awakened-poe-trade";
      paths = [ pkgs.awakened-poe-trade ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/awakened-poe-trade \
          --add-flags "--disable-gpu --no-overlay"
      '';
    })
  ];
}
