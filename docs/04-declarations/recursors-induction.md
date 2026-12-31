# Recursors and induction principles

> **Edition status:** Substantive chapter added in 0.3.0.  
> **Baseline:** Lean 4.37.1.

## 1. The motive is the key to induction

A recursor is often introduced as “the function that defines recursion over an inductive type.” That is correct but incomplete. Its most important parameter is the **motive**: a type-valued family describing what must be established or computed for each possible value.

For an inductive type `T`, a nondependent motive has the form:

\[
P : T \to \mathrm{Sort}\ v.
\]

A dependent motive can vary with the particular value. This is what permits the recursor to express both ordinary functions and induction principles.

- To define a function `T → β`, choose the constant motive `fun _ => β`.
- To prove a predicate `∀ x : T, P x`, choose the motive `P`.
- To prove a property that depends on indices, include the indices in the motive.
- To construct a dependent result, allow the result type to vary with the value being eliminated.

The recursor is therefore not merely an iterator over constructors. It is the general eliminator associated with the inductive declaration.

## 2. A recursor has minor premises and a major premise

For each constructor, the recursor accepts a **minor premise** describing what to do in that constructor case. The **major premise** is the value being eliminated.

For natural numbers, the shape is conceptually:

```lean
Nat.rec
  (motive : Nat → Sort u)
  (zeroCase : motive 0)
  (succCase : (n : Nat) → motive n → motive (n + 1))
  (target : Nat) :
  motive target
```

The successor minor premise receives an induction hypothesis because the constructor contains a recursive field.

For `List`, the cons case receives both the tail and a proof/result for the tail. For a nonrecursive finite enumeration, each case simply supplies the motive at the constructor.

The actual core declarations use explicit dependent function types and universe levels. Use `#check @Nat.rec` and `#check @List.rec` to see the complete signatures in the pinned release.

## 3. Computation rules explain why induction computes

A recursor has computation rules for constructor applications. For natural numbers, applying `Nat.rec` to `Nat.zero` reduces to the zero case. Applying it to `Nat.succ n` reduces to the successor case with the recursive result for `n`.

These are the recursor's iota rules. They explain why the following kind of equality is usually definitional:

```lean
def sumTo : Nat → Nat
  | 0 => 0
  | n + 1 => sumTo n + (n + 1)

example (n : Nat) :
    sumTo (n + 1) = sumTo n + (n + 1) := by
  rfl
```

The equation compiler elaborates the source equations into a term whose recursor computation supports the expected equations. The exact generated declaration can be inspected with `#print`.

## 4. Case analysis and induction are different motives

`cases x` performs case analysis. It produces one goal for each constructor and does not automatically provide an induction hypothesis for recursive fields.

`induction x` uses an induction principle. In a recursive constructor case, the generated goal includes induction hypotheses for recursive subterms.

The distinction can be stated precisely:

- case analysis uses the eliminator with a motive that does not recursively assume the desired property for constructor fields;
- induction uses the recursor whose minor premises include the motive applied to recursive fields.

The syntax of the tactic is a frontend convenience; the proof term is an application of the selected eliminator or recursor.

## 5. Strengthening the motive

A frequent induction failure is not a failure of the induction principle. It is a failure to choose a sufficiently general motive.

Suppose the desired theorem depends on both `n` and an additional variable `m`. If `m` is fixed before induction, the induction hypothesis may mention only that fixed `m`. But the successor case may need the theorem for a different value of `m`.

The remedy is to generalize `m`:

```lean
theorem illustrative (n m : Nat) : SomeProperty n m := by
  induction n generalizing m with
  | zero =>
      -- prove the base case for arbitrary m
      sorry
  | succ n ih =>
      -- ih is available for arbitrary m
      sorry
```

The `sorry` placeholders indicate proof obligations, not completed proof code.

At the term level, generalizing a variable changes the motive so that the induction hypothesis quantifies over that variable. This is the conceptual reason `revert m` before induction or `induction n generalizing m` can make a proof possible.

## 6. Indexed induction

For indexed families, the motive must quantify over the indices.

Consider:

```lean
inductive Vec (α : Type u) : Nat → Type u where
  | nil : Vec α 0
  | cons : {n : Nat} → α → Vec α n → Vec α (n + 1)
```

A property of vectors may mention the length:

```lean
P : (n : Nat) → Vec α n → Prop
```

The nil case proves `P 0 .nil`. The cons case proves `P (n + 1) (.cons x xs)` from the recursive hypothesis `P n xs`.

This is dependent induction: constructor selection refines the index in each branch. A proof that merely splits on the vector but forgets the index relationship may leave an apparently mysterious equality goal. The recursor's motive explains where that equality comes from.

## 7. Custom induction principles

Not every useful induction principle is the default recursor.

Examples include:
- strong induction on natural numbers;
- course-of-values induction;
- induction from the end of a list;
- induction on a custom accessibility relation;
- functional induction principles generated for a recursive function.

A custom principle is useful when it packages the hypothesis shape repeatedly needed in proofs. It is not necessary to invent a new inductive type every time. A theorem can state a derived elimination principle and later be supplied using an `induction ... using` clause.

The `@[elab_as_elim]` attribute can mark suitable theorems so that the `induction` elaborator recognizes them as elimination principles. The attribute affects elaborator behavior; it does not alter the theorem's logical content.

## 8. Mutual inductive recursors

For a mutual inductive group, the recursor must account for the constructors of all types in the group. It therefore has a motive for each member of the group and minor premises for the constructors across the group.

This matters for syntax trees with separate expression and binding nodes, even/odd indexed relations, and mutually defined syntax categories. An induction proof over one type may need hypotheses concerning another type because constructors can cross from one member of the group to another.

The exact generated recursor can be verbose. Inspect it before trying to manually reconstruct its argument order.

## 9. Functional induction

For a recursive function, ordinary induction on an input may not align with the function's control flow. A functional induction principle follows the equations of the function and creates cases corresponding to the recursive calls and branch conditions.

Such principles are especially useful for well-founded recursion or algorithms with nontrivial branching. They encode the recursive structure of the definition, often making it easier to prove properties that mirror the algorithm.

They are generated or provided by elaboration/library infrastructure; they are not a separate kernel principle. The resulting theorem is checked like any other theorem.

## 10. Recursors are the common denominator

A useful conceptual diagram is:

```text
inductive declaration
        │
        ▼
constructors + recursor
        │
        ├── ordinary recursion
        ├── case analysis
        ├── induction
        ├── dependent elimination
        └── recursive definition compilation
```

The same recursor is used from several different surface features. This is why an advanced Lean reader benefits from knowing the recursor signatures rather than treating tactics and pattern matching as disconnected facilities.

## 11. Exercises

1. Inspect `Nat.rec` and identify its motive, base case, step case, and major premise.
2. Define a simple recursive function on `List` and compare its printed body with `List.rec`.
3. Prove a theorem about an indexed family using a motive that explicitly quantifies over the index.
4. Find a theorem that can be used with `induction ... using`; inspect its type and determine what makes it an elimination principle.
5. Construct a proof where `induction n` is too weak, then repair it with `generalizing`.

## Further reading

- [Lean Language Reference: Recursor types and reduction](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/)
- [Theorem Proving in Lean 4: Induction and Recursion](https://lean-lang.org/theorem_proving_in_lean4/Induction-and-Recursion/)
- [Inductive types](inductive-types.md)
- [Pattern-match compilation](pattern-matching.md)
