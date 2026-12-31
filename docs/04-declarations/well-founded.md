# Well-founded recursion and partial computation

> **Edition status:** Substantive chapter added in 0.3.0.  
> **Baseline:** Lean 4.37.1.

## 1. The gap between structural and general recursion

Structural recursion is easy to justify when every recursive call is made on a recursive subterm exposed by a constructor pattern. Many useful algorithms do not fit that shape.

Examples include:
- Euclid's algorithm, where the next input is a remainder;
- a divide-and-conquer algorithm whose subproblems are smaller by a measure;
- a recursive function that decreases a lexicographic tuple;
- an interpreter whose recursive calls move to a smaller syntax fragment under a semantic relation.

The common mathematical idea is that every recursive call moves to a strictly smaller point in a well-founded relation. A well-founded relation has no infinite descending chain. This is the semantic basis of termination.

## 2. Relations and orientation

Lean's relation convention for well-founded recursion is that `r y x` means that `y` is smaller than `x` for the purpose of a recursive call.

A relation `r : α → α → Prop` is well-founded when every element is accessible with respect to `r`. Equivalently, one cannot construct an infinite descending chain:

\[
\cdots \; r \; x_2 \; r \; x_1 \; r \; x_0.
\]

The relation need not be `<` on natural numbers. It can be:
- a measure into a well-founded order;
- a lexicographic product relation;
- a relation on syntax trees;
- an accessibility relation;
- a custom relation carrying domain-specific meaning.

## 3. Measures turn an algorithmic decrease into an order comparison

A common interface is a measure:

\[
\mu : \alpha \to \beta
\]

where `β` has a well-founded relation. To justify a recursive call from `x` to `y`, prove:

\[
\mu(y) \prec \mu(x).
\]

For a tuple of arguments, the measure may itself be a tuple with a lexicographic well-founded relation. This is how functions such as Ackermann's function are naturally justified: the first argument decreases in the difficult recursive branch, while the second may vary substantially.

Lean's `termination_by` specifies the measure. If omitted, Lean tries to infer a decreasing argument or measure. `termination_by?` can display a suggestion.

## 4. `termination_by` and `decreasing_by`

A typical definition has the shape:

```lean
def f (x : α) : β :=
  body
termination_by measure x
decreasing_by
  -- prove each generated decrease obligation
  ...
```

The measure's type must have a well-founded relation. Lean generates termination obligations from recursive calls and asks a tactic to discharge them.

The `decreasing_by` block is not a proof that the whole function is correct. It proves the local inequalities required to justify recursion. Functional correctness is a separate theorem.

When a decrease goal is difficult, inspect the generated goal before adding automation. `simp_wf` can simplify well-founded recursion goals, while arithmetic or domain-specific lemmas may be required afterwards.

## 5. A representative Euclidean example

Euclid's algorithm illustrates the shape:

```lean
def euclid (m n : Nat) : Nat :=
  if h : n = 0 then
    m
  else
    euclid n (m % n)
termination_by n
decreasing_by
  exact Nat.mod_lt _ (Nat.pos_of_ne_zero h)
```

The recursive call replaces the second argument `n` with `m % n`. In the nonzero branch, the remainder is strictly smaller than `n`, which justifies the chosen measure.

This is a teaching example. Because Lean's syntax, simplification of generated goals, and theorem names can evolve, run it under the pinned toolchain before treating it as part of a verified code corpus.

## 6. `WellFoundedRelation`

Lean can use a `WellFoundedRelation α` instance to associate a default well-founded relation with a type. This supports convenient termination inference and lets libraries define natural decreasing orders for domain-specific types.

A custom instance should be canonical and predictable. If there are several plausible orders on a type, it may be clearer to provide an explicit measure or relation in the definition rather than make a global instance whose choice affects unrelated recursive definitions.

Lexicographic orders, product orders, and measures into `Nat` cover many common cases.

## 7. Accessibility: the underlying induction object

The type `Acc r x` means that `x` is accessible with respect to `r`. Its constructor states, informally:

> If every immediate predecessor of `x` is accessible, then `x` is accessible.

A relation is well-founded when every element is accessible. This is the inductive formulation that makes well-founded recursion possible.

The central recursor is `WellFounded.fix`. Its step functional receives:
- the current point `x`;
- a function that computes the recursive result for any smaller `y`, provided with evidence `r y x`;
- the result at `x`.

Its schematic type is:

