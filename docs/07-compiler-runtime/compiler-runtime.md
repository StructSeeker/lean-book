# 27. From declarations to executable code

## 27.1 Proof checking and program execution are separate

A Lean file can contain theorems and executable definitions. The kernel checks declarations in the core type theory. The compiler translates executable code into a form that can run efficiently. The compiler is not the kernel, and native execution is not automatically a kernel reduction step.

This distinction is essential when comparing commands:

- `#check` elaborates an expression and reports its type;
- `#print` displays a declaration;
- `#reduce` uses kernel-oriented reduction;
- `#eval` evaluates using Lean's execution machinery;
- `decide` constructs a proof through a `Decidable` procedure evaluated in the kernel's computation regime;
- `native_decide` uses native compilation/evaluation and has a different trust story.

Exact behavior and mechanisms can evolve; consult the pinned reference for the release under study.

## 27.2 A high-level compiler pipeline

Lean's compiler uses an intermediate representation for executable definitions and lowers it through compiler passes before generating C code and native artifacts. The precise sequence and internal IR names are implementation details. A useful conceptual pipeline is:

```text
elaborated declarations
       ↓
compiler IR
       ↓
IR transformations / lowering
       ↓
C code generation
       ↓
native compilation and linking
       ↓
Lean runtime
```

Do not confuse a core `Expr` with the compiler IR. `Expr` is the kernel expression representation; compiler IR is designed for executing programs and performing optimization.

## 27.3 Erasure and `Prop`

Proofs in `Prop` are not ordinary runtime data. Lean's compilation model erases proof-only information and type-level material where possible. The source-level program can therefore carry more static information than the runtime representation.

But the erasure story should not be reduced to “Lean erases all proofs and all types in every context.” Dependent programs may use values that affect computation, and the compiler must preserve the information needed at runtime. The exact erasure and representation rules deserve a dedicated chapter.

## 27.4 `#eval` is not a kernel proof

`#eval` is a convenient execution command. It is useful for tests, examples, and metaprogramming experiments. Its output is not itself a theorem. If a computation is used to justify a proof, choose a mechanism whose certificate or evaluation assumptions match the desired trust model.

Similarly, a fast native computation can be useful without being the right foundation for a high-assurance proof. State whether the result is merely observed, checked by the kernel, or trusted through compiled execution.

## 27.5 FFI and unsafe boundaries

Lean can call external code through its FFI. This is necessary for systems programming and integration, but it introduces assumptions beyond the pure core calculus. Unsafe definitions similarly permit operations that are not available under the ordinary safe discipline.

The presence of FFI does not make the theorem kernel unsound by itself. The key is not to let untrusted or unsafe runtime behavior masquerade as a proof term accepted by the kernel.

## 27.6 Bootstrapping

Lean is substantially implemented in Lean itself. This raises a bootstrapping question: how can a compiler written in a language compile itself? The build process uses staged bootstrapping and prebuilt artifacts to break the cycle, then rebuilds Lean components with the resulting compiler. This is an important systems topic and should be studied alongside the repository's build documentation.

## Further reading

- [Run-Time Code](https://lean-lang.org/doc/reference/latest/)
- [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Lean build bootstrapping](https://github.com/leanprover/lean4/blob/master/doc/dev/bootstrap.md)
