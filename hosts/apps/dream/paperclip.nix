# Paperclip — AI agent companies, as a hardened system service. Dream-only.
#
# The packaging + services.paperclip module live in github:lcleveland/snow-agency.
# Authenticated on 127.0.0.1:3100 (loopback only), local PostgreSQL. The module
# creates admin@paperclip.local before the server starts; first password:
#
#   sudo cat /var/lib/paperclip/instances/default/secrets/admin-password
{ config, inputs, ... }:
{
  imports = [ inputs.snow-agency.nixosModules.default ];

  services.paperclip = {
    enable = true;

    # Provider keys as KEY=value lines (can be empty: claude can also use a
    # setup-token from the UI). Must exist before the first rebuild:
    #
    #   sudo install -m 0400 /dev/null /persist/secrets/paperclip.env
    environmentFiles = [ "/persist/secrets/paperclip.env" ];

    # Every agent can read every secret on the instance; see snow-agency's
    # docs/trust-model.md. OpenCode is the local-model adapter: with
    # services.ollama on (itera.ai.ollama, hosts/dream.nix) the module points it
    # at Ollama, so Add Agent -> OpenCode lists every pulled model as
    # ollama/<name>.
    # Record browser-login Claude runs at Claude Code's reported (API list) cost,
    # counted toward budgets. Right for usage-billed Enterprise seats; on
    # Pro/Max it overstates spend (snow-agency docs/operations.md, Costs).
    claudeUsageBilled = true;

    adapters.claude_local.enable = true;
    adapters.opencode_local.enable = true;
    # GitHub Copilot on Paperclip's runner lane (pinned Copilot build). Sign in
    # with a Copilot token connection in the agent's settings. Host-wide: this
    # turns on programs.nix-ld, so generic Linux binaries (including ones agents
    # download) run on dream.
    adapters.paperclip_runner.enable = true;
  };

  # Root is tmpfs: keep Paperclip's instance state and its database.
  itera.impermanence.directories = config.services.paperclip.persistedPaths;
}
