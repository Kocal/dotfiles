{ config, lib, pkgs, profile, ... }:
let
  skill = "modern-web-guidance";

  # One copy per agent on the machine: Claude Code reads the repo's agents/skills, Codex reads ~/.agents/skills.
  installs =
    lib.optional config.dotfiles.claude.enable {
      dir = "${config.dotfiles.dir}/agents/skills";
      command = "npx -y modern-web-guidance@latest install -g -a claude-code --copy -y";
    }
    ++ lib.optional (profile == "boulot") {
      dir = "${config.home.homeDirectory}/.agents/skills";
      command = "npx -y modern-web-guidance@latest install -g -a codex -y";
    };

  checkSkill = pkgs.writeShellScript "modern-web-guidance-check" (lib.concatMapStrings (install: ''
    if [ ! -f "${install.dir}/${skill}/SKILL.md" ]; then
      echo "${skill}: skill absent, lancer: ${install.command}" >&2
    fi
  '') installs);
in
{
  dotfiles.agents.unversionedSkills = [ skill ];

  home.sessionVariables.DISABLE_TELEMETRY = "1";

  home.activation.modernWebGuidanceCheck =
    lib.hm.dag.entryAfter [ "writeBoundary" ] "$DRY_RUN_CMD ${checkSkill}";
}
