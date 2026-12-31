# 34. Analysis, topology, and category theory as case studies

This chapter studies three mathematical areas as examples of Mathlib's architecture. The goal is not to teach topology, measure theory, or category theory from first principles. Instead, each case study asks how a mathematical concept becomes a reusable formal interface: what data is bundled, which laws are encoded, how typeclass inference supplies structure, how morphisms express compatibility, and how theorem statements are organized so that later developments can reuse them.

The three areas are especially instructive because they stress different aspects of the library:

- **Topology** demonstrates structure on a carrier type, neighborhoods, filters, and continuity.
- **Measure theory** demonstrates layered abstractions for measurable sets, measures, almost-everywhere reasoning, and integration.
- **Category theory** demonstrates universe polymorphism, bundled morphisms, and composition-centered APIs.

The mathematical names below are intended as navigation landmarks. Exact theorem names and import paths should be discovered in the pinned Mathlib release rather than inferred from memory. This chapter is a conceptual guide and is not a claim that every illustrative declaration has been compiled against every Mathlib version.

## 34.1 Topology: a structure on a carrier

A topology on a type `X` specifies which subsets of `X` are open. A naive implementation might represent it as a predicate `Set X → Prop`. But a useful formal structure must also package the laws: the whole space and empty set are open, arbitrary unions of open sets are open, and finite intersections are open.

Mathlib represents this data through `TopologicalSpace X`. The type `X` remains the carrier; the topology is additional structure installed through a typeclass instance. This separation matters. The same underlying type can support multiple topologies, and theorems can be stated generically for any topology rather than committing to a particular representation.

A typical theorem is conceptually shaped like:

```lean
variable {X Y : Type*} [TopologicalSpace X] [TopologicalSpace Y]

-- Schematic mathematical shape:
-- If f : X → Y is continuous, preimages of open sets are open.
```

The class parameters are not decorative. They are implicit arguments that tell Lean which topological structure is being used. A theorem can therefore be polymorphic over the topology, and an instance determines the concrete structure at a use site.

### Topological structure and neighborhoods

The open-set definition is global. Many mathematical arguments are local: a function is continuous at a point, a sequence converges, or a property holds eventually near a point. Mathlib uses filters to express these local notions uniformly.

A neighborhood filter at `x` collects sets that contain an open neighborhood of `x`. Convergence can then be phrased as a filter relation: a filter tends to a point when it is finer than the neighborhood filter at that point. This makes convergence applicable not only to sequences but also to more general filters representing nets or other modes of approach.

The architectural advantage is substantial: continuity, limits, cluster points, and eventual properties can share a common API built from filter operations. Rather than defining a separate convergence mechanism for every domain, Mathlib reuses a small algebra of filters.

### Continuity and maps

Continuity is naturally a property of a function `f : X → Y` relative to topologies on the source and target. In a theorem statement, the function is ordinary data while the topologies arrive through typeclass parameters. This lets the same theorem apply to arbitrary topological spaces.

When the map itself carries useful algebraic structure, a bundled morphism can combine the function with laws such as linearity, multiplicativity, or continuity. A homeomorphism is a particularly strong example: it bundles an equivalence of underlying types with topological compatibility. The resulting object is more informative than a bare function plus a collection of unrelated hypotheses.

### How to explore the topology API

For a concrete investigation, search the pinned Mathlib source for:

- `TopologicalSpace` and its fields/constructors;
- `IsOpen`, `nhds`, and `Tendsto`;
- continuity predicates and their preimage characterizations;
- `Homeomorph` and the relationship between equivalences and topology;
- standard topology instances on familiar types.

Read both the definitions and representative theorems. The definitions show the abstraction boundary; the theorems show which interface Mathlib expects users to rely on.

## 34.2 Filters: a reusable language for local behavior

A filter on a type `α` is a collection of subsets of `α` satisfying closure conditions. Informally, its members are the sets considered “large” or “eventually true.” The formal order convention is important: in Mathlib's filter order, a finer filter contains more sets and expresses a stronger notion of eventuality.

Filters support several reusable operations:

- **Principal filter:** eventual membership in a set.
- **Map:** transport a filter along a function.
- **Comap:** pull a filter back along a function.
- **Infimum/supremum:** combine notions of eventuality.
- **Neighborhood filter:** encode local behavior around a point.

A sequence `u : Nat → α` converges to `a` when the filter generated by its tails maps into the neighborhood filter at `a`. The key point is not the notation; it is that the same `Tendsto` relation can describe a function between arbitrary filters.

### Why filters are a strong library abstraction

Without filters, a library might define separate predicates for sequence convergence, function limits, neighborhood convergence, and eventual properties. These definitions would repeatedly encode similar quantifier patterns and require separate theorem families.

