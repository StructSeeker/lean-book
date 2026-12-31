# Inductive types: declarations, positivity, and generated structure

> **Edition status:** Substantive chapter added in 0.3.0.  
> **Baseline:** Lean 4.37.1.

## 1. Why inductive declarations matter

Inductive types are Lean's principal user-extensible way to describe data and propositions. A declaration gives a type constructor and a finite collection of constructors. The constructors say how values of the new type may be introduced; the recursor says how values may be eliminated or processed.

This is more than a convenient syntax for algebraic data types. In dependent type theory, an inductive declaration determines:

- a family of types, possibly indexed by other values;
- the constructors and their types;
- the elimination principles (recursors);
- the computation rules for those recursors;
- restrictions that preserve logical consistency.

The kernel does not need a separate primitive rule for every high-level pattern-matching program. It needs a controlled account of inductive declarations and their recursors. Surface pattern matching is compiled into applications of this small logical interface.

The official reference calls inductive types the primary means of introducing new types and explains that recursors provide their logical elimination principles and computational behavior. See [Inductive Types](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/).

## 2. A declaration consists of a family and constructors

A simple example:

```lean
inductive Color where
  | red
  | green
  | blue
```

This introduces a type constructor `Color` and three constructors:

```lean
Color.red   : Color
Color.green : Color
Color.blue  : Color
```

A recursive example:

```lean
inductive Tree (α : Type u) where
  | leaf : α → Tree α
  | node : Tree α → Tree α → Tree α
```

The type constructor has a parameter `α`; its constructors introduce leaves and internal nodes. The recursive occurrences of `Tree α` in the `node` constructor are the structure on which the generated recursor can recurse.

A useful mental model is:

- the type constructor names the family being defined;
- parameters are fixed uniformly throughout the family;
- indices may vary between constructor results;
- constructor fields contain the data and recursive substructures;
- the recursor describes what is required to define or prove something by cases on a value.

## 3. Parameters and indices

The distinction between parameters and indices is fundamental to dependent pattern matching.

A **parameter** is fixed across the family. An **index** is an argument to the type constructor that can vary depending on the constructor.

Vectors illustrate the distinction:

```lean
inductive Vec (α : Type u) : Nat → Type u where
  | nil : Vec α 0
  | cons : {n : Nat} → α → Vec α n → Vec α (n + 1)
```

Here:

- `α` is a parameter. Every constructor result uses the same element type.
- `Nat` is an index. `nil` has index `0`, while `cons` produces a vector whose index is one greater than the tail's index.

The type `Vec α n` therefore carries a length invariant in its type. The constructor types make the invariant explicit.

Compare:

```lean
List α
```

where the length is ordinary data computed by a function, with:

```lean
Vec α n
```

where the length is part of the type. This changes the shape of elimination: a pattern match on a vector can refine the index in each branch.

## 4. Recursive positions and strict positivity

The kernel restricts where an inductive type may occur in its own constructor argument types. The central condition is **strict positivity**.

For an ordinary recursive occurrence, positivity means that recursive values appear in positions that preserve the inductive construction rather than allowing a value to be used as an input to an arbitrary function that returns unrelated data.

For example, this is a familiar positive recursive type:

```lean
inductive RoseTree (α : Type u) where
  | node : α → List (RoseTree α) → RoseTree α
```

The recursive occurrences are nested under `List`, a type constructor that is positive in its argument. Lean's kernel has support for certain nested inductive occurrences, implemented through a translation to a mutually inductive representation when the required conditions hold.

By contrast, a negative occurrence such as the following is rejected:

```lean
inductive Bad where
  | mk : (Bad → Nat) → Bad
```

The recursive type occurs to the left of a function arrow. Intuitively, a constructor is allowed to contain recursive data, but this declaration would let a value of `Bad` consume an arbitrary `Bad` to produce a natural number. Unrestricted negative occurrences would invalidate the standard inductive reasoning principles.

Strict positivity is a syntactic, conservative criterion. It is not a general semantic theorem prover for all possible encodings of positive functors. The precise checks for nested and mutual declarations are described in the official reference.

## 5. Universe constraints

An inductive declaration also has to fit into Lean's universe hierarchy. The type constructor's result universe and the types of constructor fields are constrained so that the introduction of the new type does not collapse the universe hierarchy.

For a reader with type-theory background, the key point is that the universe of an inductive family is not arbitrary metadata. It constrains which constructor arguments may be stored in values of that family and which elimination principles may be generated.

Do not assume every polymorphic constructor can place arbitrary higher-universe data into a lower-universe inductive type. Inspect the declaration's universe parameters and the resulting recursor type when a universe error arises.

## 6. The generated recursor is the logical interface

For every inductive type, Lean generates a recursor. It is determined by:

1. the parameters of the inductive family;
2. a **motive**, describing the property or result type to produce for each value;
3. a **minor premise** for each constructor;
4. a **major premise**, the value being eliminated.

For `List α`, a schematic recursor has the shape:

```lean
List.rec
  (motive : List α → Sort v)
  (nilCase : motive [])
  (consCase :
    (head : α) →
    (tail : List α) →
    motive tail →
    motive (head :: tail))
  (xs : List α) :
  motive xs
```

The actual declaration has implicit binders and universe parameters, but this shape reveals its purpose.

