<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/marks/panoply-dark.svg">
  <img src="docs/marks/panoply-light.svg" alt="The Panoply" width="112">
</picture>
</p>

# The Panoply

*Carry all you need.*

A *panoply* is a full suit of armor made up of individual pieces, and each guards one place well. The `Panoply` collection does that for an AI agent: Claude Code, Codex, Hermes, or any agent that can run a command.

An agent working for you runs into the same few troubles again and again. It writes a fact into its memory that its memory already holds. It makes a judgment call and cannot tell you how often that kind of call is right. It reads a long document whole, including the passages someone planted to steer it. It follows a doc that names code the repository dropped months ago. Each piece of the Panoply takes one of those troubles off your hands.

## Which piece do you need?

| | If your agent… | Use… | What it does |
|---|---|---|---|
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/marks/locket-dark.svg"><img src="docs/marks/locket-light.svg" alt="" width="40"></picture> | keeps notes in markdown files and repeats itself across them | [Locket](docs/locket/README.md) | Tells the agent which file already holds a fact before it writes the fact again. It also asks a question at the moment a known mistake is about to repeat, and counts the tokens your agents spend. |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/marks/augur-dark.svg"><img src="docs/marks/augur-light.svg" alt="" width="40"></picture> | makes yes-or-no calls about text that you want measured | [Augur](docs/augur/README.md) | Asks a decision model a typed question about a text and returns a probability, then checks that probability against examples you labelled yourself. |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/marks/grille-dark.svg"><img src="docs/marks/grille-light.svg" alt="" width="40"></picture> | reads PDFs, saved pages or websites | [Grille](docs/grille/README.md) | Hands the agent only the pages that answer its question, and withholds any passage written to steer the agent instead of inform it. |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/marks/gage-dark.svg"><img src="docs/marks/gage-light.svg" alt="" width="40"></picture> | follows docs that name code, or changes code that docs name | [Gage](docs/gage/README.md) | Finds the names and file paths a repository's docs still mention after the code dropped them, and stops a commit from adding more. |

Most people start with the piece that matches the trouble they already have. If your agent keeps memory files, that is `Locket`. If it reads the web or long manuals, that is `Grille`. `Augur` is the piece you reach for when you have a rule you want to check with numbers, and `Grille` uses it on its own when you let it.

## Getting the pieces

```
brew tap jack-com/panoply
brew trust jack-com/panoply
```

Homebrew refuses a formula from a tap you have not trusted; `brew trust --formula jack-com/panoply/<piece>` trusts one piece instead of the whole tap. Then install the pieces you want:

```
brew install locket
brew install jack-com/panoply/augur
brew install grille
brew install jack-com/panoply/gage
```

After installing a piece, ask your agent to run `<piece> help install` and follow it; Gage needs only `gage check --staged` in your pre-commit hook. Each piece's guide walks through what you need to know.

## The pieces are built to work together

Every piece stands on its own. However, when installed together, they share what they can:

- **Grille asks Augur.** Grille can ask Augur whether a page is trying to steer your agent, and use the threshold Augur's measurements set.
- **Locket and Grille read by meaning with the same tools.** Both rank text by what it means, not only by the words it uses, and they share the software that does it.
- **Removing one piece leaves the others intact.** The shared parts go only when the last piece that uses them goes.

<details style="border: 1px dashed; border-radius: 4px;">
<summary style="font-size:smaller; cursor:pointer; line-height:2">The technical details</summary>

- **Python.** Every piece runs on Python 3.11 or later with numpy, which holds the pieces' shared vector math. Homebrew installs both.
- **The embedder.** Ranking by meaning uses Google's EmbeddingGemma 2 model, served by [ollama](https://ollama.com) or run in-process by onnxruntime. Without either, Locket and Grille fall back to shared words and say so on their output.
- **The shared virtualenv.** The in-process embedder and its model live in one virtualenv every piece uses: `~/.panoply/venv`, or an older `~/.locket/venv` when that exists, or wherever `PANOPLY_VENV` points. `uninstall` removes it only with the last piece.
- **Grille's scorer.** Grille runs `augur ask --request - --caller grille` by default. Any command that speaks the same JSON can take Augur's place; the [Grille guide](docs/grille/README.md) shows how.
- **Where each piece keeps its files.** Locket in `~/.locket`, Augur in `~/.augur` (or `$AUGUR_HOME`), Grille in `~/.grille` (or `$GRILLE_HOME`). Gage keeps no files.
- **Hosts.** Locket plugs into Claude Code, Codex and Hermes through their hooks, and into any MCP client through `locket mcp`. Augur, Grille and Gage are commands any agent with a shell can run.
- **Platforms.** Tested on macOS and Linux (Debian). On Windows, run them under WSL.

</details>

## The guides

- [Locket](docs/locket/README.md): keep an agent's memory from holding the same fact twice. Source: [JACK-COM/locket](https://github.com/JACK-COM/locket).
- [Augur](docs/augur/README.md): ask typed questions about a text and measure the answers. Source: [JACK-COM/augur](https://github.com/JACK-COM/augur).
- [Grille](docs/grille/README.md): read only the pages that matter, and none of the passages written to steer. Source: [JACK-COM/grille](https://github.com/JACK-COM/grille).
- [Gage](docs/gage/README.md): catch docs that drifted from the code they describe. Source: [JACK-COM/gage](https://github.com/JACK-COM/gage).
