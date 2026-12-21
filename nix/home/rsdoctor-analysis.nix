{ config, lib, pkgs, profile, ... }:
let
  skill = "rsdoctor-analysis";

  # pnpm comes with Vite+, which only perso has.
  runner = if profile == "perso" then "pnpm dlx" else "npx -y";

  # One copy per agent on the machine: Claude Code reads the repo's agents/skills, Codex reads ~/.agents/skills.
  installs =
    lib.optional config.dotfiles.claude.enable {
      dir = "${config.dotfiles.dir}/agents/skills";
      command = "${runner} skills add rstackjs/agent-skills --skill ${skill} -g -a claude-code --copy -y";
    }
    ++ lib.optional (profile == "boulot") {
      dir = "${config.home.homeDirectory}/.agents/skills";
      command = "${runner} skills add rstackjs/agent-skills --skill ${skill} -g -a codex -y";
    };

  checkSkill = pkgs.writeShellScript "rsdoctor-analysis-check" (lib.concatMapStrings (install: ''
    if [ ! -f "${install.dir}/${skill}/SKILL.md" ]; then
      echo "${skill}: skill absent, lancer: ${install.command}" >&2
    fi
  '') installs);
in
{
  dotfiles.agents.unversionedSkills = [ skill ];

  home.activation.rsdoctorAnalysisCheck =
    lib.hm.dag.entryAfter [ "writeBoundary" ] "$DRY_RUN_CMD ${checkSkill}";
}
