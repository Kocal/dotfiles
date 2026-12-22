Review the pull request `$ARGUMENTS` (a number, or a full GitHub URL) with full access to its files and git history. Report only: change nothing and post nothing.

## Setup

- Check the PR out in its own worktree, so my current branch and uncommitted work stay untouched: `gh pr checkout <number> --worktree .claude/worktrees/pr<number>`. If that worktree already exists, reuse it.
- Diff against the PR's real base, freshly fetched, never a local branch that may be stale and never a hardcoded `main`: read `baseRefName` with `gh pr view`, run `git fetch <canonical remote> <baseRefName>`, then `git diff FETCH_HEAD...HEAD`.

## What a good review does

It judges whether the PR does what its description claims, and finds what would break: bugs, security problems, missing tests, public API or config changes nobody mentions. Read the surrounding code, not only the hunks. Confirm each issue against the code before reporting it, and say what you could not check. Also say where the description, the code, the tests and the docs disagree.

## Output

- **Overview**: what the PR does and why
- **Issues**: one line each, severity-tagged, with `path:line`
- **Suggestions**: non-blocking improvements
- **Verdict**: approve / request changes / needs discussion

Leave the worktree in place if I am likely to ask for changes on the branch, otherwise remove it with `git worktree remove`.
