# 28. Erasure, representation, memory, and concurrency

This chapter connects Lean's source-level functional programming model to the objects manipulated by compiled programs. Its central theme is that **source-level immutability is an interface and reasoning discipline, not a promise that every runtime update allocates a fresh object**. Lean's compiler and runtime exploit representation choices, reference counts, and uniqueness information while preserving the observable behavior expected of safe programs.

The account is intentionally layered. The kernel's expression language, compiler IR, and runtime objects answer different questions; treating them as one representation leads to incorrect intuitions about reduction, memory, or trust.

## 28.1 Three representations, three jobs

It is useful to distinguish at least three levels:

1. **Kernel expressions (`Expr`).** These represent terms and types that the kernel checks. They include applications, binders, constants, literals, and other core constructors. They are designed for type checking and definitional equality.
2. **Compiler intermediate representation (IR).** This is an execution-oriented representation produced from executable declarations. It makes control flow, data construction, projections, and eventually memory-management operations explicit enough for optimization and code generation.
3. **Runtime values.** These are the values actually manipulated by generated native code or the IR interpreter. Their representation may be boxed, unboxed, tagged, or specialized for a primitive type.

The transformations between these levels are not identity maps. Proofs and type-level material may disappear; pattern matching may become control flow; constructor applications may become allocations or immediate tagged values; reference-count operations may be inserted, moved, combined, or removed by optimization.

A useful mental model is:

```text
source syntax
    │ parsing, macros, elaboration
    ▼
core declarations / Expr terms ───────► kernel checking
    │
    │ compiler translation and optimization
    ▼
compiler IR
    │ lowering / code generation
    ▼
C and native code ────────────────────► runtime services
```

The kernel path and executable path share declarations but have different goals. The compiler is not a second kernel, and runtime representation is not part of definitional equality. See [Chapter 27](compiler-runtime.md) and the official [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/) reference.

## 28.2 Erasure: what does not need to exist at runtime?

Lean is dependently typed, so a source term can mention values in types. A vector, for example, may carry a length in its type:

```lean
inductive Vec (α : Type u) : Nat → Type u where
  | nil  : Vec α 0
  | cons : α → Vec α n → Vec α (n + 1)
```

A function can use the index to constrain its inputs and outputs:

```lean
def head {α : Type u} : Vec α (n + 1) → α
  | .cons x _ => x
```

The index `n` is important to type checking, but a compiled vector need not store a separate runtime natural number merely because its type mentions `n`. The compiler erases information that is needed only to establish types or proofs. The runtime representation is driven by computationally relevant data.

This suggests a first approximation:

- proof terms in `Prop` are erased from executable code;
- type arguments and other statically determined information can often be erased;
- computational data in `Type` remains when it affects execution;
- some source-level distinctions disappear after compilation.

The phrase *can often* matters. Erasure is a compiler transformation with detailed rules, not a license to erase arbitrary values that happen to occur in types. A value that affects a branch, result, or observable behavior must be represented somehow. Moreover, proof irrelevance in the logic and proof erasure in compiled code are related but distinct ideas: one is a property of the type theory, the other is an implementation transformation.

### 28.2.1 `Prop` versus `Type` is not simply “erased versus retained”

A proposition can be computationally decidable, and its proof can be used during elaboration or kernel reduction. Conversely, a type in `Type` may be erased when it is used only as static information. The compiler's question is not “does this syntax contain a proposition?” in isolation; it is whether the value is needed by generated executable code.

Do not infer runtime layout from a theorem's source type alone. Inspect the generated IR or measure a compiled program when representation matters.

## 28.3 Boxed, unboxed, and tagged values

A runtime needs to represent values of many Lean types. A uniform boxed representation is convenient for generic code, but primitive types can benefit from more compact representations.

- A **boxed value** is represented through a runtime object, commonly referenced by a pointer.
- An **unboxed value** is represented directly in a machine-level slot, such as a machine integer or floating-point value.
- A **tagged immediate value** encodes a small value and its category directly in a machine word, avoiding a separate heap allocation.

