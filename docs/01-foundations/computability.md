# 4. Computability, classical axioms, and propositions

This chapter explains a distinction that is easy to miss when Lean is used both as a theorem prover and as a programming language: **a term may be logically meaningful without denoting an executable algorithm**. Lean's kernel checks proofs and definitions in a dependent type theory; its compiler generates executable code for the computational fragment. These concerns overlap, but they are not identical.

The central questions are:

- What computational information does a proof or definition contain?
- Why can a proposition be true without giving an algorithm for deciding it?
- What changes when classical principles such as excluded middle and choice are used?
- What exactly does `noncomputable` mean, and what does it not mean?
- How can the assumptions behind a theorem be audited?

This chapter builds on [Chapter 2](universes-prop.md), which discusses `Prop`, proof irrelevance, and elimination, and [Chapter 6](../02-kernel/typechecking-reduction.md), which explains reduction and conversion.

## 4.1 Two interpretations of a Lean development

A Lean declaration participates in at least two related systems.

1. **The logical system.** A declaration has a type. A theorem is a term inhabiting a proposition. The kernel checks that term using the type theory's typing and conversion rules.
2. **The execution system.** A definition may be compiled to machine code. The compiler erases proof-only information and translates computational constructs to runtime representations.

The first interpretation answers whether a proof is valid relative to the declared axioms and trusted kernel. The second answers whether a definition can be executed by the compiler. A theorem can be perfectly valid while a function extracted from a classical existence proof has no executable implementation.

It is useful to keep three claims separate:

- **Well-typed:** the kernel accepts a term at a type.
- **Reducible:** the kernel's definitional reduction rules can compute the term, possibly after unfolding definitions.
- **Executable:** Lean can compile the definition into runtime code.

These properties are not equivalent. A term can be well-typed but opaque; it can be reducible in the kernel but expensive to normalize; or it can be logically meaningful but marked noncomputable because its definition uses a noncomputable principle.

## 4.2 Propositions, proofs, and computational data

Lean's `Prop` is an impredicative sort whose inhabitants are proofs. The type `P : Prop` classifies evidence for a proposition; a term `h : P` is such evidence. In ordinary proof development, the identity and internal structure of proofs are not intended to be observable computational data. Lean's proof irrelevance principle identifies any two proofs of the same proposition for purposes of definitional equality.

By contrast, a type in `Type u` (notation for `Sort (u+1)`) generally carries data whose identity can matter computationally. For example:

```lean
#check Exists
#check Nonempty
#check Decidable

example : ∃ n : Nat, n = 7 := ⟨7, rfl⟩
example : Nonempty Nat := ⟨7⟩
```

`Exists p` is a proposition. Its witness is packaged as proof evidence and is not available through unrestricted elimination into arbitrary computational data. `Nonempty α` is also a proposition: it says that `α` has an inhabitant, but intentionally does not expose a chosen inhabitant to computation.

This distinction explains why the following two shapes have different roles:

```lean
-- A proposition asserting existence.
#check (∃ n : Nat, n = 7)

-- Data paired with a proof of a property.
#check {n : Nat // n = 7}
```

A subtype `{x : α // p x}` is data: it contains a value `x` together with proof evidence. It can be used computationally through its value projection. The proof component is erased at runtime, but the value component is not.

### Elimination and the data boundary

The restriction on eliminating arbitrary proofs into data is not an arbitrary inconvenience. If a proof of `∃ x, p x` could be inspected to extract an `x` computationally, then a proposition whose proof carries no computationally observable identity would secretly provide a data-producing algorithm. Lean instead distinguishes proposition-level elimination from data-level elimination.

There are important permitted cases. For example, `False` has no constructors, so eliminating a proof of `False` into any target is valid. Equality has a restricted elimination principle (`Eq.rec`) whose dependent structure is controlled. The details are developed in the foundations chapters; the practical point is that proof elimination is governed by the inductive declaration's recursor, not by an informal slogan that proofs can never produce data.

## 4.3 Decidability is data, not merely truth

For a proposition `p`, the type `Decidable p` is an inductive data type with constructors corresponding to the two possible outcomes:

```lean
inductive Decidable (p : Prop) where
  | isFalse : (¬ p) → Decidable p
  | isTrue  : p → Decidable p
```

The actual declaration is part of Lean's core. A value of `Decidable p` is either evidence that `p` holds or evidence that it does not. Unlike an arbitrary proof of `p ∨ ¬ p`, a `Decidable p` value is designed to support computation by case analysis.

For propositions whose truth can be decided by computation, Lean can synthesize such instances:

```lean
#synth Decidable (3 < 8)
#eval decide (3 < 8)
#eval decide (8 < 3)

example : 3 < 8 := by decide
example : ¬ 8 < 3 := by decide
```

