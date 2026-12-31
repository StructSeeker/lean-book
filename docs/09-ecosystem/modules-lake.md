# 35. Modules, Lake, and reproducible builds

Lean projects are not merely collections of source files passed independently to an interpreter. They form module graphs, are elaborated in environments that depend on imported modules, and are built into artifacts consumed by later compiler and editor stages. Lake is the build system and package manager that coordinates this process.

The central model is a dependency graph of build targets. A module is not just a filename: it has imports, configuration, generated artifacts, and potentially several build products. Lake makes these relationships explicit and incrementally builds the requested outputs.

## 35.1 Modules and namespaces are different structures

A Lean **module** is a compilation unit identified by its module name and source path. An `import` makes declarations and environment extensions from another module available. A **namespace** is a naming mechanism inside the environment. Namespaces do not define compilation boundaries, and a module need not correspond one-to-one with a namespace.

For example:

```lean
-- Geometry/Basic.lean
namespace Geometry

def midpoint (a b : Nat) : Nat := (a + b) / 2

end Geometry
```

```lean
-- Geometry/Examples.lean
import Geometry.Basic

#check Geometry.midpoint
```

The module name follows the source path under the configured source root. The namespace affects declaration names, not the build graph.

## 35.2 Imports and the environment

Elaborating a module requires the environments of its imports. An import is therefore both a source-level dependency and a build dependency. If `A` imports `B`, then the artifacts required to elaborate `A` depend on the corresponding artifacts for `B`.

The dependency graph is generally a directed acyclic graph. Cyclic module imports are not a mechanism for mutually recursive declarations; put mutually dependent declarations in one module or refactor the shared interface into a lower-level module.

A module's public interface is not limited to theorem names. It may include notation, syntax extensions, attributes, environment extensions, compiler declarations, and other imported state. This is why metaprogramming extensions must be designed with serialization and import behavior in mind.

## 35.3 What Lake manages

Lake provides:

- package and workspace configuration;
- package dependencies and version/revision selection;
- Lean libraries and executable targets;
- module-level build targets;
- incremental dependency tracking;
- configurable build facets;
- custom build scripts and targets.

A package normally has a `lakefile.lean` or `lakefile.toml` at its root. Lake configuration written in Lean is itself elaborated and compiled; it is not an inert declarative file. This makes it expressive, but also means configuration is executable code and should be treated accordingly.

A minimal Lean library package can look like:

```lean
import Lake
open Lake DSL

package «MyProject» where
  -- package configuration

lean_lib MyProject where
  -- library configuration
```

The exact project template and configuration options evolve. Generate a project with the `lake new` command from the pinned toolchain, then consult the matching Lake reference rather than copying configuration from an unrelated release.

## 35.4 Packages, libraries, executables, and modules

These are distinct build concepts:

- A **package** is a unit of configuration and dependency management.
- A **Lean library** groups modules intended to be imported by other modules.
- An **executable** has a program entry point and is linked into a runnable artifact.
- A **module** is a source compilation unit and can be built directly.

A package may define multiple libraries and executables. A workspace may contain multiple packages, including local path dependencies.

## 35.5 Build graph and facets

Lake describes builds through targets and facets. A target identifies *what* is being built; a facet identifies *which artifact or stage* is requested.

For modules, useful facets include:

| Facet | Typical artifact | Purpose |
|---|---|---|
| `olean` | `.olean` | Serialized environment/declarations for importing modules |
| `ilean` | `.ilean` | Editor-oriented metadata |
| `c` | generated C source | Native code-generation intermediate output |
| `bc` | LLVM bitcode, where configured | Lower-level compilation output |
| `o` | object file | Native linking input |
| `dynlib` | shared library | Dynamically loadable native code |

Library facets can aggregate module artifacts and produce static or shared libraries. The exact available facets depend on target kind and toolchain configuration.

A bare `lake build` builds the package's default targets. More specific targets can be requested, for example:

```sh
lake build
lake build MyProject
lake build MyProject.Basic
lake build MyProject.Basic:olean
```