Lean uses specialized representations for important built-in types, including natural numbers, fixed-width integers, strings, and arrays. The exact representation is an implementation detail and can change. In particular, source-level `Nat` is unbounded, so a machine-word representation alone cannot describe all possible natural numbers; implementations use optimized small representations and a representation capable of handling larger values.

Generic polymorphic code may need a uniform object convention even when specialized code can use unboxed values. This is one reason compiler specialization and inlining can matter: specialization can expose a concrete type and permit a more efficient representation or primitive operation.

### 28.3.1 Constructors and projections

An inductive value is conceptually a constructor tag plus fields. For a simple datatype:

```lean
inductive Color where
  | red
  | green
  | blue
```

A runtime need not allocate a fresh heap object for every nullary constructor. It may use a shared or immediate representation. For constructors with fields, the representation typically contains a tag and references or values for the fields, subject to boxing and specialization.

Pattern matching in source code becomes tests and field access in generated code. The compiler IR makes constructor operations and projections explicit; the runtime supplies the allocation and access primitives needed by generated code.

## 28.4 Reference counting and uniqueness

Lean uses reference counting for memory management. Conceptually, each managed object tracks how many references point to it. When a reference is acquired, the count is increased; when a reference is released, it is decreased. When the count reaches zero, the object can be reclaimed, and releasing its fields may trigger further reclamation.

Reference counting has an important consequence for a language with persistent data structures: if a value is uniquely owned, an update can sometimes reuse its storage rather than allocate a copy.

Consider an array update:

```lean
def replaceFirst (xs : Array α) (x : α) : Array α :=
  xs.set! 0 x
```

At the source level, `xs` is immutable: the caller's value is not observably changed. At runtime, if the array is uniquely referenced, the implementation may update its buffer in place. If it is shared, it must preserve the old observable value, typically by copying or taking another safe path.

The compiler's ownership/borrowing analysis can elide many reference-count operations and identify opportunities for destructive updates. This is why a purely functional API can have performance characteristics closer to mutable data structures in the right contexts.

### 28.4.1 Uniqueness is a runtime fact, not a theorem

The proposition “this array is uniquely referenced” is not normally a theorem in Lean's logic. It is a fact about runtime ownership at a particular execution point. Compiler optimizations exploit that fact while preserving the safe language's observable semantics.

Do not write proofs that depend on pointer identity, object addresses, or a particular allocation strategy. Such properties are outside the ordinary mathematical interface of persistent values.

### 28.4.2 Reference counting trade-offs

Reference counting offers prompt reclamation and stable object addresses, which simplify FFI interactions. It also has costs:

- increment/decrement operations can add overhead;
- shared values across threads require synchronization;
- reference counting alone does not reclaim unreachable cycles;
- compiler analysis is needed to remove redundant updates and exploit uniqueness.

The safe, verifiable fragment of Lean is designed so that ordinary programs do not construct arbitrary cyclic object graphs. Low-level unsafe code and FFI code must respect runtime invariants; they should not assume that the runtime can repair arbitrary cycles or malformed object graphs.

