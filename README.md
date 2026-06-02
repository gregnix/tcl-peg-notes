# tcl-peg-notes — design notes & handbooks

Documentation companion to the OpenFormula / ODF tooling family. The **code**
lives in three separate repositories; this repository contains **documentation
only** — design notes plus reusable, project-neutral handbooks.

## The code repos

| Repo | What it is |
|------|------------|
| [`odf`](../odf) | Native OpenDocument library for Tcl (read/write ODT/ODS/ODG …). |
| [`ofcalc`](../ofcalc) | OpenFormula calculation engine (791 functions, recalc, ODF adapter). |
| [`refcorpus`](../refcorpus) | Shared LibreOffice reference corpus + interop checks. |

## What's in this repo

```text
peg/                          PEG + tcllib Parser Tools — standalone doc series
docs/HANDBUCH-PEG-TCL-TK.md   Handbook: PEG in Tcl/Tk
docs/HANDBUCH-UNO-LIBREOFFICE.md  Handbook: UNO / LibreOffice automation
docs/mini-dsl-demo/           Small runnable PEG mini-DSL example (parser + Tk demo)
```

- **`peg/`** is a self-contained, project-neutral series on Parsing Expression
  Grammars and tcllib `pt::*` (grammar patterns, parse-tree → AST, `pt::pgen`).
  See [`peg/index.md`](peg/index.md).
- **`docs/mini-dsl-demo/`** is a complete worked example for the PEG/Tcl-Tk
  handbook (grammar → generated parser → AST → console/Tk demo). Quick check:

  ```sh
  cd docs/mini-dsl-demo && tclsh test-parse.tcl
  ```

## Note on language

The handbooks and the PEG series are written in **German**. The READMEs of the
three code repos are English; if it helps, the handbooks here can be translated
on request.

## License

MIT — see [`LICENSE`](LICENSE).
