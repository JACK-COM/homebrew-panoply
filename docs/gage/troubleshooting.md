# Troubleshooting Gage

[← Gage](README.md)

| You see | What it means | What to do |
| --- | --- | --- |
| `not inside a git repository` | You ran Gage outside a repository. | Run it inside one, or pass `--root DIR`. |
| `a whole-repository audit needs --all when no terminal is attached` | Gage refuses to read every doc unattended unless you tell it to. | Add `--all`, or name the paths. |
| `no commit named '…' in this repository` | The range names a branch or commit that this clone does not have. | Fetch it, or fix the name. |
| `… share no history here; a shallow CI clone needs …` | The CI clone is shallow, so the two ends of the range have no merge base. | Fetch full history (`fetch-depth: 0`). |
| Many "never in this repository" findings | The docs name another system's API. | `--exclude` those docs, or read them as a list to skim. |
| `ast-grep is not installed, so Gage read the code as text` | Comments went unaudited and kept the names they cite live. `check` passes a change that leaves a removed name only in a comment; where ast-grep is installed, the same change blocks. | `brew install ast-grep`, on every machine and CI runner that runs Gage, so each gives the same verdict. |
| `this Locket has no roles (0.16 or later has it)` | Your Locket is older than 0.16, so Gage can't ask it which notes are logs. | `brew upgrade jack-com/panoply/locket`. |
| `this store's locket.json is not trusted` | Locket ignores the store's settings until you trust them. | Run `locket trust` yourself, in the store, at a terminal. |
| `Locket's walk of this store stopped at its size limit` | Locket reads at most 4,000 Markdown files or 64 MB per store. This store holds more, so Locket's list is partial. | Move bulk folders out of the store, or list them under `excluded_dirs` in `locket.json` (`locket help manifest`). |
| `this is a Locket store, but locket is not on PATH` | The folder has a `locket.json`, and this shell can't find `locket`. | Install Locket, or run Gage where `locket` is on PATH. |
| `… is not in the newest 20,000 commits` | When an added line cites a name, `check` dates it from recent history only, so a name removed earlier warns as `added-unwindowed`. | Pass `--full-history` to date the name; if it is drift, `check` then blocks. Or keep a [removal cache](README.md#keep-a-removal-cache), which reads all of history. |
| `reading N commits into the removal cache` | The first run with `GAGE_CACHE` on reads the history the cache lacks. | Nothing; later runs read only new commits. |
| `the removal cache … was unreadable; starting it again` | The cache file was damaged or is not Gage's. | Nothing; Gage rebuilds it, reading all of history once. |
| `the removal cache in … could not be used` | Gage cannot write to the cache directory: permissions, a full disk, or a lock held past two minutes. | Fix the directory, or point `GAGE_CACHE` at another; the run already walked history without the cache. |
| `Shallow clone: history shows removals for the last N commits` | The clone is shallow, so a name removed before the clone's oldest commits cannot be dated; it reads as not found. | Fetch full history (`git fetch --unshallow`, or `fetch-depth: 0`). |
| `This clone is shallow: only its newest N commits show what they removed` | `check` found a name on an added line that the clone's short history does not date, so it warns as `added-shallow` and does not call it a name the repository never had. | Fetch full history, or use a treeless clone with the cache ([Run Gage in CI](ci.md#large-repositories)). |
| `could not prune the removal cache in …` | `gage cache --prune` filled the cache but could not drop its older walks, usually because another Gage run held the file. | Nothing; the filled cache is intact, and the next prune or the 30-day expiry drops the old walks. |
| `GAGE_CACHE is not set, so there is no cache to fill` | `gage cache` ran with the cache off. | Set `GAGE_CACHE` to `1` or to a directory. |
| `ast-grep refused rules for …` | ast-grep rejected a language row's rules, usually after an upgrade renamed a node kind, so Gage read that code as text. | `gage languages check LANG` names each rule; [fix the row](make-it-yours.md#fix-a-language-after-an-ast-grep-upgrade). |
| `ast-grep failed on … (no answer within 300s)` | ast-grep stopped answering or disappeared mid-run, so Gage has no structure for that language's code and may miss drift there. The rules are fine. | Rerun; on a very large tree, narrow the run with paths or `--exclude`. |
| `Marked gage-catalog but not tracked by git, so not read` | Gage reads only tracked files, and the catalog it names has never been staged. | `git add` the catalog. |
| `Your languages: …` | A language row in the Panoply settings has a problem, so Gage left it out or moved an extension. | Fix the row and add it again with `gage languages add` ([Customize](make-it-yours.md)). |

## Exit codes

- `0`: nothing blocks (or an audit found drift without `--fail-on-drift`).
- `1`: `check` found blocking drift, or `audit --fail-on-drift` found drift.
- `2`: a usage or repository error.
- `3`: you declined the confirmation.