The official [Reference Counting](https://lean-lang.org/doc/reference/latest/Run-Time-Code/Reference-Counting/) chapter discusses the implementation and its optimization strategy.

## 28.5 Inspecting compiler IR

For performance work, the source code is only the first hypothesis. Lean exposes compiler tracing options that can help inspect the generated IR. One documented option is:

```lean
set_option trace.compiler.ir.result true in
#eval (someFunction input)
```

The exact placement and output depend on the command and toolchain. The trace is intended for diagnostics, not as a stable serialized IR format.

In the IR, operations corresponding to allocation, constructor construction, projection, mutation, and return can be explicit. Reference-count operations may also appear, but optimizations can alter their exact placement. In particular, do not compare two IR dumps as if every low-level instruction were a semantic invariant.

A practical workflow is:

1. identify the source-level function whose performance matters;
2. create a small benchmark with representative inputs;
3. inspect IR to understand allocation and ownership behavior;
4. change one abstraction boundary or data representation;
5. benchmark again under the same build settings;
6. retain the simpler source unless the performance gain is repeatable.

## 28.6 Tasks, threads, and parallel computation

Lean distinguishes ordinary sequential effects, parallel computations, and asynchronous event-driven programs.

- `IO` is the ordinary interface for sequential interaction with the operating system.
- `Task α` represents a computation that may be evaluated concurrently and eventually produce an `α`.
- `Async` provides abstractions for multiplexing event sources, especially when programs spend time waiting for external events.

A task is not merely a lazy thunk. It is a runtime-managed computation that may be scheduled on another operating-system thread. The runtime maintains a thread pool; task priorities and cancellation behavior are part of the operational model.

A simple shape of parallel work is:

```lean
def computeBoth (f g : Unit → Nat) : IO (Nat × Nat) := do
  let t₁ ← IO.asTask (do pure (f ()))
  let t₂ ← IO.asTask (do pure (g ()))
  let x ← IO.ofExcept t₁.get
  let y ← IO.ofExcept t₂.get
  pure (x, y)
```

This is schematic rather than a recommended abstraction: exact task APIs and error types should be checked against the pinned release, and real programs should use the library's structured combinators where appropriate. The important point is that creating a task and awaiting its result are separate operations.

### 28.6.1 Cancellation and lifetime

Task lifetime interacts with references. The current reference documents that dropping the last reference to a task cancels it. Pure tasks created with `Task.spawn` are terminated upon cancellation, while tasks created through `IO.asTask`, `EIO.asTask`, or `BaseIO.asTask` continue unless they check for cancellation. Such tasks can use `IO.checkCanceled`; explicit cancellation is also available through `IO.cancel`.

This is not the same as automatically rolling back side effects. If a task performs I/O before cancellation is observed, those effects have already happened. Design cancellation points and resource cleanup deliberately.

### 28.6.2 Shared mutable state

Pure values can be shared between tasks without introducing data races at the source level. Effects and mutable references require synchronization or an API that provides a suitable concurrency discipline. The runtime's thread-safe reference counting does not make arbitrary shared mutable state safe.

Prefer message passing, immutable task results, and narrowly scoped synchronization. Distinguish:

- **parallelism:** computations execute simultaneously on different cores;
- **concurrency:** multiple computations make progress during overlapping intervals;
- **asynchrony:** a computation can suspend while waiting for an event.

These concepts overlap but are not synonyms.

## 28.7 Performance model: what source code does not tell you

A source-level operation can compile into different runtime behavior depending on specialization, inlining, reference uniqueness, and primitive lowering. Therefore:

- “immutable” does not imply “copy on every update”;
- “small value” does not guarantee “unboxed” in every polymorphic context;
- “tail recursive” at source level does not by itself tell you the exact generated control flow;
- a `Task` is not necessarily a dedicated operating-system thread;
- a source-level `Nat` is not simply a machine integer;
- an IR dump is not a stable public ABI.

The right method is to reason from the language contract first, then inspect the implementation when a performance question requires it.

## 28.8 Exercises

1. Define a function that maps over an `Array`. Compare it with a loop that updates an accumulator using `Array.set!`. Explain why the API can remain pure even if the runtime reuses storage.
2. Compare a function polymorphic in `α` with a version specialized to `Nat`. Inspect compiler IR and identify any representation differences.
3. Write a small `IO` program that spawns two independent computations. Measure sequential and concurrent versions, accounting for task startup overhead.
4. Construct an experiment in which a task is canceled before completion. Determine which side effects have already occurred and which cancellation checks are observed.
5. Explain why pointer equality is not a substitute for mathematical equality on arbitrary Lean values.

## Further reading

- [Lean Reference: Run-Time Code](https://lean-lang.org/doc/reference/latest/Run-Time-Code/)
- [Lean Reference: Reference Counting](https://lean-lang.org/doc/reference/latest/Run-Time-Code/Reference-Counting/)
- [Lean Reference: Tasks and Threads](https://lean-lang.org/doc/reference/latest/IO/Tasks-and-Threads/)
- [Lean Reference: Asynchronous Programming](https://lean-lang.org/doc/reference/latest/IO/Async/)
- Ullrich and de Moura, [Counting Immutable Beans: Reference Counting Optimized for Purely Functional Programming](https://doi.org/10.1145/3341718.3341724)
