# Paperclip — AI agent companies, as a hardened system service. Dream-only.
#
# The packaging + services.paperclip module live in github:lcleveland/snow-agency
# (pinned to build/mvp until PR #23 merges; then drop the branch from the url).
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
    # docs/trust-model.md. Hermes also wants
    # /var/lib/paperclip/.hermes/config.yaml with security.allow_lazy_installs:
    # false (docs/hermes.md).
    adapters.claude_local.enable = true;
    adapters.hermes_local.enable = true;
  };

  # Root is tmpfs: keep Paperclip's instance state and its database.
  itera.impermanence.directories = [
    "/var/lib/paperclip"
    config.services.postgresql.dataDir
  ];
}
