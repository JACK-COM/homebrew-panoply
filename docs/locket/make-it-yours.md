# Customize your Locket installation

[← Locket](README.md)

Locket works out of the box on Claude Code, Codex, and Hermes. For another agent, [the host contract](https://github.com/JACK-COM/locket/blob/main/docs/HOST-CONTRACT.md) says what the host has to offer for each of Locket's checks to work, and how to test it. This page is for everything else: your own memory folders, a different embedder, lessons you want put to the agent, and usage kept somewhere unusual. Each section shows one worked example and points to the command that lists every option, so this page never has to keep up with a changing list.

**On this page:** [Stores](#stores) · [The embedder](#the-embedder) · [Trigger rows](#trigger-rows) · [Where usage reads from](#configure-where-usage-reads-from) · [Council stores](#council-stores)

## Stores

A **store** is a folder of markdown your agent writes memory into. Locket checks the files in a store against each other.

- **Claude Code** is found without setup. 
  - `~/.claude` is one store (its memory, rules, skills, agents, and the markdown at the top).
  - Each project's memory folder under `~/.claude/projects/` is a store of its own once it holds a file.
- **Hermes** is found without setup too: `~/.hermes`, with `memories/` and `SOUL.md`.
- **Codex** is found without setup too: `~/.codex`, or the folder `CODEX_HOME` names, with `memories/` and `AGENTS.md`. Codex writes `memories/` itself, between sessions, so no hook sees those writes. Locket checks what you and your agent write, and the audit reads what Codex wrote.
- **For any other folder**, run the following command:

  ```sh
  locket init <path/to/folder>
  ```

  Replace `<path/to/folder>` with a path to the target folder. Locket names the store after the folder and writes that name into the folder's `locket.json`; add `--name <label>` to choose another. Locket refuses a name another store already holds.

  `init` asks you to type `yes` before it trusts the folder. If an agent ran `init`, it prints a command for you to run in your own terminal instead:

  ```sh
  locket trust <path/to/folder>
  ```

  > [!IMPORTANT]
  > A `locket.json` acts only in a folder you have trusted. A trusted folder's `locket.json` can add trigger rows that refuse tool calls, ledger rules, and source files from elsewhere on disk, so a folder cloned from someone else must not switch those on by itself. Trust is yours to give at a terminal; no agent can give it, and `locket untrust <folder>` takes it back. Trust covers the folder's `locket.json`, `reference-sources.json`, and trigger rows as they stand when you give it: after you edit one, or a pull changes one, run `locket trust <folder>` again. Until you do, Locket refuses every tool call in that folder except reads, and names the files that changed. Run `locket trust ~/.claude` once to give Claude Code's own folder the same protection. `locket doctor` lists any folder holding a `locket.json` you have not trusted, or one that changed since you did.

### Combine multiple stores

You may have two folders that are one thing, such as a project's documents and the agent's notes about that project.
You can join both into one store. The following example adds the `~/work/myapp/docs` folder to an existing
`myapp-memory` store:

```sh
locket init ~/work/myapp/docs --parent myapp-memory
```

Now `locket find "some important fact" myapp-memory` searches both the agent's memories and the markdown in `~/work/myapp/docs`,
and Locket checks a write into either folder against both.

### List or remove stores

Run `locket corpora` to list every store Locket knows, including joined stores:

```
council                                            212 files
-Users-myname-ducks-and-flowers-game               23 files
myapp-memory                                       104 files + 30 csv rows  [1 joined store]
```

Any command that takes a store accepts a name from this list, or any part of one: `ducks` finds the game's store. A name that matches a store exactly always picks that store, even when a longer name contains it. Locket refuses a part that matches two stores and prints the list.

Run `locket forget <folder>` to drop a store.


### The manifest: `locket.json`

A store's `locket.json` holds its name and its exceptions. `init` writes the name alone, and every key you leave out uses the default.
The following example skips backup files, keeps a log from being scored as facts, and lets `find` rank the rows of a spreadsheet of decisions:

```json
{
  "excluded_files": ["*.bak*"],
  "ledger_surfaces": ["CHANGELOG.md"],
  "sources": [
    {"path": "RULINGS.csv", "text": "Ruling", "label": "Area"}
  ]
}
```

The keys used:

- **`excluded_files`** and **`excluded_dirs`**: files and folders that are not memory, so Locket never reads them. Use them for a draft, or a template whose copies hold the facts. Locket skips dependency and build folders (`node_modules`, `vendor`, `Pods`, `venv`, `build`, `dist`, and their kin) in every store, whatever this list says.
- **`ledger_surfaces`**: markdown files that grow by adding entries on purpose, such as a log, so Locket does not flag repeats there. These have nothing to do with the CSV ledgers below.
- **`holding_spaces`**: scratch or inbox files whose entries should each be unique, named by file name wherever they sit in the store. Locket still reads and searches them, but checks each only against itself; `locket dupes` lists any entry repeated inside one.
- **`sources`**: CSV files whose rows `find` should rank beside your markdown. `locket dupes <store> <file>.csv` lists the rows of one that say nearly the same thing, ranked by meaning.

`locket help manifest` lists every key, grouped by the question it answers. To see what the keys do, run `locket roles`: it lists every file Locket reads, each with the role the manifest gives it. [Gage](../gage/README.md#use-gage-with-locket) reads the same list, so a ledger reads there as history and a file outside the store is left out.

Locket also checks a CSV named `RULINGS*.csv`, `CLAIMS*.csv`, or `HISTORY-*-Sessions.csv` row by row against a built-in schema. A row that breaks the schema is refused at write time, and `locket ledgers` checks every such file in a store. `locket help scan` prints each schema.

Every CSV you declare stays one file however long it grows, because a split hides rows from every grep, script, and agent that reads the file by name. `locket ledgers` names any past 5 MB, and `locket doctor` times the write hook against your largest ones, since a slow hook is what growth breaks first.

### Ledgers: the writes Locket can refuse

Locket can tell whether a row fits its columns, but not whether a sentence is new. So the more of your memory that lives in rows, the more of it Locket can check before it lands. One command sets the ledgers up:

```sh
locket init <your memory folder> --ledgers
```

It writes three files at the folder's root, each holding only its header row, and keeps any that already exist:

- **`RULINGS-<name>.csv`**: decisions you have made, one per row, so a later session finds the decision instead of making it again.
- **`CLAIMS-<name>.csv`**: facts your agent found the hard way, each with its source, so a later session finds the fact instead of hunting for it again.
- **`HISTORY-<name>-Sessions.csv`**: one row per working session, saying what it did. A dated note like "updated on the 3rd" belongs here, not in a memory file, and Locket's note about it names this file.

Locket adds the first two to `sources`, so `find` ranks their rows beside your markdown. `<name>` is the store's name; `--ledgers=<Name>` picks another. Point at a row by file and filter (`RULINGS-notes.csv`, query `Area=billing`) rather than copying it into prose.

Run `locket help scan` for an explanation of every key. 
If you edit a manifest by hand, `locket schema` writes a schema your editor can use for hints, and `locket schema <folder>` checks a store's manifest.

### Records: markdown files with a shape

Some markdown files are structured: a plan with a checklist of phases, a research log whose entries each start with a date, and a journal whose newest entry goes on top. The manifest's `record_schemas` key gives each such file its shape, and Locket judges every change to it against that shape:

```json
"record_schemas": [
  {"pattern": "plans/*.md", "schema": {
    "headings": ["^## Phases$"],
    "sections": [
      {"at": "^## Phases$", "line": ["- \\[[ x]\\] \\d+\\. .+"], "entries": "bottom", "removal": "in-place"}
    ],
    "deletion": {"unless": "^- \\[ \\] "}
  }}
]
```

This plan must keep its `## Phases` heading. Each line under it is a numbered checkbox. A new phase goes at the bottom, and a phase is ticked or reworded where it stands, never removed. Locket lets you delete the whole plan once every phase is ticked.

- A change that breaks a line's shape or a required heading is refused as it is written.
- An entry in the wrong place, or one removed against its section's rule, is a warning in a session you supervise. It is refused in an unattended run.
- `locket conform --show <file>` prints the shape a file must keep, and `locket conform <file>` checks one as it stands.
- A write through the shell is checked only afterwards, since Locket sees an agent's edit tools as they write. `locket conform --before <copy>` compares a saved copy with the file afterwards, so a scheduled job can be checked after it runs.

`locket help manifest` lists every key a schema can take.

## The embedder

An **embedder** turns a sentence into a position in meaning, so that "*we ship from main*" and "*deploys happen off the main branch*" land close together.
Without one, `locket find` compares words only, and a fact written in new words can silently cause divergence.

Locket uses the first of these that responds:

1. **[ollama](https://ollama.com)** 0.36 or later, serving `embeddinggemma-2:270m`. If ollama is installed, `ollama pull embeddinggemma-2:270m` is all it takes; Locket starts the server when it needs it. An older ollama refuses the pull and asks for an upgrade.
2. **onnxruntime**, which runs the same model inside Python with no server. It lives in the virtualenv every Panoply piece shares, built with the Python the formula runs; the first line of the keg's `locket.py` names that Python. The `python3` on your PATH can be a newer one Homebrew moved to, and a virtualenv it builds is invisible to Locket:
   ```sh
   py="$(head -1 "$(brew --prefix locket)/libexec/locket.py" | cut -c3-)"
   "$py" -m venv ~/.panoply/venv
   ~/.panoply/venv/bin/python -m pip install onnxruntime 'tokenizers>=1,<2'
   ```
   `locket doctor` names a virtualenv built by the wrong Python, with the command that rebuilds it.
   The model downloads into the virtualenv on first use, about 314 MB. A virtualenv made earlier can hold a tokenizers older than 1.0; `locket doctor` names the command that upgrades it. Do not share the virtualenv with `fastembed`, which requires a tokenizers below 1.0. If your network blocks huggingface.co, `locket doctor` lists each model file's address and the exact path to place it at, so you can download them on another machine and copy them across.
3. **Word overlap**, when neither answers. Locket says so in its output.

`locket embedder` shows which one answers on this machine. After any change, run `locket index all` to read your stores again.

### When the model download stops

The onnxruntime model comes down once, from huggingface.co, the first time a command needs it. Locket checks each file as it arrives and drops it the moment a check fails, so an oversized or stalled download is cut off before it can fill your disk or hold a hook open. Only the file that failed is dropped; files already verified stay, and the next command that needs the model fetches the rest. The message names the check:

| Message | What happened | What to do |
|---|---|---|
| `cannot fetch https://huggingface.co/…` | This machine cannot reach huggingface.co, or the connection dropped mid-file. | Run the command again. Behind a firewall, place the files by hand: `locket doctor` lists each file's address and the path to put it at. |
| `arrived at under 64 KiB a minute` | The connection slowed to a trickle. | Run `locket index all` again on a better connection. On a link that stays slow, place the files by hand as above. |
| `arrived incomplete or altered` or `ended at … of … bytes` | The connection ended early, or the bytes did not match the published file, as when a proxy or captive portal answers in huggingface.co's place. | Open huggingface.co in a browser to clear a portal, then run the command again. If it repeats, place the files by hand as above. |
| `ran past … bytes` or `declares … bytes, past its …` | Something sent more than the file holds, which a runaway or hostile server can do. | Run the command again. If it repeats, place the files by hand as above. |
| `runs on a deadline (PANOPLY_DEADLINE)` | The command that needed the model has a time limit, and the download outlasted it. | Run `locket index all` from a terminal once. |

With ollama 0.36 or later, `ollama pull embeddinggemma-2:270m` avoids this download entirely, since ollama pulls from its own registry.

### Use a different embedder

The embedder settings live in `~/.panoply/config.json`, the one settings file every Panoply piece reads. Every way Locket runs reads it: your terminal, your agent's hooks, and the Claude Desktop server. One command changes all of them:

```sh
locket configure embedder --model nomic-embed-text
```

That sets Locket's own model. To set it for every Panoply piece that does not set its own, add `--global`:

```sh
locket configure embedder --model nomic-embed-text --global
```

Locket reads its own section first, then the global settings, then the shipped default. An environment variable beats all three; [Panoply settings](../settings.md) explains the layers. If Grille sets its own model, a `--global` change does not reach Grille, and the command says so.

The model must already be pulled (`ollama pull nomic-embed-text`). Locket asks ollama before writing and refuses a model it does not have, or one that is not an embedding model.

The change is instant, but every store's index still belongs to the old model. `locket find` and `locket index` rebuild a store when you next run them on it, and your agent's hooks stay silent for that store until then. To rebuild every store as part of the change, add `--index`:

```sh
locket configure embedder --model nomic-embed-text --index
```

`locket configure` on its own shows each setting, where its value comes from, and which stores are behind. `locket configure embedder -h` explains every option:

| Option | What it changes | Default |
|---|---|---|
| `--model NAME` | The ollama model | `embeddinggemma-2:270m` |
| `--ollama-host URL` | Where ollama answers, for example another machine | `http://127.0.0.1:11434` |
| `--autostart`, `--no-autostart` | Whether Locket starts ollama when it is not running | on |
| `--venv PATH` | The virtualenv for the in-process rung | `~/.panoply/venv` |
| `--global` | The settings every piece shares, instead of Locket's own | |
| `--reset` | Removes every setting from the section being written | |

Pass `default` as a value to remove one setting: `locket configure embedder --model default`. Locket then follows the global value, or the shipped default if none is set. The in-process rung always runs EmbeddingGemma 2, so a machine set to another model ranks with Gemma whenever ollama is down. Locket keeps a second index for the rung.

An environment variable still wins over the file, for one command or one test:

```sh
OLLAMA_HOST=http://gpu-box.local:11434 locket find "we ship from main"
```

| Variable | Overrides | 
|---|---|
| `MEMFIND_MODEL` | `--model` |
| `OLLAMA_HOST` | `--ollama-host` |
| `MEMFIND_NO_AUTOSTART=1` | `--autostart` |
| `PANOPLY_VENV` | `--venv` |
| `MEMFIND_ONNX_MODEL`, `MEMFIND_ONNX_REVISION` | The in-process model itself, which has no option |

A variable set in one place and not another is how your terminal and your hooks come to use different models, rebuilding the index back and forth. `locket configure` and `locket doctor` name any variable that is overriding the file.

Locket is tested with EmbeddingGemma 2. Another model changes what a score means, so read the rankings with fresh eyes after a switch.

## Trigger rows

Some mistakes are not about memory at all: an agent runs `git reset --hard` and loses an hour of work it had not committed, and next month it does it again.
Write that lesson once in a **trigger row**, and Locket puts it to the agent at the moment it is about to run the command again.

A trigger row is not a hook you write yourself. Locket registers one hook, `locket trigger`, and that hook reads your rows. A hook of your own is a script, an entry in each host's settings, and the host's input and output format to get right. A row is a few lines of JSON: `locket trigger check` tells you when one is wrong, and its `owner` points at the file that already holds the full lesson.

Rows live in a `triggers.json` at the root of a store. This row asks a question before any shell command that throws away uncommitted work:

```json
{
  "rows": [
    {
      "id": "git-discards-uncommitted",
      "tools": "Bash",
      "content": "git\\s+(?:checkout\\s+--|restore\\b|reset\\s+--hard)",
      "question": "This discards every uncommitted edit in the file, not only the experiment. Copy the file first if any of it is worth keeping.",
      "owner": "memory/git-lessons.md"
    }
  ]
}
```

- **`id`** is a short name you give the row, shown in brackets before the question.
- **`tools`** names the tools the row watches. Use `UserPromptSubmit` to watch your own prompts instead.
- **`content`** is what must appear in the call, as a regular expression.
- **`question`** is what the agent reads.
- **`owner`** is the file that holds the full lesson. The row points there; it does not repeat it.
- **`block: true`** refuses the call outright instead of asking. Say in the question how the agent gets past it.

Rows in Claude Code's `~/.claude`, Codex's `~/.codex`, or Hermes's `~/.hermes` fire everywhere on that host. Rows in any other store fire only when the agent is working inside that store's folder.

Keep the list short. A file runs 12 rows at most by default, because a question the agent sees on every call is a question it learns to skim. Write a row for a mistake that has already happened, not for one you can imagine. `locket trigger stats` shows how often each row has fired and when it last did, so a row that has gone quiet for months is easy to spot and retire.

```sh
locket trigger check      # checks your rows for mistakes, and that each owner file exists
locket trigger schema     # every key a row can take, with what it does
locket trigger stats      # each row's fires over the last 30 days, or --days N
locket help trigger       # how triggers work
```

Rows name Claude Code's tools, and Hermes's tools count as their Claude Code twins: `Bash` also watches `terminal`, `Write` and `Edit` watch `write_file` and `patch`, and `Read` watches `read_file`. A Hermes tool with no twin is named as itself. On Codex a file edit is a patch, and Locket reads it as the `Write` or `Edit` it amounts to; a row can also name `apply_patch`.

On Hermes a hook cannot add a question to a call, so a row without `block` refuses the call once instead. The agent reads the question and can repeat the same call to go ahead.

## Configure where usage reads from

`locket usage` reads the token counts Claude Code and Hermes already keep, and copies them into its own ledger at `~/.locket/usage.csv`. Claude Code deletes a transcript after 30 days and Hermes prunes a session after 90, so the ledger is the only place older days survive. Once a month is about four months old, the ledger keeps it as one row per project and model, not a row per day, so it stays small. The totals are unchanged, and `locket usage` only reports recent days. Back it up with the rest of your files.

It finds both hosts where they usually live: Claude Code's `~/.claude/projects`, or the folder `CLAUDE_CONFIG_DIR` names, and Hermes's `~/.hermes/state.db`, or the one under `HERMES_HOME`. If yours are somewhere else, point at the Claude Code `projects` folder and the Hermes database file:

```sh
locket usage --claude /Volumes/work/claude-config/projects --hermes ~/other-hermes/state.db
```

Or set it once in your shell profile:

```sh
export LOCKET_USAGE_CLAUDE=/Volumes/work/claude-config/projects
export LOCKET_USAGE_HERMES=~/other-hermes/state.db
```

When Locket cannot find a source, it skips that source and prints a line saying so.

- **`locket usage today`**, **`week`** (the default), and **`month`** pick the period.
- **`--by project`**, **`--by model`**, and **`--by day`** pick how it is broken down.
- **`--json`** prints it for another program.
- **`locket usage record`** updates the ledger without printing a report. It is safe to run as often as you like.

It counts tokens and nothing else. Prices go stale, a subscription is not billed per token, and neither host publishes its plan limits in a place Locket can check. For more on Claude Code alone, [ccusage](https://github.com/ccusage/ccusage) goes further.

## The project-dev skill

Locket ships `project-dev`, a skill that tells an agent how to open, plan, work in, and close a session on a project so the next session can resume from the project's files alone. It names the files a project keeps, from the session summary to the rulings ledger, and Locket's write gate enforces their names. To give your agent the skill, link it into the agent's skills folder:

```sh
ln -s "$(brew --prefix locket)/libexec/skills/project-dev" ~/.claude/skills/
```

The link follows every upgrade, so the skill stays in step with the checks it describes. Locket refuses an agent's edit through the link, because the next upgrade would replace it; to change the skill for yourself, copy the folder in place of the link instead.

A store that holds the link, or a copy, is checked against the skill: when your agent writes a fact the skill already states, Locket names the skill's file. Through the link, the new write is the one to change, since the skill is not editable there. Locket follows a linked folder only to a skill it ships, so a link to anywhere else goes unread. To leave the skill out of the checks, add `project-dev` to `excluded_dirs`.

## Council stores

Each host's home folder is its **council store**: `~/.claude` for Claude Code, named `council`, `~/.codex` for Codex, named `codex`, and `~/.hermes` for Hermes, named `hermes`. Locket checks its rules, skills, and memory as one store, so a rule that restates a memory fact is caught like a second memory file would be. Trigger rows in `~/.claude` fire in every project, which makes it the place for lessons that apply everywhere. There is one council store per host, and Locket looks for it in its default location, or for Codex in the folder `CODEX_HOME` names.
