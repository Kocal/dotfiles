{ config, inputs, lib, pkgs, profile, ... }:
let
  agentsLink = path: config.lib.file.mkOutOfStoreSymlink "${config.dotfiles.dir}/agents/${path}";

  skillsIn = dir: lib.filterAttrs
    (name: type: type == "directory" && builtins.pathExists "${dir}/${name}/SKILL.md")
    (builtins.readDir dir);

  pluginSkills = lib.foldl'
    (skills: input: skills // lib.mapAttrs (name: _: "${input}/skills/${name}") (skillsIn "${input}/skills"))
    { }
    [ inputs.chrome-devtools-mcp inputs.i-have-adhd inputs.symfony-ux-skills inputs.symfony-contribution-skills ];

  repoSkills = lib.mapAttrs (name: _: agentsLink "skills/${name}") (skillsIn ../../agents/skills);

  skillFiles = lib.mapAttrs'
    (name: source: lib.nameValuePair ".agents/skills/${name}" { inherit source; })
    (pluginSkills // repoSkills);

  codexAgents = pkgs.runCommand "codex-agents" { nativeBuildInputs = [ pkgs.gawk pkgs.jq pkgs.yq-go ]; } ''
    mkdir -p $out
    for file in ${../../agents/subagents}/*.md; do
      name="$(basename "$file" .md)"
      body="$(awk '
        /^---[[:space:]]*$/ && fm < 2 { fm++; next }
        fm < 2 { next }
        /^## Update Your Agent Memory/ { skip = 1; next }
        /^## / { skip = 0 }
        !skip { print }
      ' "$file")"
      yq --front-matter=extract -o=json '.' "$file" \
        | jq --arg name "$name" --arg body "$body" \
          '{ name: (.name // $name), description, developer_instructions: ($body | sub("^\\s+"; "")) }' \
        | yq -p json -o toml '.' > "$out/$name.toml"
    done
  '';

  bashDenies = lib.concatMap
    (rule: let m = builtins.match "Bash\\((.*)\\)" rule; in lib.optional (m != null) (lib.head m))
    (lib.importJSON ./claude/settings.json).permissions.deny;

  # Codex rules match literal prefixes only: drop the trailing `*`, and for `x | sh` forbid the piped-into command.
  toPrefix = command:
    let
      piped = builtins.match ".* \\| ([^ ]+)" command;
      words = lib.filter (w: w != "*") (lib.splitString " " (if piped != null then lib.head piped else command));
    in
    lib.optional (!lib.any (lib.hasInfix "*") words) words;

  rules = lib.concatMapStrings
    (pattern: ''
      prefix_rule(
          pattern = ${builtins.toJSON pattern},
          decision = "forbidden",
          justification = "Denied by permissions.deny in nix/home/claude/settings.json",
      )
    '')
    (lib.concatMap toPrefix bashDenies);

  # The chrome-devtools wrapper may start Chrome Canary and resolve the npm package before it answers.
  mcpServers = lib.mapAttrs
    (_: s: { inherit (s) command args env; startup_timeout_sec = 30; })
    config.dotfiles.agents.mcpServers;

  mcpServersJson = pkgs.writeText "codex-mcp-servers.json" (builtins.toJSON mcpServers);

  mergeConfig = pkgs.writeShellScript "codex-merge-config" ''
    set -euo pipefail
    export PATH="${lib.makeBinPath [ pkgs.coreutils pkgs.diffutils pkgs.jq pkgs.yq-go ]}:$PATH"
    config="$HOME/.codex/config.toml"
    mkdir -p "$(dirname "$config")"
    [ -f "$config" ] || : > "$config"
    if ! current="$(yq -p toml -o json '.' "$config" 2>/dev/null)"; then
      echo "codex: ~/.codex/config.toml n'est pas du TOML valide, fusion ignorée" >&2
      exit 0
    fi

    tmp="$(mktemp "$config.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT
    # yq writes keys in their JSON order, and a plain key written after a table header lands in that table.
    if ! printf '%s' "$current" | jq --slurpfile servers ${mcpServersJson} '
        def istable: type == "object" or (type == "array" and length > 0 and all(.[]; type == "object"));
        def tableslast:
          if type == "object" then
            to_entries | map(.value |= tableslast)
            | map(select(.value | istable | not)) + map(select(.value | istable))
            | from_entries
          elif type == "array" then map(tableslast)
          else . end;
        (. // {})
        | .mcp_servers = ((.mcp_servers // {}) + $servers[0])
        | .analytics.enabled = false
        | tableslast
      ' | yq -p json -o toml '.' > "$tmp" || [ ! -s "$tmp" ]; then
      echo "codex: la fusion a échoué, config.toml inchangé" >&2
      exit 0
    fi
    cmp -s "$tmp" "$config" || mv "$tmp" "$config"
  '';
in
{
  config = lib.mkIf (profile == "boulot") {
    home.file = {
      ".codex/AGENTS.md".source = agentsLink "AGENTS.md";
      ".codex/prompts".source = agentsLink "commands";
      ".codex/agents" = { source = codexAgents; recursive = true; };
      ".codex/rules/dotfiles.rules".text = rules;
    } // skillFiles;

    # Codex writes trusted projects and notices back into config.toml, so it is
    # merged at every switch instead of symlinked. Only the keys set here change.
    home.activation.codexConfig =
      lib.hm.dag.entryAfter [ "writeBoundary" ] "$DRY_RUN_CMD ${mergeConfig}";
  };
}