Filters factor out the common structure. Once the library knows how to map, compare, and combine filters, many results become instances of general filter theorems. A sequence-specific theorem can then be a specialization of a general statement.

This is a recurring Mathlib design pattern: identify the algebraic structure underlying a family of mathematical constructions, formalize it once, and make specialized domains reuse the general API.

### Reading filter theorems effectively

When a filter theorem looks opaque, translate it back into its set-level meaning. Ask:

1. Which subsets are considered eventual?
2. Which direction of the filter order is being used?
3. Is the theorem pushing a filter forward (`map`) or pulling one back (`comap`)?
4. Does convergence mean eventual membership in every neighborhood?
5. Which hypotheses ensure the operation is well-defined or preserves the relevant property?

This translation is often more useful than memorizing a theorem name. Once the order convention is internalized, filter APIs become much easier to navigate.

## 34.3 Measure theory: a layered interface

Measure theory illustrates the cost and benefit of a layered library architecture. A measure is not simply a function from all subsets to nonnegative numbers. It is defined on a measurable space and satisfies countable additivity over measurable disjoint families.

Mathlib separates several concepts:

1. **Measurable space:** a type equipped with a sigma-algebra of measurable sets.
2. **Measure:** a structured assignment of values to measurable sets satisfying measure axioms.
3. **Measurability:** a property of sets and functions relative to measurable-space structures.
4. **Almost everywhere:** a predicate that holds outside a set of measure zero.
5. **Integration:** an operation depending on a measure and on suitable properties of the integrand.

This separation prevents every theorem from having to repeat the sigma-algebra and additivity conditions. Typeclass instances supply measurable-space structure; measure values are explicit objects; integrability and measurability appear as hypotheses when required.

### Measurable spaces and measurable functions

A measurable space on `α` specifies a collection of measurable subsets closed under the sigma-algebra operations. A function `f : α → β` is measurable when preimages of measurable subsets of `β` are measurable in `α`.

The preimage characterization is structurally useful because preimages interact well with function composition:

\[
(g \circ f)^{-1}(s) = f^{-1}(g^{-1}(s)).
\]

Consequently, measurability of a composition can be proved by composing the corresponding preimage arguments. This is an example of an API that follows the mathematical structure rather than a particular computational representation.

### Measures and almost-everywhere predicates

A measure assigns a value to measurable sets and obeys countable additivity. The measure-zero sets determine which exceptional sets can be ignored in almost-everywhere reasoning.

The phrase “almost everywhere” should not be read as a weaker form of equality without structure. It is a predicate parameterized by a measure. Changing the measure can change which properties hold almost everywhere. In formal statements, the measure is therefore an essential parameter, even when it is supplied implicitly by notation or context.

This parameterization explains why measure-theoretic lemmas often have explicit measure arguments or typeclass-like contextual assumptions. A theorem about almost-everywhere equality is not a theorem about functions in isolation; it is a theorem about functions relative to a measure.

### Integration and approximation

The Lebesgue integral is constructed through layers of approximation and extension. In a formal library, the implementation must address:

- nonnegative measurable functions;
- simple functions and approximation;
- integrals of nonnegative functions;
- integrable functions and finite-valued integrals;
- linearity and order properties;
- product measures and interchange theorems.

A useful reading strategy is to follow the dependency chain from measurable functions to simple functions, then to nonnegative integration, and finally to the general integral. Starting with a high-level theorem about integrals without understanding its approximation layer can make the API seem arbitrary.

### Why measure theory is a good test of abstraction

Measure theory combines set-theoretic, order-theoretic, topological, and algebraic reasoning. A theorem may depend on measurable-space structure, a measure, an order on the codomain, and an integrability condition. Mathlib's ability to keep these concerns modular is a serious test of its typeclass and bundled-structure design.

## 34.4 Category theory: morphisms and universes

Category theory makes morphisms central. A category consists of:

- a type of objects;
- a hom type for each pair of objects;
- identity morphisms;
- composition;
- laws for identity and associativity.

In Lean, the category structure is represented by a typeclass over an object type, with hom types that may depend on both endpoints. The dependence is important: a morphism from `X` to `Y` need not have the same type as a morphism from `Y` to `X`.

A category instance provides generic operations and laws. Notation such as `X ⟶ Y`, identity, and composition then refers to those operations. The theorem prover can use typeclass synthesis to find the relevant category structure from the object types in the goal.

### Functors and natural transformations

A functor maps objects to objects and morphisms to morphisms while preserving identities and composition. A natural transformation maps each object to a component morphism and satisfies a naturality equation for every morphism.

These concepts illustrate why bundling matters. A functor is not merely an object map plus a morphism map; it packages the compatibility laws that make the pair a functor. Once bundled, generic theorems can consume functors as mathematical objects and compose them using a stable API.

