# Understanding Lean 4

The book source is in [docs/](docs/index.md). The Lean example projects remain in
[examples/](examples/README.md).

## Local preview

Install [uv](https://docs.astral.sh/uv/), then run these commands from the repository root:

```powershell
uv sync
uv run mkdocs serve
```

Open <http://127.0.0.1:8000>. MkDocs Material and MathJax render the book, including its
display and inline TeX formulas.

## GitHub Pages

The workflow in `.github/workflows/pages.yml` builds the site and deploys it to GitHub Pages
when changes are pushed to `main`. Enable GitHub Pages with **GitHub Actions** as the build
source in the repository settings.
