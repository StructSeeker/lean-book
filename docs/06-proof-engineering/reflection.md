# 26. Reflection and decision procedures

## 26.1 From propositions to computation

A proposition \(P\) is a type. A decision procedure for \(P\) is represented by a term of `Decidable P`, which contains either evidence of `P` or evidence of `¬ P`.

Conceptually:

```lean
inductive Decidable (P : Prop)
| isTrue  : P → Decidable P
| isFalse : (P → False) → Decidable P
```

The actual core declaration is universe-polymorphic and has the same essential shape. A `Decidable P` instance is computational data: it tells Lean how to decide the proposition.

This is the bridge between logic and executable computation. It is also why classical propositions and computable propositions must be distinguished: not every proposition has a constructive decision procedure available.

## 26.2 `decide`: compute a Boolean decision, then extract evidence

The `decide` tactic uses the synthesized `Decidable` instance for the target proposition. It reduces the decision to a Boolean result and, when that result is true, uses the relationship between the Boolean decision and the proposition to construct a proof.

```lean
example : 2 + 2 = 4 := by
  decide

example : (3 : Nat) ≤ 5 := by
  decide
```

The essential proof path is:

1. synthesize `[Decidable P]`;
2. evaluate `decide P`;
3. establish that the result is `true`;
4. use the theorem connecting `decide P = true` to `P`.

This is ordinary proof construction inside Lean's logic. It is strongest when the proposition is decidable and computation is tractable.

The default tactic requires a sufficiently closed target. The `+revert` option can generalize local hypotheses/variables before attempting evaluation, subject to the tactic's documented restrictions.

## 26.3 Reflection: reify, compute, reflect back

Reflection is a general architecture for proof automation:

1. **Reification:** translate a surface expression into a datatype representing its syntax or semantics.
2. **Computation:** run an executable procedure on that representation.
3. **Soundness:** prove that the procedure preserves the intended meaning.
4. **Reflection:** use the computed result and soundness theorem to establish the original proposition.

For example, a ring normalizer can map polynomial expressions into a canonical representation. If the two normalized representations are equal, a soundness theorem justifies the original polynomial identity.

Reflection does not mean “trust the program.” The central question is where the soundness argument lives. A tactic can compute a result and construct a proof term whose correctness is checked by the kernel, or it can use a more direct evaluation path with a different trust boundary.

## 26.4 Kernel reduction and compiled evaluation

Lean has several notions of computation that must not be conflated:

- **Kernel reduction** is part of definitional equality. The kernel knows the reduction rules for the core language.
- **Elaborator/metaprogram evaluation** runs code to construct syntax, constraints, and proof terms.
- **Compiled native evaluation** executes generated machine code for performance.

A proof by `decide` is justified through Lean's logical decision procedure and kernel-checkable proof construction. `native_decide` takes a different route.

## 26.5 `native_decide` and the trust boundary

`native_decide` is a performance-oriented form of decision evaluation. It evaluates using compiled code, following implementations such as `@[implemented_by]` and external implementations where applicable. The resulting assertion is introduced through an auditable axiom rather than by asking the kernel to replay the full computation as ordinary reduction.

This can be extremely useful for large finite computations, but it changes the trust story. The theorem is not justified solely by the kernel reducing the original `Decidable` program. Its dependency audit can expose the evaluation axiom:

```lean
theorem native_decision_example : (List.range 10000).length = 10000 := by
  native_decide

#print axioms native_decision_example
```

The exact axiom name and reporting details are release-sensitive. Use `#print axioms` on the actual declaration and consult the pinned documentation. Project tooling can also provide checks that reject or report such dependencies.

The practical rule is not “never use `native_decide`.” It is: use it deliberately, understand that compiled execution and external implementations enter the trusted story, and make that choice visible in code review and CI policy.

## 26.6 `omega`: Presburger arithmetic

`omega` is designed for Presburger arithmetic: arithmetic over natural and integer variables with addition, order, constants, and supported divisibility/congruence structure. It is especially valuable because `Nat` subtraction is truncated, while integer subtraction is ordinary group subtraction; the tactic handles the semantic difference.

```lean
example (m n : Nat) (h : m ≤ n) : m + 7 ≤ n + 7 := by
  omega

example (x y : Int) (h₁ : x ≤ y) (h₂ : y ≤ 10) : x ≤ 10 := by
  omega
```

Do not expect `omega` to prove arbitrary nonlinear identities such as `x * y = y * x` from scratch. Multiplication by variables is outside the core linear Presburger fragment.

## 26.7 Linear arithmetic: `linarith` and `nlinarith`

`linarith` derives contradictions or target inequalities by finding suitable linear combinations of hypotheses. It is effective for linear arithmetic over ordered rings and related structures supported by Mathlib.

`nlinarith` adds nonlinear preprocessing and can use products and squares to derive polynomial consequences. It remains a specialized procedure with limitations; it is not a complete solver for general nonlinear arithmetic.

A common workflow is to simplify first, then invoke arithmetic:

```lean
-- In a Mathlib file:
example (x y : ℝ) (h₁ : x ≤ y) (h₂ : y ≤ 4) : x ≤ 4 := by
  linarith
```

