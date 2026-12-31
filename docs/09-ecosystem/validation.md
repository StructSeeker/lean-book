# 36. OLean files, exports, and independent kernels

A Lean project is checked at the source level, but downstream modules usually do not re-elaborate every imported source file. They consume serialized artifacts. Understanding those artifacts is essential for build engineering, trust analysis, and independent validation.

This chapter separates four questions that are often conflated:

1. What information is serialized in a module artifact?
2. What does the ordinary Lean import pipeline trust?
3. What does kernel checking establish?
4. What additional assurance can an independent kernel provide?

## 36.1 The role of `.olean`

An `.olean` file is Lean's serialized module artifact. It stores environment information needed by importers, including declarations and other persistent environment data. It is not simply a text dump of theorem statements, nor is it merely a compiled executable.

When a module is imported, Lean reconstructs an environment from the imported artifacts. The importing module can then resolve constants, use notation and syntax extensions, consult attributes, and elaborate expressions against the imported declarations.

The artifact format is an implementation interface tied to Lean's version. Do not assume that an `.olean` produced by one arbitrary Lean version can be consumed by another. Toolchain pinning is part of artifact compatibility.

## 36.2 `.ilean` and editor metadata

The `.ilean` artifact stores information used by editor tooling, such as source-oriented metadata associated with elaboration. It is distinct from `.olean`:

- `.olean` supports module importing and environment reconstruction;
- `.ilean` supports editor features such as navigation and interactive presentation.

A project can compile correctly while editor metadata is missing or stale, and editor metadata does not itself certify a theorem. Lake exposes separate facets for elaboration artifacts and code-generation artifacts.

## 36.3 Elaboration artifacts versus executable artifacts

A Lean module can produce multiple outputs:

```text
source .lean
   │
   ├── elaboration ──► .olean
   │                └► .ilean
   │
   └── compilation ─► IR / generated C
                    └► object / shared library
```

The `.olean` contains declarations and environment data needed by later elaboration. Generated C and object files support execution. A theorem's proof term is part of the logical declaration, whereas native code is an execution artifact; these are not interchangeable.

The distinction matters when evaluating `#eval`, native execution, and theorem checking. A compiled program can return a value, but that observation is not a kernel-checked theorem. Conversely, a theorem may be accepted by the kernel even when its executable counterpart is unavailable or irrelevant.

## 36.4 What kernel checking guarantees

The kernel checks that a declaration's type is well-formed and that a theorem's proof term has its declared proposition as type, relative to the environment and axioms available to it.

This is a powerful guarantee, but it is deliberately scoped. Kernel checking does not establish:

- that the informal theorem statement captures the intended mathematical claim;
- that imported source code was benign to execute during elaboration;
- that a native implementation computes the same result as a logical definition;
- that the operating system, compiler, or hardware is bug-free;
- that an external FFI function obeys its Lean type;
- that the `.olean` parser or deserializer is immune to malicious malformed input.

The kernel is small compared with the whole toolchain, but the complete assurance story includes the code that produces and loads its inputs.

## 36.5 Axioms and dependency auditing

A theorem is checked in an environment that may contain axioms. Lean's `#print axioms` command can reveal the axioms on which a declaration depends:

```lean
theorem identity (P : Prop) (h : P) : P := h

#print axioms identity
```

The output is useful, but it is not a complete security audit. One must understand what each axiom means, whether it is consistent with the intended foundations, and whether the declaration depends on unsafe or externally implemented mechanisms in ways relevant to the application.

For important results, inspect both the proof term and its axiom dependencies. Remember that proof automation can produce large terms; `#print` options and pretty-printer controls can help inspect them.

## 36.6 Serialized artifacts and hostile inputs

Deserializing an artifact is itself a program operation. A malformed file may exploit bugs in the deserializer, memory management, or assumptions about internal data structures before the kernel gets an opportunity to check a theorem.

This creates two separate validation layers:

- **artifact safety:** can the serialized input be parsed safely and faithfully?
- **proof validity:** does the reconstructed declaration pass kernel checking?

A checker that reads `.olean` files directly may reduce dependence on the ordinary elaboration pipeline, but if it assumes the artifact is structurally valid, it still inherits an input-format trust boundary. For high-assurance workflows, use documented checker modes, trusted artifact provenance, and process isolation.

## 36.7 Independent kernels

An independently implemented kernel checks the same core theory using a separate implementation. This reduces the risk that a bug in the primary kernel implementation alone causes an invalid proof to be accepted.

Lean's external-kernel documentation describes several implementations, including `con-leche`, `con-ron`, `nanoda`, and `lean4lean`. They differ in implementation language, formal assurance, supported input paths, and maturity. Check the exact capabilities of the version being used.

The important architectural point is that the elaborator and proof automation can remain large and complex while their output is reduced to a small core language that independent checkers can validate.

## 36.8 What independence does and does not buy

Independent implementations help with correlated implementation bugs, but independence is not binary. Two checkers may share:

- the same formal specification;
- the same assumptions about the serialized format;
- the same parser or transport layer;
- the same axioms or imported declarations;
- the same mistaken interpretation of the theorem statement.

A robust assurance case should identify which components are independent and which assumptions remain shared.

## 36.9 Validation workflow for important theorems

A practical workflow is:

1. Pin Lean and all dependencies.
2. Build from reviewed source and a locked manifest.
3. Inspect theorem statements and their intended interpretation.
4. Inspect axiom dependencies with `#print axioms`.
5. Run the documented serialized-artifact checker when available.
6. Where justified, export or transform declarations into a format supported by an independent kernel.
7. Keep build logs, artifact hashes, source revisions, and checker versions.
8. Treat native code and FFI behavior as separate program-correctness obligations.

No single command proves the entire software supply chain trustworthy. Assurance is a structured argument across layers.

## 36.10 Exercises

1. Build a module and identify which output is used by another Lean module importing it.
2. Explain why `.ilean` metadata is not a proof certificate.
3. Use `#print axioms` on a theorem with a deliberately introduced axiom. Explain the result.
4. Give an example where a theorem is kernel-valid but the corresponding executable program is wrong because of an external implementation.
5. Compare the assurance gained from a second kernel with the assurance gained from checking a serialized artifact using the same kernel.
6. Draw a trust graph for a project that imports a package containing custom elaborators and uses an FFI library.

## Further reading

- [Lean Reference: Validating a Lean Proof](https://lean-lang.org/doc/reference/latest/ValidatingProofs/)
- [Lean Reference: External Kernels](https://lean-lang.org/doc/reference/latest/External-Kernels/)
- [Lean Reference: Lake build artifacts and facets](https://lean-lang.org/doc/reference/latest/Build-Tools-and-Distribution/Lake/)
- [Lean 4 source, v4.37.1](https://github.com/leanprover/lean4/tree/v4.37.1)
