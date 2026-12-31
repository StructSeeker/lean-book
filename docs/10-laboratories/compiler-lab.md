# Compiler and runtime experiments

These experiments are designed to turn the models in [Chapter 27](../07-compiler-runtime/compiler-runtime.md), [Chapter 28](../07-compiler-runtime/runtime-details.md), and [Chapter 29](../07-compiler-runtime/ffi-effects.md) into observations. They are diagnostic exercises, not benchmarks with predetermined performance outcomes.

> **Toolchain:** Lean 4.37.1. The examples below have not been compiled in the authoring environment. Check exact command availability and output against the pinned installation before treating a transcript as reproducible evidence.

## Lab 1 — Kernel reduction versus executable evaluation

Create `EvalLab.lean`:

```lean
def sumTo : Nat → Nat
  | 0 => 0
  | n + 1 => (n + 1) + sumTo n

#reduce sumTo 10
#eval sumTo 10
```

Questions:

1. What does each command compute?
2. Which command uses kernel reduction, and which invokes executable evaluation?
3. Why should the displayed result not be confused with a theorem stating that the result is correct?

Extend the experiment with a larger input. Record the point at which kernel reduction becomes inconvenient compared with compiled evaluation. Do not interpret a timeout as evidence that the function is mathematically undefined.

## Lab 2 — Inspect compiler IR

Use the compiler IR tracing option around a small function:

```lean
def appendOne (xs : Array Nat) (x : Nat) : Array Nat :=
  xs.push x

set_option trace.compiler.ir.result true in
#eval appendOne #[1, 2, 3] 4
```

Inspect the output and identify, where visible:

- the function's parameters and result;
- constructor or primitive operations;
- allocation and projection operations;
- reference-count operations;
- any inlining or specialization effects.

Repeat with a helper function called from `appendOne`. Compare the IR with and without an inlining annotation only if the pinned version's documentation supports the annotation you use.

**Interpretation:** IR traces expose implementation decisions. They are not a stable ABI, and an optimization pass may move or eliminate operations. Explain what the trace suggests, not what every future Lean compiler must do.

## Lab 3 — Functional update and uniqueness

Compare two source-level styles:

```lean
def pushLoop (xs : Array Nat) (n : Nat) : Array Nat := Id.run do
  let mut out := xs
  for i in [:n] do
    out := out.push i
  return out

def pushRecursive (xs : Array Nat) : Nat → Array Nat
  | 0 => xs
  | n + 1 => pushRecursive (xs.push n) n
```

1. Check the types and equations.
2. Benchmark both only after compiling with the same settings and using sufficiently large inputs.
3. Inspect IR if you want to understand reference-count and mutation behavior.
4. Explain why source-level persistence does not imply that each `push` copies the entire array.

Do not conclude that one style is universally faster from one microbenchmark. Input size, compiler optimization, allocation, and call structure all matter.

## Lab 4 — Sequential versus concurrent work

Start with two independent pure computations:

```lean
def work (n : Nat) : Nat := Id.run do
  let mut acc := 0
  for i in [:n] do
    acc := acc + i
  return acc
```

Create a sequential `IO` program that computes `work n` twice, then a task-based version using the documented task APIs in the pinned Lean release.

Record:

- task creation overhead;
- sequential execution time;
- concurrent execution time;
- the number of available logical processors;
- the effect of setting `LEAN_NUM_THREADS` before starting Lean.

Use a workload large enough to amortize scheduling overhead. A small pure computation may run slower when parallelized.

## Lab 5 — Cancellation and effects

Write a task that performs a visible action, waits or computes for a while, and checks for cancellation. Start it, cancel it, and observe which actions occurred.

Questions:

1. Does cancellation undo effects that already happened?
2. Which task constructors automatically observe cancellation?
3. Which effectful tasks need explicit cancellation checks?
4. How should a program release a resource if cancellation occurs?

Consult [Tasks and Threads](https://lean-lang.org/doc/reference/latest/IO/Tasks-and-Threads/) for the release-specific contract.

## Lab 6 — Separate pure logic from I/O

Implement a small line-oriented program in two stages:

```lean
def normalize (s : String) : String := s.trimAscii.toString

def main : IO Unit := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  let line ← stdin.getLine
  stdout.putStrLn (normalize line)
```

Test `normalize` independently from the terminal interaction. Then add explicit parsing errors using `Except` or `EIO`.

The goal is to identify the smallest effectful boundary, not to wrap every pure helper in `IO`.

## Lab 7 — FFI audit checklist

Before writing any C code, inspect the official examples in the pinned Lean repository. For a hypothetical C function that accepts a byte buffer and returns a digest, answer:

- What Lean type represents the input buffer?
- How is its length represented and checked?
- What exact ABI signature does the generated wrapper expect?
- Who owns the input and output objects?
- Which API increments and decrements references?
- How are errors returned?
- What happens if C code retains a pointer after the Lean object is released?
- Which operations must be marked unsafe or kept behind a narrow wrapper?

Only after answering these questions should you implement the binding. A guessed signature is not a safe experiment.

## Lab report template

For each experiment, record:

1. Lean and Mathlib versions, if applicable;
2. operating system and architecture;
3. build configuration and relevant environment variables;
4. source code and exact command;
5. observed output or benchmark data;
6. interpretation, separating observation from inference;
7. any implementation details that may change across releases.
