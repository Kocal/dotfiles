{ config, lib, pkgs, ... }:
let
  skill = "rsdoctor-analysis";

  checkSkill = pkgs.writeShellScript "rsdoctor-analysis-check" ''
    if [ ! -f "${config.dotfiles.dir}/agents/skills/${skill}/SKILL.md" ]; then
      echo "${skill}: skill absent, lancer: pnpm dlx skills add rstackjs/agent-skills --skill ${skill} -g -a claude-code --copy -y" >&2
    fi
  '';
in
{
  dotfiles.agents.unversionedSkills = [ skill ];

  home.activation.rsdoctorAnalysisCheck =
    lib.hm.dag.entryAfter [ "writeBoundary" ] "$DRY_RUN_CMD ${checkSkill}";
}