Natural transformations likewise package families of morphisms together with a law. The law is not incidental metadata: it is the defining invariant that makes the family natural.

### Universe polymorphism

Category theory frequently involves categories whose objects live in one universe and whose morphisms live in another. A category of small categories, for example, must account for the universe level of the object collections and hom types.

Lean's universe parameters make these distinctions explicit. Universe polymorphism allows one definition to work across levels, while universe constraints prevent an expression from claiming to inhabit an impossibly small sort. The practical challenge is that a theorem's universe parameters may be inferred and therefore invisible in ordinary source code.

When universe errors arise, inspect the declarations' universe parameters and the sorts of the object and hom types. Avoid trying to solve a universe mismatch by adding arbitrary `max` expressions; first identify which data genuinely lives at which level.

### Bundled morphisms as software interfaces

Mathlib uses bundled maps such as homomorphisms, linear maps, equivalences, and continuous maps. Bundling provides:

- a canonical carrier function;
- proofs of structure preservation;
- coercions to functions where appropriate;
- composition operations;
- extensionality theorems;
- reusable instances and notation.

This is a software-engineering choice as much as a mathematical one. A bundled map acts as a typed interface with invariants. Generic theorems can be stated once for all objects of that interface, and downstream code does not repeatedly re-prove that a bare function preserves the relevant structure.

## 34.5 Comparing the three case studies

| Area | Central abstraction | Reusable operation | Typical theorem shape |
|---|---|---|---|
| Topology | `TopologicalSpace` | neighborhoods, continuity, homeomorphisms | A property holds for all spaces/maps satisfying structural hypotheses |
| Measure theory | measurable spaces and measures | preimages, almost-everywhere predicates, integrals | A measurable/integrable function satisfies an order or algebraic law |
| Category theory | categories and bundled morphisms | identity, composition, functorial mapping | A structure-preserving map respects categorical operations |

The common pattern is to separate carrier data from structure, state laws as fields or hypotheses, and expose operations through a stable interface. Typeclasses make ambient structure available implicitly; bundled morphisms preserve invariants as explicit objects; universe polymorphism makes the abstractions reusable at different sizes.

## 34.6 How to study a Mathlib area without getting lost

For each area, use the following workflow:

1. **Find the central structure.** Locate the main class or structure declaration.
2. **Read its fields.** Identify data, laws, and proof fields. Distinguish primitive fields from derived operations.
3. **Find the standard instances.** Determine how familiar mathematical objects acquire the structure.
4. **Inspect coercions and notation.** Learn how the library lets users move between bundled objects and their underlying functions or sets.
5. **Read extensionality lemmas.** These often reveal which fields determine equality.
6. **Trace one theorem.** Follow imports and helper lemmas until the proof's main abstraction becomes clear.
7. **Search for the general theorem before proving a special case.** A theorem about arbitrary filters, measurable maps, or morphisms may already subsume the desired result.
8. **Record namespace and import boundaries.** Large libraries are organized so that foundational definitions can be imported without pulling in every downstream theorem.

The `#check`, `#print`, `#print axioms`, editor go-to-definition, and source search workflows introduced elsewhere in the book are particularly valuable here.

## 34.7 Exercises

1. Find the definition of `TopologicalSpace` in the pinned Mathlib source. List its primitive fields and explain how they correspond to the open-set axioms.
2. State the neighborhood-filter characterization of continuity at a point in your own words. Identify the direction of the filter relation.
3. Find a theorem about `Tendsto` that is stated for arbitrary filters and specialize it to a sequence.
4. Trace a measurable-function composition theorem to the preimage definition of measurability.
5. Explain why an almost-everywhere statement must be parameterized by a measure.
6. Find the category structure and identify its object and hom universes. Explain why the hom type depends on both endpoints.
7. Compare a bare function with a bundled structure-preserving map. List the additional invariants and operations made available by bundling.
8. Choose one theorem from topology, measure theory, or category theory and document its import path, namespace, typeclass parameters, and principal helper lemmas.

## Further reading

- [Mathlib documentation](https://leanprover-community.github.io/mathlib4_docs/).
- The Mathlib source tree, especially the topology, measure theory, and category theory directories.
- [Chapter 30: Mathlib architecture and contribution model](architecture.md).
- [Chapter 31: Typeclass-based mathematical structures](algebraic-hierarchy.md).
- [Chapter 32: Bundled morphisms, notation, and API design](bundled-morphisms-api.md).
- [Chapter 33: Mathlib proof engineering and automation](proof-engineering.md).

> **Version note:** Mathlib is a rapidly evolving library. The conceptual abstractions in this chapter are stable, but exact file paths, theorem names, imports, and notation should be checked against Mathlib4 v4.37.1, the baseline for this edition.
