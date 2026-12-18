These rules win over any skill or plugin that says otherwise, notably on pushing, merging, worktree location, code comments and TwigComponent props.

## Output style

- Always follow the rules in the `i-have-adhd:i-have-adhd` skill: action-first, numbered steps, no preamble, no closers, state restated each turn.

## Development loop

- Load the matching skill before editing a file or choosing how to build something. The edit itself is the trigger, not only the start of the task, and this holds while executing a plan.

    | Before you touch | Load |
    |---|---|
    | HTML, CSS, Twig markup or client-side JS/TS (UI, forms, dialogs, popovers, accessibility, dates), except copy-only or rename-only edits | `modern-web-guidance` |
    | A Stimulus controller, Turbo, a TwigComponent or LiveComponent, or any other Symfony UX package | `stimulus`, `turbo`, `twig-component`, `live-component`, the matching `ux-*` skill (`symfony-ux` when unsure) |
    | PHP or `.rst` docs for a pull request to Symfony itself (core, bundles, UX, AI) | `symfony-code-contribution`, `symfony-docs-contribution` |
    | Something slow, a benchmark, memory use | `sf-performance-optimization` |
    | Core Web Vitals: field data from Sentry, or LCP in the lab | `sentry-web-vitals`, `debug-optimize-lcp` |

- A plan that touches front-end files names the matching skill from this table in each such task, so execution loads it.
- Before handing back, run the project's checks. Look in this order: its `AGENTS.md`, the `composer.json` and `package.json` scripts, the `Makefile`, the CI workflow. Report what ran and what failed.
- After a UI change, open the page in the chrome-devtools browser and read the console. Load `a11y-debugging` when the change touches interaction or forms.

## Sessions & context

- Every API call re-reads the whole conversation, so context size drives cost. When a task is done and the next request is unrelated, suggest a fresh session (`/clear` in Claude Code) instead of carrying the old context along.
- When I resume a long session after a break, suggest writing a short handoff note (the `claude-mem:handoff` skill where it exists) and continuing in a fresh session that reads it.
- Delegate wide reading whose result fits in a summary (many files, long logs, broad searches) to a subagent. Keep targeted lookups inline.
- A subagent sees none of the conversation: its brief carries every fact it needs (ticket key, IDs, file paths, decisions already made).

## Code

- Code comments: none by default. Write one only when the "why" is non-obvious and absent from the code, in one short line. A comment never restates the code, cites a ticket number or states obvious context.
- A comment describes what the code actually does: no guessing, no extrapolating from a name, no claim carried over from before an edit. If you cannot verify it, leave it out.
- Leave existing comments as they are. Rewrite, reword or move one only when the code it documents changed and the comment is now wrong.
- Identifiers in English: files, functions, methods, properties, variables, constants, Stimulus targets, values and actions. Comments and UI copy follow the project's language. Business vocabulary the codebase already names in another language (entities, enums) keeps that name.
- Front-end code (Stimulus controllers, components, any JS/TS file): the controller stays thin, wiring only (targets, events, calls). Every piece of logic goes into its own small module, written that way from the first draft and not after review: parsing, formatting, computation, storage access, CSS/DOM reads, third-party plugins. Put it in the shared folder when it is generic, in the domain folder only when it is truly domain-specific, and give each module a unit test. Code copied from a third-party kit or library (kept close to upstream to stay resynchronisable) is exempt.
- Translation keys: always the full key as a literal (`'cart.summary.title' | trans`), never built by concatenation, `sprintf()` or a template literal. A built key cannot be found by grep or by the IDE. When the key depends on an enum, a method with a `match` returns the full key for each case. Look for an existing key to reuse before adding one.
- Database migrations: once a migration has shipped, its SQL is never edited, any change goes into a new migration. The migration class carries a docblock saying what it does and why; this one is required, the zero-comment default does not apply to it.

## Tests