\[
\begin{aligned}
\mathrm{WellFounded.fix} :\;&
  \mathrm{WellFounded}(r) \to\\
 & ((x : \alpha) \to ((y : \alpha) \to r(y,x) \to C(y)) \to C(x)\\
 &\to (x : \alpha) \to C(x).
\end{aligned}
\]

The proof of well-foundedness is the structural foundation of the recursion. A recursive call is not made by unrestricted self-reference; it is made through the smaller-argument function supplied by the recursor.

## 8. How the elaborator constructs the definition

At a high level, elaboration:
1. preprocesses the recursive equations and patterns;
2. identifies recursive calls;
3. selects or constructs a well-founded relation and measure;
4. generates obligations showing that each recursive call decreases;
5. replaces recursive calls with applications of the smaller-argument function;
6. constructs a term using `WellFounded.fix`;
7. proves equational and unfolding theorems from `WellFounded.fix_eq`.

For mutual well-founded recursion, the system can combine mutually recursive functions into an equivalent single function over a sum-like encoding and reconstruct the individual functions.

The implementation has more details than this conceptual account, but the architecture makes the trust boundary clear: the termination proof is data in the resulting term, and the kernel checks it.

## 9. Definitional equations versus propositional equations

This distinction is easy to miss.

For straightforward structural recursion, equations often hold by definitional equality: `rfl` can close the equation because recursor computation exposes the branch.

For well-founded recursion, the defining equations typically do **not** hold definitionally. The function is built using `WellFounded.fix`, and its unfolding behavior is exposed through a theorem such as `WellFounded.fix_eq`. The equation compiler proves equational theorems that hide the packing and accessibility details.

Consequences:

- `rfl` may fail on an apparently obvious recursive equation;
- the generated equation theorem or `simp` may prove it;
- using the function inside a type can be less convenient;
- kernel reduction can be much more expensive because the termination proof participates in the computation.

Prefer structural recursion when the function is naturally structural and definitional computation matters. Use well-founded recursion when the algorithm's recursion measure genuinely requires it.

## 10. Default termination reasoning

Lean tries to infer structural recursion when no explicit termination clause is provided. If this fails, it can attempt well-founded recursion.

The default termination tactic uses a collection of simplification and arithmetic heuristics and is extensible. A failure can have two broad causes:

1. Lean did not infer the intended decreasing measure.
2. The decrease obligation was generated but the tactic did not prove it.

These are different problems. An explicit `termination_by` may solve the first; a stronger `decreasing_by` proof solves the second.

Use tracing and `termination_by?` when the inferred measure is surprising. Do not assume a failed termination proof means the function mathematically diverges.

## 11. `partial def`: executable recursion without logical unfolding

A `partial def` allows recursive code without a conventional termination proof, subject to the language's restrictions. The result type must be inhabited (through `Inhabited` or `Nonempty`) so the logical constant can be represented.

The critical distinction is that the function is opaque for logical reasoning. Lean's compiler can compile its implementation, but proofs do not get to unfold it as an ordinary recursive definition with the source equations.

This makes `partial` suitable for programs where nontermination is acceptable, such as certain interpreters or long-running processes, but not a replacement for a terminating mathematical definition whose equations are needed in proofs.

It is misleading to summarize `partial` simply as “Lean adds an axiom.” The more precise user-facing description is that the declaration is logically opaque while compiled code uses the implementation. Inspect the generated declaration and axiom dependencies in the pinned release when making a stronger claim about a concrete program.

## 12. `partial_fixpoint`: equations without a conventional termination proof

`partial_fixpoint` is different. It defines a total logical function equipped with equational theorems, using a partial-fixpoint construction.

A defining equation may fail to determine a unique value for some inputs. For example, a recursive search function may specify the first satisfying value if one exists, while placing no unique requirement on its result when no such value exists. Lean can still construct a function satisfying the equations, choosing an arbitrary value where the equations do not determine one.

The underlying construction uses least fixpoints of monotone equations in chain-complete partial orders. This is a domain-theoretic account of partial computation, not ordinary well-founded recursion.

The feature is useful when equations are valuable for reasoning but a conventional termination proof is inconvenient or unavailable. The equations are propositional rewrite facts, not generally definitional reductions.

## 13. Tail recursion and monadic functions

Lean's partial-fixpoint machinery has support for tail-recursive functions and monadic recursive functions. The tail-recursive case requires an inhabited result type and recursive calls in tail position. A tail call's result is returned directly rather than used as an argument to another computation.

This connects the logical account to compiler-friendly implementation. The compiled function can use the original recursive body, while the logical construction supplies the equations available to proofs.

Do not infer from the word “tail-recursive” that the logical definition has become a partial function. The fixpoint construction still describes a total function satisfying the supported equations.

## 14. `unsafe` is a different boundary

`unsafe` is not another spelling of `partial`. It marks declarations that may use operations outside the safe logical discipline, such as unsafe code or interfaces. Safe declarations cannot freely use unsafe values as proof evidence.

Use `unsafe` when implementing a trusted systems layer or interfacing with low-level code under an explicit trust model. Do not use it to silence a termination error in a mathematical definition.

A useful taxonomy is:

| Mechanism | Termination proof | Logical equations | Compiled code |
|---|---|---|---|
| Structural recursion | Structural criterion | Usually definitional | Yes |
| Well-founded recursion | Proof of decrease | Usually propositional theorems | Yes |
| `partial def` | Not required | Opaque for ordinary logical unfolding | Yes |
| `partial_fixpoint` | Not a conventional termination proof | Propositional equations | Yes |
| `unsafe` | Depends on body and unsafe operations | Not safe logical evidence | Yes, subject to runtime support |

## 15. Exercises

1. Define a structurally recursive function on a custom tree and inspect its recursor-based body.
2. Write Euclid's algorithm with a measure and explain every decrease obligation.
3. Define an Ackermann-style function and identify why a lexicographic measure is appropriate.
4. Compare `rfl` with the generated equation theorem for a well-founded recursive function.
5. Define a `partial` loop with an inhabited result type and inspect what is and is not available to proofs.
6. Study a `partial_fixpoint` search example and explain what its equations determine when a search succeeds and when it does not.

## Further reading

- [Lean Language Reference: Recursive Definitions](https://lean-lang.org/doc/reference/latest/Definitions/Recursive-Definitions/)
- [Well-founded recursion](https://lean-lang.org/doc/reference/latest/Definitions/Recursive-Definitions/#well-founded-recursion)
- [The equation compiler and WellFoundedRelation](https://leanprover-community.github.io/extras/well_founded_recursion.html)
- [Definitions and recursion](definitions-recursion.md)
