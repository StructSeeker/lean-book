# Laboratories

The laboratories turn the conceptual and implementation chapters into reproducible experiments. They are designed to be run against the pinned Lean 4.37.1 toolchain, with Mathlib v4.37.1 where noted.

The examples are instructional and version-sensitive. The authoring environment did not include Lean/Lake, so no compilation claim is made for this edition. Run them locally, record the exact toolchain and output, and treat discrepancies as opportunities to inspect the release-specific API.

## Suggested sequence

1. [First experiments and validation workflow](first-labs.md)
2. [Inspecting expressions and declarations](inspect-expr.md)
3. [A miniature elaborator](mini-elaborator.md)
4. [A tactic from `MetaM` to `TacticM`](mini-tactic.md)
5. [An environment extension](environment-extension.md)
6. [Proof automation](proof-automation.md)
7. [Compiler and runtime experiments](compiler-lab.md)
8. [Ecosystem and validation experiments](ecosystem-lab.md)
