# paperclip-m365 — read-only Microsoft 365 (mail + SharePoint/OneDrive) for
# Paperclip agents: Softeria's ms-365-mcp-server in app mode (client
# credentials, no device code — the tenant blocks it), behind mcp-proxy because
# app mode is stdio-only and Paperclip connectors want a URL. Dream only.
#
# Access is the Entra app "paperclip-m365": Graph application permission
# Sites.Read.All (every site and every OneDrive), plus Mail.Read granted ONLY
# via Exchange RBAC for Applications, scoped to members of the mail-enabled
# group paperclip-m365-mailboxes. Never grant Mail.Read in Entra too: the two
# union and the scope stops protecting anything.
#
# Runs as its own DynamicUser, so the cert is not in the paperclip unit and
# agents can't copy it. In Paperclip: Plugins > Add > MCP server URL >
# http://127.0.0.1:8240/mcp, sign-in "No sign-in needed".
#
# Cert (RSA key + cert, one PEM), before the first rebuild:
#   sudo install -m 0400 paperclip-m365-cert.pem /persist/secrets/paperclip-m365-cert.pem
{ pkgs, ... }:
let
  version = "0.208.4"; # @softeria/ms-365-mcp-server; bump with scripts/check-pins.sh
  port = "8240";
in
{
  systemd.services.paperclip-m365 = {
    description = "Read-only Microsoft 365 MCP for Paperclip";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = [ pkgs.nodejs ];
    environment = {
      MS365_MCP_APP_MODE = "true";
      MS365_MCP_ORG_MODE = "true";
      READ_ONLY = "true";
      MS365_MCP_NO_DELETE = "true";
      MS365_MCP_ALLOWED_SCOPES = "Mail.Read Sites.Read.All";
      MS365_MCP_TENANT_ID = "4897871c-030f-4bb7-bef7-4c527bdb7dce";
      MS365_MCP_CLIENT_ID = "TODO-paperclip-m365-client-id";
      MS365_MCP_CLIENT_CERTIFICATE_PATH = "%d/cert";
      npm_config_cache = "%C/paperclip-m365/npm";
      HOME = "%S/paperclip-m365";
    };
    serviceConfig = {
      # shortcut: unauthenticated loopback port, so any local process can read
      # what the app can; fine on single-user dream, add auth before multi-user hosts.
      ExecStart = "${pkgs.mcp-proxy}/bin/mcp-proxy --host 127.0.0.1 --port ${port} --pass-environment -- npx --yes @softeria/ms-365-mcp-server@${version}";
      LoadCredential = "cert:/persist/secrets/paperclip-m365-cert.pem";
      DynamicUser = true;
      StateDirectory = "paperclip-m365";
      CacheDirectory = "paperclip-m365";
      Restart = "on-failure";
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      NoNewPrivileges = true;
    };
  };
}