The choice between `omega` and `linarith` is not just convenience. `omega` is tailored to integer/natural Presburger arithmetic; `linarith` works in a broader family of ordered algebraic structures but has a different normalization and arithmetic model.

## 26.8 `norm_num`: computation on concrete numerals

`norm_num` proves goals by normalizing concrete numeric expressions and using a collection of reflection procedures for numerical operations and relations.

```lean
-- In a Mathlib file:
example : (12345 : Nat) * 67890 = 838102050 := by
  norm_num
```

It is well suited to closed numeric calculations and goals where symbolic expressions reduce to numeral computations. It is not a replacement for `omega` when variables remain, or for `ring` when the task is a symbolic polynomial identity.

## 26.9 `ring` and `ring_nf`: polynomial normalization

The ring tactic works by normalizing expressions to a canonical polynomial form in a supported commutative algebraic structure. If both sides normalize to the same representation, the tactic constructs evidence for equality.

```lean
-- In a Mathlib file:
example (x y : ℤ) :
    (x + y) * (x + y) = x * x + 2 * x * y + y * y := by
  ring
```

`ring` is primarily a terminal solver for a ring-style equality. `ring_nf` rewrites polynomial subexpressions into normal form and can be used as a preprocessing step in a larger goal.

Neither tactic automatically cancels arbitrary division or solves every expression involving inverses. The algebraic structure and normalization rules determine what is valid.

## 26.10 Certificates and proof-producing procedures

A decision procedure can be integrated into Lean in several ways:

- compute a normal form and prove it sound;
- derive a contradiction from normalized hypotheses;
- produce a certificate checked by a smaller verifier;
- construct a proof term directly;
- use compiled evaluation with an explicit axiom/trust boundary.

The engineering trade-off is between speed, proof-term size, kernel checking cost, and trusted code. A certificate-producing external solver can be attractive when the certificate is independently checkable. But “certificate” is not a magic word: the verifier, certificate format, parser, and any code-generation path are part of the trust analysis.

For bit-vector and SAT-oriented reasoning, Lean provides specialized facilities such as `bv_decide`. Check the documentation for the exact release and tactic because proof/certificate paths and caching interfaces are implementation-specific. Do not infer that every SAT-backed tactic has the same trust model as `omega` or `ring`.

## 26.11 Comparison matrix

| Procedure | Input shape | Main method | Important boundary |
|---|---|---|---|
| `decide` | closed decidable proposition | evaluate `Decidable` | computation must be tractable |
| `native_decide` | closed decidable proposition | compiled evaluation | introduces an auditable evaluation axiom |
| `omega` | linear `Nat`/`Int` arithmetic | Presburger decision | not general nonlinear arithmetic |
| `linarith` | linear ordered arithmetic | linear combinations | not arbitrary nonlinear reasoning |
| `nlinarith` | polynomial inequalities | nonlinear preprocessing plus linear reasoning | incomplete for general nonlinear problems |
| `norm_num` | concrete numeric expressions | numerical normalization/reflection | not a general symbolic solver |
| `ring` | polynomial equality | canonical polynomial normalization | restricted algebraic setting |
| `grind` | mixed facts and supported theories | cooperating solvers | branching and theory-fragment limits |

## 26.12 A workflow for choosing and auditing automation

1. Try `rfl` when the claim may be definitional.
2. Use `simp` for canonical simplification.
3. Use `decide` for small closed decidable propositions.
4. Use a domain-specific procedure (`omega`, `linarith`, `norm_num`, `ring`) when the mathematical fragment is clear.
5. Use `grind` for mixed equality/logic/theory reasoning, and `aesop` for rule-based structural search.
6. Inspect dependencies with `#print axioms` when trust matters.
7. Record any use of `native_decide`, external solvers, unsafe implementations, or custom axioms in the project's trust policy.

A proof that compiles is not automatically a proof with the trust profile you intended. The proof term and its dependency graph are both part of the artifact.

## 26.13 Experiments

1. Prove a small closed proposition with `decide`, then inspect its axioms.
2. Increase the finite search space and compare `decide` with `native_decide`; measure compile time and inspect dependencies.
3. Try a linear inequality with `omega`, then add a variable product and observe the boundary.
4. Compare `norm_num` and `ring` on a closed polynomial calculation.
5. Use `ring_nf` to normalize a subexpression while leaving the surrounding goal open.
6. Write a theorem that depends on `Classical.choice` and inspect the result of `#print axioms`.

## Further reading

- [Lean Reference: Axioms](https://lean-lang.org/doc/reference/latest/Axioms/)
- [Lean Reference: Tactic reference](https://lean-lang.org/doc/reference/latest/Tactic-Proofs/Tactic-Reference/)
- [Theorem Proving in Lean 4: Type Classes](https://lean-lang.org/theorem_proving_in_lean4/Type-Classes/)
- [Mathlib: Ring tactic](https://leanprover-community.github.io/mathlib4_docs/Mathlib/Tactic/Ring/Basic.html)
- [Mathlib: Ring normal form](https://leanprover-community.github.io/mathlib4_docs/Mathlib/Tactic/Ring/RingNF.html)
- [Lean source, pinned to v4.37.1](https://github.com/leanprover/lean4/tree/v4.37.1)
