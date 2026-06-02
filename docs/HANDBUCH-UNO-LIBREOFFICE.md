# Handbuch UNO & LibreOffice

**Stand:** 2026-05-30  
**Kontext:** Tcl/Tk-Projekte `odf`, `ofcalc`, `refcorpus` — Automatisierung, Referenzdateien, Interop-Tests

Dieses Handbuch fasst **praktisches Wissen** zusammen, das beim Aufbau des LibreOffice-Referenzkorpus (`ref-lo`), bei Roundtrip-Tests und bei der ofcalc-Regression gesammelt wurde. Es ersetzt keine offizielle LO-API-Doku, sondern zeigt den **Arbeitsweg**, der in diesem Workspace funktioniert.

---

## Inhaltsverzeichnis

1. [Begriffe und Architektur](#1-begriffe-und-architektur)
2. [Installation](#2-installation)
3. [Zwei Wege: Kommandozeile vs. UNO-API](#3-zwei-wege-kommandozeile-vs-uno-api)
4. [soffice — Headless und Konvertierung](#4-soffice--headless-und-konvertierung)
5. [UNO-Listener starten](#5-uno-listener-starten)
6. [Python + UNO — Grundmuster](#6-python--uno--grundmuster)
7. [Calc: Tabellen per UNO](#7-calc-tabellen-per-uno)
8. [Writer und Draw (Kurzüberblick)](#8-writer-und-draw-kurzüberblick)
9. [ODF ohne UNO analysieren](#9-odf-ohne-uno-analysieren)
10. [Hybrid: UNO + XML-Patch](#10-hybrid-uno--xml-patch)
11. [Integration in die Projekte](#11-integration-in-die-projekte)
12. [Fallen, Locale, Debugging](#12-fallen-locale-debugging)
13. [Skript-Referenz im Repo](#13-skript-referenz-im-repo)
14. [Weiterführende Links](#14-weiterführende-links)

---

## 1. Begriffe und Architektur

| Begriff | Bedeutung |
|---------|-----------|
| **LibreOffice** | Office-Suite (Writer, Calc, Draw, …); speichert ODF-Dateien (`.ods`, `.odt`, …) |
| **UNO** (Universal Network Objects) | COM-ähnliche Objekt-API von LibreOffice; Sprachen: Python, Java, Basic, C++ |
| **soffice** | Startprogramm (`libreoffice` ist oft ein Wrapper) |
| **Headless** | LO ohne GUI — für Batch, Konvertierung, UNO-Steuerung |
| **ODF** | Open Document Format (ZIP + XML); **LibreOffice ist der wichtigste Consumer** |
| **Consumer-evaluated** | Feature wird von LO beim Öffnen/Anwenden berechnet (Pivot gefüllt, CF sichtbar) — im XML oft nur die *Definition*, nicht das Ergebnis |

**Architektur (vereinfacht):**

```text
Externes Skript (Python)
    │
    ├─► soffice --headless --convert-to …     (Datei → Datei, kein API-Zugriff)
    │
    └─► Socket/Pipe ──► UNO Bridge ──► ServiceManager
                              │
                              ├─► Desktop.loadComponentFromURL
                              ├─► SpreadsheetDocument / TextDocument / …
                              └─► storeToURL / close
```

In unseren Projekten gilt:

- **`odf`** schreibt ODF rein in Tcl (strict-by-default); LO zum **Validieren** und **Lesen echter LO-Dateien**.
- **`ofcalc`** rechnet Formeln; LO liefert **Soll-Ergebnisse** für Regressionstests.
- **`refcorpus`** hält **von LO erzeugte** Referenzdateien (`ref-lo/`) plus Expected-Daten.

---

## 2. Installation

**Debian/Ubuntu:**

```bash
sudo apt install libreoffice libreoffice-calc libreoffice-writer \
                 libreoffice-draw python3-uno
```

Prüfen:

```bash
soffice --version
python3 -c "import uno; print('uno OK')"
```

**Hinweise:**

- `python3-uno` muss zur **installierten LO-Version** passen (Systempaket, nicht pip).
- Für PDF-Vorschau optional: `poppler-utils` (`pdftocairo`).
- LO-Pfad unter Linux typisch: `/usr/lib/libreoffice/program/` (für `officehelper` / Umgebungsvariablen).

---

## 3. Zwei Wege: Kommandozeile vs. UNO-API

| Aufgabe | Empfohlener Weg |
|---------|-----------------|
| ODS → PDF/PNG | `soffice --headless --convert-to pdf` |
| ODS → ODS (Roundtrip) | `soffice --headless --convert-to ods --outdir …` |
| Neue Datei **programmatisch** bauen | UNO (Python) |
| Zellen/Formeln setzen | UNO |
| Named Ranges, CF, Validierung (komplex) | UNO-Grundgerüst + **XML-Patch** + LO-Neuspeichern |
| XML-Struktur verstehen | `unzip -p datei.ods content.xml` |
| Formel-Ergebnisse vergleichen | `ofcalc` + LO-Referenz-ODS |

**Faustregel:** Alles, was **Struktur und echte LO-Serialisierung** braucht → UNO (oder manuell in LO speichern). Alles, was nur **Rendering** braucht → `soffice --convert-to`.

---

## 4. soffice — Headless und Konvertierung

Vollständige Hilfe lokal: `soffice --help` (Snapshot auch unter `odf/tools/soffice-help.txt`).

### Headless starten (ohne UNO-Port)

```bash
soffice --headless --nologo --nofirststartwizard datei.ods
```

### Konvertierung

```bash
mkdir -p out
soffice --headless --convert-to pdf --outdir out ref-lo/ods/ods-001-cells/ods-001-cells.ods
soffice --headless --convert-to ods --outdir lo-roundtrip original.ods
```

**Wichtig:** Roundtrip **nicht** in dieselbe Datei schreiben — immer separates Ausgabeverzeichnis:

```bash
mkdir -p lo-roundtrip
soffice --headless --convert-to ods --outdir lo-roundtrip ref-lo/ods/ods-001-cells/ods-001-cells.ods
```

### PDF → PNG (visuelle Referenz)

```bash
soffice --headless --convert-to pdf --outdir out datei.ods
pdftocairo -png out/datei.pdf out/datei
```

### Filter erzwingen

```bash
soffice --headless --infilter="Calc Office Open XML" --convert-to ods datei.xlsx
```

---

## 5. UNO-Listener starten

Für **mehrere API-Aufrufe** oder lange Skripte: LO einmal als Listener starten, dann per Socket verbinden.

```bash
soffice --headless --nologo --nofirststartwizard \
  --accept="socket,host=127.0.0.1,port=2002;urp;StarOffice.ServiceManager"
```

Im Projekt übernimmt das `refcorpus/.../tools/run-gen-ref-lo.sh`:

- prüft `python3-uno`
- startet Listener nur wenn Port 2002 noch frei ist
- ruft `gen-ref-lo.py` auf
- beendet LO beim Skriptende (`trap cleanup EXIT`)

Umgebungsvariablen (optional):

```bash
export UNO_HOST=127.0.0.1
export UNO_PORT=2002
```

**Sicherheit:** `--accept` öffnet eine API-Schnittstelle — nur auf localhost und nur wenn nötig.

---

## 6. Python + UNO — Grundmuster

### 6.1 Verbindung zum Listener

Aus `refcorpus/.../tools/gen-ref-lo.py` (Kernpattern):

```python
import uno
import time

UNO_HOST = "127.0.0.1"
UNO_PORT = 2002

def connect(retries=30, delay=0.5):
    local = uno.getComponentContext()
    resolver = local.ServiceManager.createInstanceWithContext(
        "com.sun.star.bridge.UnoUrlResolver", local
    )
    url = f"uno:socket,host={UNO_HOST},port={UNO_PORT};urp;StarOffice.ComponentContext"
    for _ in range(retries):
        try:
            ctx = resolver.resolve(url)
            return ctx.ServiceManager, ctx, local
        except Exception as exc:
            last = exc
            time.sleep(delay)
    raise SystemExit(f"Cannot connect: {last}")

smgr, ctx, _local = connect()
desktop = smgr.createInstanceWithContext("com.sun.star.frame.Desktop", ctx)
```

### 6.2 Alternative: officehelper.bootstrap()

Startet oder verbindet zu einer **laufenden** LO-Instanz (GUI oder headless):

```python
import officehelper

xContext = officehelper.bootstrap()
xMCF = xContext.getServiceManager()
desktop = xMCF.createInstanceWithContext("com.sun.star.frame.Desktop", xContext)
```

Beispiel im Repo: `odftoolkit/examplesodf/.../FirstUnoContact/python/FirstUnoContact.py`.

### 6.3 PropertyValue (Speichern, Filter)

```python
from com.sun.star.beans import PropertyValue

def prop(name, value):
    p = PropertyValue()
    p.Name = name
    p.Value = value
    return p

url = uno.systemPathToFileUrl("/abs/path/datei.ods")
doc.storeToURL(url, (prop("FilterName", "calc8"), prop("Overwrite", True)))
doc.close(True)
```

Gängige Filter: `calc8` (ODS), `writer8` (ODT), `draw8` (ODG).

### 6.4 Neues Dokument

```python
def new_doc(desktop, factory):
    # factory: "scalc" | "swriter" | "sdraw" | …
    url = f"private:factory/{factory}"
    return desktop.loadComponentFromURL(url, "_blank", 0, ())

doc = new_doc(desktop, "scalc")
```

### 6.5 Bestehendes Dokument öffnen

```python
url = uno.systemPathToFileUrl(os.path.abspath("datei.ods"))
doc = desktop.loadComponentFromURL(url, "_blank", 0, ())
# … bearbeiten …
doc.storeToURL(url, (prop("FilterName", "calc8"), prop("Overwrite", True)))
doc.close(True)
```

---

## 7. Calc: Tabellen per UNO

### 7.1 Sheets und Zellen

```python
sheet = doc.Sheets.getByName("Sheet1")
sheet.setName("basic")

def cell(sheet, col, row):
    return sheet.getCellByPosition(col, row)  # 0-basiert

c = cell(sheet, 0, 0)
c.setString("Hello")
c.setValue(3.14)
c.setFormula("=SUM(A1:A10)")
```

### 7.2 Zahlenformate

```python
from com.sun.star.lang import Locale

loc = Locale()
loc.Language = "en"
loc.Country = "US"

nf = doc.NumberFormats
key = nf.queryKey("YYYY-MM-DD", loc, True)
if key == -1:
    key = nf.addNew("YYYY-MM-DD", loc)
cell(sheet, 1, 1).NumberFormat = key
```

### 7.3 Datum/Zeit-Serial (Excel/LO-Epoche)

LibreOffice Calc nutzt dieselbe **1899-12-30-Epoche** wie ofcalc default:

```python
import datetime

def lo_date(d: datetime.date) -> float:
    epoch = datetime.date(1899, 12, 30)
    return float((d - epoch).days)

def lo_time(h, m, s=0) -> float:
    return (h * 3600 + m * 60 + s) / 86400.0

c.setValue(lo_date(datetime.date(2026, 5, 30)))
```

### 7.4 Formeln und Locale

Formeln in UNO als **englische Funktionsnamen** mit führendem `=`:

```python
c.setFormula("=IF(A1>0;A2;0)")   # DE-Locale: ; als Argument-Trenner
c.setFormula("=SUM(A1:A10)")
```

**Achtung:** Das **Listentrennzeichen** (`;` vs. `,`) hängt von der LO-Locale ab. Unser Generator nutzt DE-Syntax (`;`). Tests und ofcalc-Locale müssen das berücksichtigen (`-locale de`).

### 7.5 Mehrere Sheets

```python
sheets = doc.Sheets
sheets.insertNewByName("Data", 1)
sheet2 = sheets.getByName("Data")
```

### 7.6 Content Validation (eingeschränkt)

Einfache Validierungen gehen per API:

```python
cr = sheet.getCellRangeByPosition(col, r0, col, r1)
val = cr.createValidation()
val.Type = ...  # com.sun.star.sheet.ValidationType.*
val.ShowList = True
cr.setValidation(val)
```

Komplexe Validierungen (Listen mit Gruppen, mehrere Regeln) sind in **LO 26** per UNO unzuverlässig → XML-Patch (Abschnitt 10).

---

## 8. Writer und Draw (Kurzüberblick)

### Writer

```python
doc = new_doc(desktop, "swriter")
text = doc.Text
cursor = text.createTextCursor()
text.insertString(cursor, "Heading", False)
cursor.ParaStyleName = "Heading 1"
text.insertControlCharacter(cursor, 0, False)  # Absatzumbruch
save_close(doc, path, "writer8")
```

### Draw — Shapes

```python
from com.sun.star.awt import Size

doc = new_doc(desktop, "sdraw")
page = doc.getDrawPages().getByIndex(0)

shape = doc.createInstance("com.sun.star.drawing.RectangleShape")
shape.setSize(Size(4000, 2500))
shape.setPosition(uno.createUnoStruct("com.sun.star.awt.Point", 1000, 1000))
page.add(shape)
save_close(doc, path, "draw8")
```

Shape-Typen: `RectangleShape`, `EllipseShape`, `LineShape`, `TextShape`. Custom Shapes / Galerie-Shapes sind per UNO aufwändig — im ref-lo-Korpus reichen Basisformen; Galerie später manuell ergänzbar.

---

## 9. ODF ohne UNO analysieren

ODF-Dateien sind ZIP-Archive. Wichtigste Teile:

| Datei | Inhalt |
|-------|--------|
| `content.xml` | Dokumentinhalt (Tabellen, Absätze, Formeln) |
| `styles.xml` | Stile, bedingte Formatierung (Styles) |
| `settings.xml` | View-Einstellungen, **Freeze/Split**, Calc-Settings |
| `meta.xml` | Metadaten |
| `META-INF/manifest.xml` | Manifest |

```bash
unzip -l datei.ods
unzip -p datei.ods content.xml  | less
unzip -p datei.ods styles.xml   > styles.xml
unzip -p datei.ods settings.xml > settings.xml
```

**Freeze/Split:** relevante Information steht oft in `settings.xml`, nicht nur in `content.xml`.

Im refcorpus:

```bash
cd refcorpus
tclsh tools/extract-odf-xml.tcl ref-lo/ods/ods-001-cells/ods-001-cells.ods
```

---

## 10. Hybrid: UNO + XML-Patch

### 10.1 Wann reicht UNO nicht?

In **LibreOffice 26** sind per UNO-API problematisch oder unvollständig:

- Named Expressions (komplex)
- Content Validations (mehrere Regeln, Gruppen)
- Conditional Formatting (`calcext:*`-Strukturen)

**Workflow im Projekt** (`tools/odf_patch_lo.py`):

1. UNO erzeugt **Basis-ODS** (Tabellen, Zellen, einfache Inhalte).
2. Python patcht **content.xml** / **styles.xml** im ZIP (Named Ranges, Validierung, CF).
3. `lo_resave()` öffnet die Datei per UNO und speichert erneut → LO normalisiert Struktur.

```python
# Patch-Beispiele (vereinfacht)
patch_named_ranges(path, sheet="valid", ranges=[...], expressions=[...])
patch_content_validations(path, sheet="valid")
patch_conditional_formatting(path, sheet="cf")
lo_resave(path, "calc8")
```

### 10.2 Warum Neuspeichern?

LO ergänzt beim Speichern Attribute, Namespaces und interne IDs, die reines Tcl-/`odf`-Schreiben anders setzen würde. Für **Interop-Tests** wollen wir **LO-native** Dateien — nicht nur schema-valide, sondern **so wie LO sie schreibt**.

---

## 11. Integration in die Projekte

### 11.1 refcorpus — ref-lo erzeugen

```bash
cd refcorpus
tools/run-gen-ref-lo.sh                    # alle 12 Dateien
tools/run-gen-ref-lo.sh ods-001-cells      # einzelne ID
```

Erzeugte IDs: `ods-001-cells` … `ods-010-cross-sheet`, `odt-001-paragraphs`, `odg-001-shape-gallery`.

Detail-Doku: [refcorpus/.../docs/07-gen-ref-lo.md](../refcorpus/docs/07-gen-ref-lo.md)

### 11.2 odf — Referenzkorpus synchronisieren

```bash
cd odf/nogit/tools
./build-ref-lo-corpus.sh
```

Kopiert/sync ref-lo nach `odf/nogit/docs/ref-lo/` für Roundtrip- und Interop-Tests (`tests/test-lo-interop.tcl`).

### 11.3 ofcalc — LO-Regression

```bash
cd ofcalc
tclsh tools/run-all-tests.tcl
tclsh tools/compare-ref-lo.tcl
tclsh tools/lo-gap-report.tcl
```

Umgebungsvariable für externen Korpus:

```bash
export OFCALC_REF_LO=/pfad/zu/ref-lo/ods
```

API: `ofcalc::odfadapter compareWorkbookToLo`, `compareCorpusFile`, `findRefLoDir`.

### 11.4 strict vs. LibreOffice

`odf` schreibt **strict ODF**; LO liest auch Erweiterungen (`calcext:*`, `loext:*`). Policy-Doku: `odf/nogit/docs/12-strict-vs-lo.md`.

Kumulatives Technikwissen: `engine/nogit/wissen.md`.

---

## 12. Fallen, Locale, Debugging

### 12.1 Locale und Formeltrennzeichen

| Thema | Detail |
|-------|--------|
| DE-Locale | `;` zwischen Formelargumenten: `=SUM(A1;A2)` |
| EN-Locale | `,` als Trennzeichen |
| ofcalc | `-locale de` für deutsche Funktionsnamen (`SUMME` statt `SUM`) |

Generator und Tests müssen **dieselbe Locale** annehmen.

### 12.2 Consumer-evaluated Features

Headless `--convert-to` zeigt **kein** angewendetes Pivot, keine sichtbare bedingte Formatierung, keine gefilterte Ansicht. Solche Features brauchen:

- interaktiv in LO erzeugte Referenzdateien, oder
- XML, das LO beim Öffnen anwendet (und erneutes Speichern).

Wunschliste: `odf/nogit/docs/10-lo-referenzkorpus.md`.

### 12.3 Typische Fehler

| Symptom | Ursache | Lösung |
|---------|---------|--------|
| `Cannot connect to LibreOffice on 127.0.0.1:2002` | Listener nicht gestartet | `run-gen-ref-lo.sh` oder manuell `--accept=…` |
| `python3-uno required` | Paket fehlt | `apt install python3-uno` |
| `import uno` schlägt fehl | Falsche Python-Version / kein System-UNO | System-Python nutzen, nicht venv |
| Formel-Ergebnis weicht ab | Locale, Epoche, Lazy-IF | ofcalc `-epoch`, LO-Neuspeichern |
| Validierung/CF fehlt in Datei | UNO-Limit | `odf_patch_lo.py` + `lo_resave` |

### 12.4 Debugging-Reihenfolge

1. LO-Version: `soffice --version`
2. Skript direkt: `python3 tools/gen-ref-lo.py --only ods-001-cells`
3. XML diff: extrahierte `content.xml` vor/nach Roundtrip
4. ofcalc-Einzelfall: `tclsh tools/ofcalc-recalc.tcl datei.ods`
5. Validator: `odfvalidate` / `odfvalidator -strict` (odf-Projekt)

---

## 13. Skript-Referenz im Repo

| Skript | Ort | Zweck |
|--------|-----|-------|
| `run-gen-ref-lo.sh` | `refcorpus/.../tools/` | LO-Listener + Generator |
| `gen-ref-lo.py` | dito | 12 ref-lo-Dateien per UNO |
| `odf_patch_lo.py` | dito | XML-Patch + Neuspeichern |
| `build-ref-lo-corpus.sh` | `odf/nogit/tools/` | odf ref-lo Roundtrip-Set |
| `extract-odf-xml.tcl` | refcorpus tools | XML aus ODF extrahieren |
| `ofcalc-recalc.tcl` | `ofcalc/tools/` | ODS recalc ohne LO |
| `compare-ref-lo.tcl` | dito | Vergleich mit LO-Korpus |

Weitere Kurzdokus (nicht ersetzt durch dieses Handbuch):

- [04-libreoffice-workflow.md](../refcorpus/docs/04-libreoffice-workflow.md) — Roundtrip, PDF/PNG
- [07-gen-ref-lo.md](../refcorpus/docs/07-gen-ref-lo.md) — ref-lo-Generator
- [wissen.md](../nogit/wissen.md) — kumulatives Engine-Wissen

---

## 14. Weiterführende Links

| Ressource | URL |
|-----------|-----|
| LibreOffice API-Dokumentation | https://api.libreoffice.org/ |
| Developers Guide | https://wiki.documentfoundation.org/Documentation/DevGuide |
| Python-UNO (Wiki) | https://wiki.documentfoundation.org/Python_Programming_Guide |
| ODF 1.3 Spezifikation | https://docs.oasis-open.org/office/OpenDocument/v1.3/os/ |
| SDK-Beispiele (lokal) | `odftoolkit/examplesodf/api.libreoffice.org/examples/` |

---

## Schnellstart (Copy & Paste)

```bash
# 1. Pakete
sudo apt install libreoffice python3-uno

# 2. Referenz-ODS erzeugen (Engine)
cd refcorpus
tools/run-gen-ref-lo.sh ods-002-formulas-basic

# 3. PDF-Vorschau
soffice --headless --convert-to pdf --outdir /tmp \
  ref-lo/ods/ods-002-formulas-basic/ods-002-formulas-basic.ods

# 4. XML ansehen
unzip -p ref-lo/ods/ods-002-formulas-basic/ods-002-formulas-basic.ods content.xml | head -80
```

---

*Bei neuen LO-Versionen oder UNO-Erkenntnissen: Abschnitt 12 ergänzen und `engine/nogit/wissen.md` mit Datum versehen.*
