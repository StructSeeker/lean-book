# Mathlib structure and tactic index

This appendix is a navigation aid for the Mathlib portion of the book. Mathlib is large and evolves continuously; paths and names below are landmarks, not a substitute for searching the pinned checkout or reading the declarations' documentation.

## 1. Finding mathematical material

A productive search usually starts from the mathematical object, then moves through its structure and API:

1. Identify the object and its underlying type.
2. Identify the weakest useful typeclass assumptions.
3. Search for the bundled structure or canonical construction.
4. Search for the theorem by its mathematical statement, not only by a guessed name.
5. Inspect nearby declarations and namespace organization.
6. Check imports and notation scopes.

Use the editor's completion and documentation, `#check`, `#print`, `#find`, `library_search`, and source search as complementary tools. A search result is a candidate, not a proof that the theorem has the intended orientation or assumptions.

## 2. Algebraic hierarchy landmarks

| Mathematical area | Common structures / names | What to inspect |
|---|---|---|
| Basic algebra | `Semigroup`, `Monoid`, `Group`, `CommGroup` | Laws, homomorphisms, canonical instances |
| Rings | `Semiring`, `Ring`, `CommRing`, `DivisionRing`, `Field` | Hierarchy edges and assumptions |
| Ordered algebra | `PartialOrder`, `LinearOrder`, `OrderedRing`, `LinearOrderedField` | Compatibility of order and operations |
| Modules | `Module R M`, `AddCommMonoid`, `SMul` | Scalar action and additive structure |
| Linear algebra | `LinearMap`, `LinearEquiv`, `Matrix` | Bundled maps and coordinate representations |
| Topology | `TopologicalSpace`, `Continuous`, `IsOpen`, `IsClosed` | Typeclass topology and predicate APIs |
| Metric analysis | `MetricSpace`, ` dist`, `Isometry` | Metric structure and distance lemmas |
| Measure theory | `Measure`, `MeasurableSet`, `AEStronglyMeasurable`, `Integral` | Measurability side conditions and a.e. equivalence |
| Category theory | `Category`, `Functor`, `NatTrans`, `Equivalence` | Bundled morphisms and composition laws |

A typeclass hierarchy is not simply a list of inherited fields. It is a graph of structures, instances, coercions, and theorem interfaces. When an instance search behaves unexpectedly, inspect the exact inferred structure and competing paths.

## 3. Bundled maps and morphisms

| Family | Typical names | Main use |
|---|---|---|
| Functions | `Equiv`, `Embedding`, `Injective`, `Surjective` | Equivalence and injectivity/surjectivity properties |
| Algebra homomorphisms | `MonoidHom`, `RingHom`, `LinearMap` | Structure-preserving maps |
| Equivalences | `MulEquiv`, `RingEquiv`, `LinearEquiv` | Invertible structure-preserving maps |
| Order maps | `OrderHom`, `OrderEmbedding`, `OrderIso` | Monotone and order-reflecting maps |
| Topological maps | `ContinuousMap`, `Homeomorph` | Continuous maps and homeomorphisms |
| Linear operators | `LinearMap`, `LinearEquiv`, `LinearIsometry` families | Linear and metric structure |
| Category morphisms | `CategoryStruct.Hom`, category-specific homs | Composition and identity abstracted by category |

Prefer a bundled morphism when the map's preservation laws are part of the object being passed around. Use an ordinary function when no such structure is needed. Bundling supports composition, coercion to functions, extensionality, and reusable theorem statements.

## 4. Tactic and automation index