The recursive constructor case receives an induction hypothesis for the recursive field. This is what distinguishes an induction recursor from a mere case split.

For `Color`, there are no recursive fields, so the minor premise for each constructor is simply a value of the motive at that constructor. The recursor still exists; it is not a special feature reserved for recursive data types.

See [Recursor Types](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/).

## 7. Indexed families make the motive dependent

The motive for `Vec α n` must range over both the length index and the vector:

\[
\mathit{motive} : (n : \mathbb{N}) \to \mathrm{Vec}\ \alpha\ n \to \mathrm{Sort}\ v.
\]

The `nil` case proves the motive for index `0`. The `cons` case proves the motive for a vector of length `n + 1`, given the motive for its tail at length `n`.

This is why a recursor is more expressive than a simple case split. The result type can depend on the actual value being eliminated, and constructor information refines indices.

A proof about the length of a vector can therefore be encoded in the type of the motive rather than being maintained as a separate equality hypothesis.

## 8. Large elimination and `Prop`

The universe of the motive is constrained by the inductive declaration. Many inductive types support elimination into any universe. Some inductive propositions, however, cannot be eliminated into arbitrary data types.

This is the **large elimination** restriction. It prevents proof-only propositions from being used as a general mechanism for extracting computational data. The exact rule depends on the shape of the proposition's constructors and fields; do not reduce it to the slogan “no elimination from `Prop` into `Type`,” because there are important permitted cases.

A useful conceptual distinction:

- proof irrelevance says that proofs of a fixed proposition do not carry distinguishable computational identity in Lean's logic;
- large-elimination restrictions constrain which data can be defined by inspecting a proof;
- proposition-valued inductive types still have useful elimination principles into propositions.

These are separate parts of the type theory.

## 9. Mutual inductive types

Some grammars and semantic relations are naturally described as a group:

```lean
mutual
  inductive Expr where
    | lit : Nat → Expr
    | letE : Binder → Expr → Expr

  inductive Binder where
    | bind : String → Expr → Binder
end
```

This sketch is illustrative: mutual declarations are useful when constructors of one type mention another type in the same group. Lean imposes common-parameter and positivity constraints on the group.

The generated recursors account for every type in the mutual group. Their motives and minor premises are correspondingly joint: induction over one member may require hypotheses for values of another member.

Do not assume the generated recursor only includes exactly the mutual cases that a particular example happens to use. The official reference notes that the joint recursor is structured to account for the group as a whole.

## 10. Nested inductive types

A nested inductive type contains recursive occurrences beneath another inductive constructor, such as `List`:

```lean
inductive Rose (α : Type u) where
  | node : α → List (Rose α) → Rose α
```

This is not identical to writing a direct mutually recursive declaration. The kernel supports a class of nested types by translating the nested occurrences into auxiliary members of a mutual inductive group, then reconstructing the original constructors and recursor.

This translation is subject to restrictions. It is not a general license to place the recursive type anywhere inside an arbitrary type expression. In particular, strict positivity and restrictions on how nested parameters are used remain important.

See [Nested Inductive Types](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/).

## 11. Structures are single-constructor inductive types

A structure is a convenient surface form for a one-constructor inductive type:

```lean
structure Point where
  x : Int
  y : Int
```

Lean generates the constructor and projections, and supports additional conveniences such as structure literals, updates, inheritance syntax, and extensionality support through attributes and libraries.

The logical core is still an inductive declaration with one constructor. Structures do not add an independent elimination principle to the theory.

Recursive structures are subject to the same positivity constraints as other inductive types.

## 12. Deriving is declaration elaboration, not a kernel primitive

A deriving clause asks Lean to generate declarations such as `Repr` or `DecidableEq`:

```lean
inductive Color where
  | red
  | green
  | blue
  deriving Repr, DecidableEq
```

The generated instances are ordinary declarations. A deriving handler examines the type and creates terms that are then checked. If a requested instance cannot be generated for the shape of the type, deriving fails or requires a manual implementation.

This is a good example of the general Lean architecture: surface declaration syntax can trigger sophisticated frontend code generation without enlarging the kernel's core term language.

## 13. What to inspect

For a declaration:

```lean
#print Color
#check Color.rec
#check Tree.rec
#check Vec.rec
```

For a useful experiment, inspect the recursor of an indexed family and write down its motive. Ask:

1. Which arguments are parameters and which are indices?
2. Does each recursive constructor field create an induction hypothesis?
3. What universe can the motive inhabit?
4. Which constructor fields are proof-valued?
5. What positivity check would reject a negative recursive occurrence?

## 14. Summary

An inductive declaration is a package of introduction rules plus a generated elimination interface. Parameters remain fixed; indices are refined by constructors; recursive fields determine induction hypotheses; positivity and universe checks constrain admissible declarations; and the recursor supplies both logical elimination and computational reduction.

The main practical rule is: when a pattern match or induction proof behaves unexpectedly, inspect the type constructor, constructor signatures, indices, and generated recursor. The surface syntax is only the readable front end of that structure.

## Further reading

- [Lean Language Reference: Inductive Types](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/)
- [Theorem Proving in Lean 4: Inductive Types](https://lean-lang.org/theorem_proving_in_lean4/Inductive-Types/)
- [Recursors and induction principles](recursors-induction.md)
- [Pattern-match compilation](pattern-matching.md)
