{ config, lib, pkgs, profile, ... }:
let
  skill = "rsdoctor-analysis";

  install = if profile == "perso" then {
    dir = "${config.dotfiles.dir}/agents/skills";
    command = "pnpm dlx skills add rstackjs/agent-skills --skill ${skill} -g -a claude-code --copy -y";
  } else {
    dir = "${config.home.homeDirectory}/.agents/skills";
    command = "npx -y skills add rstackjs/agent-skills --skill ${skill} -g -a codex -y";
  };

  checkSkill = pkgs.writeShellScript "rsdoctor-analysis-check" ''
    if [ ! -f "${install.dir}/${skill}/SKILL.md" ]; then
      echo "${skill}: skill absent, lancer: ${install.command}" >&2
    fi
  '';
in
{
  dotfiles.agents.unversionedSkills = [ skill ];

  home.activation.rsdoctorAnalysisCheck =
    lib.hm.dag.entryAfter [ "writeBoundary" ] "$DRY_RUN_CMD ${checkSkill}";
}
