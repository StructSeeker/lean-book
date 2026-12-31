# 29. FFI and effects

Lean is both a theorem prover and a programming language that interacts with operating systems and foreign libraries. Its pure core supports mathematical reasoning; its runtime supports files, processes, networking, concurrency, and native interoperability. This chapter explains how those layers fit together and where their trust boundaries lie.

The main principle is simple: **effects are explicit in the programming interface, while the runtime and foreign code perform the actual interaction**. The kernel does not execute arbitrary operating-system operations to validate a theorem.

## 29.1 Why an effect interface?

A pure function has a mathematical interpretation: its result depends on its arguments, and evaluating it does not change the external world. An operation that reads a file, writes to a socket, or samples the clock does not have that property.

If such operations were freely usable inside ordinary pure definitions, equational reasoning would become invalid. For example, if `readClock : Unit → Nat` were treated as pure, the equation

```lean
readClock () = readClock ()
```

would still be logically harmless as equality, but compiler transformations could duplicate, reorder, or eliminate calls in ways that change the externally observed behavior. The more serious issue is that a supposedly pure term could conceal arbitrary effects and invalidate the assumptions made by the logic.

Lean therefore places ordinary effects behind types such as `IO α`, `EIO ε α`, and `BaseIO α`. A value of type `IO α` describes a computation that may perform effects and eventually produce either an error or a value. It is not itself the result of performing those effects.

## 29.2 `IO` as a description of an effectful computation

At the surface, Lean programs use `do` notation:

```lean
 def greet : IO Unit := do
   IO.println "Hello"
```

The declaration `greet` is a value describing an `IO` action. The action is run by the program entry point or another effectful context. This distinction is important:

- constructing an `IO` value is not the same as executing it;
- sequencing actions describes an order of effects;
- the runtime interprets or executes the action using operating-system and runtime services.

`do` notation is syntax for sequencing monadic operations. It does not turn arbitrary pure expressions into effectful operations. A typical program has a pure computational core and a relatively small effectful shell:

```lean
 def normalizeInput (s : String) : String :=
   s.trimAscii.toString

 def main : IO Unit := do
   let input ← IO.getStdin
   let output ← IO.getStdout
   let line ← input.getLine
   output.putStrLn (normalizeInput line)
```

This architecture improves testability: `normalizeInput` can be tested as a pure function, while the `IO` boundary is tested with integration tests or injected handles.

### 29.2.1 The world-token intuition

A common explanatory model for `IO` is a state transformer threaded through an abstract token representing the external world. This explains why sequencing matters: the next action receives the state produced by the previous one.

Treat this as an intuition, not as a claim that the kernel contains a primitive linear world token or that every operating-system resource is literally represented by a value of a single `World` type. Lean's public API and implementation have evolved. The stable programming contract is the effectful interface and its sequencing behavior, not a particular internal encoding.

## 29.3 Errors and effect polymorphism

Lean provides multiple effect types for different needs:

- `IO α` is the ordinary interface for computations that may fail with `IO.Error`;
- `EIO ε α` makes the error type explicit and allows domain-specific errors;
- `BaseIO α` is a lower-level effect interface used in runtime and implementation code.

An error-aware function can expose failure in its type:

```lean
inductive ParseError where
  | emptyInput
  | invalidDigit (c : Char)
  deriving Repr

def parseCount (s : String) : EIO ParseError Nat := do
  if s.isEmpty then
    throw .emptyInput
  else
    match s.toNat? with
    | some n => pure n
    | none => throw (.invalidDigit s.front!)
```

The example illustrates the shape of typed errors; exact helper names and imports should be checked against the pinned toolchain. The key distinction is between a failure represented in the result type and an exception or process-level failure that escapes the program's intended protocol.

A useful API design rule is to choose an error channel deliberately:

- use `Option` when absence is expected and carries no diagnostic;
- use `Except ε α` for a pure computation that can fail;
- use `EIO ε α` when that computation also needs effects;
- use `IO α` when `IO.Error` is the appropriate operational error vocabulary.

## 29.4 Resource management

Files, sockets, locks, and other operating-system resources have lifetimes. Lean's reference-counted runtime can make some resource cleanup prompt when the last reference disappears, but robust programs should still use explicit scoped APIs where available.

A good resource API should make it difficult to:

- forget to close a handle;
- use a handle after it has been closed;
- leak a resource on an exceptional path;
- close a resource while another task is using it.

Prefer `with...`-style APIs or `try`/`finally` patterns that make cleanup structurally visible. Do not rely on garbage collection timing as the primary correctness mechanism for scarce resources.

## 29.5 The foreign function interface

Lean supports interoperability with languages that use the C ABI. The documented interface includes two important directions:

- `@[extern "symbol"]` associates a Lean declaration with an external symbol;
- `@[export symbol]` makes a Lean definition available under an unmangled external symbol.

The current FFI is described by the official reference as designed for internal use and subject to change. Its data-transfer support is centered on Lean values; it does not generally pass arbitrary C `struct` values by value. Treat it as a low-level interface whose exact details must be checked against the Lean release and platform.

### 29.5.1 Calling C from Lean

A declaration can be connected to a C implementation:

```lean
@[extern "lean_add_one"]
opaque addOneExtern (n : UInt32) : UInt32
```

A corresponding C function is conceptually declared using Lean's runtime headers and the calling convention expected by the compiler. The exact C-level signature is determined by Lean's ABI rules for the Lean types involved; do not guess it from the surface Lean type. Consult the matching FFI example in the Lean source tree.

The `opaque` declaration is useful when the Lean source should expose a name and type without supplying a Lean implementation. If both a Lean definition and an external implementation are provided, consistency between them is the programmer's responsibility.

### 29.5.2 Exporting Lean to C

Conversely, a Lean definition can be exported:

```lean
@[export lean_double]
def doubleNat (n : Nat) : Nat := n * 2
```

The exported symbol can be called by foreign code that obeys the generated ABI. The example illustrates the attribute shape; a real C caller must use the correct Lean runtime initialization, value representation, ownership protocol, and error conventions.

### 29.5.3 The Lean object API and ownership

The C interface uses Lean runtime objects. The C API provides operations for constructing and inspecting values, managing references, and interacting with runtime services. At this level, a pointer is not merely an ordinary C pointer: it participates in Lean's object representation and reference-counting discipline.

FFI code must respect at least these invariants:

1. Do not dereference a value using an assumed layout. Use the supported runtime API.
2. Respect the reference ownership rules. Retain or release references using the appropriate API functions.
3. Do not keep a pointer to an object beyond its lifetime. If a value must remain alive, use the documented retention mechanism for the target release.
4. Do not manufacture invalid constructor tags, object headers, or reference counts.
5. Do not call Lean runtime functions before the runtime has been initialized or after it has been shut down.
6. Handle errors and exceptions according to the ABI contract; do not let a C++ exception or foreign-language panic cross an unsupported boundary.

These are not optional performance conventions. Violating them can cause memory corruption, use-after-free, crashes, or unsound behavior in unsafe code.

## 29.6 `unsafe`, `extern`, and `implemented_by`

Three mechanisms are related but should not be conflated.

### `unsafe`

An `unsafe` declaration may use operations that are outside Lean's ordinary safe reasoning discipline, such as pointer manipulation or low-level runtime facilities. Unsafe declarations cannot be used as ordinary proof ingredients: the unsafe boundary is intended to prevent such code from silently becoming part of mathematical reasoning.

### `@[extern]`

An external symbol supplies executable behavior outside the Lean definition language. A theorem about the Lean declaration is not automatically a verification of the C implementation. If the declaration is used only at runtime, this is an engineering trust assumption. If the behavior is allowed to affect logical computation or proof checking, the trust analysis becomes much more delicate.

### `@[implemented_by]`

This attribute can associate a declaration with an alternative implementation used by compiled execution. It is useful for replacing a logically simple or abstract definition with a faster implementation. The logical declaration remains the object checked by the kernel; the runtime implementation must be observationally consistent with it for the intended program behavior.

This arrangement can preserve kernel soundness while still creating a runtime correctness obligation. A wrong implementation can return wrong program results even if it does not falsify a theorem. Never describe this as “the kernel verifies the C code.”

## 29.7 Effects and theorem proving: the boundary

A useful classification is:

| Mechanism | Main role | Logical status |
|---|---|---|
| Pure `def` | Mathematical or computational function | Kernel-checkable definition, subject to termination rules |
| `theorem` | Proof of a proposition | Kernel checks the proof term |
| `IO` / `EIO` | Effectful program | Describes runtime computation; not a proof of its external effects |
| `unsafe def` | Low-level implementation | Outside ordinary safe reasoning discipline |
| `@[extern]` | Foreign implementation | External code is an operational dependency |
| `@[implemented_by]` | Runtime replacement | Kernel checks logical declaration, not replacement correctness |
| `#eval` | Execute and display a result | Observation, not a theorem |

The distinction between *logical soundness* and *program correctness* is crucial. A theorem prover can remain logically sound while a program using a faulty FFI implementation returns incorrect results. Conversely, a program can be operationally reliable without its behavior being formally verified.

## 29.8 A safe architecture for an FFI-backed library

A robust library should separate three layers:

1. **Pure specification layer.** Define the mathematical behavior and any invariants in Lean.
2. **Checked interface layer.** Validate inputs and outputs, convert errors into explicit result types, and keep unsafe operations behind a narrow boundary.
3. **Foreign implementation layer.** Implement the performance-critical or platform-specific operation in C or another supported language.

For example, a cryptographic hash wrapper should not expose arbitrary raw pointers to application code. It should accept a Lean `ByteArray`, call a narrowly scoped foreign function, and return a Lean `ByteArray` or a typed error. The pure specification can describe expected behavior, while test vectors and, where feasible, a verified implementation provide assurance about the foreign code.

The boundary should be small enough that a reviewer can audit memory ownership, buffer lengths, integer conversions, error propagation, and platform assumptions.

## 29.9 Exercises

1. Explain why `IO.println "hello"` has type `IO Unit` rather than `Unit`.
2. Refactor a program so that parsing and validation are pure, while file reading and writing remain in `IO`.
3. Design an `EIO` error type for a parser. Compare it with returning `Option` or `Except`.
4. Sketch an FFI wrapper for a C function that computes a checksum. List the ABI, memory ownership, and error-handling facts you must verify before implementing it.
5. Explain how a faulty `@[implemented_by]` implementation can break a program's results without necessarily making the kernel accept a false theorem.
6. Identify which parts of a foreign library wrapper belong in the trusted computing base for a particular deployment goal.

## Further reading

- [Lean Reference: Foreign Function Interface](https://lean-lang.org/doc/reference/latest/Run-Time-Code/Foreign-Function-Interface/)
- [Lean Reference: Recursive Definitions and Unsafe Definitions](https://lean-lang.org/doc/reference/latest/Definitions/Recursive-Definitions/)
- [Lean Reference: Tasks and Threads](https://lean-lang.org/doc/reference/latest/IO/Tasks-and-Threads/)
- [Lean 4 FFI examples](https://github.com/leanprover/lean4/tree/v4.37.1/src/lake/examples/ffi)
- [Lean 4 reverse FFI examples](https://github.com/leanprover/lean4/tree/v4.37.1/src/lake/examples/reverse-ffi)
- [Lean runtime headers](https://github.com/leanprover/lean4/tree/v4.37.1/src/include/lean)
