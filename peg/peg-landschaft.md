# PEG -- Parser-Generator-Landschaft

*Stand: 2026-05-29*

Wo steht PEG zwischen den anderen Parser-Generatoren? Dieser Artikel
ordnet die wichtigsten Werkzeuge in der Landschaft ein und macht klar,
welche Wahl in welchem Kontext sinnvoll ist. Wer ohne Hintergrund-
wissen einen Tcl-Parser braucht, läuft sonst Gefahr, sich am erstbesten
Tool festzubeißen, obwohl ein anderes besser passen würde.

Voraussetzung: die PEG-Grundlagen aus
[peg-grundlagen.md](peg-grundlagen.md). Konkrete tcllib-Nutzung steht
in [peg-tcllib.md](peg-tcllib.md).

## Zwei Achsen, die fast nirgends sauber benannt werden

Wer Parser-Generator-Listen im Web liest -- Wikipedia, Wikis,
Vergleichsartikel -- bekommt unsortierte Aufzählungen: Yeti, taccle,
page, Lemon, Bison, YACC, ANTLR, SableCC, pt::pgen. Diese Listen
verschweigen meist zwei Dimensionen, die für eine Auswahl
entscheidend sind:

1. **Output-Sprache des Generators** -- Tcl, C, Java, mehrere?
   Generatoren erzeugen Quellcode in einer bestimmten Zielsprache.
   Wer in einem reinen Tcl-Projekt bleiben will, kann nur Tcl-Output-
   Generatoren *direkt* verwenden.
2. **Parsing-Paradigma** -- PEG, LALR(1), LL(k), LL(*). Das ist die
   theoretische Grundlage, die bestimmt, *welche* Grammatiken
   ausgedrückt werden können und *wie* sie geschrieben werden.

Beide Achsen sind orthogonal. Die zweite ist die wichtigere für die
Grammatik-Arbeit, die erste die wichtigere für die Build-Komplexität.

## Übersicht der etablierten Werkzeuge

| Tool | Output | Paradigma | In Tcl-Projekt direkt nutzbar? | Status |
|---|---|---|---|---|
| **Parser Tools / `pt::pgen`** | Tcl | PEG | ja | aktuell, gepflegt in tcllib |
| **Yeti** | Tcl | LALR(1) | ja | älter, aber lebendig |
| **taccle** | Tcl | LALR(1) (yacc-Clone) | ja | älter, wenig Aktivität |
| **page** | Tcl | PEG (älter) | ja, aber **veraltet** | abgelöst durch `pt::*` |
| **Lemon** | C | LALR(1) | nur via critcl/extern | aktuell (Tcl-Core nutzt es!) |
| **Bison** | C / C++ / Java | LALR(1), GLR | nur via critcl/extern | GNU-Standard, aktiv |
| **YACC** | C | LALR(1) | nur via critcl/extern | klassisch, antik |
| **SableCC** | Java | LALR(1) | nur via JVM | nicht relevant für Tcl |
| **ANTLR v4** | Java / C++ / Python / JS / … | LL(*) mit adaptive lookahead | nur via JVM zum Generieren | Industrie-Standard |

## Was die meisten Listen verschweigen

### Paradigma matters

PEG und LALR(1) sind nicht "zwei gleichwertige Geschmacksrichtungen".
Sie verhalten sich fundamental anders, und dieselbe Sprache wird in
beiden anders ausgedrückt.

| Aspekt | PEG | LALR(1) | LL(*) (ANTLR) |
|---|---|---|---|
| Alternative | `/` geordnet (deterministisch) | `\|` ungeordnet (Konflikte möglich) | `\|` mit Lookahead-Auflösung |
| Linksrekursion direkt | nein (umschreiben) | ja | ja (modern) |
| Mehrdeutigkeit | unmöglich (durch `/`) | erzeugt Shift/Reduce-Konflikte | erzeugt Ambiguity-Warnungen |
| Lookahead | beliebig (`&`, `!`) | 1 Token | variabel, automatisch |
| Backtracking | nach `/`-Erfolg keines mehr | keines (LR) | begrenzt |
| Typische Stärke | DSL-erfindend, ad-hoc-Format | klassische Programmiersprache | große Sprache mit IDE-Anspruch |
| Typische Schwäche | Linksrekursion umschreiben | Mehrdeutigkeit debuggen | Java-Build-Komplexität |
| Fehlermeldungen | mager (ohne Eigenarbeit) | mager (yyerror) | exzellent |

### "Direkt nutzbar" hat zwei Stufen

