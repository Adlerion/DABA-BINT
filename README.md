# DABA & BINT · Fahrschule

Prüfungsleistungen an der THWS bei Prof. Butscher, WS 26/27, jeweils Thema 01 „Fahrschule"

| | |
|---|---|
| **Team** | Alexander Adler, Marie Müller, Loris Starkmann |
| **Abgabe** | 19.01.2027 im Moodle |
| **DABA** (Datenbanken) | Wir bauen die Datenbank einer Fahrschule: von der Miniwelt bis zur laufenden DB mit Daten |
| **BINT** (Business Intelligence) | Wir werten dieselbe Datenbank aus. Leitfrage: *Welcher Fahrlehrer braucht im Schnitt die meisten Stunden bis zur bestandenen Prüfung und woran könnte das liegen?* |

---

## So gehst du das Projekt durch

Die Dokumentation folgt dem klassischen Entwurfsweg, aufgebaut wie die Beispielprojekte von Prof. Butscher (`mini-contacts`). Jeder Schritt hat ein eigenes Dokument und baut auf dem vorherigen auf.

```mermaid
flowchart LR
    A["Miniwelt und\nAnforderungen"] --> B["ER-Modell"] --> C["Normalisierung\n1NF bis 3NF"] --> D["Relationales\nModell"] --> E["PostgreSQL-Schema\nin Supabase"] --> F["Daten: Musterdaten\nund KBA-Statistik"] --> G["Auswertung\n(BINT)"]
```

| Schritt | Dokument | Was drinsteht | ca. Lesezeit |
|---|---|---|---|
| 1. Fachliche Vorüberlegungen | [docs/01_vorueberlegungen.md](docs/01_vorueberlegungen.md) | Miniwelt, was wir bewusst weglassen, was die Datenbank leisten muss, **offene Punkte fürs Team** | 8 min |
| 2. ER-Modell | [docs/02_er_modell.md](docs/02_er_modell.md) | ER-Modell in Chen-Notation (Entitäten, Beziehungen, Attribute), Kardinalitäten, Entwurfsentscheidungen, die Knacknuss „Ausbildungsstand“ | 7 min |
| 3. Normalisierung | [docs/03_normalisierung.md](docs/03_normalisierung.md) | Von der Papier-Ausbildungskarte Schritt für Schritt zur 3. Normalform, was wir speichern und was wir berechnen | 10 min |
| 4. Relationales Modell | [docs/04_relationales_modell.md](docs/04_relationales_modell.md) | Vom ER-Modell und 3NF-Ergebnis zu den Tabellen, Diagramm des relationalen Modells, alle Tabellen und Attribute | 7 min |
| 5. Physisches Modell | [docs/05_physisches_modell.md](docs/05_physisches_modell.md) und [sql/01_schema.sql](sql/01_schema.sql) | PostgreSQL in Supabase, Geschäftsregeln R1–R21, Ausbildungsstand in der Datenbank, Beispielabfragen | 10 min |
| 6. Daten | [docs/06_daten.md](docs/06_daten.md), [sql/03_datenqualitaet.sql](sql/03_datenqualitaet.sql), [musterdaten/README.md](musterdaten/README.md), [kba/README.md](kba/README.md) | Zwei Quellen: selbst erzeugte Musterdaten und die amtliche KBA-Prüfstatistik; Datenqualität beider Quellen mit Zahlen vorher und nachher, Gegenprobe, Abgleich der Durchfallquoten | 14 min |
| 7. Abfragen | [docs/07_abfragen.md](docs/07_abfragen.md), [sql/04_abfragen.sql](sql/04_abfragen.sql) | Zehn fachliche Fragen, jeweils mit SQL, Ergebnis und Interpretation, dazu die Nachrechnung auf einem zweiten Weg | 15 min |
| 8. Kennzahlen (BINT) | [docs/08_kennzahlen.md](docs/08_kennzahlen.md), [sql/06_kennzahlen.sql](sql/06_kennzahlen.sql) | Siebzehn Kennzahlen: Definition, Ergebnis, Vorschlag fürs Dashboard, was noch fehlt | 12 min |
| Dashboards (BINT) | [bi/](bi/) | BI-Aufbereitung der Musterdaten für die Dashboards | – |
| KI-Nutzung | [docs/ki_transparenz.md](docs/ki_transparenz.md) | Was die KI gemacht hat, wo sie falsch lag und was **wir noch selbst ausfüllen** müssen | 5 min |

---

