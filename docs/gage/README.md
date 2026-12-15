<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../marks/gage-dark.svg">
  <img src="../marks/gage-light.svg" alt="Gage" width="96">
</picture>
</p>

# Gage

*Stand by what you wrote.* A gage was the glove a knight threw down as a pledge to stand by his word; Gage holds your repository's docs to theirs.

Is the following sequence familiar?

1. A doc tells readers to call a function.
2. A later commit renames or deletes the function, but nobody updates the doc.
3. A reader following the doc calls the function and gets an error.

Gage finds code names, labels, and file paths that a Markdown doc or code comment still mentions and the code no longer has. It reads your git history, and tells you which commit caused the docs to diverge.

**More pages:** [What each finding means](findings.md) · [Run Gage in CI](ci.md) · [Troubleshooting](troubleshooting.md) · [Customize your installation](make-it-yours.md): add the languages you write in.

**On this page:** [When to use it](#when-to-use-it) · [Install](#install) · [The first five minutes](#the-first-five-minutes) · [Everyday use](#everyday-use) · [Upgrade](#upgrade) · [Uninstall](#uninstall)

## When to use it

1. **Your docs name functions, classes, config keys, or files from code.**
   * Gage checks files and directories against a codebase.
2. **Code and docs change in the same repository, by people or agents who cannot read every doc.**
   * Guard pull requests with `gage check` in CI before they merge.
3. **You want a commit or pull request to fail when it makes a doc wrong.**
   * A failed `gage check` in a pre-commit hook stops the commit; in CI, it stops the pull request.
4. **You inherited docs and want to know how accurate they still are.**
   * `gage audit` reports every name the code once had and no longer has, with the commit that removed each.

<details><summary><b>When not to use it</b></summary>

- **The docs describe behaviour without naming code**. Gage checks names and paths, so a sentence that is wrong about what a function does passes as long as the function's name still exists; `--suspects` lists the doc lines whose cited function changed its signature since, for a person to read.
- **The docs live outside the repository** (a wiki, a website built from another repo, or a database). Gage reads only the repository it runs in.
- **The names in the docs belong to another system**, such as a third-party API. You can adjust Gage to exclude some of these from its reports.

</details>

## Install

```sh
brew tap jack-com/panoply
brew trust --formula jack-com/panoply/gage
brew install jack-com/panoply/gage
```

Or with uv: `uv tool install git+https://github.com/JACK-COM/gage`.

Then run `gage selftest`. It should print `selftest ok`. If it prints `selftest FAILED on …` instead, [open an issue](https://github.com/JACK-COM/gage/issues) with that line and the output of `gage -v`.

Gage needs Python 3.11 or later and a git installation. Gage can also work with [ast-grep](https://ast-grep.github.io) to find the names, definitions, and comments in your code; install it yourself (`brew install ast-grep`).

## The first five minutes

1. Make a scratch repository:

   ```sh
   mkdir demo && cd demo && git init -q -b main
   printf 'def send_invoice(order):\n    pass\n\ndef refund(order):\n    pass\n' > billing.py
   printf '# Billing\n\nCall `send_invoice()` once an order ships, and `refund()` to reverse it.\nSettings live in `config/billing.yml`.\n' > README.md
   git add -A && git commit -qm one
   ```

2. Rename the function in the code only, as a hurried change would:

   ```sh
   sed -i '' 's/send_invoice/send_bill/' billing.py && git commit -qam rename
   ```

   On Linux, `sed -i` takes no `''`.

3. Run `gage audit --all`. Output (your hash, date, and path differ):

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

5. Before the first run on your own repository, leave out the folders that narrate the past. Run `gage scope` to see what Gage will read. Any folder of letters, digests, meeting notes, session logs, or design history names code that has since left. Every such name reads as drift. Mark each folder once, and Gage records the mark in `.gitattributes`:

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
gage check origin/main...HEAD             # a pull request against the branch it merges into (here main)
gage scope                                # the rules that leave docs out, and what they leave out here
gage scope docs/blog/                     # the rule behind each doc under a path
```

- `audit` reads the working tree, so uncommitted edits count. `check` reads what you're about to commit, or the commits it compares.
- Changelogs, release notes, blogs, and other history docs name removed code on purpose, so both commands skip them. Pass `--history` to read them, or name one directly (`gage audit CHANGELOG.md`).
- With ast-grep installed, Gage also checks code comments and docstrings, parameter lists included, in Swift, Kotlin, Python, TypeScript, JavaScript, Go, and Ruby. In [a language you add](make-it-yours.md#add-a-language), it checks comments for drift but not parameter lists.
- An agent reviewing the findings can run `gage help review` for the procedure.

### Keep a removal cache

Turn the cache on for a large repository:

```sh
export GAGE_CACHE=1
```

Gage then records what each commit's diff removed, in one file per repository under `~/.cache/gage/` (`$XDG_CACHE_HOME/gage/`). The first run reads all of history once. Later runs read only new commits, and are much faster. The cache never goes stale, so you never need to clear it.

- In CI, set `GAGE_CACHE` to the directory your cache step saves.
- `gage cache` fills the cache and exits, so a scheduled job can keep it warm.
- `gage cache --prune` also drops what an older Gage version, scope, or `.gitattributes` setting left in the cache, which otherwise stays 30 days. Run it when no other Gage run uses the same cache directory: a run whose walk it drops falls back to reading history.
- To stop using the cache, unset `GAGE_CACHE`. To start it over, delete the directory.

### Choose what Gage reads

Gage skips history docs (changelogs, release notes, blogs, archive directories), vendored code, and anything you mark ignored. `gage scope` shows what it skips in this repository, and why.

To change a rule, pick it from a list with `gage scope --edit`, or mark a path directly:

```sh
gage scope blog/ --mark read          # read blog/ (which the built-in rules ignore)
gage scope examples/ --mark ignore    # never read examples/
gage scope notes/ --mark history      # treat notes/ like a changelog
gage scope blog/ --mark default       # revert blog/ to the built-in rule
```

Gage writes your marks to `.gitattributes`. Commit the file, so every run and teammate uses the same rules. `--user` marks a path for every repository on this machine instead.

A [Locket](../locket/README.md) store sorts its own notes: see [Use Gage with Locket](#use-gage-with-locket).

#### Nested repositories

When the repository's `.gitignore` leaves out nested repositories, as a workspace holding its projects does, an audit names them first. To read them as part of the root, run `gage audit --nested`. It audits each nested repository's docs against its own code, and lets the workspace's docs find names in the nested code and its history. This is different from `--root`, which audits a single repository root.

#### Notes about another repository

Sometimes your notes live apart from the code they describe: for example, `notes/app.md` in one repository names code in `~/src/app`. You can audit the note with `gage audit notes/app.md --against ~/src/app`, and repeat `--against` for notes that describe several codebases. If both repositories have the same path (e.g. `src/example.js`), Gage reads it as the audited repository's file, and judges it by that repository's history. `--only` and `--exclude` choose which docs Gage reads, and apply only to the audited repository.

`--against` also takes a plain directory, such as an installed package (`--against /opt/homebrew/Cellar/locket/0.16.1`): any name that the directory's files hold reads as live.

A note that always describes the same repository can say so itself, so nobody types the flag:

```markdown
---
gage-against: ../../app
---
```

The path is relative to the note's directory. To name several places, list them one per line under the key.

### Check interface text docs quote

A doc telling readers to select **Settings > General** goes stale when the interface renames the menu. Gage can check such labels against the string catalogs your interface ships. Tell it in `.gitattributes` which files are catalogs and how your docs mark interface text:

```gitattributes
locale/messages.pot gage-catalog
doc/**              gage-label=bold
```

- `gage-catalog` marks a file of interface strings: gettext (`.po`, `.pot`), Apple (`.strings`, `.xcstrings`, and `.stringsdict`), Android and .NET resources, Qt `.ts`, XLIFF, JSON and `.arb`, YAML, and `.properties`. Mark only the source-language catalog. A translation often keeps a string after the source drops it, so Gage never lets its strings keep a label live.
- `gage-echo` marks any other file that repeats interface strings, such as a test snapshot, so its copies never keep a label live. Translation files (`.po`, `.pot`, `.strings`, `.stringsdict`, XLIFF, and `.resx`) that you leave unmarked already count as echoes; mark one `-gage-echo` to read it as code instead.
- `gage-label` names the markers, comma-separated: `bold` (`**Save**`), `italic`, `quote` (“Save”), `guilabel` (reStructuredText and MyST roles), `code` (backticked text a catalog holds), `tag-Name` (an element such as `<UiText>Save</UiText>`), and `shortcode-name:attr` (a site generator's shortcode, such as Hugo's `{{< label key="Settings|Save changes" >}}` under `shortcode-label:key`).

When a commit removes a label from the catalogs while a doc still quotes it, Gage reports the label as gone and names that commit; `check` blocks the change. `gage scope` lists the catalogs and markers it found. It names a marked catalog git does not track, which no run reads until you stage it. When docs mark labels, it also lists the translation files it reads as echoes.

### Guard commits and pull requests

With lefthook:

```yaml
pre-commit:
  commands:
    gage:
      run: gage check --staged
```

Any hook runner works the same way, since Gage is a command with an exit code. It reads only tracked files, and a hook's environment can't point it at another repository.

To guard pull requests, run `gage check` in CI against the branch they merge into: [Run Gage in CI](ci.md) has the setup.

### Use Gage with Locket

A [Locket](../locket/README.md) store is a collection of notes. Some notes are logs of what happened. Others describe code that might live in your other repositories. Gage can check those notes the same way it checks any docs:

```sh
cd ~/my-store       # navigate to the Locket store
gage audit --all    # audit the store's drift
```

The store must be a git repository; if yours is not, `git init` it and commit the notes first. With Locket 0.16 or later on your PATH, Gage sorts the notes the way Locket does:

- A log, which Locket calls a ledger, records the past. Old names in a log are history, so Gage treats the log like a changelog and skips it. Pass `--history` to read logs too.
- Gage leaves out a file Locket never reads, such as an archive.
- Every other note is a doc, and Gage checks it.

The first line of the run tells you it worked:

```
gage: Locket store: 4 ledgers read as history, 487 docs outside its corpus left out (`gage scope` explains)
```

**A note about another repository.** Point it at the code with [`gage-against`](#notes-about-another-repository) front matter.

**Want to see what Gage decided?** `gage scope` lists every note it left out, and why. To change one, mark it: `gage scope PATH --mark read` (or `history`, or `ignore`). Your mark wins over Locket's answer.

**If Locket can't answer,** Gage says why on the run's first line and falls back to its own rules, so your logs read as docs. [Troubleshooting](troubleshooting.md) has each message and its fix.

### How you know it is working

- Every run's first line names how many docs and mentions it read, and where.
- `gage check` on a change that touches no cited name ends with the line `This change adds no drift.`

## Upgrade

```sh
brew update && brew upgrade jack-com/panoply/gage
```

An upgrade has nothing to migrate.

## Uninstall

```sh
brew uninstall jack-com/panoply/gage
```

Or `uv tool uninstall gage`. Then remove the `gage` line from your hook configuration and CI. Two things stay behind, and only if you turned them on:

- **The removal cache**, under `~/.cache/gage/` or your `GAGE_CACHE` directory. Delete it.
- **Languages you added**, the `languages` section of `~/.panoply/config.json`. Other Panoply pieces read it too, so remove it by hand only when nothing else uses it.
