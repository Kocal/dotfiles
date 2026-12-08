{ config, lib, pkgs, profile, ... }:
let
  skill = "modern-web-guidance";

  install = if profile == "perso" then {
    dir = "${config.dotfiles.dir}/agents/skills";
    command = "npx -y modern-web-guidance@latest install -g -a claude-code --copy -y";
  } else {
    dir = "${config.home.homeDirectory}/.agents/skills";
    command = "npx -y modern-web-guidance@latest install -g -a codex -y";
  };

  checkSkill = pkgs.writeShellScript "modern-web-guidance-check" ''
    if [ ! -f "${install.dir}/${skill}/SKILL.md" ]; then
      echo "${skill}: skill absent, lancer: ${install.command}" >&2
    fi
  '';
in
{
  dotfiles.agents.unversionedSkills = [ skill ];

  home.sessionVariables.DISABLE_TELEMETRY = "1";

  home.activation.modernWebGuidanceCheck =
    lib.hm.dag.entryAfter [ "writeBoundary" ] "$DRY_RUN_CMD ${checkSkill}";
}
