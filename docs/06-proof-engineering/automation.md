# 25. Search and automation: Aesop, Grind, and friends

## 25.1 Not all automation solves the same problem

Lean's tactic ecosystem contains tools that look similar at the surface but implement different proof strategies. `aesop`, `grind`, `omega`, `linarith`, `norm_num`, and `ring` are not interchangeable “stronger simp” tactics.

A useful first classification is:

| Tool | Main strategy | Typical problem |
|---|---|---|
| `simp` | oriented rewriting and normalization | routine simplification |
| `aesop` | rule-based proof search | constructor/inference-driven goals |
| `grind` | cooperating fact solvers | equalities, implications, congruence, arithmetic fragments |
| `omega` | Presburger-style arithmetic decision | linear arithmetic over `Nat` and `Int` |
| `linarith` | linear arithmetic combination | ordered linear arithmetic |
| `norm_num` | normalization and reflection for concrete numerals | closed numeric goals |
| `ring` | polynomial normalization | equalities in commutative semirings/rings |

Choose the tactic by the structure of the problem, not by a “try every tactic” habit. Combinations are common: `simp` may expose a linear arithmetic goal for `omega`, or `aesop` may use simplification as its normalization phase.

## 25.2 Aesop: configurable rule-based search

Aesop is a proof-search tactic built around user-registered rules and a search procedure. It is especially effective when the proof is structurally close to applying constructors, eliminating hypotheses, using local facts, and recursively solving generated premises.

At a high level, Aesop:

1. normalizes a goal and its context;
2. finds applicable rules;
3. applies rules to create successor search nodes;
4. explores the resulting tree according to a best-first strategy and priorities;
5. succeeds when a branch closes all its goals, or reports failure when the configured search is exhausted.

This is not exhaustive search over all Lean terms. Its behavior is controlled by the available rule database, rule priorities, normalization, and search limits.

```lean
example (P Q : Prop) (hP : P) (hPQ : P → Q) : Q := by
  aesop
```

For this small goal, `exact hPQ hP` is clearer. Aesop becomes more attractive when a goal has many routine constructor cases or local implications and the proof is genuinely search-shaped.

## 25.3 Aesop rule classes

Aesop organizes rules into phases commonly described as:

- **Norm rules** normalize goals or hypotheses. Simplification is an important part of this phase.
- **Safe rules** are treated as non-branching progress: the search procedure can apply them eagerly without preserving a choice point in the same way as unsafe alternatives.
- **Unsafe rules** create alternatives and therefore branching. Their priorities and costs influence search order.

The precise rule taxonomy includes constructors, destructors, cases, forward rules, and unfold rules. The key design intuition is to classify rules by whether applying them is predictably useful and whether they create genuine alternatives.

A custom rule can be registered with attributes such as `@[aesop safe]` or `@[aesop unsafe]` (and more specific rule kinds). Rule syntax and supported modifiers should be checked against the installed Aesop version.

## 25.4 Search quality and proof maintenance

Aesop is useful when it removes repetitive proof plumbing, but it can obscure the intended mathematical argument if used indiscriminately. A proof ending in `aesop` may depend on a broad imported rule set and become sensitive to changes in priorities or available lemmas.

Useful practices:

- Prefer explicit terms for one-step proofs.
- Use Aesop for recurring structural search, not as a universal closing tactic.
- Register project-specific rules narrowly and document why they are safe or branching.
- Keep search depth, rule priorities, and rule sets under control in performance-sensitive developments.
- Use `aesop?` to inspect a successful search and obtain a proof suggestion that can be made more explicit.

Aesop's best-first search is designed to manage branching more intelligently than naive depth-first enumeration. It still has worst-case combinatorial behavior; no search strategy removes the underlying complexity of arbitrary proof search.

## 25.5 Grind: a shared fact database with cooperating solvers

`grind` is an SMT-inspired tactic. Rather than simply choosing one theorem and recursively applying it, it incrementally collects facts and lets multiple reasoning procedures cooperate over a shared state.

Its techniques include:

- congruence closure for equalities between terms;
- propagation of logical and equality constraints;
- E-matching to instantiate quantified lemmas when trigger patterns match known terms;
- case analysis and splitting of selected expressions;
- theory-specific reasoning, including supported arithmetic fragments.

This makes `grind` effective when a goal combines many small facts: equalities, implications, constructor distinctions, conditionals, and arithmetic constraints.

```lean
example (a b c : Nat)
    (h₁ : a = b) (h₂ : b = c) : a = c := by
  grind
```

The example is trivial by transitivity, but it illustrates that Grind can accumulate and combine facts rather than follow a manually selected chain.

## 25.6 Congruence closure intuition

Suppose the context contains \(a = b\). Congruence says that equal arguments can be substituted into the same function:

\[
a = b \implies f(a) = f(b).
\]

Congruence closure efficiently maintains equivalence classes of terms and propagates equalities through applications. It is a core ingredient of many SMT solvers because equality reasoning appears throughout verification conditions.

Lean's `grind` integrates congruence reasoning with other solvers and produces Lean proof evidence for derived facts. This is different from trusting an external SMT solver's bare “valid” answer.

