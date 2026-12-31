# Metaprogramming example project

This small Lake project illustrates the examples in Part V of the book.

## Files

- `Metaprogramming/Main.lean`: syntax macro, hygienic macro, term elaborator, tactic elaborator, and a command elaborator.
- `Metaprogramming/Notes.lean`: a persistent environment extension and commands to add/query notes.
- `Metaprogramming/UseNotes.lean`: imports the producer module and queries entries serialized from it.

## Build

With Lean 4.37.1 installed:

```sh
lake build
```

To test the environment extension directly:

```sh
lake env lean Metaprogramming/Notes.lean
lake env lean Metaprogramming/UseNotes.lean
```

The authoring environment used to prepare this book did not have Lean/Lake installed. These files are therefore supplied as a reproducible lab project, not represented as compilation-tested in this release.
