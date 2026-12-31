# 7. Declarations, environments, and the trusted boundary

## 7.1 A source file builds an environment

A Lean file is processed command by command. Commands may introduce declarations, modify scoped configuration, register syntax, add attributes, or perform other elaboration-time effects. The environment available to a later command contains the declarations and extension state made available by earlier commands and imported modules.

A declaration is not merely a line of source text. It has a name, universe parameters, a type, and—depending on its kind—a value or additional metadata. Inductive declarations also give rise to constructors, recursors, and associated metadata.

## 7.2 The kernel's job

Before definitions and inductive declarations become trusted environment entries, they must pass kernel validation. At a high level, the kernel checks:

- the well-formedness of types and expressions;
- that constants are used with valid universe instantiations;
- that applications and binders satisfy typing rules;
- that inductive declarations meet positivity and formation requirements;
- that recursive definitions have been translated into admissible core constructions;
- that definitional equality checks used by typing are valid.

The kernel does not decide whether a proof is elegant, discover a lemma, or validate that a tactic's search strategy is complete. It checks the resulting term.

## 7.3 The TCB is larger than one executable if the claim is broader

For the narrow claim “this theorem declaration is accepted by the kernel,” the kernel is central. But a reproducible software artifact involves more: compiler correctness or runtime assumptions if we execute code, correct import/build behavior, the axioms in the environment, and any external computation used to manufacture declarations.

A useful audit separates:

1. **Logical assumptions:** axioms, opaque constants, admitted placeholders, classical choice, quotient principles, extensionality principles.
2. **Proof checking:** the kernel or an independent kernel checking the exported core declarations.
3. **Program execution:** compiler, runtime, FFI, unsafe code, and external effects.
4. **Build provenance:** exact toolchain, dependencies, generated artifacts, and source revisions.

“Kernel checked” is a strong and useful phrase, but it does not mean “the whole deployed program is correct.”

## 7.4 Axiom auditing

Use:

```lean
#print axioms someDeclaration
```

to inspect the axioms on which a declaration depends. The command helps identify assumptions such as classical choice and placeholders. It does not explain their philosophical status, and it does not substitute for reading the actual declaration and imported environment.

A theorem depending on classical choice can still be a valid theorem relative to that axiom. The right question is whether the axiom is acceptable for the intended application.

## 7.5 Independent checking

Lean supports external kernel validation. The broad architecture exports declarations into a format that independent checkers can consume. Current documented examples include `con-leche`, `con-ron`, `nanoda`, and `lean4lean`. They differ in implementation language and assurance story; do not assume that “independent kernel” automatically means fully verified or identical in every operational detail.

The value of independent checking is architectural diversity: a second implementation can reduce dependence on one kernel implementation and expose mismatches. The trust claim still depends on what was exported, the checker, the format parser, and the validation process.

## 7.6 A practical trust checklist

For a formal result:

- inspect `#print axioms` for key theorem declarations;
- avoid `sorry` in delivered developments;
- record the Lean and Mathlib versions;
- distinguish kernel computation from native execution;
- identify uses of `unsafe`, FFI, external solvers, and `native_decide`;
- preserve the build manifest and source revision;
- consider independent checking for high-assurance artifacts.

## Further reading

- [Validating a Lean proof](https://lean-lang.org/doc/reference/latest/)
- [External kernels](https://lean-lang.org/doc/reference/latest/External-Kernels/)
- [Lean source repository](https://github.com/leanprover/lean4)