- **Direkt**: Output ist Tcl-Code, einbindbar als normales Modul. In
  der Tabelle die ersten vier (`pt::pgen`, Yeti, taccle, page).
- **Indirekt**: Output ist C/Java, braucht critcl-Build oder JVM.
  Praktisch macht das in pure-Tcl-Projekten niemand. Wenn doch ein
  C-Parser nötig ist, ist meist die ganze Komponente C, nicht nur der
  Parser.

### Status: "im Wiki gelistet" heißt nicht "gepflegt"

- `page` ist **deprecated**. Das Wiki sagt es explizit: *superseded by
  Parser Tools*.
- `taccle` und `Yeti` schwanken in der Wahrnehmung -- beide funktionieren,
  aber Code-Aktivität ist gering.
- `pt::pgen` wird mit tcllib mitgepflegt -- die stabilste lebendige
  Option.

## Die Tcl-Generator-Landschaft auf zwei Achsen

Wer nur die *direkt nutzbaren* (Tcl-Output) Generatoren betrachtet,
hat genau zwei lebendige Paradigmen:

```
                  PEG                 LALR(1)
              ────────────         ─────────────
direkt        pt::pgen ✓           Yeti
nutzbar in    (Parser Tools)       taccle
Tcl

(deprecated)  page                 ─
```

Für eine eigene DSL ist die Wahl:

- **PEG / `pt::pgen`** -- wenn die Grammatik neu erfunden wird,
  Ad-hoc-Format, Mehrdeutigkeit-Vermeidung wichtig, keine
  Compiler-Tradition.
- **LALR / Yeti** -- wenn eine klassisch geprägte Sprache (C-artig)
  geparst werden soll, Linksrekursion direkt in der Spec stehen darf,
  LALR-Style natürlicher empfunden wird.

Beide haben dünne Doku. Beide funktionieren. Beide produzieren
Tcl-Code, den man im Notfall lesen und debuggen kann.

## Einzelne Werkzeuge im Portrait

### `pt::pgen` / Parser Tools

Die Default-Wahl für PEG in Tcl. Drei Kerneigenschaften:

- Erzeugt Tcl-Klassen (`snit` oder `oo`).
- Versteht eine PEG-Variante mit tcllib-Konventionen (vordefinierte
  Klassen `<ddigit>`, `<alpha>` usw.).
- Output ist lesbar, deterministisch, linear in der Eingabegröße.

Schwächen: keine Linksrekursion, kein Packrat-Memoizing,
generische Fehlermeldungen. Im Detail in
[peg-tcllib.md](peg-tcllib.md).

### Yeti

Ein LALR(1)-Generator komplett in Tcl geschrieben. Eingabe ist eine
yacc-ähnliche Syntax (Token-Definitionen plus Produktionsregeln mit
optionalen Aktionen). Output ist eine Tcl-Klasse mit der Parser-
Logik.

Yeti ist älter als `pt::pgen` (Mitte 2000er Jahre) und wird wenig
diskutiert -- aber er funktioniert. Wer eine LALR-Mentalität
gewohnt ist (yacc/bison-Erfahrung), findet Yeti vertrauter als PEG.

### taccle

Yacc-Clone für Tcl-Output. Konzeptionell sehr nah an YACC selbst:
gleiche Notation, gleiches Mental-Modell. Tendenziell für Leute, die
aus der C/Unix-Welt kommen und yacc-Reflexe haben. Weniger aktiv
gepflegt als Yeti, aber für stabile Anwendungen brauchbar.

### page

Erwähnt der Vollständigkeit halber: ein älterer PEG-Generator in
tcllib, der **vor** Parser Tools existierte. Im Wiki und in der
Tcllib-Doku als "superseded by Parser Tools" markiert. Wer heute
noch `page` benutzt, sollte migrieren -- das Parse-Tree-Format und
die Generierungs-API sind in `pt::*` moderner.

### Lemon -- der historisch interessante C-Parser

Lemon ist ein LALR(1)-Generator mit **C-Output**, geschrieben von
**D. Richard Hipp** (dem SQLite-Autor). Eigenschaften:

- Public Domain.
- Sehr klein, sehr stabil.
- Schneller als yacc bei der Generierung.
- **SQLite parst sein SQL mit Lemon.** Tcl selbst nutzt Lemon (siehe
  Tcl-Source).

Für ein pure-Tcl-Projekt ist Lemon nicht direkt nutzbar -- man bräuchte
critcl oder eine separate C-Extension. Aber für ein hybrides Projekt
(Tcl-Skript + C-Performance-Kern) ist Lemon eine bewährte Wahl mit
weniger Build-Schmerz als Bison.