- Unit tests follow arrange / act / assert, as three blocks separated by a blank line. Arrange puts the data and the object under test in variables. Act stores the result of the call under test in a variable. Assert only asserts and never repeats the call. An expected exception (`expectException()`) goes right before the act.

    ```php
    $slugger = new Slugger();

    $slug = $slugger->slug('Hello World');

    self::assertSame('hello-world', $slug);
    ```

    Not `self::assertSame('hello-world', new Slugger()->slug('Hello World'))`, nor `expect(new Slugger().slug('Hello World')).toBe(...)` in JS.

## PHP & Twig (Symfony applications)

Defaults for Symfony applications when the project sets no rule of its own. Contributions to Symfony itself follow the `symfony-code-contribution` skill instead.

- `\sprintf()` as soon as a value is interpolated, never concatenation (`'Hello '.$name`). Concatenating two literals or constants is fine (`__DIR__.'/data.php'`).
- Current time from `now()` (`use function Symfony\Component\Clock\now`), never `new DateTime()` or `new DateTimeImmutable()`. Dates are `DateTimeImmutable`, never `DateTime`.
- Translatable messages: `t('key', ['%param%' => $value])` (`use function Symfony\Component\Translation\t`), never `new TranslatableMessage(...)`. The declared return type stays `TranslatableMessage`.
- A class with a public named constructor (`fromX()`, `create()`) has a `private` constructor without default values. Tests go through the named constructor; no public constructor is kept just for them.
- TwigComponent props: dynamic values as `attr="{{ value }}"`, not `:attr="value"`. Both keep the type when the value is a single `{{ }}` expression, and the first one highlights better in the IDE and in code review. Literal strings stay `attr="literal"`.

## Writing (PR, prose)

- NEVER hard-wrap prose. One paragraph = one long line, whatever the medium: commit messages, PR descriptions, GitHub/GitLab issues and comments, code reviews, README and docs, changelogs, release notes, blog posts, emails, chat messages. Blank lines between paragraphs and real list items are fine; mid-sentence newlines are not.
- One exception, and only one: reStructuredText for Symfony projects (symfony-docs, the symfony.com blog), where the house convention is a hard wrap at ~80 columns. Those renderers reflow the text, so the ragged output this rule exists to prevent does not happen there. Never wrap inside code blocks or link targets.
- This includes git commit bodies. `gh pr create --fill` reuses the commit message as the PR description, and a 72-col wrap renders as ragged garbage on GitHub. Subject line stays short and on one line; everything below it is plain Markdown (paragraphs, lists, code fences, links) written as long unwrapped lines.
- Acronyms in a ticket, an issue, a PR description or a doc: on first mention, give the full name in parentheses, plus a few words on what it means. Readers include product owners and developers outside the topic. For a web performance metric or term (INP, CLS, LCP, FCP, TTFB, p75), link the full name to its web.dev article in the reader's language, e.g. `[Interaction to Next Paint](https://web.dev/articles/inp?hl=fr)`.
- Length: default to the shortest text that changes what the reader will do next. An issue comment, a PR description or a commit body is not an investigation report; the evidence, the bisects and the version matrices stay in the chat unless asked for. When the target length is not specified, ask before writing.
- Keep paragraphs short in every written medium (PR and MR descriptions, review comments, issues, blog posts, docs, code comments and docblocks): one idea each, three or four sentences at most, otherwise split. A very long paragraph is unreadable and nobody gets through it. PR descriptions and commit bodies keep their stricter budget of one or two sentences per paragraph. This does not contradict the no-hard-wrap rule above: a paragraph is still one line, and the break goes between two paragraphs, never inside a sentence.
- Budget for a PR description or a commit body: three paragraphs at most, one or two sentences each. When a sentence carries two ideas joined by a comma plus "and" or "so", split it at the comma into two sentences instead of keeping it whole.
- Same rule when briefing the natural-writing-editor agent: give it the two or three facts the reader needs, never the whole dossier. Feeding it everything is what produces the wall of text.
- Prose that leaves this terminal (PR, commit, issue, review, doc, message) goes through the natural-writing-editor agent. The agent has no shell or MCP tools and only returns text: the main session posts it (`gh`, Jira, Slack).
- When re-emitting the agent's output (heredoc, `--body`, a file, a terminal reply), copy it verbatim. Never re-wrap it on the way out; that is where the wrap usually creeps back in.
- When a ticket or an issue points to existing code, link a permalink pinned to the SHA of `origin/<main>`, never a branch name. Check each line number with `git show origin/<main>:<path>`, not on the current branch, where the numbers drift.