The tactic `decide` asks Lean to compute a decision procedure and turn its positive result into a proof. It is effective when the proposition reduces to a decidable computation. It is not a general theorem prover for arbitrary propositions.

The class `Decidable` is therefore a bridge between logic and computation. A proposition can be decidable even when its proof is erased: the decision procedure computes a `Bool`-like branch, and the corresponding proof is used to justify that branch.

### `Decidable p` versus `p ∨ ¬ p`

The law of excluded middle has proposition type:

```lean
#check Classical.em
-- Classical.em : (p : Prop) → p ∨ ¬p
```

A proof of `p ∨ ¬ p` is logical evidence. A `Decidable p` value is a computational decision object. Constructing the latter requires choosing a branch in a way that can be executed. For a proposition with no known algorithm, classical reasoning can prove that one branch holds without supplying a program that determines which branch.

This is the conceptual reason that classical decidability is marked noncomputable when used as a general-purpose instance.

## 4.4 Classical reasoning and its computational cost

Lean supports classical mathematics. The `Classical` namespace provides principles including excluded middle and choice. A typical proof can use them locally:

```lean
open Classical

example (p : Prop) : ¬¬p → p := by
  intro h
  by_contra hn
  exact h hn
```

This proof is logically valid in Lean's classical environment. It does not produce an algorithm that decides an arbitrary proposition `p`.

The distinction becomes visible when a proof is used to define data. Consider an existential theorem:

```lean
theorem exists_positive_nat : ∃ n : Nat, n > 0 := by
  exact ⟨1, by decide⟩

noncomputable def some_positive_nat : Nat :=
  Classical.choose exists_positive_nat

theorem some_positive_nat_spec : some_positive_nat > 0 :=
  Classical.choose_spec exists_positive_nat
```

`Classical.choose` extracts a witness from an existence proof. It is a useful mathematical operation, but in general it does not tell the compiler how to calculate the witness. The definition is therefore marked `noncomputable`.

For this particular theorem, a human can see that `1` is a witness. The use of `Classical.choose` deliberately hides that algorithmic fact behind a general choice operation. A computational definition should instead expose the witness directly:

```lean
def explicit_positive_nat : Nat := 1

theorem explicit_positive_nat_spec : explicit_positive_nat > 0 := by
  decide
```

The general lesson is not “never use choice.” It is: **do not confuse a theorem that a witness exists with a procedure for finding one**.

## 4.5 Axioms and the trusted logical boundary

An axiom is a postulated constant with a declared type. It has no defining value and does not reduce to a computational expression. A theorem depending on an axiom is checked by the kernel relative to that assumption; the kernel does not prove the axiom itself.

Lean's foundations include principles such as:

- `propext`: propositional extensionality;
- `Classical.choice`: choice from `Nonempty`;
- `Quot.sound`: the soundness principle associated with quotient types.

These are part of Lean's intended logical foundation. They are not equivalent in status to arbitrary user axioms. Adding an axiom such as `axiom false_is_true : False` makes the environment inconsistent: from `False`, every proposition follows.

The important trust question is therefore not merely “did Lean accept this theorem?” but “what assumptions does this theorem depend on?” Lean tracks transitive dependencies, and the command

```lean
#print axioms some_theorem
```

reports the axioms used by a declaration, directly or indirectly. The output should be interpreted in context: seeing a standard axiom is not automatically a defect, while seeing `sorryAx` indicates an admitted proof obligation.

A useful audit pattern is:

```lean
theorem arithmetic_fact : 2 + 2 = 4 := by decide
#print axioms arithmetic_fact
```

For a theorem that uses classical choice, inspect its dependencies rather than assuming that every use of `Classical` is invisible. The audit is transitive, so it can reveal dependencies introduced several definitions away.

## 4.6 `noncomputable`: a declaration about code generation

The `noncomputable` modifier tells Lean that a definition need not have executable code generated for it. It is not a logical axiom, does not weaken kernel checking, and does not mean that the definition is mathematically undefined.

```lean
noncomputable def selectedElement (α : Type) [Nonempty α] : α :=
  Classical.choice inferInstance
```

The definition has a perfectly meaningful type and is kernel-checked. It is simply not an executable algorithm in Lean's computational fragment.

A `noncomputable section` allows declarations in its scope to inherit the noncomputable status when necessary:

```lean
noncomputable section

def selectedNat : Nat := Classical.choose exists_positive_nat

def ordinaryNat : Nat := 12

end
```

Not every declaration in such a section is intrinsically noncomputable. The modifier establishes a context in which noncomputable definitions are permitted; it does not magically make every definition depend on classical choice.

A common design is to keep executable algorithms separate from classical specifications:

```lean
def findFirst (xs : Array Nat) (p : Nat → Bool) : Option Nat :=
  xs.find? p

-- Prove a soundness theorem for `findFirst` using the
-- `Array.find?` specification lemmas in the pinned library.
```