Target spelling and facet availability should be checked with the Lake version shipped with the selected Lean toolchain. Lake's reference documents the target grammar and built-in facets.

## 35.6 Incremental builds and traces

An incremental build system must decide whether an artifact is up to date. Lake records build traces derived from relevant inputs, such as source files, imports, configuration, toolchain, and dependency artifacts. If the trace changes, the affected target is rebuilt.

This is more sophisticated than checking timestamps alone. A correct build graph must account for configuration and transitive dependencies. Custom facets should declare their dependencies accurately; an undeclared input can make an incremental build incorrectly reuse stale output.

The dependency graph also explains why a small source edit may trigger a larger rebuild: changing a module's exported environment can invalidate every downstream module that imports it.

## 35.7 Reproducibility and dependency pinning

A reproducible Lean project should record at least:

1. the Lean toolchain version, commonly in `lean-toolchain`;
2. package dependencies and revisions, commonly in `lake-manifest.json`;
3. the project configuration and source tree;
4. relevant native compiler and system-library requirements;
5. commands used to build and test the project.

A typical workflow is:

```sh
lake update
lake build
lake test
```

`lake update` resolves or updates dependencies and may change the manifest. It should not be run casually in a reproducibility-sensitive CI job. Commit the manifest and build from the committed dependency resolution. Use controlled update workflows to review version changes.

Pinning Lean alone is not sufficient if dependencies float to arbitrary revisions. Conversely, a locked manifest does not make a native build bit-for-bit reproducible across different operating systems, C compilers, linkers, or system libraries. Distinguish **dependency reproducibility**, **build reproducibility**, and **binary reproducibility**.

## 35.8 Package caches and precompiled artifacts

Mathlib and other large packages may distribute precompiled artifacts to avoid rebuilding extensive dependency graphs. Such caches improve developer experience, but they introduce provenance and trust questions: which source revision produced the artifact, which toolchain was used, and whether the artifact matches the declared dependency revision?

A cache is a performance mechanism, not a proof that the cached library has the intended semantics. The normal import and kernel validation model still applies, with the additional assumption that the serialized artifact and its producer are handled safely.

## 35.9 Configuration as code and the supply-chain boundary

Lean-based Lake configuration is executable Lean code. Build scripts can invoke external processes and interact with the filesystem. Package dependencies may also contain elaborators, macros, tactics, and commands that execute during compilation.

Therefore, importing a package is not equivalent to consuming a passive data file. A project that builds untrusted dependencies executes code from those dependencies during elaboration or build configuration. Use dependency review, sandboxing where appropriate, and CI isolation for untrusted contributions.

## 35.10 A disciplined project layout

A practical layout is:

```text
MyProject/
├── MyProject.lean
├── MyProject/
│   ├── Basic.lean
│   ├── Algebra.lean
│   └── Examples.lean
├── Main.lean
├── lakefile.lean
├── lake-manifest.json
└── lean-toolchain
```

Keep foundational interfaces in modules with few dependencies. Avoid importing a large umbrella module into every file when narrower imports suffice. Separate executable entry points from reusable library modules.

## 35.11 Exercises

1. Create a two-module project and inspect the generated `.olean` and `.ilean` files.
2. Add a third module that imports the first two. Change one declaration in a dependency and observe which modules Lake rebuilds.
3. Compare a package dependency pinned by a manifest with an intentionally updated dependency.
4. Add a library and an executable to one package. Explain why the library and executable have different build targets.
5. Construct a custom build input that is not declared as a dependency. Explain how this can invalidate incremental-build correctness.
6. Explain why a pinned `lean-toolchain` does not alone guarantee bit-for-bit identical binaries.

## Further reading

- [Lean Reference: Lake](https://lean-lang.org/doc/reference/latest/Build-Tools-and-Distribution/Lake/)
- [Lake source and documentation at Lean 4.37.1](https://github.com/leanprover/lean4/tree/v4.37.1/src/lake)
- [Lean 4 project setup](https://lean-lang.org/lean4/doc/)