## Data & tooling

- Parsing data: jq/yq/awk preferred. No ad-hoc Python scripts.
- Never print a file that holds tokens or credentials (`.mcp.json`, `.env`, a CLI or bot config). Extract the one field you need into a shell variable with jq/yq/sed and use the variable without echoing it.

## Permissions

- A denied command stays denied whatever shape the command takes: inside a `for` loop, a subshell, a pipe, an `&&` chain, or built from variables. The deny rule only matches the start of the command string, so a wrapper slips past it silently. Before wrapping any command, check it is not in `permissions.deny`.
- Never work around a hook that blocks you, and never rephrase a command to get past one. Print the command and let me run it.

## Git & PR (repos with a fork: origin=fork, upstream=canonical)

- Feature branches go to the `origin` fork and the PR opens from the fork. The push and the PR are mine to run: give me the commands, `git push -u origin <branch>` then `gh pr create --fill --assignee @me --head <fork-owner>:<branch>`.
- NEVER push a feature branch or open a PR on `upstream`. `upstream` = fetch/sync canonical only.
- Always check `git remote -v` + `gh repo view` before printing the push and PR commands.
- One PR = one commit. Squash the work-in-progress commits before opening it. This is the default everywhere, and it is mandatory on Symfony projects.
- That single commit carries the repo's `.github/PULL_REQUEST_TEMPLATE.md`, filled in: subject = the PR title, then the template's table/checklist answered for this PR (Bug fix, New feature, Deprecations, Documentation, Issues, License), then the description. Drop the template's `<!-- ... -->` authoring hints, they are instructions to the author, not content.
- Keep every closing keyword the template asks for. On Symfony repos the Issues row reads `| Issues | Fix #1234` — dropping the `Fix #` and leaving a bare `#1234` means GitHub does not close the issue when the PR is merged, and someone has to close it by hand. Removing the surrounding `<!-- ... -->` hint is right; removing the `Fix #` is not. When the PR closes no issue, leave the row's value empty rather than inventing one.
- The PR command is `gh pr create --fill --assignee @me`, so the commit message becomes the PR title and body. NEVER also pass a `--body`/`--body-file` alongside `--fill`: gh does not merge the two, `--body` takes precedence and overwrites the autofilled content, so the commit body never reaches the PR.

## Merging is mine, never yours

- **NEVER merge a pull request.** Not with `gh pr merge`, not through the API, not because the CI is green, not because I picked an option whose label contained the word "merge". Merging is my call and mine only. Prepare everything up to the merge, then stop and hand it over. Never put "merge" in an AskUserQuestion option either.
- `git push` is denied to you as well. Print the command and let me run it with the `!` prefix.
- When you hand a branch back, give exactly **two lines**, nothing longer. `<repo>` is the repository's absolute path (`~/` is fine), so the `cd` works from any directory:

    ```
    cd <repo>/.claude/worktrees/pr<number>
    git push --force
    ```

- For those two lines to work, set the worktree up with `gh pr checkout <number>`, which wires `branch.<name>.remote` and `.pushremote` to the contributor's fork. Never `git fetch upstream pull/N/head:...` — it leaves no push remote and forces me to type a long explicit refspec.

## Worktrees

- Git worktrees go in `<repo>/.claude/worktrees/<name>`. Not the session scratchpad, not a sibling directory next to the repo.
- `/.claude/worktrees/` is in the global gitignore (`nix/home/git.nix`), so `git status` stays clean. Never add it to a repo's `.git/info/exclude` or tracked `.gitignore`.
- Install the worktree's own dependencies (`composer install`, the JS install matching the lockfile) before running tests, lint or a build in it. Without its own `node_modules`, Node resolves imports from the main checkout's, so a dependency bump gets tested against the old versions.
- Remove the worktree with `git worktree remove` once the branch is merged or abandoned.