## 25.7 E-matching and quantified lemmas

A quantified theorem cannot be instantiated with every possible term in an unbounded language. E-matching uses syntactic patterns (triggers) to decide when a known term should instantiate a quantified fact.

In Mathlib, `@[grind =]` can register equality-oriented facts for Grind's E-matching machinery. Trigger design affects both completeness in practical examples and performance. A trigger that matches too broadly may generate many instances; one that never matches may leave a useful theorem unused.

This is a specialized form of controlled instantiation, not full higher-order unification. If Grind misses a quantified fact, inspect whether the theorem is registered and whether its trigger pattern can match a term already present in the fact database.

## 25.8 Branching and theory solvers

Case splitting can be powerful but dangerous. Splitting an `if`, a disjunction, or a constructor choice can expose facts that close branches, but each split may multiply the search space.

Grind has configuration controls for splitting and branching. If a goal is slow, inspect whether repeated splits are producing a combinatorial explosion. For arithmetic-heavy goals, it can be useful to disable irrelevant splitting or hand the residual problem to a dedicated tactic.

The supported arithmetic reasoning is not a promise that Grind decides arbitrary nonlinear mathematics. It cooperates with specialized procedures for particular fragments. When the problem's shape is known, a dedicated tactic can be more predictable.

## 25.9 Arithmetic and algebraic specialists

### `omega`

`omega` handles Presburger-style arithmetic: linear expressions over natural and integer numbers, with inequalities, equalities, and supported divisibility/congruence constraints. It understands the special boundary behavior of `Nat`, including truncated subtraction, by translating the goal into an arithmetic problem it can decide.

It is not a general solver for multiplication of variables or nonlinear number theory.

```lean
example (a b : Nat) (h : a ≤ b) : a + 3 ≤ b + 3 := by
  omega
```

### `linarith` and `nlinarith`

`linarith` proves linear arithmetic consequences in ordered algebraic structures by combining inequalities and equalities. `nlinarith` extends the approach with nonlinear preprocessing and products of expressions, but it is not a complete decision procedure for arbitrary nonlinear real or integer arithmetic.

### `norm_num`

`norm_num` evaluates and proves concrete numeric expressions, including many arithmetic and order facts involving numerals. It is a normalization/reflection tool for a broad collection of numeric operations, not a solver for arbitrary symbolic equations.

### `ring`

`ring` proves polynomial identities by normalizing both sides to a canonical polynomial representation and comparing them. It is appropriate for commutative semiring/ring expressions, not for arbitrary functions or order goals.

```lean
example (x y : ℤ) : (x + y) * (x + y) = x*x + 2*x*y + y*y := by
  ring
```

For normalization inside a larger expression, use `ring_nf`; for a closed polynomial equality, `ring` is often the direct endpoint.

## 25.10 Choosing a tactic: a practical decision procedure

When approaching a goal:

1. **Is it a definitional equality?** Try `rfl`.
2. **Is it routine canonical simplification?** Try `simp` or `simpa`.
3. **Is the proof a small constructor/implication search?** Use explicit terms or `aesop`.
4. **Does it combine equalities, implications, and supported theories?** Try `grind`.
5. **Is it linear arithmetic over `Nat`/`Int`?** Try `omega`.
6. **Is it linear ordered arithmetic in a suitable domain?** Try `linarith`.
7. **Is it concrete arithmetic over numerals?** Try `norm_num`.
8. **Is it a polynomial identity?** Try `ring` or `ring_nf`.

These are heuristics, not a strict priority order. Sometimes `simp` first makes the intended specialist obvious.

## 25.11 Failure analysis

A tactic's failure can mean several things:

- the goal is outside the tactic's supported theory;
- the relevant lemma is not registered or not instantiated;
- normalization did not expose the needed syntactic form;
- a search limit was reached;
- branching became too large;
- a typeclass or elaboration constraint could not be solved;
- the theorem is false under the current assumptions.

Do not interpret “tactic failed” as evidence that the theorem is false. Nor should one keep increasing search limits without understanding the search space.

## 25.12 Experiments

1. Solve a conjunction/implication goal explicitly, then with `aesop`.
2. Add an irrelevant disjunction and observe how branching affects a search tactic.
3. Prove a chain of equalities using `grind`, then compare with `calc`.
4. Compare `omega`, `linarith`, and `ring` on goals that sit just inside or outside their intended domains.
5. Use `aesop?` and compare the suggested proof with the original search.
6. Add a quantified lemma and experiment with a Grind trigger in a Mathlib file.

## Further reading

- [Aesop repository and documentation](https://github.com/leanprover-community/aesop)
- [Aesop: White-box best-first proof search](https://doi.org/10.1145/3573105.3575671)
- [Lean Reference: The `grind` tactic](https://lean-lang.org/doc/reference/latest/The--grind--tactic/)
- [Lean Reference: Tactic reference](https://lean-lang.org/doc/reference/latest/Tactic-Proofs/Tactic-Reference/)
- [Mathlib tactic documentation](https://leanprover-community.github.io/mathlib4_docs/Mathlib/Tactic.html)
