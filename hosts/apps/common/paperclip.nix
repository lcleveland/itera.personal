# Paperclip — AI agent companies, as a hardened system service. Every host
# (dream + the work laptops); Copilot is dream-only, in hosts/dream.nix.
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
    # setup-token from the UI). Must exist on each host before the first
    # rebuild that enables this:
    #
    #   sudo install -m 0400 /dev/null /persist/secrets/paperclip.env
    environmentFiles = [ "/persist/secrets/paperclip.env" ];

    # Every agent can read every secret on the instance; see snow-agency's
    # docs/trust-model.md. OpenCode: where services.ollama is on (dream, via
    # itera.ai.ollama) the module points it at Ollama, so Add Agent -> OpenCode
    # lists every pulled model as ollama/<name>; on the laptops (no Ollama) it
    # only has the providers you give it.
    # Record browser-login Claude runs at Claude Code's reported (API list) cost,
    # counted toward budgets. Right for usage-billed Enterprise seats; on
    # Pro/Max it overstates spend (snow-agency docs/operations.md, Costs).
    claudeUsageBilled = true;

    # Headless Chromium behind Playwright MCP at http://127.0.0.1:8931/mcp, profile
    # in /var/lib/paperclip/browser (persisted with the rest). In Paperclip add it
    # as a remote MCP connection (that URL, no auth) and assign it per agent.
    # Sign in to sites with `sudo paperclip-browser-login` + an SSH tunnel to
    # 9222 and chrome://inspect. No auth on the port: any local user or agent can
    # drive the signed-in browser, so use least-privilege service accounts.
    browser.enable = true;

    adapters.claude_local.enable = true;
    adapters.opencode_local.enable = true;
  };

  # Root is tmpfs: keep Paperclip's instance state and its database.
  itera.impermanence.directories = config.services.paperclip.persistedPaths;
}
