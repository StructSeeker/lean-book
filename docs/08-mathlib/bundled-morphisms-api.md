# 32. Bundled morphisms, notation, and API design

## 32.1 Why bundle functions with laws?

Suppose a ring homomorphism is represented only by a function `f : R → S` plus separate proofs that it preserves zero, one, addition, and multiplication. Every theorem that uses the map must carry all those proofs as additional arguments. The same function can also be passed around without its laws, making it easy to lose the structure that makes it a homomorphism.

A bundled morphism packages the function and its preservation laws into one structure. This has several benefits:

- the type records the mathematical role of the function;
- composition can be defined once and reused;
- identity maps and equivalences have canonical interfaces;
- generic theorems can be stated for the bundled structure;
- coercions can expose the underlying function when ordinary application is intended.

Bundling is therefore both a mathematical abstraction and a software-engineering decision.

## 32.2 Common families

Mathlib has many bundled morphism structures. Examples include:

| Mathematical role | Representative type/interface |
|---|---|
| Monoid homomorphism | `MonoidHom` (`→*`) |
| Additive monoid homomorphism | `AddMonoidHom` (`→+`) |
| Ring homomorphism | `RingHom` (`→+*`) |
| Linear map | `LinearMap` (`→ₗ[R]`) |
| Linear equivalence | `LinearEquiv` (`≃ₗ[R]`) |
| Continuous map | `ContinuousMap` |
| Equivalence | `Equiv` (`≃`) |

The list is illustrative, not exhaustive. Each structure captures a different package of data and laws. A ring homomorphism is not interchangeable with an arbitrary function; a linear map is meaningful relative to a scalar ring and module structures.

## 32.3 Coercion to functions

Bundled morphisms are commonly usable as functions. This is generally implemented through coercion infrastructure such as `CoeFun`. That makes application syntax concise while preserving the richer type when a theorem needs to inspect the map's laws.

The distinction is useful when reading a proof:

- `f x` uses the map as a function;
- `map_add f x y` or a corresponding field/theorem uses its algebraic preservation property;
- composition uses the bundled morphism's composition operation, retaining the laws.

When a coercion makes a term look like a plain function, `set_option pp.all true` can expose more of the elaborated structure.

## 32.4 Identity and composition

Most morphism structures provide identity and composition operations with algebra-specific laws. These form a reusable algebra of maps. Rather than proving each result for functions and carrying preservation facts manually, downstream developments use the API's `comp`, `id`, and simp lemmas.

This is one route from algebra to category theory: objects have structured homomorphisms, and those homomorphisms compose associatively with identities. Category theory abstracts the common pattern further, but the bundled map hierarchy is already a practical foundation for many developments.

## 32.5 `map_*` theorem conventions

Mathlib commonly uses `map_*` names for preservation results, such as preservation of addition, multiplication, zero, one, or scalar multiplication. Exact names vary by structure. Learn to search within the namespace of the bundled map and inspect its generated documentation rather than guessing a theorem name.

A useful proof workflow:

1. identify the exact morphism type;
2. inspect its coercion to a function;
3. find the operation-preservation lemmas;
4. inspect the simplification lemmas for identities and compositions;
5. use the weakest relevant map structure rather than a more powerful one.

## 32.6 Unbundled functions still matter

Not every function should be bundled. A helper function with no important preservation laws, a one-off construction, or a function whose properties are intentionally stated separately may be best left unbundled. Bundling has abstraction and instance costs. The choice should reflect whether the laws form a reusable interface.

## 32.7 Design checklist

When designing a new mathematical API, ask:

- Is this a recurring mathematical structure or just one function?
- Which laws are intrinsic to the object?
- Which existing structure should it extend or reuse?
- Should the object coerce to a function, set, or carrier?
- What are the canonical identity and composition operations?
- Which equations should be `[simp]` lemmas?
- Can downstream theorems be stated at a weaker abstraction level?
- Does the new class or structure create instance diamonds or coercion ambiguity?

## 32.8 Exercises

In a Mathlib-enabled project, inspect `MonoidHom`, `RingHom`, `LinearMap`, and `LinearEquiv`:

1. find their underlying function field or coercion;
2. find their identity and composition operations;
3. find a preservation theorem;
4. prove a small preservation result using the public API;
5. compare the bundled proof with a manual function-plus-proof representation.

## Further reading

- [Mathlib generated documentation](https://leanprover-community.github.io/mathlib4_docs/)
- [Mathlib4 source repository](https://github.com/leanprover-community/mathlib4)