The exact library lemma used in a project may vary, but the architecture is robust: implement search using a decidable predicate, then prove a specification theorem. A classical existence theorem can supplement the specification without replacing the executable function.

## 4.7 Kernel reduction, `#reduce`, `#eval`, and `decide`

These tools answer different questions.

| Mechanism | Main purpose | Evaluation model |
|---|---|---|
| `rfl` | Prove equality by definitional equality | Kernel conversion |
| `#reduce e` | Display kernel reduction of a term | Logical reduction |
| `#eval e` | Run a program and display its result | Compiled/evaluator execution path |
| `decide` | Decide a proposition with a `Decidable` instance and construct a proof | Computation plus proof construction |
| `#print axioms t` | Audit logical assumptions | Dependency inspection |

For a simple example:

```lean
def double (n : Nat) : Nat := n + n

#reduce double 5
#eval double 5

example : double 5 = 10 := by rfl
example : 100 < 200 := by decide
```

The first two commands may display the same numeral, but they do not use the same execution path. `#reduce` asks the kernel-oriented reduction machinery to normalize an expression. `#eval` runs executable code. `rfl` succeeds because both sides are definitionally equal after reduction; it does not rely on the output of `#eval`.

For large computations, `#eval` is generally the appropriate experiment. For proving a proposition by computation, use `decide` when the proposition has a computational decision procedure. For mathematical identities not reducible by computation, use ordinary theorem proving.

## 4.8 Failure modes and design guidance

### Treating existence as an algorithm

A theorem `∃ x, p x` does not automatically provide an executable search procedure. If an algorithm is required, identify the finite search space, the decision procedure, and the termination argument.

### Using classical decidability in executable code

`Classical.propDecidable` can provide a `Decidable p` instance for arbitrary propositions, but this is not an algorithm for deciding arbitrary propositions. Definitions that depend on it may need to be noncomputable.

### Confusing proof irrelevance with data erasure

Proofs in `Prop` are erased from runtime code, but not every value that contains a proof is erased. In a subtype, the underlying value remains computationally relevant. Likewise, a structure in `Type` may contain computational fields alongside proof fields.

### Assuming `noncomputable` means untrusted

A noncomputable definition can be fully kernel-checked. Computability and logical trust are separate dimensions. Conversely, an executable function can still be logically untrustworthy if its specification theorem depends on an inconsistent axiom.

### Ignoring transitive assumptions

Audit the theorem that matters to the application, not merely the small lemma you wrote yourself. `#print axioms` follows dependencies transitively.

## 4.9 A practical decision procedure for design

When defining a function from a mathematical existence theorem, ask:

1. Is the input domain finite or otherwise effectively searchable?
2. Is the property decidable by an algorithm?
3. Can the algorithm be shown to terminate?
4. Is the witness's value needed at runtime, or only its existence needed in a proof?
5. If the construction is classical, can it remain in a noncomputable specification layer?

If the value is needed at runtime, implement an algorithm and prove its correctness. If only existence matters, a classical witness may be appropriate. If both matter, keep the executable implementation and classical theorem separate, then prove they satisfy the same specification.

## 4.10 Exercises

1. Define a Boolean decision procedure for equality of natural numbers and prove that it agrees with propositional equality.
2. Compare `Decidable (∃ n : Nat, n = 4)` with a classical proof of the same existential proposition. Which one provides a computational witness?
3. Use `Classical.choose` to define a witness from an existential theorem. Inspect the result with `#print axioms` and try to evaluate it. Explain the distinction between kernel acceptance and code generation.
4. Construct a theorem using `by_contra` and inspect its axiom dependencies.
5. Design an executable function that searches a finite list for an element satisfying a decidable predicate. Prove soundness and completeness relative to the list.
6. Put a computational definition inside a `noncomputable section`. Determine whether the definition itself becomes noncomputable.

## Further reading

- Lean Reference Manual, [Axioms](https://lean-lang.org/doc/reference/latest/Axioms/).
- Theorem Proving in Lean 4, [Axioms and Computation](https://lean-lang.org/theorem_proving_in_lean4/Axioms-and-Computation/).
- Lean core source: `src/Init/Prelude.lean` and `src/Init/Classical.lean` in the pinned Lean repository.
- [Chapter 2: Universes, `Prop`, and proof irrelevance](universes-prop.md).
- [Chapter 28: Erasure, representation, memory, and concurrency](../07-compiler-runtime/runtime-details.md).

> **Version note:** The conceptual distinction between classical existence and executable computation is foundational. Exact diagnostics, evaluator behavior, and library lemma names should be checked against the edition's Lean 4.37.1 toolchain. The examples in this book are instructional source; unless a validation record says otherwise, they are not claimed to have been compiled in the authoring environment.
