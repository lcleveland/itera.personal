# reddit-mcp-server (github:jordanburke/reddit-mcp-server) — read Reddit from
# Claude Code. Keyless: no REDDIT_* credentials are set, so it reads through
# Reddit's public feeds and the Arctic Shift archive; the write tools and the
# few OAuth-only reads (trending subreddits, flairs, get_me) stay unavailable.
# Reddit ended RSS on 2026-11-13, so ranked listings fall back to a subreddit's
# newest posts and there is no keyless home feed.
#
# Same shape as orca-slicer-mcp's `uvx orcaslicer-mcp`: a pinned launcher that
# fetches the published npm package on first run. It is plain JS (no native
# deps), so npx is fine here, unlike claude-agent-acp in common.nix. Register
# once per host (stdio):
#
#   claude mcp add --scope user reddit -- reddit-mcp-server
{ pkgs, ... }:
let
  version = "2.2.0"; # bump with scripts/check-pins.sh
in
{
  # Reads run without a prompt; create/edit/delete/save/reply keep asking.
  environment.etc."claude-code/managed-settings.d/reddit-mcp.json".text = builtins.toJSON {
    permissions.allow = map (t: "mcp__reddit__${t}") [
      "get_*"
      "browse_*"
      "search_*"
      "test_*"
    ];
  };
  itera.users.lcleveland.packages = [
    (pkgs.writeShellScriptBin "reddit-mcp-server" ''
      # ~/.npm sits on the noexec tmpfs /home (npx's bin then fails "Permission
      # denied") and is wiped each boot; ~/.cache is persisted and exec.
      export npm_config_cache="''${XDG_CACHE_HOME:-$HOME/.cache}/npm"
      exec ${pkgs.nodejs}/bin/npx --yes reddit-mcp-server@${version} "$@"
    '')
  ];
}
