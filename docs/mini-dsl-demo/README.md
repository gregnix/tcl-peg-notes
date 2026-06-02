# Mini-DSL-Demo (PEG + Tcl)

Kleines Beispielprojekt zum Handbuch `../HANDBUCH-PEG-TCL-TK.md`, Kapitel 14.

## Aufbau

```text
grammar/mini.peg       Grammatik (Quelle)
tools/regen-parser.tcl Generator (pt::pgen)
mini/parser-1.0.tm     generierter Parser
mini/eval-1.0.tcl      AST → Zeilenfilter
run-demo.tcl           Konsolen-Demo
demo-tk.tcl            Tk-Demo
```

## Start

```bash
cd docs/mini-dsl-demo
tclsh tools/regen-parser.tcl
tclsh run-demo.tcl
wish demo-tk.tcl
```

## Beispiel-Query

```text
name = "bob" AND qty > 2
status != "closed" OR prio >= 3
```
