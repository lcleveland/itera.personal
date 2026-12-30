# omnigent (github:lcleveland/omnigent-nix) — the alpha AI-agent meta-harness,
# `omni`. Its host daemon and local server (127.0.0.1:6767) run as the flake's
# systemd user service below; the flake removes upstream's `omni host enable`.
# Harnesses come from PATH: claude via itera's ai.claude battery in common.nix.
# Update by `nix flake update omnigent-nix`.
{ config, inputs, ... }:
{
  imports = [ inputs.omnigent-nix.nixosModules.default ];

  programs.omnigent = {
    enable = true;
    harnesses.hermes.enable = true;
    harnesses.codex.enable = true;
    harnesses.pi.enable = true;
    # Systemd user unit instead of `omni` spawning its own daemon. startAtBoot lingers
    # the user so it runs before login; keyring-stored keys still need a login.
    service = {
      enable = true;
      users = [ "lcleveland" ];
      startAtBoot = true;
    };
  };

  # ~/.omnigent (chat.db + WAL, settings) and ~/omnigent-projects. Not
  # `itera.impermanence.homes.directories`: that replaces itera's curated list.
  # ~/.hermes, ~/.codex and ~/.pi are the harnesses' own state, which the flake leaves to us.
  itera.impermanence.users.lcleveland.directories = config.programs.omnigent.persistedHomePaths ++ [
    ".hermes"
    ".codex"
    ".pi"
  ];
}
