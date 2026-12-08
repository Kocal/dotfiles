# Creating a pull request with `gh`

The workflow rules, one PR = one commit, the filled-in repo template inside the commit body, fork as `origin` and never pushing to `upstream`, are set in `CLAUDE.md`. This file is about how `gh pr create` behaves under those rules and where it bites.

## The commit message is the PR

`gh pr create --fill` copies the single commit's subject to the PR title and its body to the PR body. Everything a reviewer will read therefore has to be in that commit before you run it.

1. Find the repo's template: `.github/PULL_REQUEST_TEMPLATE.md`, `.github/PULL_REQUEST_TEMPLATE/*.md`, or `docs/PULL_REQUEST_TEMPLATE.md`. From outside a checkout:

   ```bash
   gh api repos/OWNER/REPO/contents/.github/PULL_REQUEST_TEMPLATE.md --jq .content | base64 -d
   ```

2. Squash to one commit and write the message: subject in the repo's convention, then the template's table or checklist answered for this PR, then the description. Keep the rows verbatim and drop the `<!-- ... -->` hints, which speak to the author rather than the reader. Keep whatever closing keyword the template asks for: a Symfony `| Issues | Fix #1234` row that loses its `Fix #` stops closing the issue on merge, and someone has to close it by hand.

3. Write the message to a file rather than fighting shell quoting over multi-line Markdown, and preview before committing to it:

   ```bash
   git commit -F msg.txt                         # or: git commit --amend -F msg.txt
   gh pr create --dry-run --fill --assignee @me  # prints the PR it would create, creates nothing
   gh pr create --fill --assignee @me
   ```

## Shape the description for a human

GitHub renders the commit body with no extra spacing, so consecutive sentences fuse into one solid block. Four long sentences become a six-line wall that a reviewer skims and abandons, however accurate every word is.

Give each long sentence its own paragraph, with a blank line between them. The break goes *between* two sentences, never inside one: the no-hard-wrap rule still holds, and every paragraph stays a single unwrapped line.

Budget three paragraphs at most, one or two sentences each. When a sentence joins two ideas with a comma plus "and" or "so", split it at the comma. Whatever still does not fit belongs in the documentation, the CHANGELOG, or a PR comment, not in the description.

Reads as a wall:

> UX Turbo now allows symfony/mercure-bundle 0.6, which requires the Mercure component 0.9. MercureBundle 0.6 makes the Mercure protocol 1.0 the default, and UX Turbo 3.6 already speaks that protocol in `turbo_stream_from()` and `<twig:Turbo:Stream:From>`, so the package needs no code change. The test kernel gains a hub that states `protocol_version: '0.x'`, next to the existing hub that states `'1.0'`, and every protocol test now names the hub it targets.

Reads in three glances:

> UX Turbo now allows MercureBundle 0.6, which requires the Mercure component 0.9.
>
> MercureBundle 0.6 makes the Mercure protocol 1.0 the default. UX Turbo already speaks it, so no code change is needed.
>
> The test kernel now pins one hub per protocol, and every protocol test names the hub it targets.

## Why `--fill` alone

`--fill` reads git and ignores the repo template. That is deliberate and it is what you want here, since the commit body already carries the filled-in template.

Do not add `--body` or `--body-file` on top. `gh` does not merge the two: a `--title` or `--body` passed alongside `--fill` takes precedence and overwrites the autofilled content, so the carefully built commit body silently never reaches the PR. `--template` is for the interactive editor flow and stays opt-in.

`--fill` maps subject and body cleanly only when the branch holds exactly one commit. With several, `gh` falls back to the branch name as the title and a bullet list of commit subjects as the body. That is the mechanical reason behind the one-commit rule, on top of it being house style.

When the default is wrong: `--fill-first` uses only the first commit, `--fill-verbose` concatenates every commit's subject and body.

## Pushing from a fork

`origin` is the fork, `upstream` is canonical, and `gh` defaults the *base* repo to upstream. That mismatch is what produces `Head sha can't be blank` or `No commits between ...`: an unqualified `--head my-branch` sends `gh` looking for the branch in upstream, where it does not exist.

Check the ground first:

```bash
git remote -v                                         # origin = fork, upstream = canonical
gh repo view --json nameWithOwner -q .nameWithOwner   # gh's default base repo
```

Then either form works:

```bash
gh pr create --fill --assignee @me                     # branch tracks origin, gh resolves the head itself
gh pr create --fill --assignee @me --base main --head FORK_OWNER:BRANCH
```

`--head user:branch` accepts only a **user** as the owner. A fork living under an organisation cannot be expressed this way (cli/cli#10093), so let auto-detection handle it, which means making sure the branch is pushed and tracking `origin` before calling `gh pr create`.

Pushing and opening the PR are the user's to run. Print the push command, then the `gh pr create` command with `--assignee @me`, and hand both over.
