# Handbuch: PEG mit Tcl und Tcl/Tk

**Stand:** Mai 2026 (Teil II: Kap. 15–20; ofcalc **791** Namen, refcorpus, LO-Gap 100 %)  
**Zielgruppe:** Tcl-Entwickler, die mit **Parsing Expression Grammars (PEG)** arbeiten wollen — insbesondere über **tcllib Parser Tools** (`pt::*`) und optional in **Tk**-Anwendungen.

**Unabhängigkeit:** Dieses Handbuch ist **eigenständig** und verweist nicht auf
die Artikelreihe `peg/`. Themen, die auch dort vorkommen können, sind
hier vollständig enthalten — ohne Querverweise dorthin.

**Lokale Referenzkopie:** ein tcllib-Checkout (vollständige tcllib-Quellen inkl. Manpages als Markdown unter `embedded/md/tcllib/files/modules/pt/`).

**Projektbeispiel in diesem Workspace:** `ofcalc/` (OpenFormula-Parser aus `grammar/of.peg`).

---

## Inhaltsverzeichnis

1. [Was ist PEG?](#1-was-ist-peg)
2. [Warum Tcl und tcllib?](#2-warum-tcl-und-tcllib)
3. [Zwei Welten in tcllib](#3-zwei-welten-in-tcllib)
4. [Architektur der Parser Tools](#4-architektur-der-parser-tools)
5. [Die PEG-Dateisyntax (.peg)](#5-die-peg-dateisyntax-peg)
6. [Vom Grammatiktext zum Parser](#6-vom-grammatiktext-zum-parser)
7. [AST verstehen und weiterverarbeiten](#7-ast-verstehen-und-weiterverarbeiten)
8. [Praxis: Taschenrechner (tcllib-Beispiel)](#8-praxis-taschenrechner-tcllib-beispiel)
9. [Praxis: OpenFormula (ofcalc)](#9-praxis-openformula-ofcalc)
10. [PEG in Tk-Anwendungen](#10-peg-in-tk-anwendungen)
11. [Modul-Landkarte tcllib](#11-modul-landkarte-tcllib)
12. [Fallstricke und Tipps](#12-fallstricke-und-tipps)
13. [Weiterlesen](#13-weiterlesen)

**Anhang A — Einstieg**

- [Schritt-für-Schritt: Mini-DSL-Demo](#anhang-a-schritt-für-schritt-mini-dsl-demo)

**Teil II — Vertiefung (ofcalc / Engine)**

15. [AST-Design: Knoten für Evaluatoren](#15-ast-design-knoten-für-evaluatoren)
16. [Packrat: Memoization und Linearzeit](#16-packrat-memoization-und-linearzeit)
17. [PEG vs Pratt-Parser](#17-peg-vs-pratt-parser)
18. [AST-Normalisierung](#18-ast-normalisierung)
19. [Parserfehler verständlich machen](#19-parserfehler-verständlich-machen)
20. [OpenFormula End-to-End](#20-openformula-end-to-end)

---

## 1. Was ist PEG?

Eine **Parsing Expression Grammar** beschreibt, wie Eingabetext in Baumstrukturen zerlegt wird — ähnlich wie eine **kontextfreie Grammatik (CFG)**, aber mit einer anderen Semantik bei **Alternativen**.

| Aspekt | CFG (klassisch) | PEG |
|--------|-----------------|-----|
| Alternative | Ungeordnet (`A \| B`) | **Priorisiert**: erst `A` versuchen, nur bei Fehlschlag `B` |
| Parser-Typ | oft LL/LR mit Lookahead | **Packrat**: rekursiver Abstieg + Memoization |
| Mehrdeutigkeit | explizit auflösen | durch **Reihenfolge** der Alternativen festgelegt |
| Linkrekursion | erlaubt (mit LR) | **problematisch** — Endlosschleife beim Abstieg |

**Packrat (Kurzfassung):** PEG-Parser mit Backtracking können exponentiell werden. **Packrat-Parser** merken sich pro Position und Nichtterminal, ob ein Parse-Versuch gelungen ist — damit bleibt die Laufzeit **linear**, Speicher steigt (Zeit gegen Raum). tcllib `pt::rde` arbeitet so. Ausführlich: [Kapitel 16](#16-packrat-memoization-und-linearzeit).

**Typischer Datenfluss:**

```text
Eingabe-String  →  PEG-Parser  →  AST (Abstract Syntax Tree)  →  Semantik (Evaluator, Compiler, …)
```

PEG eignet sich gut für:

- **DSL**s und Mini-Sprachen (Konfiguration, Formeln, Abfragen)
- **strukturierte Texte** mit klarer Syntax
- **Prototypen**, die später wachsen (Grammatik bleibt lesbare `.peg`-Datei)

PEG ersetzt **nicht** automatisch eine vollständige Sprachimplementierung: Lexer-Details, Fehlermeldungen, Semantik und Laufzeitmodell baut man darüber.

---

## 2. Warum Tcl und tcllib?

**Vorteile** für Tcl-Projekte:

- Alles bleibt in **Tcl 8.6+** (kein externer yacc/bison/flex-Zwang).
- Grammatik als **Textdatei** (`.peg`) — versionierbar, reviewbar.
- **Generator** `pt::pgen` erzeugt einen **TclOO-** oder **snit-**Parser.
- **AST-Hilfen** (`pt::ast`) zum Durchlaufen und Transformieren.

**Voraussetzungen:**

```tcl
package require Tcl 8.6
package require pt::pgen    ;# Parser Tools, Teil von tcllib
package require pt::rde::oo ;# wird vom generierten OO-Parser mitgeladen
```

Installation: System-`tcllib` oder lokaler Pfad (z. B. `your tcllib modules directory` in `auto_path`).

---

## 3. Zwei Welten in tcllib

In tcllib gibt es **zwei verwandte, aber getrennte** PEG-Ökosysteme:

### A) Parser Tools (`pt::*`) — **empfohlen für neue Projekte**

- Moderne Pipeline: `.peg` → `pt::pgen` → generierter Parser → AST
- Umfangreiche Dokumentation, CLI-Tool `pt`
- Basis für **ofcalc** in diesem Workspace

**Einstieg:** `pt_introduction`, `pt_peg_language`, `pt_pgen`

### B) `grammar::peg` + `grammar::peg::interp` — **älterer Stack**

- Grammatik in einem **Container-Objekt** (`grammar::peg`)
- **Interpreter** führt die Grammatik direkt aus (nicht vorkompiliert)
- Virtual Machine: `grammar::mengine`

**Wann sinnvoll:** Experimente, dynamisch zur Laufzeit geänderte Grammatiken, Legacy-Code.

**Einstieg:** `grammar::peg`, `grammar::peg::interp`

| Kriterium | `pt::pgen` | `grammar::peg::interp` |
|-----------|------------|-------------------------|
| Performance | höher (generierter Code) | langsamer (Interpretation) |
| Workflow | `.peg` + Regenerieren | Tcl-API Container |
| Tk-Integration | gleich (beide liefern AST/Match) | gleich |

Für **Engine/Formel/DSL**-Arbeit: **`pt::pgen`**.

---

## 4. Architektur der Parser Tools

Grober Aufbau (siehe `pt_introduction`):

```text
┌─────────────────────────────────────────┐
│  Anwendung: pt (CLI), regen-parser.tcl  │
│  User:     pt::pgen                     │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│  Core: Import/Export/Storage/Execution  │
│  pt::peg::from::peg, pt::peg::to::*      │
│  pt::rde (Runtime-Engine)               │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│  Support: pt::ast, pt::pe, …             │
└─────────────────────────────────────────┘
```

**Wichtige Bausteine:**

| Paket | Aufgabe |
|-------|---------|
| `pt::peg::from::peg` | `.peg`-Text einlesen |
| `pt::peg::container` | Grammatik speichern/manipulieren |
| `pt::pgen` | Parser **generieren** |
| `pt::rde` / `pt::rde::oo` | Ausführung (packrat) |
| `pt::ast` | AST prüfen, drucken, bottom-up traversieren |

---

## 5. Die PEG-Dateisyntax (.peg)

### Grundgerüst

```peg
PEG meine_grammatik (StartRegel)
    StartRegel  <-  ... ;
    AndereRegel <-  ... ;
END;
```

- **`PEG Name (Start)`** — Name der Grammatik und Start-Nichtterminal
- Regeln: `Name <- Ausdruck ;` (Semikolon **beendet** jede Regel)
- **`END;`** am Schluss

### Operatoren (Priorität: stark → schwach)

| Syntax | Bedeutung |
|--------|-----------|
| `e1 e2` | Sequenz: zuerst `e1`, dann `e2` |
| `e1 / e2` | Alternative: `e1`, sonst `e2` |
| `&e` | Lookahead: muss parsen (ohne zu konsumieren) |
| `!e` | Negativer Lookahead: darf nicht parsen |
| `e?` | 0 oder 1 Mal |
| `e*` | 0 oder mehr |
| `e+` | 1 oder mehr |
| `(e)` | Klammern |

**Wichtig:** Es gibt **kein** explizites Konkatenationszeichen — Nebeneinanderstehen = Sequenz.

### Atomare Ausdrücke

1. **Nichtterminale** (Regelnamen): `Expression`
2. **String-Literale:** `'+'` / `"hello"`
3. **Zeichenklassen:** `[0-9]`, vordefiniert `<alpha>`, `<digit>`, `<space>`, `.` (beliebiges Zeichen außer EOF)

### Whitespace und Kommentare

- Unicode-Leerzeichen (`<space>`) zwischen Tokens erlaubt
- Kommentar: `#` bis Zeilenende

### Semantische Modi (AST-Form)

Vor dem Regelnamen optional:

| Modus | AST |
|-------|-----|
| *(keins)* | `value` — Knoten mit Kindern aus der rechten Seite |
| `leaf:` | Ein Blattknoten, Kinder verworfen |
| `void:` | Kein Knoten, Kinder verworfen |

**Beispiel** (Operatoren als Blätter behalten):

```peg
leaf: AddOp  <- '+' / '-' ;
```

So erscheint `+` im AST als eigener Knoten — wichtig für Evaluatoren.

### Operator-Präzedenz: Kaskade

Statt eines einzigen `Expression`-Ausdrucks mit vielen Operatoren schreibt man **Schichten** (niedrigste Präzedenz oben):

```peg
Expression <- Term (AddOp Term)* ;
Term       <- Factor (MulOp Factor)* ;
Factor     <- '(' Expression ')' / Number ;
```

Das ist das gleiche Muster wie in `ofcalc/grammar/of.peg`.

---

## 6. Vom Grammatiktext zum Parser

### Variante A: `pt::pgen` im Skript (wie ofcalc)

```tcl
package require Tcl 8.6
package require pt::pgen

set grammar [read [set fh [open "meine.peg" r]]]
close $fh

set code [pt::pgen peg $grammar oo \
    -class ::mein::Parser \
    -package mein::parser \
    -version 1.0]

set fh [open "mein/parser-1.0.tm" w]
puts $fh $code
close $fh
```

**Ergebnisformate** (`resultformat`):

| Format | Ausgabe |
|--------|---------|
| `oo` | TclOO-Klasse (ofcalc) |
| `snit` | snit-Typ (tcllib-Rechner-Beispiel) |
| `peg`, `json`, `container` | Grammatik-Daten, nicht ausführbarer Parser |
| `critcl` | C-Erweiterung (fortgeschritten) |

**Backend-Optionen:** Die Flags nach `pt::pgen peg $grammar …` hängen vom Ziel-Backend ab — nicht alle Kombinationen gelten für jedes Format. Typisch: **`oo`** mit `-class`, `-package`, `-version` (ofcalc, Anhang A); **`snit`** mit `-class`, `-file`, `-name` (tcllib-Rechner, Kap. 8).

### Variante B: CLI `pt`

```bash
pt generate peg meine.peg snit -class meine -file meine.tcl
```

Details: Manpage `apps/pt` in tcllib.

### Parser benutzen

Generierte TclOO-Klasse (Schema):

```tcl
package require mein::parser

set p [mein::Parser new]
set ast [$p parse -string "1+2*3"]
$p destroy
# → AST weiterverarbeiten
```

Kanal statt String:

```tcl
set ast [$p parse $channel]
```

---

## 7. AST verstehen und weiterverarbeiten

### AST-Format (vereinfacht)

Baum als **verschachtelte Tcl-Liste** — Knoten:

```text
{Nonterminal startIndex endIndex child1 child2 ...}
```

Beispiel tcllib-Rechner (`120+5`):

```tcl
{Expression 0 4
    {Term 0 2
        {Factor 0 2
            {Number 0 0}
            {Number 1 1}
            {Number 2 2}
        }
    }
    {AddOp 3 3}
    {Term 4 4
        {Factor 4 4
            {Number 4 4}
        }
    }
}
```

Indizes beziehen sich auf die **Eingabezeichenkette**.

### `pt::ast` nutzen

```tcl
package require pt::ast

# Struktur prüfen
pt::ast verify $ast

# Lesbare Ausgabe
puts [pt::ast print $ast]

# Bottom-up: jeden Knoten von Blättern nach oben
proc visit {ast} {
    pt::ast bottomup my::onNode $ast
}
proc my::onNode {ast} {
    lassign $ast name start end
    # Semantik: Wert berechnen, transformieren, …
}
```

**Muster für Evaluator:**

1. `bottomup` oder eigener Rekursionsabstieg
2. Blattknoten (`Number`, `AddOp`) → Werte/Lexeme
3. Innere Knoten (`Expression`, `Term`) → aus Kindern Ergebnis bilden

→ Für **kanonische** AST-Knoten (BinaryOp, FunCall, …) und Normalisierung: [Kapitel 15](#15-ast-design-knoten-für-evaluatoren), [18](#18-ast-normalisierung).

---

## 8. Praxis: Taschenrechner (tcllib-Beispiel)

Minimale Grammatik (`calculator.peg` aus `pt_pgen`):

```peg
PEG calculator (Expression)
    Digit      <- '0'/'1'/'2'/'3'/'4'/'5'/'6'/'7'/'8'/'9' ;
    Sign       <- '-' / '+' ;
    Number     <- Sign? Digit+ ;
    Expression <- Term (AddOp Term)* ;
    MulOp      <- '*' / '/' ;
    Term       <- Factor (MulOp Factor)* ;
    AddOp      <- '+' / '-' ;
    Factor     <- '(' Expression ')' / Number ;
END;
```

Generieren (snit):

```tcl
set code [pt::pgen peg $grammar snit -class calculator -file calculator.peg -name calculator]
```

Weitere Beispielgrammatiken im Workspace:

| Datei | Thema |
|-------|--------|
| `tcllib/examples/page/lemon.peg` | Lemon-Parser-Generator-Syntax |
| `tcllib/examples/page/sql.peg` | SQL-Fragment |

---

## 9. Praxis: OpenFormula (ofcalc)

**Pfad:** `ofcalc/`

```text
grammar/of.peg          ← Quelle (manuell pflegen)
tools/regen-parser.tcl  ← ruft pt::pgen auf
ofcalc/parser-0.1.tm    ← generiert, nicht von Hand ändern
ofcalc/ofcalc-0.1.tm    ← Store + Evaluator
```

Regenerieren:

```bash
cd ofcalc
tclsh tools/regen-parser.tcl
```

Auszug `of.peg` — OpenFormula-ähnlich, ODF-Zellbezüge:

```peg
PEG openformula (Formula)
    Formula   <- WS Eq? WS Expr WS EOF ;
    Expr      <- Compare ;
    Compare   <- Concat WS (CompOp WS Concat WS)* ;
    Primary   <- '(' WS Expr WS ')' / FunCall / Reference / Number / String / Boolean ;
    Reference <- '[' RefCell (':' RefCell)? ']' ;
END;
```

**Trennung der Verantwortung:**

| Schicht | Paket | Aufgabe |
|---------|-------|---------|
| Dokument | `odf` | ODS lesen/schreiben, `table:formula` als String |
| Parse | `ofcalc::parser` | String → AST |
| Semantik | `ofcalc` | AST → Zahl/Fehler, Zellstore (**791** registrierte Namen, Stand 2026-05-30) |
| Tests | `refcorpus` | LO-Referenzdateien, Expected-Daten (Schwesterpaket unter `refcorpus/`) |

Siehe auch `ofcalc/docs/getting-started.md`, `ofcalc/docs/FUNCTIONS.md`,
`refcorpus/README.md`.

→ Vollständiger Durchlauf `=SUM([.A1:.A10])`: [Kapitel 20](#20-openformula-end-to-end).

---

## 10. PEG in Tk-Anwendungen

PEG/Tk sind **nicht gekoppelt** — Tk liefert die UI, der Parser die Struktur. Typische Integrationspunkte:

### Eingabe validieren (Entry, Spinbox)

```tcl
proc validateFormula {widget} {
    set text [$widget get]
    if {$text eq ""} { return 1 }
    if {[catch {myParse $text} err]} {
        $widget configure -background #ffe0e0
        return 0
    }
    $widget configure -background white
    return 1
}

bind .entry <KeyRelease> "+[list validateFormula .entry]"
```

### Mehrzeilig: `text`-Widget

- Parsing bei **FocusOut**, **Return** (mit Shift für neue Zeile), oder debounced `<KeyRelease>`
- Fehlerposition: AST-Indizes `start`/`end` → `text tag add error $start $end`

### Live-Vorschau (Label, Treeview)

```tcl
proc onFormulaChange {} {
    set src [.txt get 1.0 end-1c]
    if {[catch {set ast [formulaParser parse -string $src]} err]} {
        .status configure -text "Syntax: $err"
        return
    }
    .status configure -text "OK"
    .preview configure -text [formatResult [evaluateAst $ast]]
}
```

### Performance in der GUI

- **Nicht** bei jedem Tastendruck große Grammatiken parsen — Debounce (z. B. `after 300`) oder Parse nur bei Commit
- Generierter Parser (`pt::pgen`) bevorzugen, nicht Interpreter, bei häufigen Aufrufen
- Lange Eingaben: Kanal/`parse` mit Begrenzung oder Timeout in der App-Schicht

### Tk-spezifische Parser-Anwendungen

| Anwendung | PEG-Rolle |
|-----------|-----------|
| Formeleditor (ODS) | OpenFormula-Syntax prüfen |
| Such-/Filter-Syntax | Mini-DSL für Spaltenfilter |
| Konfigurationsdialog | strukturierte Regeln statt freies Tcl-`eval` |
| Syntax-Hervorhebung | AST → Tags im `text`-Widget (eigene Schicht) |

**Sicherheit:** Parse-Ergebnis nie direkt mit `eval` ausführen — immer **Evaluator** über AST-Knotentypen.

---

## 11. Modul-Landkarte tcllib

### Parser Tools (`modules/pt/`) — Auswahl

| Modul (Manpage-Slug) | Tcl-Paket | Kurzbeschreibung |
|-------|-----------|------------------|
| `pt_introduction` | — | Gesamtüberblick |
| `pt_peg_introduction` | — | Theorie PEG vs CFG |
| `pt_peg_language` | — | **Tutorial** `.peg`-Syntax |
| `pt_pgen` | `pt::pgen` | **Parser-Generator** |
| `pt_parse_peg` | `pt::parse::peg` | PEG-Text parsen |
| `pt_ast` | `pt::ast` | AST-Hilfen |
| `pt_peg_container` | `pt::peg::container` | Grammatik-Speicher |
| `pt_peg_from_peg` / `pt_peg_to_peg` | `pt::peg::from::peg` / `to::peg` | Import/Export `.peg` |
| `pt_peg_interp` | `pt::peg::interp` | Interpretation (Core) |
| `pt_rdengine` | `pt::rde` | Runtime-Engine |

Vollständige Liste: `tcllib/embedded/md/toc0.md` → Kategorie **pt**.

### Grammar-PEG (`modules/grammar_peg/`)

| Modul | Kurzbeschreibung |
|-------|------------------|
| `grammar::peg` | Container-API |
| `grammar::peg::interp` | Direkt-Interpreter |

### Page-Modul (`modules/page/`) — PEG für andere Grammatiken

| Modul | Kurzbeschreibung |
|-------|------------------|
| `page_util_peg` | PEG-Transformationen |
| `page_util_norm_peg` | AST-Normalisierung |

Beispiele: `examples/page/*.peg`.

### CLI

| App | Aufruf |
|-----|--------|
| `pt` | `pt generate …` |

---

## 12. Fallstricke und Tipps

### Linkrekursion

```peg
# FALSCH — Endlosschleife beim generierten Parser:
Expr <- Expr '+' Term / Term ;
```

**Lösung:** Präzedenz-Kaskade oder explizite Wiederholung:

```peg
Expr <- Term (AddOp Term)* ;
```

### Alternativen-Reihenfolge

In PEG gewinnt die **erste** passende Alternative. Reservierte Wörter deshalb **vor** allgemeinen Regeln:

```peg
Token <- Keyword / Identifier ;
Keyword <- 'if' / 'then' / 'else' ;
Identifier <- <alpha> (<alnum> / '_')* ;
```

Steht `Identifier` *vor* `Keyword` in `Token`, wird `if` als Identifier gelesen — die Keyword-Regel wird nie erreicht. Innerhalb einer Regel gilt dasselbe: `'if' / <alpha>+` in *einer* Identifier-Regel ist kein Ersatz für eine separate Keyword-Regel.

### Zu großer AST

Viele verschachtelte `value`-Knoten → Evaluator aufwändig.  
**Abhilfe:** `leaf:` für Token, `void:` für reine Gruppierungsregeln.

### Grammatik vs Semantik

PEG entscheidet nur **ob** der Text zur Syntax passt.  
Typen, Scopes, Funktionsauflösung → **eigene Phase** nach dem Parse.

### OpenFormula / ODF

- Namespace `of:` oft **vor** dem Parser abziehen
- Locale (`;` vs `,`) und Referenzsyntax `[.A1]` — in Grammatik und Evaluator trennen
- Volle OpenFormula-Spezifikation ist riesig; schrittweise erweitern (wie ofcalc MVP)

### Wartung

1. Nur `*.peg` bearbeiten  
2. `regen-parser.tcl` / `pt generate` ausführen  
3. Tests (`tcltest`) laufen lassen  
4. Generierte `parser-*.tm` **nicht** hand-editieren  

---

## 13. Weiterlesen

### In diesem Workspace

| Dokument | Inhalt |
|----------|--------|
| `ofcalc/docs/getting-started.md` | ofcalc-Einstieg |
| `ofcalc/README.md` | API-Überblick |
| `tcllib pt_peg_language.md` | Offizielles Syntax-Tutorial |
| `tcllib pt_pgen.md` | Generator-API + Rechner-Flow |

### Extern (Konzepte)

- Bryan Ford: *Parsing Expression Grammars* (PEG-Grundlage)
- Andreas Kupries: tcllib **Parser Tools** (Implementierung und `pt`-Dokumentation)

### Kurz-Checkliste neues Projekt

- [ ] Tcl 8.6+ und tcllib verfügbar  
- [ ] `grammar/mein.peg` mit `PEG … END;`  
- [ ] `tools/regen-parser.tcl` mit `pt::pgen peg … oo`  
- [ ] Tests mit gültigen/ungültigen Eingaben  
- [ ] Evaluator nur über AST, kein `eval` auf Nutzertext  
- [ ] Bei Tk: Parse-Trigger und Debounce festlegen  

**Praxis zuerst:** Wer eine komplette Mini-DSL Schritt für Schritt bauen will, liest als Nächstes [Anhang A](#anhang-a-schritt-für-schritt-mini-dsl-demo), danach Teil II (Kap. 15–20).

---

## Anhang A: Schritt-für-Schritt: Mini-DSL-Demo

Vollständiges, lauffähiges Beispiel im Workspace:

```text
docs/mini-dsl-demo/
```

### Ziel

Eine kleine **Filter-Sprache** für Tabellenzeilen (kein OpenFormula — bewusst einfach):

```text
name = "bob" AND qty > 2
status != "closed" OR prio >= 3
```

Pipeline wie bei `ofcalc`, nur kürzer:

```text
grammar/mini.peg  →  pt::pgen  →  mini/parser-1.0.tm  →  AST  →  mini/eval-1.0.tcl
```

### Schritt 1 — Grammatik schreiben

`grammar/mini.peg` (Auszug):

```peg
PEG minifilter (Query)
    Query    <- OrExpr WS EOF ;
    OrExpr   <- AndExpr (WS OrOp WS AndExpr)* ;
    AndExpr  <- Compare (WS AndOp WS Compare)* ;
    Compare  <- Ident WS CompOp WS Value ;
leaf: OrOp    <- "OR" ;
leaf: AndOp   <- "AND" ;
leaf: CompOp  <- "=" / "!=" / "<=" / ">=" / "<" / ">" ;
    Ident    <- <alpha> (<alnum> / '_')* ;
    Value    <- String / Number ;
    String   <- '"' (!'"' .)* '"' ;
    Number   <- <ddigit>+ ;
void: WS       <- <space>* ;
    EOF      <- !. ;
END;
```

**Wichtig:** `leaf:OrOp` **inline** in einer Sequenz funktioniert mit `pt::pgen` nicht zuverlässig — `OrOp`/`AndOp` als **eigene Regeln** definieren (siehe Kommentar in der Demo-Datei).

### Schritt 2 — Parser erzeugen

```bash
cd docs/mini-dsl-demo
tclsh tools/regen-parser.tcl
```

Erzeugt `mini/parser-1.0.tm` (nicht von Hand editieren).

Skript-Kern:

```tcl
package require pt::pgen
set code [pt::pgen peg $grammar oo \
    -class ::minifilter::Parser \
    -package minifilter::parser \
    -version 1.0]
```

### Schritt 3 — Parser aufrufen

```tcl
lappend auto_path /pfad/zu/mini-dsl-demo/mini
package require minifilter::parser

set p [minifilter::Parser new]
set ast [$p parset {name = "bob" AND qty > 2}]
$p destroy
```

**Hinweis:** Generierte OO-Parser haben `parse $channel` und **`parset $text`** (String).

### Schritt 4 — AST anzeigen

```tcl
package require pt::ast
puts [pt::ast print $ast]
```

### Schritt 5 — Semantik (Evaluator)

`mini/eval-1.0.tcl` wandelt den AST in einen **sicheren** Tcl-Ausdruck um (nur `dict get` auf bekannte Felder — **kein** `eval` auf Nutzertext).

Voraussetzung für Text-Extraktion aus Blattknoten:

```tcl
set ::minifilter::eval::input $queryString
```

Zeilenformat: gerade Listenlänge als Dict, z. B. `{name bob qty 5 status open}`.

### Schritt 6 — Konsolen-Demo

```bash
tclsh run-demo.tcl
tclsh run-demo.tcl {status != "closed"}
```

### Schritt 7 — Tk (optional)

```bash
wish demo-tk.tcl
```

- Eingabe in `ttk::entry`, **Return** → parsen und Trefferliste füllen
- Syntaxfehler → rote Statuszeile (Muster aus Kapitel 10)

### Checkliste eigene DSL

| Schritt | Artefakt |
|---------|----------|
| 1 | `grammar/*.peg` |
| 2 | `tools/regen-parser.tcl` |
| 3 | `*/parser-*.tm` + `pkgIndex.tcl` |
| 4 | `*/eval-*.tcl` (AST → Bedeutung) |
| 5 | `run-demo.tcl`, optional `demo-tk.tcl` |
| 6 | `README.md` mit Startbefehlen |

Weitere Projekte zum Vergleich: `ofcalc/` (OpenFormula), `tcllib/examples/page/*.peg`.

---

# Teil II — Vertiefung (ofcalc / Engine)

Die Kapitel 15–20 vertiefen Themen, die für **OpenFormula**, **ofcalc** und eigene Compiler/DSL-Projekte entscheidend sind. Sie bauen auf Kapitel 7 (pt-AST) auf.

---

## 15. AST-Design: Knoten für Evaluatoren

### Zwei AST-Schichten

| Schicht | Quelle | Zweck |
|---------|--------|--------|
| **Parse-AST** | `pt::pgen` / Grammatikregeln | Syntaxtreue, Positionen, Grammatik-Namen |
| **Semantik-AST** | Normalisierung (Kapitel 18) | Evaluator, Typprüfung, Optimierung |

Der Evaluator sollte idealerweise auf dem **Semantik-AST** arbeiten — nicht auf der rohen Präzedenz-Kaskade.

### Empfohlene Knotentypen (ofcalc / Formelsprachen)

```text
Formula          ; Wurzel (optional, oft nur Wrapper)
BinaryOp         ; + - * / ^ & Vergleiche
UnaryOp          ; + - (unär)
PostfixPercent   ; 50%  → 0.5 (OpenFormula)
FunCall          ; SUM(…), IF(…)
Reference        ; [.A1] oder [Sheet1.A1]
Range            ; [.A1:.A10] (zwei RefCell oder eigener Range-Knoten)
Literal          ; Zahl, String, Boolean
Error            ; #DIV/0! usw. (Laufzeit, nicht Parser)
```

### Beispiele (Semantik-AST, Zielbild)

**Eingabe:** `=1+2*3`

```tcl
{BinaryOp + \
    {Literal 1} \
    {BinaryOp * {Literal 2} {Literal 3}}}
```

**Eingabe:** `=SUM([.A1:.A10])`

```tcl
{FunCall SUM \
    {Range {Reference . A 1} {Reference . A 10}}}
```

**Eingabe:** `=IF([.A1]>100;"high";"low")`

```tcl
{FunCall IF \
    {BinaryOp > {Reference . A 1} {Literal 100}} \
    {Literal {string high}} \
    {Literal {string low}}}
```

### Was `ofcalc` heute tut (Parse-AST)

Der MVP-Evaluator in `ofcalc-0.1.tm` arbeitet noch direkt auf **Grammatik-Namen** (`Compare`, `Additive`, `FunCall`, `Reference`). Das ist bewusst pragmatisch:

- `EvalNode` dispatcht auf `Compare`, `Additive`, …
- `EvalLeftAssoc` liest `(Wert Op Wert Op …)` aus der Kaskade
- Einzelfall `default` mit einem Kind: **Wrapper-Kollaps** (Vorbereitung für flacheren AST)

```tcl
# ofcalc-0.1.tm — vereinfacht
switch -- $name {
    Additive { return [EvalLeftAssoc $node ... AddOp ::ofcalc::applyAdd] }
    FunCall  { return [EvalFunCall $node ...] }
    Reference { return [EvalReference $node ...] }
    ...
}
```

**Architektur-Ziel:** `ofcalc` ist ein **Compiler-/AST-Projekt** (Parse → Baum → Wert), keine Tabellen-GUI. Die GUI (LibreOffice, später Tk) bleibt außen.

### Mapping Parse-AST → Semantik-AST

| pt / ofcalc-Regel | Semantik-Knoten |
|-------------------|-----------------|
| `Number`, `String`, `Boolean` | `Literal` |
| `FunCall` + `FunName` + `Args` | `FunCall` |
| `Reference` (1× `RefCell`) | `Reference` |
| `Reference` (2× `RefCell`) | `Range` |
| `Additive` + `AddOp` | `BinaryOp` |
| `Unary` + `UnOp` | `UnaryOp` |
| `Postfix` + `Percent` | `PostfixPercent` |

Die Mini-DSL-Demo ([Anhang A](#anhang-a-schritt-für-schritt-mini-dsl-demo)) nutzt noch flacher: `Compare` mit `Ident`/`CompOp`/`Value` — für Filter reicht das; Formeln brauchen die reichere Typologie oben.

---

## 16. Packrat: Memoization und Linearzeit

### Problem: naives Backtracking

PEG-Alternativen (`/`) können bei Fehlschlägen **zurückspringen** und andere Zweige probieren. Ohne Gedächtnis führt dasselbe Teilproblem an derselben Eingabeposition zu **exponentieller** Laufzeit.

**Klassisches Worst-Case-Beispiel:** Grammatik `S <- 'a'* 'a' 'b'` auf Eingabe `aaa…a` (n Mal `a`, kein abschließendes `b`). Der Parser probiert für jedes `a`, ob danach noch `a*` oder das finale `b` folgt — ohne Memoization entsteht eine exponentielle Anzahl von Pfaden. Packrat speichert pro `(Position, Nichtterminal)` das Ergebnis und hält die Laufzeit linear.

### Lösung: Packrat (Memoization)

Beim Packrat-Parser wird für jedes Paar **(Position, Nichtterminal)** gespeichert:

- Ergebnis (Erfolg + AST-Fragment) **oder**
- definitiver Fehlschlag

Ein späterer Versuch mit denselben Daten liest den Cache — kein erneutes Durchprobieren.

```text
Eingabe:  n Zeichen
Ohne Memo:  O(2^n) im Worst Case
Mit Memo:   O(n) Zeit, O(n · |NT|) Speicher
```

### Bezug zu tcllib

- Laufzeit-Engine: **`pt::rde`** (recursive descent engine)
- Generierte Parser (`pt::pgen` → `oo`/`snit`) rufen diese Engine auf
- Der Speicher-Trade-off ist real: große Eingaben + tiefe Grammatik → mehr Cache-Einträge

### Praxis-Tipps

| Situation | Empfehlung |
|-----------|------------|
| Große Dateien parsen | Kanal `parse $chan`, nicht alles als Riesen-String |
| Viele kleine Parses (GUI) | Parser-Instanz wiederverwenden oder `parset` mit kurzen Strings |
| Speicher knapp | Grammatik vereinfachen, weniger Backtracking-Zweige |

---

## 17. PEG vs Pratt-Parser

### Kurzantwort

| | PEG (`pt::pgen`) | Pratt (Präzedenz-Kletterer) |
|--|------------------|-----------------------------|
| Grammatik | deklarativ (`.peg`) | Code (binding powers) |
| Struktur-Teile | Referenzen, Strings, Calls — **sehr gut** | umständlicher |
| Ausdrücke mit vielen Operatoren | Präzedenz-**Kaskade** → **tiefer AST** | flacher AST, weniger Knoten |
| Generator | tcllib, fertig | selbst bauen |
| Linkrekursion | nein | ja (mit Sorgfalt) |

### Warum ofcalc mit PEG startet

1. **OpenFormula** hat nicht nur `+`/`*`, sondern Referenzen `[.A1:.B2]`, `SUM(…;…)`, Strings, Prozent — das ist **Struktur + Ausdruck**.
2. PEG deckt beides in **einer** Grammatikdatei ab (`of.peg`).
3. Parse-Schicht ist **gelöst**; der Aufwand liegt bei **Evaluation**, **Funktionsbibliothek** (791 Namen) und **LO-Interop** (refcorpus).

### Der „Kaskaden-Steuer“

Präzedenz per Regeln:

```peg
Expr <- Compare ;
Compare <- Concat (CompOp Concat)* ;
...
Primary <- '(' Expr ')' / FunCall / Reference / Number ;
```

führt bei `=SUM([.A1:.A10])` zu einer Kette leerer Wrapper (Auszug aus echtem Parse):

```text
Formula → Expr → Compare → Concat → … → FunCall
         (je ein Kind, ~10 Ebenen)
```

Das ist **korrekt**, aber unhandlich für Tools.

### Wann Pratt nachrüsten?

Pratt lohnt sich für den **Ausdruckskern**, wenn:

- der Semantik-AST nicht mehr ausreichend normalisiert wird,
- viele Operatoren/Funktionen dazukommen,
- AST-Transformationen zu teuer werden.

**Hybrid** (empfohlen):

```text
PEG:  Formula, FunCall, Reference, Range, Literale
Pratt: nur der Ausdruck zwischen ( … ) und Funktionsargumenten
```

Bis dahin: **Normalisierung** (Kapitel 18) + `EvalNode`-Wrapper-Kollaps in ofcalc.

### Entscheidungshilfe

```text
Nur Konfig-Syntax / Filter / kleine DSL     → PEG reicht ([Anhang A](#anhang-a-schritt-für-schritt-mini-dsl-demo))
Volle Formelsprache, MVP                    → PEG + Normalisierung (ofcalc jetzt)
Sehr große Formel-Engine, Performance-AST   → PEG + Pratt-Kern prüfen
```

---

## 18. AST-Normalisierung

### Ziel

```text
roher pt-AST  →  normalize  →  kompakter Semantik-AST
```

### Vorher (ofcalc, `=SUM([.A1:.A3])`, gekürzt)

```text
Formula
  Expr → Compare → Concat → Additive → Multiplicative → Power
    → Unary → Postfix → Primary → FunCall
        FunName "SUM"
        Args → Expr → … → Reference
            RefCell .A1
            RefCell .A3
```

(~15 Knoten nur bis zum FunCall, plus innere Kaskade unter `Args`.)

### Nachher (Zielbaum)

```tcl
{FunCall SUM {Range {. A 1} {. A 3}}}
```

### Typische Transformationen

| Schritt | Regel |
|---------|--------|
| **Wrapper entfernen** | Knoten mit genau einem Kind und Namen `Expr`/`Compare`/… → Kind hochziehen |
| **Kette linearisieren** | `Additive` mit `(Mul AddOp Mul AddOp …)` → Liste oder linksketten-`BinaryOp` |
| **Operatoren heben** | `AddOp` + Operanden → `{BinaryOp + …}` |
| **Blätter vereinheitlichen** | `Number`/`String` → `{Literal …}` |
| **Referenz flatten** | zwei `RefCell` unter `Reference` → `Range` |

### Tcl-Skizze (Normalisierer)

```tcl
proc normalize {node} {
    set name [lindex $node 0]
    # pt-AST: {Nonterminal startIndex endIndex child1 child2 ...}
    set kids [lrange $node 3 end]

    # 1) Wrapper-Kollaps
    if {$name in {Expr Compare Concat Additive Multiplicative Power Unary Postfix}
        && [llength $kids] == 1} {
        return [normalize [lindex $kids 0]]
    }

    # 2) FunCall, Reference, Literale speziell
    switch -- $name {
        FunCall { return [normalizeFunCall $node] }
        Reference { return [normalizeReference $node] }
        Number - String - Boolean { return [list Literal [nodeText $node]] }
        Additive { return [normalizeLeftAssoc $node AddOp] }
        default {
            return [list $name {*}[normalizeChildren $kids]]
        }
    }
}
```

`pt::ast bottomup` eignet sich, um von Blättern nach oben zu arbeiten; alternativ einmaliger Top-Down mit Kollaps (wie `ofcalc::EvalNode`).

### Vorher/Nachher Mini-DSL

**Roh:** `AndExpr` mit `Compare`, `AndOp`, `Compare`  
**Flach:** `{And {Compare …} {Compare …}}` oder ein Tcl-Ausdruck (wie in `mini/eval-1.0.tcl`).

---

## 19. Parserfehler verständlich machen

### Was tcllib liefert

Fehler aus `parset` / `parse` sind Tcl-Fehler mit z. B.:

```text
-errorcode {PT RDE SYNTAX}
-errorinfo  pt::rde 7 {ddigit space}
```

Enthalten oft: **Position** in der Eingabe und **erwartetes Token** (intern).

### Schichten für DSLs

```text
1) Technisch (pt::rde)     → für Entwickler
2) Benutzerfreundlich      → Zeile/Spalte + Klartext
3) Kontext (optional)      → „in Funktion SUM, Argument 2“
```

### Muster: Fehler aufbereiten

```tcl
proc parseUser {text} {
    set parser [my::Parser new]
    if {[catch {$parser parset $text} ast err]} {
        $parser destroy
        return [list ok 0 error [humanParseError $text $err]]
    }
    $parser destroy
    return [list ok 1 ast $ast]
}

proc humanParseError {text err} {
    set pos 0
    if {[regexp {pt::rde (\d+)} $::errorInfo -> pos]} {
        set pos $pos
    }
    set line 1
    set col 1
    for {set i 0} {$i < $pos && $i < [string length $text]} {incr i} {
        if {[string index $text $i] eq "\n"} { incr line; set col 1 } else { incr col }
    }
    set snippet [string range $text [expr {$pos-10<0?0:$pos-10}] [expr {$pos+10}]]
    return "Syntaxfehler in Zeile $line, Spalte $col nahe «$snippet»"
}
```

### Gute Fehlermeldungen (Checkliste)

- [ ] Position anzeigen (Zeile/Spalte, nicht nur Index)
- [ ] **Kein** rohes `eval` des Nutzertexts
- [ ] Erwartung in Klartext („Zahl oder \"String\" erwartet“)
- [ ] Bei Formeln: `of:`-Prefix vor dem Parse entfernen (`ofcalc::normalizeFormulaString`)
- [ ] In Tk: Eingabe markieren (`text tag add error $start $end`)

### Häufige ofcalc-/Formel-Fallen

| Symptom | Ursache |
|---------|---------|
| `ddigit` an EOF | Zahl unvollständig oder Leerzeichen in Zahl |
| `space` / unexpected | Oft: `leaf:Op` inline statt eigene Regel (siehe [Anhang A](#anhang-a-schritt-für-schritt-mini-dsl-demo)) |
| `wrong # args: parse channel` | `parset` für Strings verwenden |

---

## 20. OpenFormula End-to-End

Durchlauf am Beispiel **`=SUM([.A1:.A10])`** — wie in ODS gespeichert, verarbeitet durch `ofcalc`.

### Pipeline

```text
Input (ODF/table:formula)
  → normalizeFormulaString   (of:-Prefix ab)
  → Parser::parset           (grammar/of.peg → parser-0.1.tm)
  → Parse-AST
  → EvalNode / Normalisierung
  → MemoryStore::range + SUM
  → Ergebnis (Zahl)
```

### 1) Input

```text
of:=SUM([.A1:.A10])
```

In der Zelle steht oft der vollständige OpenFormula-String; `odf` liefert ihn als String — **ohne** Berechnung.

### 2) Normalisierung (String)

```tcl
::ofcalc::normalizeFormulaString $formula
# → SUM([.A1:.A10])
```

### 3) Parser

```tcl
set ast [::ofcalc::parse {=SUM([.A1:.A10])}]
# intern: Parser new → parset → destroy
```

Parse-AST (Struktur, vereinfacht): siehe Kapitel 18 — tiefe Kaskade, Blatt `FunCall` mit `Reference`/`RefCell`×2.

### 4) Evaluator (ohne separaten Normalisierer im MVP)

```tcl
set store [::ofcalc::MemoryStore new]
foreach r {1 2 3 4 5 6 7 8 9 10} {
    $store set Sheet1 A$r [expr {$r * 10}]
}
::ofcalc::eval {=SUM([.A1:.A10])} $store
# → 550   (10+20+…+100)
```

Ablauf in `EvalFunCall`:

1. `FunName` → `SUM`
2. `Args` → ein `Expr` → Kaskade bis `Reference`
3. `EvalReference` mit zwei `RefCell` → `$store range Sheet1 A1 A10`
4. `callFunction SUM` → Summe der Werte

### 5) Ergebnis zurück ins Dokument

`ofcalc::odf-adapter` schreibt Cachewerte via `applyResults` / `setFormula`.
Der **Referenzkorpus** (`refcorpus/`, Spiegel in `odf/nogit/docs/ref-lo/`)
liefert LO-Dateien und Expected-Daten für Roundtrip- und Interop-Tests — bewusst
getrennt von der Engine (siehe `refcorpus/.../docs/06-einordnung.md`).

### Selbst testen

```bash
cd ofcalc
tclsh tools/run-all-tests.tcl
tclsh examples/demo.tcl
tclsh tools/ast-snippet.tcl
tclsh tools/lo-gap-report.tcl
```

### Weitere Beispiele (demo.tcl)

| Formel | Prüft |
|--------|--------|
| `=1+2*3` | Präzedenz |
| `=[.A1]+[.B1]` | Referenzen |
| `=IF([.A1]>5;"ok";"no")` | Funktion + Vergleich + String |

---

*Dieses Handbuch fasst die tcllib-Dokumentation und Projekterfahrung aus `ofcalc` zusammen. Für API-Details einzelner Pakete immer die zugehörigen `*.man` / `embedded/md`-Dateien in `tcllib` heranziehen.*

**Master:** `docs/HANDBUCH-PEG-TCL-TK.md` — optionale Spiegelkopie: `odf/nogit/docs/peg-handbuch.md` (ohne Nummer, nicht Teil der Pre-Engine-Reihe 01–12).