### Bison und YACC

Die GNU- und AT&T-Standards. C-Output, LALR(1) (Bison auch GLR).
Riesige Codebasen weltweit nutzen sie -- GCC, viele Compiler, viele
DSLs. Für Tcl-Projekte: nur via critcl interessant, ansonsten
gehört man dann in die C-Welt.

### ANTLR v4 -- der Industrie-Standard

ANTLR ist heute das State-of-the-Art-Tool für Parser-Generierung.
Eigenschaften:

- Multi-Sprach-Targets (Java, C++, Python, C#, JavaScript, Go, …).
- LL(*)-Algorithmus mit adaptiver Lookahead-Tiefe.
- **Exzellente Fehlermeldungen** mit Position und Kontext.
- IDE-Integration (ANTLRWorks, IntelliJ-Plugin).
- Linksrekursion direkt unterstützt.

Aber:

- **JVM-Build nötig** zum Generieren (auch wenn das Target z.B. C ist).
- **Kein offizielles Tcl-Target.** Man könnte ANTLR's Java-Output
  über Jacl einbinden, aber das ist ein ungewöhnlicher Pfad.
- Komplexität: ANTLR ist nicht leichtgewichtig.

Für große Sprachen mit IDE-Anspruch (eine eigene Programmiersprache
entwickeln, mit Editor-Highlighting und Code-Completion) ist ANTLR
die richtige Wahl. Für ein Tcl-Skript, das eine 30-Zeilen-DSL parst,
ist ANTLR Overkill.

### SableCC

Java-Welt, weniger genutzt als ANTLR. Für Tcl-Projekte irrelevant.

## Was die Wiki-Listen nicht enthalten

### `grammar::peg` (tcllib)

Eine **In-Memory-Repräsentation** von PEG-Grammatiken. Kein
Generator, sondern ein Bibliotheks-Baustein, auf dem `pt::pgen`
intern aufbaut. Direkt relevant nur, wer Grammatiken programmatisch
manipuliert.

### `fickle`

Lex-Style-Tokenizer in Tcl. Kein voller Parser-Generator, sondern
ein Lexer-Helfer. In manchen Tcl-Projekten als Vor-Stufe vor einem
hand-geschriebenen Parser verwendet.

### Hand-geschrieben -- die ehrlichste Alternative

Die wichtigste Option, die in keiner Tool-Liste steht: einen
Recursive-Descent-Parser **selber** in TclOO schreiben. Bei kleinen
Grammatiken (<20 Regeln, < 200 Zeilen Quelltext) oft die schnellste
und debug-freundlichste Lösung -- direkter AST-Bau, kein
Tool-Lernkurve, kein Generator-Build-Step.

Indikatoren für hand-geschrieben:

- Die Grammatik hat unter 30 Regeln.
- Sie ändert sich selten.
- Fehlermeldungen mit konkretem Kontext sind wichtig.
- Das Projekt soll keine Generator-Abhängigkeit haben.

Indikatoren *gegen* hand-geschrieben:

- Die Grammatik ist groß oder wächst.
- Sie ändert sich häufig.
- Mehrere Personen arbeiten am Grammatik-Design.
- Die deklarative Grammatik selbst ist Teil der Dokumentation.

## Entscheidungstabelle

| Anwendungsfall | Erste Wahl | Warum |
|---|---|---|
| Eigene DSL, neu erfunden, pure Tcl | **`pt::pgen`** | Deterministisch, lebendig, kein C-Build. |
| Eigene DSL mit C-artiger Tradition, Tcl | **Yeti** | LALR ist für solche Grammatiken natürlicher. |
| Kleine DSL (< 30 Regeln), stabil | **Hand-geschrieben** | Direkter, weniger Tooling, AST inline. |
| Performance-kritisch, große Eingaben, C-Build OK | **Lemon** | Schnell, klein, vom SQLite-Autor, in Tcl-Tradition. |
| Neue Programmiersprache mit IDE-Anspruch | **ANTLR v4** | Industriestandard, exzellente Tools. |
| Existierende Sprache mit Grammatik in YACC-Syntax | **Bison oder Yeti** | Direkte Übersetzbarkeit. |
| Bestehender YACC-Code, soll in Tcl laufen | **taccle** | Yacc-Clone, vertraute Syntax. |
| Tcl-Source parsen (Refactoring, Linter) | siehe Hinweis unten | Andere Werkzeug-Familie. |

### Tcl-Source parsen ist ein anderes Problem

Wenn du **Tcl-Quelltext** parsen willst (für ein Refactoring-Tool,
einen Linter, IDE-Unterstützung), brauchst du keinen Parser-Generator,
sondern einen Tcl-Parser. Dafür gibt es eigene Werkzeuge:

- **`tclparser`** -- C-Extension aus dem Tcl Dev Kit, schnell.
- **`parsetcl`** -- pure-Tcl-Alternative, andere API.
- **`scriptSplit`** -- Introspection-basiert via `info complete`.

Diese sind keine Parser-Generatoren, sondern fertige Parser für eine
fixe Sprache (Tcl). Sie gehören in eine andere Werkzeug-Kategorie und
treten nicht in Konkurrenz mit den oben gelisteten Generatoren.

## Häufige Fehler bei der Werkzeugwahl

1. **Werkzeug ohne Paradigma-Check wählen.** "Ich nehme das erstbeste
   aus der Wiki-Liste" führt oft zur falschen Wahl. Erst Paradigma
   (PEG / LALR / hand) klären, dann das Werkzeug.

2. **Output-Sprache übersehen.** Jemand wählt Bison, weil "ist
   Standard", und merkt nach drei Tagen, dass das Tcl-Projekt jetzt
   eine C-Build-Toolchain braucht.

3. **`page` benutzen** anstatt `pt::pgen`. `page` ist deprecated.
   Wer auf alte Tutorials stößt, sollte die Migration zu `pt::*`
   einplanen.

4. **ANTLR für eine 50-Zeilen-DSL.** Overkill in Build-Komplexität
   und Lernkurve. Eine Hand-RD-Parser oder `pt::pgen` ist hier
   schneller fertig.

5. **Hand-geschrieben für eine Sprache mit 200 Regeln.** Wartung
   wird zur Hölle. Ab einer gewissen Grammatik-Größe lohnt der
   Generator immer.

6. **`tclparser` mit Parser-Generator verwechseln.** Erwähnt das
   Wiki manchmal in einem Atemzug -- es ist aber ein *Tcl-Parser*,
   kein Generator. Andere Werkzeug-Familie.

## Praxis-Muster

### Erst Achsen klären, dann Werkzeug

Vor der Tool-Wahl beantworten:

1. *Welche Sprache parsen?* -- Tcl-Source oder eigene DSL?
2. *Welche Output-Sprache?* -- Tcl, C, Java? (Pure-Tcl-Projekt: Tcl.)
3. *Welches Paradigma fühlt sich natürlich an?* -- PEG, LALR oder hand?
4. *Wie groß / volatil ist die Grammatik?*

Mit diesen vier Antworten bleibt meist nur eine sinnvolle Wahl übrig.

### Generator-Output als Build-Artefakt

Egal welches Werkzeug: den **generierten Parser** als versioniertes
Build-Artefakt im Repo behalten. Die Grammatik-Quelle ebenfalls. Den
Generator-Aufruf in einem `build-parser.tcl`-Skript automatisieren.

So bleibt der Build reproduzierbar, auch wenn der Generator selbst
sich in fünf Jahren weiterbewegt hat oder umbenannt wurde.

### Mehrere kleine Grammatiken statt einer großen

Wer eine sehr große Sprache parsen muss, kann sie in Teil-Grammatiken
splitten: eine für Ausdrücke, eine für Statements, eine für Typen.
Jede ist überschaubar testbar. Pre-Lexen mit `fickle` oder einer
Token-Phase erleichtert das.

## Siehe auch

- [peg-grundlagen.md](peg-grundlagen.md) -- Was PEG ist, Syntax,
  Vergleich PEG/Regex/CFG auf Konzept-Ebene (nicht Werkzeug-Ebene).
- [peg-tcllib.md](peg-tcllib.md) -- konkrete Nutzung von `pt::pgen`.
- [peg-grammatik-patterns.md](peg-grammatik-patterns.md) -- Patterns
  für PEG-Grammatiken.
- [peg-ast.md](peg-ast.md) -- vom Parse-Tree zum AST.

## Referenzen

- *parser generator* -- Tcler's Wiki Übersicht
  (https://wiki.tcl-lang.org/page/parser+generator).
- *tclparser* -- Wiki-Eintrag zur C-Extension des Tcl Dev Kit.
- *Naive Tcl parser* -- Wiki-Beispiel eines Hand-Parsers in TclOO.
- D. Richard Hipp, *Lemon: An LALR(1) Parser Generator*, http://www.hwaci.com/sw/lemon/.
- Terence Parr, *The Definitive ANTLR 4 Reference*, 2013.