## Stand der Abgabepunkte

### DABA

| # | Abgabepunkt | Stand | Wo |
|---|---|---|---|
| 1 | Miniwelt, was bewusst nicht abgebildet wird | ✅ Entwurf, im Team abstimmen | 01 · Abschnitte 1.1, 1.2 |
| 2 | ER-Modell mit Kardinalitäten | ✅ Entwurf | 02 |
| 3 | Normalisierung bis 3NF, Schritte dokumentiert | ✅ Entwurf | 03 |
| 4 | Relationales Modell und angelegte Datenbank | ✅ Überarbeitet am 15.12.2026 (Lehrberechtigung, Klassen, Anhänger, Preise, Zahlungen, Sehtest/Erste Hilfe, begleitetes Fahren), lokal getestet und in Supabase angelegt; Fahrerlaubnisklassen, Aufstieg, A80, Theorieunterricht mit Anwesenheit, R16–R19 und Ausbildungsstand als Checkliste ebenfalls am 15.12.2026 eingespielt; Begleitfahrzeug bei Zweirädern (R20), AM ab 15 und gespeicherter Ausbildungsstand am 15.12.2026 neu aufgesetzt | 04, 05, sql/01_schema.sql |
| 5 | Daten geladen (Musterdaten mit Skript und Begründung) | ✅ Skript an das überarbeitete Schema angepasst, Daten in Supabase geladen (zuletzt 31.12.2026); ✅ zweite Quelle KBA-Prüfstatistik aufbereitet, geprüft und in Supabase eingespielt (Schema `kba`, 21.12.2026); 🟡 Begründung der Annahmen fehlt | 06, musterdaten/, kba/ |
| 6 | Abfragen, die fachliche Fragen beantworten | ✅ Zehn Abfragen mit Ergebnis und Interpretation, lokal getestet und nachgerechnet (31.12.2026); Interpretation im Team abstimmen | 07, sql/04_abfragen.sql |
| – | KI-Transparenz | 🟡 Begonnen, Team muss ergänzen | ki_transparenz.md |

### BINT

| # | Abgabepunkt | Stand |
|---|---|---|
| 1 | Datenbasis beschrieben und aufbereitet | ✅ Zwei Quellen beschrieben, Datenqualität der KBA-Daten geprüft; Unsauberkeiten der Musterdaten gefunden und im Schema `bereinigt` behoben, mit Zahlen vorher und nachher (06 · Abschnitt 6.5, 21.12.2026). PLZ und Ort passten nicht zusammen, das ist im Skript behoben und neu geladen (31.12.2026) |
| 2 | Kennzahlen definiert und begründet | 🟡 Siebzehn Kennzahlen definiert, vierzehn davon berechnet (08), für die Kosten gibt es einen Vorschlag mit Quellen (08 · Abschnitt 8.3), Materialien sind offen; Begründung im Team abstimmen |
| 3 | Sternschema | ⏳ |
| 4 | Bericht/Dashboard zur Leitfrage | ⏳ |
| 5 | Eine Kennzahl auf zweitem Weg gegengerechnet | ⏳ |
| 6 | Grenzen benannt | 🟡 Erste Grenze notiert: Vertretungsstunden verwässern die Zurechnung zum Fahrlehrer |

---

## Die Datenbank

- **Wo:** PostgreSQL auf Supabase (Projekt `qwvcnqkiyzcuxhmxakez`), alles im Schema **`fahrschule`**
- **Zugang in PyCharm:** Database-Fenster (Zylinder rechts) → globale Verbindung über den Session Pooler
- **Neu aufsetzen:** [`sql/01_schema.sql`](sql/01_schema.sql) öffnen, Verbindung wählen, alles markieren, **Strg + Enter**.
  ⚠️ Das Skript löscht dabei das Schema `fahrschule` samt Daten und legt es neu an.
- **KBA-Prüfstatistik (seit 21.12.2026):** Schema **`kba`** mit 1.080 Zeilen für 2024 und 2025, Vergleichssicht `kba.v_vergleich`.
- **Bereinigte Musterdaten:** Schema **`bereinigt`** aus [`sql/03_datenqualitaet.sql`](sql/03_datenqualitaet.sql) mit Sichten auf `fahrschule`: 250 Schüler ohne Dubletten, einheitliche Telefonnummern, reparierte E-Mail-Adressen. Befunde vorher und nachher in `bereinigt.v_datenqualitaet`. 
- **Inhalt aktuell (Supabase, seit 31.12.2026):** Schema mit Voraussetzungen, Theorieunterricht, Begleitfahrzeug und gespeichertem Ausbildungsstand, dazu die Musterdaten:
  253 Schüler, 254 Ausbildungen, davon 50 mit begleitetem Fahren, 7.140 Fahrstunden (1.173 davon mit Begleitfahrzeug), 639 Prüfungen, 418 Theoriestunden
  mit 3.233 Anwesenheiten, 447 Nachweise, 84 Begleitpersonen, 1.299 Zahlungen, 19 Fahrzeuge. Alle Regeln R1–R21 eingehalten.
