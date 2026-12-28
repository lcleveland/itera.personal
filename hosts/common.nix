# Settings shared by every host. itera's opinionated defaults are already on
# (opt-out via mkDefault); this file only sets what deviates from them plus the
# single user.
{ config, inputs, lib, ... }:
{
  # Apps shared by every host, migrated from the old eiros.users.{personal,work}
  # repos. One module per app under ./apps/common. Folder rule: a file under
  # hosts/apps/<x>/ is imported only by hosts/<x>.nix (common.nix for common,
  # work.nix for work). Only the import keeps work software off dream, and a stray
  # one evaluates silently, so check that this prints only hosts/work.nix:
  #   grep -rlE '^\s*\.(/hosts)?/apps/work/' hosts/ flake.nix
  imports = [
    ./apps/common/teams.nix
    ./apps/common/zoom.nix
    ./apps/common/chrome.nix
    ./apps/common/yubico.nix
    ./apps/common/onlyoffice.nix
    ./apps/common/bruno.nix
    ./apps/common/caido.nix
    ./apps/common/obs.nix
    ./apps/common/netskope-mcp.nix
    ./apps/common/ninjaone-mcp.nix
    ./apps/common/freshservice-mcp.nix
    ./apps/common/falcon-mcp.nix
    ./apps/common/reddit-mcp.nix
    ./apps/common/paperclip.nix
    ./apps/common/sshpass.nix
    inputs.ninjarmm-ncplayer.nixosModules.default
    # OMNIKEY reader + fob inventory scanner (omnikey-fob).
    ./apps/common/smartcard-reader.nix
  ];

  # Every enabled `services.*-mcp` binds a loopback port (`port`, or the tail of
  # `http.addr`). Two on one port is a silent runtime failure, so fail eval instead.
  assertions =
    let
      ports = lib.mapAttrs (_: s: toString (s.port or (lib.last (lib.splitString ":" s.http.addr)))) (
        lib.filterAttrs (n: s: lib.hasSuffix "-mcp" n && s.enable or false) config.services
      );
    in
    [
      {
        assertion = lib.allUnique (lib.attrValues ports);
        message = "MCP loopback ports clash: ${builtins.toJSON ports}";
      }
    ];

  # Claude Code, both ways — all from itera's `itera.ai.claude.enable` battery
  # (set below), so nothing is installed by hand here:
  #   - claude-code      the `claude` CLI, a terminal tool (also usable in Zed's
  #                      built-in terminal). Ships `pkgs.claude-code` system-wide
  #                      AND, under itera's default-on impermanence, persists the
  #                      per-user state (~/.claude, ~/.claude.json) so the login
  #                      survives the wiped root. Unfree; itera.nix.allowUnfree is
  #                      on by default.
  #   - claude-agent-acp the ACP adapter that plugs Claude Code into Zed's agent
  #                      panel. `itera.ai.claude.acp.enable` defaults to
  #                      `itera.ai.claude.enable`, so enabling the CLI brings the
  #                      adapter too; with the editor battery on (default) itera
  #                      auto-registers it under Zed's `agent_servers` — no manual
  #                      package or per-user `agentServers` block needed.
  #
  # NixOS note: the Zed docs/gists point agent_servers at
  # `npx @agentclientprotocol/claude-agent-acp` — DON'T. npx downloads an unpatched
  # prebuilt binary that dies on NixOS. itera's battery instead points Zed at the
  # Nix `claude-agent-acp` binary, which uses the Nix `claude-code`.
  #
  # Auth: Zed's in-thread "Authenticate" flow is buggy (and on NixOS can trigger
  # the download above), so log in ONCE with `claude` in a terminal (`/login`);
  # that writes ~/.claude, which the ACP agent reuses — no in-app auth needed.

  # Git identity for lcleveland. No upstream itera battery for this yet, so write
  # ~/.gitconfig directly through the user's hjem home (re-linked every boot, so
  # it needs no impermanence persistence).
  hjem.users.lcleveland.files.".gitconfig".text = ''
    [user]
    	name = Lyle Cleveland
    	email = lyle.cleveland@proton.me
  '';

  # NinjaOne remote session player: installs `ncplayer` (FHS-wrapped RPM) and
  # registers it as the ninjarmm:// URL handler. Module comes from the
  # ninjarmm-ncplayer flake input, imported above for every host.
  programs.ninjarmm-ncplayer.enable = true;

  # Workaround: ncplayer leaves Shift stuck when right Shift is used, so remap
  # right Shift to left Shift at the device level (below Wayland/XWayland).
  # TODO: periodically try reverting this after ncplayer updates to see if
  # NinjaOne has fixed it upstream.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.rightshift = "leftshift";
    };
  };

  # NumLock on at the login screen too. The greeter runs its own mango instance
  # that never reads the per-user extraConfig below. itera sets customConfig with
  # mkDefault, so this also has to be mkDefault (same priority) or it replaces
  # itera's monitor/xkb lines instead of being appended to them.
  programs.dms-greeter.compositor.customConfig = lib.mkDefault (lib.mkAfter "numlock_on=1");

  itera = {
    # Claude Code CLI, system-wide + state persisted across the wiped root.
    ai.claude.enable = true;

    # Pin the NixOS release the stateful data matches. Set ONCE at install time.
    nix.stateVersion = "25.11";

    # The `itera` command's rebuild/update verbs (and a bare `nh os switch`)
    # build from this flake. Point it at the GitHub remote so rebuilds need no
    # checkout on disk: `itera rebuild` builds the pushed revision, and being a
    # remote ref, `itera update` uses `--refresh` (fetch the newest pushed
    # revision) rather than bumping a local flake.lock. `itera.update.configuration`
    # is per-host (see hosts/*.nix) because the flake attribute (dream/framework)
    # differs from the hostname.
    update.flake = "github:lcleveland/itera.personal";

    # Most machines here are AMD; mkDefault so a host genuinely can override it
    # (x1yoga sets "intel"). Without the mkDefault this is a plain definition and
    # an overriding host errors out with a conflict instead.
    hardware.cpu = lib.mkDefault "amd";

    # Desktop: mango (dwl/wlroots) + DankMaterialShell. mango is opt-in.
    desktop.mango.enable = true;

    users.lcleveland = {
      description = "Lyle Cleveland";
      extraGroups = [
        "wheel"
        "networkmanager"
        "video"
        "audio"
        "libvirtd"
        "docker"
        "input"
      ];
      # First-boot password. Defaults to the username ("lcleveland"); CHANGE IT
      # after the first login with `passwd`. (A secrets-managed password can be
      # added later — e.g. agenix + users.users.lcleveland.hashedPasswordFile.)
      initialPassword = "lcleveland";

      # NumLock on at session start (mango defaults numlock_on=0). extraConfig is
      # `lines`, so this merges with any host-level extraConfig (e.g. framework).
      programs.mango.extraConfig = "numlock_on=1";

      # Claude Code is registered in Zed's agent panel automatically by itera's
      # ACP battery (see the Claude note at the top of this file) — no per-user
      # `programs.zed.agentServers.claude` block is needed.
    };
  };
}
