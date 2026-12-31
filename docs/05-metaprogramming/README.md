# Part V — Metaprogramming and extensibility

Lean's metaprogramming system is a set of typed interfaces for extending the language during compilation. Its central objects are `Syntax`, `Expr`, metavariables, goals, environments, and serialized extension data.

The key is to separate four questions:

1. **What did the user write?** `Syntax`, parsers, quotations, macros.
2. **What does the syntax mean?** term and command elaborators.
3. **How is a proof goal transformed?** `TacticM` and metavariable assignment.
4. **What information survives into later modules?** environment extensions and `.olean` serialization.

## Recommended reading order

1. [The metaprogramming monad architecture](monad-architecture.md)
2. [Building tactics and term elaborators](tactics-elaborators.md)
3. [Commands, attributes, and environment extensions](environment-extensions.md)
4. [Deriving handlers and syntax extensions](deriving-syntax.md)

## Practical laboratories

- [A small term elaborator](../10-laboratories/mini-elaborator.md)
- [A tactic from `MetaM` to `TacticM`](../10-laboratories/mini-tactic.md)
- [A persistent environment extension](../10-laboratories/environment-extension.md)

## Learning objectives

After this part, the reader should be able to:

- distinguish syntax transformation from semantic elaboration;
- explain macro hygiene and syntax quotations;
- identify the information supplied by `CoreM`, `MetaM`, `TermElabM`, `TacticM`, `CommandElabM`, and `MacroM`;
- write a small term elaborator and a tactic;
- add metadata to the environment through a command;
- explain how persistent environment extensions cross module boundaries;
- understand deriving handlers and attribute registrations as compile-time extension protocols;
- reason about which parts of a metaprogram's output are checked by the kernel and which parts are compiler metadata.
