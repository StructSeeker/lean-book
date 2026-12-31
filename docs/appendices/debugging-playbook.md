# Debugging and diagnostics playbook

This appendix turns common Lean failures into a repeatable diagnostic procedure. The goal is not to memorize error messages: it is to identify which phase owns the failure and inspect the smallest relevant representation.

## 1. Locate the phase

| Symptom | Likely phase | First question |
|---|---|---|
| Unexpected token / parser error | Parsing | Is the syntax category, precedence, or notation in scope? |
| Macro expansion error | Macro expansion | What syntax did the macro receive and return? |
| Unknown identifier | Name resolution / elaboration | Is the declaration imported, open, private, or misspelled? |
| Type mismatch | Elaboration / unification | What are the actual and expected types after printing implicits? |
| Failed to synthesize instance | Typeclass synthesis | Which class goal is being synthesized, and are its parameters reducible? |
| Unsolved goals | Tactic / term elaboration | Which metavariables remain, and what are their types and contexts? |
| Kernel rejection | Declaration validation | Is the produced term well-typed independently of elaborator intent? |
| Heartbeat / recursion limit | Search or reduction | Which phase is expanding, reducing, or branching too much? |
| `#eval` behaves unexpectedly | Compiler/runtime | Is the observed behavior executable semantics rather than kernel reduction? |

Do not start by increasing resource limits. First determine whether the problem is a real mismatch, a missing import, an unhelpful elaboration choice, a looping rewrite, or an expensive search.

## 2. Reveal hidden elaboration information

When an error involves implicit arguments, coercions, or inferred types, make the elaborated term more visible:

```lean
set_option pp.all true in
#check someExpression

set_option pp.universes true in
#check someExpression

set_option pp.explicit true in
#check someExpression
```

These options are diagnostic aids. Use them locally rather than leaving noisy pretty-printing settings enabled throughout a project. Depending on the question, also inspect the declaration with `#print` or ask for an instance with `#synth`.

## 3. Diagnose a type mismatch

A type mismatch means the elaborator could not establish that the inferred type fits the expected type. Work through these questions:

1. What type did Lean infer for the expression?
2. What type was expected at this location?
3. Are the types definitionally equal under the current transparency behavior?
4. Is an implicit parameter underconstrained or inferred differently than intended?
5. Is a coercion expected but unavailable or ambiguous?
6. Is the declaration hidden behind an opaque or irreducible boundary?

Useful local interventions include a type annotation, `show`, `change`, an explicit argument, or an explicit coercion. These should clarify the intended term, not merely silence a diagnostic.

## 4. Diagnose typeclass synthesis

For `failed to synthesize`:

- Read the entire target class expression, including all parameters.
- Confirm the needed module has been imported.
- Check whether a local instance is in scope.
- Ask `#synth C α` in a nearby context.
- Inspect the types of the candidate instance declarations.
- Check whether reducibility or a type synonym obscures the expected head symbol.
- Look for an instance cycle or overlapping search paths.

For deeper investigation, enable a targeted trace such as:

```lean
set_option trace.Meta.synthInstance true in
example : SomeClass SomeType := by
  infer_instance
```

Trace option names and the amount of emitted detail are version-sensitive. Use traces to discover the search path, then remove them from ordinary proof code.

## 5. Diagnose tactic failures and unsolved goals

When a tactic fails, inspect the goal before and after the smallest failing step:

```lean
example (P Q : Prop) (h : P) : P ∧ P := by
  constructor
  · exact h
  · exact h
```

For a larger proof, replace a long tactic sequence with a sequence of named intermediate facts. `show`, `have`, `suffices`, and `calc` can expose the exact proposition that remains. Use `case` labels or focused bullets to prevent goals from being accidentally solved in the wrong branch.

When writing a tactic, inspect the main goal and goal list separately. A tactic can create metavariables, assign some of them, and update the visible goal list; correctness depends on keeping these operations consistent.

## 6. Diagnose simplifier behavior

If `simp` does not rewrite a term:

1. Check whether the theorem is in the active simp set or supplied explicitly.
2. Check rewrite direction and whether the left-hand side matches.
3. Inspect whether a side condition is available.
4. Check whether a congruence rule permits descent into the relevant subexpression.
5. Try `simp?` or `simp only [...]` to isolate the responsible rules.

If simplification loops or grows terms, look for expansion rules, symmetric rewrite pairs, and rules whose right-hand side is structurally more complicated. A good simp rule usually moves expressions toward a predictable normal form.

## 7. Diagnose performance problems

A timeout is a symptom, not a diagnosis. Separate the likely sources:

- reduction and definitional equality;
- typeclass search;
- simplifier rewriting;
- tactic search and backtracking;
- arithmetic normalization;
- elaboration of large overloaded expressions;
- compiler execution under `#eval` or `native_decide`.

Reduce the example until the expensive operation remains. Then use the relevant trace or profiler, if available, and compare a more explicit formulation. Increasing `maxHeartbeats` may be reasonable after identifying a finite but expensive proof, but it should not be the first response to a loop or pathological search tree.

## 8. Distinguish kernel computation from execution

`#reduce` is useful for inspecting kernel reduction. `#eval` runs compiled code. `decide` constructs a proof using a `Decidable` procedure whose result is checked through kernel computation; `native_decide` uses a different execution path and has distinct trust considerations. These tools answer different questions.

A program returning the expected value does not establish that a proof term exists. Conversely, a kernel-checked proof does not imply that the corresponding compiled function is efficient.

## 9. Minimal-reproduction protocol

When reporting a bug or asking for help:

1. Include the exact Lean toolchain and relevant package revision.
2. Include imports and the smallest complete declaration that reproduces the issue.
3. Preserve the exact error message.
4. Remove unrelated notation, attributes, and options one at a time.
5. State whether the issue is parsing, elaboration, proof search, kernel checking, build, or runtime behavior.
6. If behavior depends on a trace, include the smallest useful trace excerpt.

This makes the report actionable and prevents a version mismatch from being mistaken for a logical or API issue.

## 10. Further reading

- [Processing pipeline](../03-frontend/pipeline.md)
- [Elaboration](../03-frontend/elaboration.md)
- [Metavariables and unification](../03-frontend/metavariables-unification.md)
- [Typeclass synthesis and coercions](../03-frontend/typeclasses-coercions.md)
- [Simplifier](../06-proof-engineering/simplifier.md)
- [Automation](../06-proof-engineering/automation.md)
- [Validation and trust boundaries](../09-ecosystem/validation.md)
