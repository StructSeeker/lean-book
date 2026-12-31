# 31. Typeclass-based mathematical structures

## 31.1 Why an algebraic hierarchy?

A theorem about addition should apply to many carriers: natural numbers, integers, rationals, reals, matrices, functions, products, and quotient types. The theorem should depend on the algebraic laws it needs, not on the implementation of a particular carrier.

Mathlib encodes this abstraction using typeclasses and structure inheritance. A carrier type `α` can be equipped with an operation and laws; generic theorems are then stated for any `α` with the relevant instance.

## 31.2 Atomic operations and bundled laws

Lean has classes for operations such as `Add`, `Mul`, `Zero`, `One`, `Neg`, and `Inv`. More structured classes package operations with laws: semigroups, monoids, groups, rings, fields, modules, and so on.

The hierarchy is not just a list of names. Each class's parent structures express inherited data and laws. A structure such as a ring includes additive and multiplicative behavior with compatibility axioms. The exact parent graph is best inspected in the current generated docs and source.

## 31.3 Additive and multiplicative naming

Mathlib often provides parallel additive and multiplicative abstractions. This supports the same theorem patterns across addition-like and multiplication-like operations. There are also mechanisms for transferring results between additive and multiplicative views, but they should be used with care: notation and typeclass inference determine which structure is active.

## 31.4 Generic theorem statements

A generic theorem should ask only for the structure it needs. For example, associativity needs a semigroup-like interface; an identity law needs a monoid-like interface; inverses need a group-like interface. Requiring an unnecessarily strong class makes the theorem less reusable.

The class assumptions become instance-implicit parameters. When a theorem is applied, Lean synthesizes the required structure from the ambient context.

## 31.5 Structure inheritance and diamonds

A class can extend multiple parent structures. The hierarchy must manage repeated parent paths and projection behavior. Lean's typeclass system is flexible, but overlapping instances can create coherence and search problems. Mathlib's hierarchy and instance conventions are designed to make common paths predictable.

Do not add a competing global instance merely because it typechecks locally. Check whether the type already has a canonical structure and whether a local or scoped instance would be more appropriate.

## 31.6 Bundled structures

Many mathematical objects are packaged as structures containing data and proofs. Examples include subgroups, submodules, ideals, subrings, and linear maps. A bundled object can be passed around as a single value while retaining its closure or preservation laws.

Bundling supports API design: the object can have its own operations, coercions, membership notation, and maps. It is often preferable to repeatedly passing a carrier plus a predicate plus closure proofs.

## 31.7 Modules and linear maps

A module packages an additive structure with scalar multiplication satisfying compatibility laws. A linear map bundles a function with proofs that it preserves addition and scalar multiplication. This makes composition, kernels, ranges, and equivalences available as reusable operations.

The general lesson is that mathematical structure in Mathlib is both logical data and software architecture. Bundling and typeclass inheritance determine which theorems compose naturally.

## 31.8 Exploration exercises

In a Mathlib project, inspect the declarations and parents of `Monoid`, `Group`, `Ring`, `Module`, and `LinearMap`. For each:

1. identify its carrier parameters;
2. list its fields and parent structures;
3. find a generic theorem stated at that level;
4. instantiate it for a concrete type;
5. inspect the synthesized instances.

Use `#check`, `#print`, and generated documentation. Avoid relying on a hand-copied hierarchy diagram as the source of truth; Mathlib evolves.

## Further reading

- [Mathlib generated docs](https://leanprover-community.github.io/mathlib4_docs/)
- [Mathlib repository](https://github.com/leanprover-community/mathlib4)