| Tool | Strength | Typical use | Caution |
|---|---|---|---|
| `simp` | Rewriting and normalization | Canonical simplification | Rule orientation and simp-set growth matter |
| `rw` | Explicit rewriting | Controlled local rewrite | May require symmetry or congruence reasoning |
| `simp_all` | Simplification using all hypotheses | Local context cleanup | Can be expensive or obscure which hypothesis matters |
| `aesop` | Structured rule search | Constructor/inversion/search-heavy goals | Rule sets and search depth affect behavior |
| `omega` | Presburger arithmetic | Linear integer/natural arithmetic with supported operations | Not general nonlinear arithmetic |
| `linarith` | Linear arithmetic over ordered rings/fields | Linear combinations of inequalities/equalities | Nonlinear products need separate facts |
| `nlinarith` | Polynomial nonlinear arithmetic | Polynomial consequences over ordered rings/fields | Can grow quickly; not a general real-algebra system |
| `ring` | Semiring/ring normalization | Polynomial identities | Does not prove arbitrary inequalities |
| `norm_num` | Numeric normalization and side conditions | Concrete arithmetic expressions | Extension ecosystem and supported domains matter |
| `positivity` | Sign reasoning | Prove nonnegativity/positivity | Needs recognizable expressions and assumptions |
| `field_simp` | Clear denominators | Rational-function identities | Requires nonzero denominator side conditions |
| `module` | Linear combinations in modules | Module identities | Requires suitable module structure |
| `abel` | Commutative additive normalization | Additive commutative group identities | Does not solve arbitrary nonlinear goals |
| `decide` | Kernel computation | Small decidable propositions | Computation may be too expensive |
| `native_decide` | Compiled decision procedure | Larger finite computations | Has a different trust/performance profile; see validation chapter |
| `exact?`, `apply?`, `aesop?` | Search suggestions | Discover candidate lemmas or tactics | Suggestions require inspection and reproducibility |

Choose automation by the mathematical theory of the goal, not by trying every tactic in sequence. A robust proof often exposes the intended algebraic structure first, then invokes a specialized solver on the residual goal.

## 5. Simplifier extension points

- A theorem tagged `@[simp]` contributes a rewrite rule to the simp set.
- A local invocation such as `simp [f, h]` adds specified declarations for that call.
- `simp only [...]` restricts the rewrite basis and is useful for controlling proof behavior.
- Congruence lemmas determine when simplification may descend into arguments under binders or dependent contexts.
- Simprocs provide computation-oriented extensions where ordinary theorem rewriting is not the right mechanism.

A simp theorem should normally simplify toward a canonical form. Avoid pairs of rules that can loop or repeatedly expand terms. See [simplification and congruence](../06-proof-engineering/simplifier.md).

## 6. Search and discovery workflow

```lean
#check Nat.add_comm
#print Nat.add_comm
#check (by exact Nat.add_comm 2 3)
#synth AddCommMonoid Nat
```

For a theorem whose name is unknown:

1. Search the source tree or documentation for a distinctive phrase from the statement.
2. Search within the likely namespace and file family.
3. Use `exact?` or `library_search` for a candidate.
4. Inspect the candidate's full type and implicit arguments.
5. Replace exploratory search with an explicit theorem application in maintainable code when appropriate.

## 7. Imports and dependency hygiene

Import the narrowest stable module that provides the required API, subject to project conventions and compilation cost. Avoid treating a broad umbrella import as an innocuous default in library code. Conversely, do not split imports so aggressively that a module's public interface becomes fragile or unreadable.

For Mathlib projects, pin the Mathlib revision compatible with the Lean toolchain. The package manifest and toolchain file are part of reproducibility, not administrative decoration.

## 8. Further reading

- [Mathlib architecture](../08-mathlib/architecture.md)
- [Algebraic hierarchy](../08-mathlib/algebraic-hierarchy.md)
- [Bundled morphisms and API design](../08-mathlib/bundled-morphisms-api.md)
- [Proof engineering](../08-mathlib/proof-engineering.md)
- [Case studies](../08-mathlib/case-studies.md)
- [Lake and reproducible builds](../09-ecosystem/modules-lake.md)
- [Mathlib documentation](https://leanprover-community.github.io/mathlib4_docs/)
