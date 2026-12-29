# Panoply settings

Some Panoply pieces share settings, stored in `~/.panoply/config.json`. Changes there affect every dependent piece, unless a piece uses an additional override.

## Which value a piece uses

A piece looks for settings in this order:

1. **An environment variable**, for one shell or one process.
2. **The piece's own section** of `config.json`, named for the piece (`"locket": {...}`).
3. **The top level** of `config.json`: the global setting every piece shares.
4. **The shipped default.**

A piece's own section holds its overrides, so an omitted key falls through to the global setting:

```json
{
  "embed":  {"model": "embeddinggemma-2:270m"},
  "grille": {"embed": {"model": "nomic-embed-text"}}
}
```

Here [Grille](grille/README.md) uses `nomic-embed-text` while every other piece uses `embeddinggemma-2:270m`.

## Change a setting

Use a piece's `configure` command for overrides. It writes the piece's own section by default, or the top level with `--global`, and tells you when another piece's own value will keep a global change from reaching it:

```sh
locket configure embedder --model nomic-embed-text            # Locket only
locket configure embedder --model nomic-embed-text --global   # every piece that sets none of its own
```

Pass `default` as a value to remove a key, so the next layer down applies again. `grille configure embedder` on its own shows each value Grille uses and the layer it comes from; `locket embedder` shows the embedder Locket uses.

## Understand the settings file

| Section | Read by | Guide |
|---|---|---|
| `embed`: the embedder that ranks by meaning | Locket, Grille | [Locket](locket/make-it-yours.md#the-embedder), [Grille](grille/make-it-yours.md) |
| `languages`: the languages ast-grep reads beyond the built-in ones | Gage | [Gage](gage/make-it-yours.md#add-a-language) |

The environment variables that beat `embed` are `MEMFIND_MODEL`, `OLLAMA_HOST`, `MEMFIND_NO_AUTOSTART=1`, and `PANOPLY_VENV`. `OLLAMA_HOST` takes any form ollama does, such as `localhost:11434` or `gpu-box`. `PANOPLY_CONFIG` names a different settings file, for a test or a second setup.

`languages` lives at the top level only, and `gage languages add` always writes it there. A language row describes a grammar, which reads the same for every piece, so pieces never keep their own copy.

Per-piece settings stay in their respective file, such as `grille.json` or `augur.json`. Read each piece's guide for information about those files.

## Troubleshooting

- **A missing file** means no settings: every piece uses its environment and defaults.
- **A key a piece doesn't know**, perhaps written by a newer piece, is reported and ignored.
- **An unreadable file** is treated as no settings and reported, so a hook never stops over it. `configure` won't write over it, since that would lose every other piece's settings; fix or remove the file by hand.

Your agent can't change this file: [Locket](locket/README.md) refuses the attempt, because the file decides where a piece sends text.
