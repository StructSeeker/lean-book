# Part IV — Declarations, pattern matching, and recursion

This part explains how Lean's expressive declaration language becomes a collection of environment entries whose types and values are checked by the kernel.

The organizing distinction is between **what the source language lets the author write** and **what the kernel actually validates**. Inductive declarations generate constructors and recursors; equation clauses are compiled into recursor applications; recursion is justified either structurally, through well-foundedness, or by a distinct partial-fixpoint construction. Lazy data and coinductive predicates address infinite behavior, but they do not provide one unified form of unrestricted coinductive data.

## Recommended reading order

1. [Definitions, equations, and recursion](definitions-recursion.md)
2. [Inductive types](inductive-types.md)
3. [Recursors and induction principles](recursors-induction.md)
4. [Pattern-match compilation and dependent elimination](pattern-matching.md)
5. [Well-founded recursion and partial computation](well-founded.md)
6. [Coinductive predicates and lazy programming](coinduction-laziness.md)

## Learning objectives

After this part, the reader should be able to:

- distinguish parameters from indices in an inductive family;
- read a generated recursor and explain its motive and minor premises;
- explain strict positivity and the basic restrictions on nested and mutual inductives;
- relate `cases`, `induction`, dependent `match`, and equation clauses to recursors;
- distinguish structural recursion from well-founded recursion;
- explain why the kernel validates the compiled term rather than running the frontend's termination checker;
- distinguish `partial`, `partial_fixpoint`, `unsafe`, and coinductive predicate definitions;
- reason about why definitional computation differs between structural and well-founded recursive definitions.
