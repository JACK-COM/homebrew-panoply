<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../marks/gage-dark.svg">
  <img src="../marks/gage-light.svg" alt="Gage" width="96">
</picture>
</p>

# Gage

*Stand by what you wrote.* A gage was the glove a knight threw down as a pledge to stand by his word; `Gage` holds a repository's docs to theirs.

Is the following sequence familiar?

1. A doc tells readers to call a function.
2. A later commit renames or deletes the function, but nobody updates the doc.
3. A reader following the doc calls the function, and encounters an error.

Gage finds every code name and file path a Markdown doc or a code comment mentions and reports the ones the code once had and no longer has, with the commit that removed each. It needs no annotations and keeps no index; it works from what git already records.

**On this page:** [When to use it](#when-to-use-it) · [Install](#install) · [The first five minutes](#the-first-five-minutes) · [Everyday use](#everyday-use) · [What each finding means](#what-each-finding-means) · [Troubleshooting](#troubleshooting) · [Uninstall](#uninstall)

## When to use it

1. **Your docs name functions, classes, config keys or files from the code beside them.**
   * Gage checks each one against the code today and the commits that removed what is gone.
2. **Code and docs change in the same repository, by people or agents who do not read every doc.**
   * Pull requests merged automatically are the sharpest case; guard them with `gage check origin/main...HEAD` in CI.
3. **You want a commit or pull request to fail when it makes a doc false: `gage check`.**
   * It exits 1 when a change makes a doc false, so a pre-commit hook stops the commit and CI stops the pull request.
4. **You inherited docs and want to know how much of them still holds: `gage audit`.**
   * One run reports every name the code once had and no longer has, with the commit that removed each.

<details><summary><b>When not to use it</b></summary>

- The docs describe behaviour without naming code. Gage checks names and paths, so a sentence that is wrong about what a function does, while the function's name still exists, passes; `--suspects` lists the doc lines whose cited function changed its signature since, for a person to read.
- The docs live outside the repository (a wiki, a website built from another repo). Gage reads only the repository it runs in.
- The names in the docs belong to another system, such as a third-party API. Gage reports them as never in this repository and never blocks on them, so they are noise you can exclude.

</details>

## Install

```sh
brew tap jack-com/panoply
brew trust --formula jack-com/panoply/gage
brew install jack-com/panoply/gage
```

Or with uv: `uv tool install git+https://github.com/JACK-COM/gage`.

Then run `gage selftest`; it builds a small repository with every kind of finding planted, and prints `selftest ok` when Gage finds all of them and nothing else. It needs no network.

Gage needs Python 3.11 or later, and works with your git installation. Gage can also work with [ast-grep](https://ast-grep.github.io) to find the names, definitions and comments in your code. Install it as your own package (`brew install ast-grep`); without it, every run says what it could not see.

## The first five minutes

1. Make a scratch repository:

   ```sh
   mkdir demo && cd demo && git init -q -b main
   printf 'def send_invoice(order):\n    pass\n\ndef refund(order):\n    pass\n' > billing.py
   printf '# Billing\n\nCall `send_invoice()` once an order ships, and `refund()` to reverse it.\nSettings live in `config/billing.yml`.\n' > README.md
   git add -A && git commit -qm one
   ```

2. Rename the function in the code only, as a busy change would:

   ```sh
   sed -i '' 's/send_invoice/send_bill/' billing.py && git commit -qam rename
   ```

   On Linux, `sed -i` takes no `''`.

3. Run `gage audit --all`. Output (your hash, date and path differ):

   ```
   gage audit: 1 docs, 3 mentions in /home/you/demo

   Drifted: the code had it, the docs still say it: 1
     README.md:3  `send_invoice()`  send_invoice left the code in 1ce2984ea (2026-12-01)

   Never in this repository: another system's name, or a typo: 1
     README.md:4  `config/billing.yml`  was never in this repository
   ```

   The drifted finding names the commit that removed the name. `refund()` is not listed because the code still has it. `config/billing.yml` was never a file in this repository. The audit exits 0 either way.

4. Now stage a change that deletes `refund`, and check it before committing:

   ```sh
   sed -i '' '/def refund/,$d' billing.py && git add -A
   gage check
   ```

   Output:

   ```
   gage check: staged changes against 1ce2984ea, 1 docs

   Blocking: 1
     README.md:3  `refund()`  this change removes refund, and the doc still cites it
   ```

   It exits 1, so as a pre-commit hook it stops the commit. The older `send_invoice` drift does not block: `check` judges only what this change adds.

5. Before the first run on your own repository, leave out what narrates the past. Run `gage scope` to see what Gage will read. Any folder of letters, digests, meeting notes, session logs or design history names code that has since left, and every such name reads as drift. Mark each folder once, and Gage records the mark in `.gitattributes`:

   ```sh
   gage scope correspondence/ --mark history   # read only with --history
   gage scope generated-reports/ --mark ignore # never read
   ```

   Then run `gage audit --all`. A first run that lists dozens of findings from one folder usually means that folder needs a mark.

## Everyday use

```sh
gage audit docs/                          # the docs under docs/
gage audit --all                          # every tracked Markdown and MDX file but history docs
gage audit --all --history                # changelogs and release notes too
gage audit --exclude 'i18n/**' --all      # leave localized copies out
gage audit --only 'runbooks/**' --all     # audit nothing else
gage audit --plan --all                   # how many docs a run would read, then stop
gage audit --all --json                   # machine-readable findings
gage audit --all --fail-on-drift          # exit 1 when anything drifted
gage audit --all --noisy                  # also judge unmarked names in prose
gage audit --all --unknown                # list names never in this repository, not just count them
gage audit --all --suspects               # also list doc lines whose cited function changed its signature since
gage audit --all --no-comments            # leave code comments out
gage check                                # staged work against HEAD
gage check origin/main...HEAD             # a pull request against its target, from their merge base
gage scope                                # the rules that leave docs out, and what they leave out here
gage scope docs/blog/                     # the rule behind each doc under a path
```

- With no paths, `gage audit` finds the repository root from the current directory, or from `--root DIR`.
- Without a terminal attached, a whole-repository audit needs `--all` at any size; at a terminal it asks first when it would read more than 200 docs.
- `audit` reads docs from the working tree, so uncommitted edits count. `check` reads the index or the commits it compares, so unstaged edits never decide a commit.
- `check` also accepts `BASE..HEAD`, and a lone `BASE` (compared against HEAD).
- `check` judges only the docs a change can make false: those it touches, those citing a name or path it removed, and those quoting an interface label it took out. Its report says how many of how many it judged.
- A name on an added line that the code lacks is dated from the newest 20,000 commits. One not found there warns as `added-unwindowed`, never as a name the repository never had, and every output format says so on stderr; `--full-history` reads all of history. With the removal cache on, `check` reads all of history at no extra cost.
- Dating a name costs about as much history as lies between now and its removal. A name no commit ever removed costs all of it, which on a repository of hundreds of thousands of commits takes minutes on every run. For such a repository, turn on the [removal cache](#keep-a-removal-cache).
- Changelogs, release notes, blogs, deprecation timelines, What's New pages, and `.changeset/` and `NEWS.d/` entries name removed code on purpose, so both commands leave them out and the run's second line says how many. `--history` reads them, and so does naming one (`gage audit CHANGELOG.md`). To change which docs count as history, see [Choose what Gage reads](#choose-what-gage-reads).
- With ast-grep installed, a code comment or docstring is a doc too: its backticked names are audited and checked like a doc's, doctest lines aside. A name only comments still hold is not live, since the comment is the stale doc. A docstring's parameter list is checked against the signature beneath it: `:param x:`, an `Args:` or NumPy `Parameters` section, `@param` in JSDoc, KDoc and YARD, and Swift's `- Parameter x:`. `--no-comments` turns all of this off. Swift, Kotlin, Python, TypeScript, JavaScript, Go and Ruby are read this way, Go's comments without a parameter list.
- A name is live wherever the repository ships it, bundled libraries included. Only a change to the repository's own code dates drift: vendored directories (`vendor/`, `node_modules/`, `third_party/`), lockfiles, and files `.gitattributes` marks `linguist-vendored` or `linguist-generated` never do. Nor does deleting a whole data file (JSON, YAML, TOML, CSV or text), since docs often define names that only such working files used; a key edited out of a data file that stays still does. Docs inside vendored directories are not read unless you name a path inside one.

### Keep a removal cache

```sh
export GAGE_CACHE=1
```

With `GAGE_CACHE` set, Gage records what each commit's diff removed in one file per repository under `~/.cache/gage/` (`$XDG_CACHE_HOME/gage/`), and every later run reads only the commits it has not seen. The first run reads all of history once and says so on stderr; after that, a run costs the new commits and a lookup, including for a name the code never held. Set `GAGE_CACHE` to a directory to keep the files there instead, which suits a CI cache step. `gage cache` reads whatever history the cache lacks and exits, so a scheduled job or a job on the default branch keeps it warm for the next run.

The cache holds facts about commits, never answers, so it cannot go stale: a run still dates each name to the first commit in its own history that removed it, exactly as without the cache. A rebase or force-push only adds commits to read. Delete the directory to start over, or unset `GAGE_CACHE` to stop using it. A cache file Gage cannot read is started again with a notice. When the cache directory itself cannot be used (no permission, a full disk), the run walks history as it would without the cache, window included, and says so. Editing the attributes or settings that decide what a diff shows (`linguist-vendored`, `linguist-generated`, `diff`, `binary`, a macro that sets one, or `diff.*` configuration) starts the cache over, reading all of history once; declaring catalogs or labels does not. The old reading is deleted when no run has used it for 30 days, and the file then shrinks back.

### Choose what Gage reads

Gage leaves three kinds of doc out of a whole-repository run: history docs (changelogs, release notes, blogs, archive directories), docs inside vendored directories, and anything you mark ignored. `gage scope` prints the built-in rules and what they leave out in this repository; `gage scope PATH` names the rule behind each doc under a path. When the repository's `.gitignore` leaves out nested repositories, as a workspace holding its projects does, an audit names them first: their names read as drift from outside. `gage audit --nested` reads them too: it audits each nested repository's docs against its own code, and lets the workspace's docs find names in the nested code and its history. A [Locket](../locket/README.md) store sorts its own notes: see [Use Gage with Locket](#use-gage-with-locket).

Notes kept apart from the code they describe, such as a project page in a memory store, name another repository's code. `gage audit notes/app.md --against ~/src/app` reads that repository's code and history too: a name it holds is live, and one it removed is drift, dated by its own commit. A path both repositories hold reads as the audited repository's, and `--only` and `--exclude` apply only there. A commit the other repository holds prints with its path in front (`~/src/app@1ce2984ea`), and JSON names it as `commit_repo`. Repeat `--against` for notes that describe several codebases; every target is read, and JSON lists them under `against`.

Code that left for somewhere git does not track, such as a script that became an installed package, can still be named: give `--against` the plain directory (`--against /opt/homebrew/Cellar/locket/0.16.1`). A name its files hold reads as live; it has no history, so nothing in it is ever dated.

A note that always describes the same repository can say so itself, so nobody types the flag:

```markdown
---
gage-against: ../../app
---
```

The path is read from the note's directory, and `~` is your home. A note's own `gage-against` wins over `--against` for that note, and it may list several places, one per line under the key. A value Gage refuses (the audited repository itself, a folder inside another repository that git tracks, or a path that is not a directory) is named in the report.

An agent reviewing the findings can run `gage help review` for the procedure: a control that proves the run can see drift, sorting by the commit that dated each finding, and three verdicts.

To change a rule, pick it from a list:

```sh
gage scope --edit
```

Space cycles a row between read, history and ignore (and default, for a pattern only Gage's block names); `w` shows the change and asks before writing it. Or mark paths directly, which writes without asking and suits scripts:

```sh
gage scope blog/ --mark read          # read a directory the built-in rules leave out
gage scope examples/ --mark ignore    # never read it
gage scope notes/ --mark history      # treat it like a changelog
gage scope blog/ --mark default       # back to the built-in rule
gage scope blog/ --mark read --dry-run  # show the change, write nothing
```

Both write `.gitattributes` at the repository root, between a `# gage: begin` line and a `# gage: end` line, and leave every other line alone. A rule for a directory goes above the rules for paths inside it, so the more specific rule wins; a glob such as `docs/*/drafts/**` goes last and wins over the rules above it. Commit the file so every run and teammate gets the same rules. `--user` writes git's attributes file for every repository on this machine instead (`~/.config/git/attributes` unless `core.attributesFile` says otherwise); there, name a directory as `blog/` for each repository's root or `**/blog/**` for any depth.

The rules are ordinary git attributes, `gage-history` and `gage-ignore`, so you can also write them by hand: `blog/** -gage-history` reads a blog, `examples/** gage-ignore` leaves a directory out. `check` reads them from the commit or index it checks, so a change to `.gitattributes` applies to the commit that makes it.

### Check the interface text docs quote

A doc telling a reader to select **Settings > General** goes stale when the interface renames the menu. Gage checks such labels against the string catalogs the interface ships, once `.gitattributes` says which files are catalogs and how the docs mark interface text. Gage never guesses either, because the answer is a style guide's:

```gitattributes
locale/messages.pot gage-catalog
doc/**              gage-label=bold
```

- `gage-catalog` marks a file of interface strings: gettext (`.po`, `.pot`, read by `msgid`), Apple `.strings`, `.xcstrings` and `.stringsdict`, Android and .NET resources, Qt `.ts`, XLIFF, JSON and `.arb`, YAML, and `.properties`. Mark the source-language catalog; a translation holds the same strings and only slows the run.
- `gage-label` names the markers, comma-separated: `bold` (`**Save**`, `__Save__`, `<b>`, `<strong>`), `italic`, `quote` (“Save” or "Save"), `guilabel` (the `:guilabel:` and `:menuselection:` roles of reStructuredText and MyST), `code` (backticked text, below), `tag-Name` for an element such as `<UiText>Save</UiText>`, and `shortcode-name:attr` for a site generator's shortcode that passes the catalog's own string (below).

A menu path splits into its labels (`Settings > General`, `File --> Save`, `→`, `»`). Matching ignores case, spacing, a trailing ellipsis or colon, and an access key's `&` or `_`. A gettext string with a context (`Pipelines|Run pipeline`) also holds the label after its last `|`, and a catalog string's placeholders (`%{name}`, `%s`, `{0}`) stand for any text, so `Delete %{name}` covers `Delete project`. Interface text nobody translated counts too: a label the code shows whole, as a string literal or an element's text, is live.

Drift asks more. Gage reports a label as gone only when the doc quotes, case included, a string a commit took out of a catalog, and it names that commit. A label never held in that form (emphasis, another product's button, a typo) is counted, `--unknown` lists them, and `check` warns on an added line quoting one. A change that takes a label out of every catalog blocks while a doc still quotes it, and so does an added doc line quoting a label that left earlier.

Under `code`, the catalogs decide what a backticked span is: one a catalog holds or held is interface text, checked as a label and never as a code name; any other is a code name as usual.

Some sites look interface text up at build time with a shortcode, such as a Hugo site's `{{< label key="Settings|Save changes" >}}`. The shortcode passes the catalog's string itself, so `gage-label=shortcode-label:key` reads the `key` attribute of every `label` shortcode, in the `{{< >}}` and `{{% %}}` forms, and compares it with the catalog's strings whole: case, context, punctuation and placeholders count, and only spacing is ignored. Without `:attr`, Gage reads the shortcode's first quoted argument (`{{< label "Save" >}}`) or the text it encloses (`{{< label >}}Save{{< /label >}}`). Gage reads a shortcode written on one line, with its value in double quotes. A key no catalog holds is counted like any unknown label, and a change that takes it out of the catalog blocks.

`gage scope` lists the catalogs and markers it found, and refuses a marker it does not know by name. A label the docs leave unmarked, such as a page title in plain text, is one Gage cannot see.

### Guard commits

With lefthook:

```yaml
pre-commit:
  commands:
    gage:
      run: gage check --staged
```

Any hook runner works the same way, because Gage is a command with an exit code. Inside a pre-commit hook it reads the index git hands the hook, so `git commit -a` is checked as committed.

### Guard pull requests

Run `gage check origin/main...HEAD` in CI. A shallow clone has no merge base and cannot date a name removed before its oldest commit, so fetch full history first (`fetch-depth: 0` on GitHub's checkout action); on a large repository, use a treeless clone and the cache, below. Install ast-grep on the runner too, so CI reads code comments as your own machine does. On a large repository, set `GAGE_CACHE` to a directory your CI caches between jobs (keyed by branch, restoring from the default branch's), so each job reads only the commits since the last.

To see the flags on the change itself, write a report your CI shows inline. The exit code is the same in every format.

- **GitHub Actions:** `gage check origin/$BASE...HEAD --format github` prints each flag as a note GitHub places on the pull request's diff, a blocking flag as an error and one to check by hand as a warning, then the usual report. GitHub shows ten notes of each kind per step and fifty per job; the log holds every flag. Notes name paths from the repository's top level, which GitHub reads against its workspace, so check out the repository at the workspace root (`actions/checkout` without `path:`).
- **GitLab:** `gage check origin/main...HEAD --format codequality > gl-code-quality-report.json` gives the Code Quality format, with blocking flags as blockers; declare the file under `artifacts: reports: codequality`.
- **Any CI that reads test results:** `--format junit` gives JUnit XML. A doc with nothing blocking is one passing test; each blocking flag is a failing test carrying the doc's `file` and `line`, so a reporter that reads those attributes, such as `mikepenz/action-junit-report`, places it on the diff. A reporter that finds a failure's place from a stack trace instead, such as `dorny/test-reporter`, lists the failures without placing them.

A GitHub Actions job:

```yaml
on: pull_request
jobs:
  docs:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
      - uses: astral-sh/setup-uv@v10.4.2
      - run: uv tool install git+https://github.com/JACK-COM/gage && uv tool install ast-grep-cli
      - run: gage check "origin/$BASE...HEAD" --format github
        env:
          BASE: ${{ github.base_ref }}
```

On a large repository, clone without trees and restore the cache. A treeless clone (`--filter=tree:0`, or `filter: tree:0` with `fetch-depth: 0` on the checkout action) holds every commit and fetches a commit's files only when something reads them. Gage reads history from the cache, so it fetches files only for the commits the cache lacks. On a public repository of 72,000 commits, a full clone moved 677 MB in 80 seconds; a treeless clone moved 86 MB in 15 seconds and, with the cache restored, dated a name in 2 seconds. Without the cache the same check fetched files for every commit and was stopped after 50 minutes, so never run a treeless clone without one.

```yaml
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
          filter: tree:0
      - uses: actions/cache@v6
        with:
          path: ${{ runner.temp }}/gage
          key: gage-${{ github.run_id }}
          restore-keys: gage-
      - run: gage check "origin/$BASE...HEAD" --format github
        env:
          BASE: ${{ github.base_ref }}
          GAGE_CACHE: ${{ runner.temp }}/gage
```

A pull request restores the newest cache its branch or the default branch saved. Run the same steps with `gage cache` in place of `gage check` on every push to the default branch, so a pull request's cache lacks only its own commits. The cache file grows with history, between 50 and 110 MB per 100,000 commits on the repositories measured so far, and every job moves it whole.

To gate one group of docs, select it by front matter. `gage check origin/main...HEAD --where category=api` checks only the docs whose YAML front matter sets `category: api`, or lists `api` under it; repeat a key to accept more values, and add keys to require each. Values match as written, so `on` is the text `on`. Every run prints how many docs it selected of how many it could have, so the CI log shows what the gate covered, and `gage scope --where category=api` previews the selection. The check reads the front matter on both sides of the change and follows renames, so a pull request cannot move a doc out of the group to get it past the gate. It blocks on a doc that might belong to the group but whose front matter Gage could not judge, and on a change that removes the group's last doc; `--allow-empty` passes that change with a notice. A selection that matches nothing on either side is an error that names the cause: no front matter, a value no doc has, or a scope rule leaving the matches out.

### Use Gage with Locket

A [Locket](../locket/README.md) store is a folder of notes your agent keeps. Some notes are logs of what happened. Others describe code, often code that lives in your other repositories. Gage can check those notes the same way it checks any docs:

```sh
cd ~/my-store
gage audit --all
```

Gage reads git, so the store must be a git repository; if yours is not, `git init` it and commit the notes first. Beyond that you set nothing up. When the folder holds a `locket.json`, Gage asks Locket which notes the store really reads (`locket roles`, in Locket 0.16 or later), and sorts them the way Locket does:

- A log, which Locket calls a ledger, records the past. Old names in a log are history, so Gage treats it like a changelog and skips it. Pass `--history` to read logs too.
- A file Locket never reads, such as an archive, is left out.
- Every other note is a doc, and Gage checks it.

The first line of the run tells you it worked:

```
gage: Locket store: 4 ledgers read as history, 487 docs outside its corpus left out (`gage scope` explains)
```

**A note about another repository.** Say a note describes your app, which lives in `~/Software/my-app`. The store doesn't hold that code, so every name the note cites would look like it was never there. Tell Gage where to look with one line of front matter at the top of the note:

```markdown
---
gage-against: ~/Software/my-app
---
```

Gage then checks that note's names against your app's code and history, and dates anything the app removed.

**Want to see what Gage decided?** `gage scope` lists every note left out and why. To change one, mark it: `gage scope PATH --mark read` (or `history`, or `ignore`). Your mark wins over Locket's answer.

**Checking before you commit.** `gage check --staged` sorts the store the same way. It checks each note against the store itself, so a new line naming code from another repository shows up under "Check by hand" and never blocks the commit.

**If Locket can't answer,** Gage says why on its first line and falls back to its own rules. Your logs then read as docs, so their old names turn up as findings. The [troubleshooting](#troubleshooting) table has each message and its fix.

### How you know it is working

- `gage selftest` prints `selftest ok`.
- Every run's first line names how many docs and mentions it read, and where.
- `gage check` on a change that touches no cited name ends with the line `This change adds no drift.`

## What each finding means

| Finding | What it means | Blocks `check`? |
| --- | --- | --- |
| Drifted | A name or path the code once had and no longer has. Gage names the commit that removed the name, or deleted or renamed the file. | Yes, when the change removes it or an added doc line cites it. |
| Stale parameter | A docstring or doc comment names a parameter the function or class beneath it no longer takes, such as `:param uid:` above `def get_name(user)`. A function taking `**kwargs`, `*args`, a rest or a destructured parameter is left out, since it may take names it never spells, and so is a name defined twice in one file, except in Swift, where each overload and initializer carries its own doc. | Yes, when the change removes or renames the parameter, or adds the doc line naming it. |
| Interface label gone | A label the doc marks as interface text, quoted exactly as a catalog once held it, that no catalog holds and the code no longer shows. Gage names the commit that took it out of the catalog. | Yes, when the change takes it out or an added doc line quotes it. |
| Possibly built at runtime | The name left the code as a literal, but its parts remain, such as `tool_run` when the code now builds `f"tool_{verb}"`. Check it by hand. | No |
| Cited in a removal note (check by hand) | Drift on a line saying the name was removed ("`X` is removed", "Renames `X`"), or in a section whose heading says so ("## Removed features"), which cites it on purpose. A note wrapped across lines counts, a note covers its name on every line of its block (up to a blank line), as a version-history block names a flag before noting its removal, a name a heading's first paragraph notes stays noted through that section, and so does drift whose paragraph cites the issue number its removal commit names (`#1234`, `GH-1234`). The replacement the note points to ("in favor of `Y`", "use `Y`") is judged as usual. | No; a change removing one is listed as a warning. |
| Under another project's module name (check by hand) | A dotted name whose qualifier is a module the code imports, such as `httplib.IncompleteRead`, where the removed name lived only in files not named for that module. The doc may mean the other project's name, which still exists. A capitalised qualifier (a class) or one the code never imports (a variable, a config section) still counts as drifted. | No; a change removing one is listed as a warning. |
| Moved into bundled code (check by hand) | A name a commit moved from the repository's own code into a file `.gitattributes` marks vendored or generated, which a later change there dropped. A vendor change never makes a doc drift, so Gage names the move and leaves the call to you. | No |
| Held only in code comments (check by hand) | No code holds the name any more, only comments and docstrings, and no commit took it out of the code as a name: a concept the comments discuss, or a name gone before the history Gage read. A run counts these and `--unknown` lists them. | No |
| Changed and cited (`--suspects` only) | The name still exists, but its signature changed after the doc line citing it was written, so the doc may describe what it used to take. Blame reads past whitespace and the commits `.git-blame-ignore-revs` names. A dotted name resolves through its class or module; a name defined twice, only in tests, or cited as a bare lowercase word is left out. The text lists the 20 most recent; `--json` lists all. | No |
| Bare name (check by hand) | The doc names a file or directory with no parent, such as `values.yaml`, and the only path by that name was deleted deep in the tree, where it may be another system's. One at the root or beside the doc counts as drifted. | No; a change deleting one is listed as a warning. |
| Placeholder (check by hand) | A name the doc invents to stand for any name, such as `foo`, `your_func`, `MyModel` or `app1`, that the code once held. A placeholder the code never held is skipped. A real name inside one (`foo.save_all()`) is judged as usual. | No |
| Held here, deleted there (check by hand; `--against` only) | A path this repository holds that the repository it is audited against deleted. Gage reads it as this repository's, so check which one the doc means. | No |
| Kept on a rewritten line (check by hand; `check` only) | The change removes a name and rewrites a doc line that already cited it, keeping the name, often on purpose because it is another system's (an option passed through to a library). A re-wrapped line, a new or moved doc, or a deleted file path still blocks. | No; listed as a warning. |
| Never in this repository, though it names this repository's own package or directory (check by hand) | A dotted name rooted in the repository's own package that the package never had (`httpx.Mounts`), or a path missing under a directory that exists, unless `.gitignore` excludes it. Usually a doc error. | No; an added doc line naming one is listed as a warning. |
| Never in this repository | No commit to the repository's own code ever held it: another system's name, a user's config file, or a typo. A run counts these and `--unknown` lists them. A name the code never holds whole but builds from parts (a metric from a namespace and a name) is listed apart as probably live. In a shallow clone the heading reads "Not in the last N commits", because a name may have left before the clone's oldest commit. | No; an added doc line naming one is listed as a warning. |
| Never interface text as written | A marked label no catalog or code ever held in that form: emphasis, another product's interface, or a typo. A run counts these and `--unknown` lists them. | No; an added doc line quoting one is listed as a warning. |
| Prose name (`--noisy` only) | A code-shaped word outside backticks. | No |

Gage judges only code-shaped text: a qualified name (`Policy.backoff`), snake_case, camelCase, PascalCase, a call (`backoff()`), or a file path with a known extension or a trailing slash. It also reads an mkdocstrings line (`::: package.Name`) as a citation. It leaves alone a plain word in backticks, an environment variable in capitals, a command, a URL, a host name, and anything inside a fenced code block.

In reStructuredText, Gage reads autodoc and Python-domain directives (`.. autoclass:: pkg.Name`), code roles (`` :class:`~pkg.Name` ``, `` :meth:`title <pkg.Name.run>` ``) and double-backtick literals. Single-backtick text renders as italics, and a role starting with `!` links nowhere, so only `--noisy` judges either. It skips code blocks, literal blocks after `::`, doctests, comments, grammar listings, other languages' domains, and roles naming another project through intersphinx (`` :class:`python:ssl.SSLContext` ``). A `.. deprecated::` or `.. versionremoved::` body is a removal note.

Gage reads Markdown, MDX and reStructuredText (`.rst`). Both verbs name the AsciiDoc docs a run passed over, and never report a clean result over docs they did not read. Gage also reads the suffixes a Sphinx `conf.py` names for reStructuredText (`source_suffix = ".txt"`) under that file's directory, skipping its `exclude_patterns`. It parses `conf.py` and never runs it, so a computed `source_suffix` leaves only `.rst` read and the run says so on stderr.

A name a doc defines in its own example (`def dictfetchall`, `class MultiEmailField`, a directive's parameters) is the doc's own, so citing it reports nothing unless the code has that name too.

Names match by segment. `RetryPolicy.max_retries` counts as present when both `RetryPolicy` and `max_retries` occur in the code, together or apart, so a name moved to another class still reads as present, in every language, with or without ast-grep.

## Troubleshooting

| You see | What it means | What to do |
| --- | --- | --- |
| `not inside a git repository` | Gage ran outside a repository. | Run it inside one, or pass `--root DIR`. |
| `a whole-repository audit needs --all when no terminal is attached` | It refuses to read every doc unattended without being told. | Add `--all`, or name the paths. |
| `no commit named '…' in this repository` | The range names a branch or commit this clone does not have. | Fetch it, or fix the name. |
| `… share no history here; a shallow CI clone needs …` | The CI clone is shallow, so the two ends have no merge base. | Fetch full history (`fetch-depth: 0`). |
| Many "never in this repository" findings | The docs name another system's API. | `--exclude` those docs, or read them as a list to skim. |
| `ast-grep is not installed, so Gage read the code as text` | Comments went unaudited and kept the names they cite live, so `check` passes a change that leaves a removed name only in a comment, which blocks where ast-grep is installed. | `brew install ast-grep`, on every machine and CI runner that runs Gage, so each gives the same verdict. |
| `this Locket has no roles (0.16 or later has it)` | Your Locket is older than 0.16, so Gage can't ask it which notes are logs. | `brew upgrade jack-com/panoply/locket`. |
| `this store's locket.json is not trusted` | Locket ignores a store's settings until a person trusts them. | Run `locket trust` in the store yourself, at a terminal. |
| `Locket's walk of this store stopped at its size limit` | Locket reads at most 4,000 Markdown files or 64 MB per store, and this store holds more, so its list is partial. | Move bulk folders out of the store, or list them under `excluded_dirs` in `locket.json` (`locket help manifest`). |
| `this is a Locket store, but locket is not on PATH` | The folder has a `locket.json`, and this shell can't find `locket`. | Install Locket, or run Gage where `locket` is on PATH. |
| `… is not in the newest 20,000 commits` | `check` dates a name an added line cites from recent history only, so one removed earlier warns as `added-unwindowed`. | Pass `--full-history` to date it; it then blocks if it is drift. Or keep a [removal cache](#keep-a-removal-cache), which reads all of history. |
| `reading N commits into the removal cache` | The first run with `GAGE_CACHE` on reads the history the cache lacks. | Nothing; later runs read only new commits. |
| `the removal cache … was unreadable; starting it again` | The cache file was damaged or is not Gage's. | Nothing; Gage rebuilds it, reading all of history once. |
| `the removal cache in … could not be used` | The cache directory cannot be written: permissions, a full disk, or a lock held past two minutes. | Fix the directory, or point `GAGE_CACHE` at another; the run already walked history without the cache. |
| `Shallow clone: history shows removals for the last N commits` | The clone is shallow, so a name that left before its oldest commits cannot be dated and reads as not found. | Fetch full history (`git fetch --unshallow`, or `fetch-depth: 0`). |
| `This clone is shallow: only its newest N commits show what they removed` | `check` found a name on an added line that the clone's short history does not date, so it warns as `added-shallow` and does not call it a name the repository never had. | Fetch full history, or use a treeless clone with the cache ([Guard pull requests](#guard-pull-requests)). |
| `GAGE_CACHE is not set, so there is no cache to fill` | `gage cache` ran with the cache off. | Set `GAGE_CACHE` to `1` or to a directory. |

Exit codes:

- `0`: nothing blocks (or an audit found drift without `--fail-on-drift`).
- `1`: `check` found blocking drift, or `audit --fail-on-drift` found drift.
- `2`: a usage or repository error.
- `3`: you declined the confirmation.

## Upgrade

```sh
brew update && brew upgrade jack-com/panoply/gage
```

Gage keeps no settings or files of its own, so an upgrade has nothing to migrate.

## Uninstall

```sh
brew uninstall jack-com/panoply/gage
```

Or `uv tool uninstall gage`. Gage leaves nothing behind; remove the `gage` line from your hook configuration and CI.
