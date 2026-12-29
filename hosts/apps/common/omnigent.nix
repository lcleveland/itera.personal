# omnigent (github:lcleveland/omnigent-nix) — the alpha AI-agent meta-harness,
# `omni`. It starts its own host daemon and local server (127.0.0.1:6767); there
# is no systemd unit, and don't run `omni host enable` (its unit points at a store
# path that breaks after GC). Harnesses come from PATH: claude via itera's
# ai.claude battery in common.nix. Update by `nix flake update omnigent-nix`.
{ config, inputs, ... }:
{
  imports = [ inputs.omnigent-nix.nixosModules.default ];

  programs.omnigent.enable = true;

  # ~/.omnigent (chat.db + WAL, settings) and ~/omnigent-projects. Not
  # `itera.impermanence.homes.directories`: that replaces itera's curated list.
  itera.impermanence.users.lcleveland.directories = config.programs.omnigent.persistedHomePaths;
}
