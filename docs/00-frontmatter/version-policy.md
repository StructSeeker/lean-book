# Version and compatibility policy

## Baseline

Edition 0.1 uses **Lean 4.37.1**, released December 17, 2026, as its stable baseline. The matching Mathlib release is **mathlib4 `v4.37.1`**. The corresponding pins are:

```text
# lean-toolchain
leanprover/lean4:v4.37.1
```

For a Mathlib project, use the matching Mathlib release in `lakefile.lean` or `lakefile.toml` and commit the generated `lake-manifest.json`. An illustrative Lake dependency is:

```toml
[[require]]
name = "mathlib"
git = "https://github.com/leanprover-community/mathlib4.git"
rev = "v4.37.1"
```

The exact project syntax should be checked against the Lake version shipped with the pinned toolchain. The manifest is the reproducible dependency lock; a branch name such as `master` is not a reproducible version pin.

## Stable versus release candidate

At the time this edition was prepared, Lean 4.38.0-rc2 was available as a release candidate, while 4.37.1 was the latest stable release. The online reference's `/latest/` pages may track a release candidate. When a claim is version-sensitive, consult the release notes and inspect the source at the matching tag.

## Version labels

- **Baseline:** confirmed for Lean 4.37.1 unless otherwise stated.
- **Later release:** behavior introduced after the baseline.
- **RC observation:** present in a release candidate and not assumed to be part of the baseline.
- **Implementation detail:** source-level description that may change without a user-visible compatibility promise.

## Updating the book

A version update is not just a search-and-replace of `4.37.1`. It requires:

1. updating the toolchain and Mathlib pins together;
2. building every example;
3. checking release notes for language and elaborator changes;
4. rechecking API names and source paths;
5. auditing claims about kernel behavior, opacity, compiler output, and tactics;
6. recording incompatible changes in the version-history appendix.

## Sources

- [Lean release notes](https://lean-lang.org/doc/reference/latest/releases/)
- [Lean 4.37.1 release notes](https://lean-lang.org/doc/reference/latest/releases/v4.37.1/)
- [Mathlib4 releases](https://github.com/leanprover-community/mathlib4/releases)
