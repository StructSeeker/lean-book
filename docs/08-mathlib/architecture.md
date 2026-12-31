# 30. Mathlib architecture and contribution model

## 30.1 What Mathlib is

Mathlib is a community-maintained library of formalized mathematics for Lean 4. It provides definitions, structures, theorems, notation, tactics, and supporting infrastructure across algebra, order, topology, analysis, number theory, combinatorics, category theory, measure theory, and many other areas.

It is not part of Lean's kernel. Mathlib declarations are checked by Lean, and Mathlib tactics generate terms checked by the kernel, but the library has its own release cadence, conventions, dependencies, and maintenance processes.

## 30.2 Repository and module organization

Mathlib is organized by mathematical subject and by layers of abstraction. A typical file imports lower-level definitions and results, then develops a focused cluster of concepts. Dependencies are intended to be acyclic and manageable. Importing the entire library is convenient for exploration but poor as a long-term dependency strategy; mature developments should use focused imports.

An import graph is not just a build concern. It expresses architectural dependencies: foundational algebra should not depend on advanced analysis; a low-level definition should not require a large tactic module just to state its type.

## 30.3 Naming and discoverability

Mathlib uses systematic names, namespaces, and theorem suffixes. Names such as `add_comm`, `mul_assoc`, and `map_add` communicate algebraic roles. Namespaces qualify results by their subject and help avoid collisions.

Discoverability tools include:

- editor completion and hover documentation;
- generated Mathlib documentation;
- `#check` and `#print`;
- `exact?`, `apply?`, and `rw?` when available;
- Loogle and other type-directed search tools.

Search is a normal part of formalization. The objective is not to memorize theorem names but to understand the library's abstraction boundaries well enough to search for the right statement.

## 30.4 Definitions, lemmas, and API layers

A well-designed mathematical API typically separates:

1. primitive structures and operations;
2. laws and canonical derived operations;
3. generic theorems stated at the weakest useful assumptions;
4. specialized results for concrete structures;
5. notation and simplification lemmas that make the API pleasant to use.

The weakest-useful-assumption principle is particularly important. A theorem that needs only a monoid should not unnecessarily require a commutative ring. Strong assumptions reduce reuse and make instance search more demanding.

## 30.5 Contribution workflow

A typical contribution involves finding an existing abstraction, checking naming and simp conventions, adding a focused file or declaration, building the affected modules, running linters, and ensuring imports remain appropriate. The exact contributor guide and CI requirements evolve; consult the repository guide for the release being targeted.

## 30.6 Mathlib and core Lean

Keep a clear boundary:

- Lean core supplies the language, kernel, standard declarations, and foundational tooling.
- Mathlib supplies a very large mathematical API and many tactics and automation extensions.
- Some tactics and features have migrated into Lean core over time; verify the defining module for the selected toolchain rather than assuming a tactic is “Mathlib-only” or “core-only.”

## Further reading

- [Mathlib4 repository](https://github.com/leanprover-community/mathlib4)
- [Mathlib generated documentation](https://leanprover-community.github.io/mathlib4_docs/)
- [Mathlib contributing guide](https://github.com/leanprover-community/mathlib4/blob/master/CONTRIBUTING.md)
- [Reservoir package registry](https://reservoir.lean-lang.org/)
