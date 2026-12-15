# Customize your Gage installation

[← Gage](README.md)

With [ast-grep](https://ast-grep.github.io) installed, Gage reads the comments and docstrings in Swift, Kotlin, Python, TypeScript, JavaScript, Go, and Ruby code. This page shows you how to add the other languages you write in. To change which docs Gage reads, see [Choose what Gage reads](README.md#choose-what-gage-reads).

**On this page:** [Add a language](#add-a-language) · [Fix a language after an ast-grep upgrade](#fix-a-language-after-an-ast-grep-upgrade) · [Remove a language](#remove-a-language)

## Add a language

Gage can read comments in any language ast-grep parses, if you add one **row** for it: which files belong to the language, and which parts of its parse tree hold names, definitions, and comments. Rows live in the [Panoply settings](../settings.md), so you add a language once, and every Panoply piece that reads code structure uses it.

The example below adds Rust.

1. **Write a sample file** in the language, with its usual extension. Name a type `Foo` and a field or variable `bar`, define one function, and write each kind of comment once. Each comment should contain the word `comment`, and never `Foo` or `bar`:

   ```rust
   // a line comment
   /* a block comment */
   struct Foo { bar: i32 }
   fn baz(a: Foo) -> i32 { let bar = a.bar; bar }
   ```

2. **Ask Gage what it finds in the sample.** Name the language as ast-grep does (`ast-grep --help` lists the languages):

   ```sh
   gage languages probe rust sample.rs
   ```

   ```
   identifier                                   5 hits  (name candidate)
   type_identifier                              2 hits  (name candidate)
   field_identifier                             2 hits  (name candidate)
   line_comment                                 1 hits  (comment candidate)
   block_comment                                1 hits  (comment candidate)
   ```

3. **Write the row** in a file such as `rust.json`. Type names go under `type`, other names under `value`. List each comment kind, and paste in the sample so later checks can use it:

   ```json
   {
     "rust": {
       "ext": ["rs"],
       "name": {"value": ["identifier", "field_identifier"], "type": ["type_identifier"]},
       "definition": [
         {"kind": "function_item", "name": {"field": "name"}},
         {"kind": "struct_item", "name": {"field": "name"}}
       ],
       "comment": [{"kind": "line_comment"}, {"kind": "block_comment"}],
       "sample": "// a line comment\n/* a block comment */\nstruct Foo { bar: i32 }\nfn baz(a: Foo) -> i32 { let bar = a.bar; bar }\n"
     }
   }
   ```

   `probe` can't list definitions, because every grammar names them differently. Look up the node that declares a function or a type in the grammar's `node-types.json`, or paste the sample into the [ast-grep playground](https://ast-grep.github.io/playground.html) and read the tree. `"name": {"field": "name"}` finds the defined name in that node's `name` field. If the grammar has no such field, name the child's kind instead (e.g. `{"kind": "type_identifier"}`).

4. **Add it:**

   ```sh
   gage languages add rust.json
   ```

   Gage tests the row against the sample first. ast-grep must accept every rule, the name kinds must find every `Foo` and `bar`, every definition and comment rule must match, and a definition's `name` must find `Foo` where it's defined. If anything fails, Gage writes nothing and names the rule. `--dry-run` runs the checks and shows the row without writing it.

5. **Confirm it:** `gage languages` lists every language and shows whether it's built-in or yours.

Without a `sample`, Gage can only check a row for rules ast-grep refuses. That proves the kinds exist, but not what they find. Gage says so when you add one.

A row can claim an extension another row has: `"ext": ["py"]` under `lua` would make Gage read `.py` files as Lua. Both `add` and `gage languages` point out the move.

Stale-parameter checks cover only the built-in languages. A language you add gets drift checks in its comments, but not parameter checks.

## Fix a language after an ast-grep upgrade

A new version of ast-grep can rename a node kind. When it does, Gage reads that language as text wherever it needed the refused rule, and every `gage audit` and `gage check` names the language. Run `gage languages check LANG` to see which rule broke.

To fix a built-in row before a Gage release does, add a row with the same name: it replaces the built-in row whole. Run `gage languages probe` on a sample to see the kinds the new parser uses.

## Remove a language

```sh
gage languages remove rust
```

If a built-in row has the same name, it applies again.

Gage leaves out any row in the settings that it can't use (a misspelled field, an extension that isn't a single word). Every `gage audit` and `gage check` lists it under "Your languages", so a typo never goes unnoticed.
