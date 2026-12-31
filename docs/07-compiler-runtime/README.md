# Part VII — Compiler and runtime

This part follows executable declarations beyond the kernel. The compiler translates executable definitions into an execution-oriented intermediate representation, optimizes it, and emits native code. The runtime supplies representations for Lean values, memory management, primitive operations, concurrency, and interoperability with foreign code.

The key separation is between **logical validity** and **runtime behavior**. The kernel checks declarations in Lean's core theory; it does not verify that a C function obeys its advertised contract, that a task terminates, or that a program manages an operating-system resource correctly.

## Chapters

- [27. From declarations to executable code](compiler-runtime.md) — the compiler pipeline and the distinction between kernel reduction and execution.
- [28. Erasure, representation, memory, and concurrency](runtime-details.md) — proof erasure, boxed and unboxed values, reference counting, uniqueness, IR inspection, tasks, and cancellation.
- [29. FFI and effects](ffi-effects.md) — `IO`, typed errors, resource lifetimes, the C ABI, `@[extern]`, `@[export]`, unsafe code, and runtime replacements.

## Reading strategy

Read Chapter 27 first for the high-level pipeline. Chapter 28 explains how source-level values become runtime objects. Chapter 29 then treats the effect and foreign-code boundaries. For a practical path, complete the [compiler and runtime laboratory](../10-laboratories/compiler-lab.md).

Implementation details such as object layout, calling conventions, IR constructors, and runtime helper names are version-sensitive. The book pins Lean 4.37.1; verify low-level claims against that source tree rather than treating the latest online reference as a frozen ABI.