- **Prüfungsfahrt (in Supabase seit 31.12.2026):** Stundenart 6, Regel R21 und Sicht `v_einsatz` für die Auslastung aus [`sql/05_pruefungsfahrt.sql`](sql/05_pruefungsfahrt.sql). Die vorhandenen Daten blieben erhalten.

```sql
-- Zum Ausprobieren
SELECT * FROM fahrschule.ausbildungsklasse;
SELECT * FROM fahrschule.pflichtstunden;
SELECT * FROM fahrschule.v_ausbildungsstand_heute;          -- gespeicherter Stand aller Ausbildungen
SELECT * FROM fahrschule.ausbildungsstand_am('2026-06-30'); -- Stand zu einem beliebigen Stichtag (berechnet)
SELECT * FROM fahrschule.v_stundenuebersicht;               -- je Schüler: Fahrstunden, Sonderfahrten, Theoriestunden
SELECT * FROM fahrschule.v_offene_anforderungen;            -- was laufenden Ausbildungen noch fehlt (Stunden, Themen, Prüfungen)
SELECT * FROM fahrschule.v_kontostand WHERE offen > 0;      -- offene Beträge
```

---

## Projektstruktur

```
DABA-BINT/
├── README.md                  ← diese Übersicht
├── docs/
│   ├── 01_vorueberlegungen.md
│   ├── 02_er_modell.md
│   ├── er_modell_chen.svg     ← ER-Modell in Chen-Notation, eingebunden in 02
│   ├── er_modell_attribute.svg  ← Attribute in Chen-Notation, eingebunden in 02
│   ├── 03_normalisierung.md
│   ├── 04_relationales_modell.md
│   ├── relationales_modell.svg  ← Tabellendiagramm, eingebunden in 04
│   ├── 05_physisches_modell.md
│   ├── 06_daten.md
│   ├── 07_abfragen.md
│   ├── 08_kennzahlen.md
│   └── ki_transparenz.md
├── sql/
│   ├── 01_schema.sql          ← Schema fahrschule (Betrieb der Fahrschule)
│   ├── 02_kba.sql             ← Schema kba (KBA-Prüfstatistik, Vergleichssichten)
│   ├── 03_datenqualitaet.sql  ← Schema bereinigt (Prüfregeln, Bereinigung, vorher und nachher)
│   ├── 04_abfragen.sql        ← zehn Abfragen zu fachlichen Fragen (nur lesend)
│   ├── 05_pruefungsfahrt.sql  ← rüstet die Prüfungsfahrt in einer bestehenden Datenbank nach (in 01 schon enthalten)
│   └── 06_kennzahlen.sql      ← Kennzahlen für BINT (nur lesend)
├── musterdaten/
│   ├── README.md              ← Schritt 6: was das Skript erzeugt, wie man es ausführt und nach Supabase lädt
│   ├── musterdaten_fahrschule.py
│   ├── musterdaten_fahrschule.ipynb   ← dasselbe für Google Colab (aus der .py erzeugt)
│   └── sql/                   ← dieselben Daten als SQL für den Supabase-Editor (daten_1 bis daten_3) und das Skript, das sie erzeugt
├── kba/                       ← zweite Datenquelle: KBA-Rohdateien, Aufbereitungsskript, CSV und SQL
└── bi/                        ← Aufbereitung für die Dashboards (BINT)
```

## Nächste Schritte

1. **Team:** die vorgeschlagenen Kosten für Fahrzeuge und Fahrlehrer prüfen und beschließen, außerdem festlegen, was bei den Materialien gezählt wird (siehe [Schritt 8](docs/08_kennzahlen.md), Abschnitt 8.3)
2. **Team:** die Annahmen in Teil 1 des Musterdaten-Skripts prüfen und in eigenen Worten begründen
3. BINT: Sternschema, Dashboard, Gegenrechnung
