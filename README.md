# DABA & BINT · Fahrschule

Prüfungsleistungen an der THWS bei Prof. Butscher, WS 26/27, jeweils Thema 01 „Fahrschule"

| | |
|---|---|
| **Team** | Alexander Adler, Marie Müller, Loris Starkmann |
| **Abgabe** | 19.01.2027 im Moodle (beide Fächer) · Themenwechsel möglich bis 06.01.2027 |
| **DABA** (Datenbanken) | Wir bauen die Datenbank einer Fahrschule: von der Miniwelt bis zur laufenden DB mit Daten |
| **BINT** (Business Intelligence) | Wir werten dieselbe Datenbank aus. Leitfrage: *Welcher Fahrlehrer braucht im Schnitt die meisten Stunden bis zur bestandenen Prüfung und woran könnte das liegen?* |

---

## So gehst du das Projekt durch

Am besten in dieser Reihenfolge lesen. Jede Datei baut auf der vorherigen auf.

| # | Datei | Was drinsteht | ca. Lesezeit |
|---|---|---|---|
| 1 | [docs/01_miniwelt_er_modell.md](docs/01_miniwelt_er_modell.md) | Was wir abbilden (und was nicht), alle Tabellen, ER-Diagramm, Kardinalitäten, die Knacknuss „Ausbildungsstand", Geschäftsregeln R1–R19, **offene Punkte fürs Team** | 15 min |
| 2 | [docs/02_normalisierung.md](docs/02_normalisierung.md) | Von der Papier-Ausbildungskarte Schritt für Schritt zur 3. Normalform | 10 min |
| 3 | [sql/01_schema.sql](sql/01_schema.sql) | Das fertige Datenbankskript: Tabellen, Regeln, Auswertungsfunktion, feste Daten | 10 min |
| 4 | [docs/ki_transparenz.md](docs/ki_transparenz.md) | Was die KI gemacht hat, wo sie falsch lag und was **wir noch selbst ausfüllen** müssen | 5 min |
| 5 | [musterdaten/README.md](musterdaten/README.md) | Wie die Musterdaten entstehen, welche Muster und Fehler eingebaut sind, wie man sie nach Supabase lädt | 5 min |

---

## Stand der Abgabepunkte

### DABA

| # | Abgabepunkt | Stand | Wo |
|---|---|---|---|
| 1 | Miniwelt, was bewusst nicht abgebildet wird | ✅ Entwurf, im Team abstimmen | 01 · Abschnitt 1 |
| 2 | ER-Modell mit Kardinalitäten | ✅ Entwurf | 01 · Abschnitte 2, 4, 5 |
| 3 | Normalisierung bis 3NF, Schritte dokumentiert | ✅ Entwurf | 02 |
| 4 | Relationales Modell und angelegte Datenbank | ✅ Überarbeitet am 15.12.2026 (Lehrberechtigung, Klassen, Anhänger, Preise, Zahlungen, Sehtest/Erste Hilfe, begleitetes Fahren), lokal getestet und in Supabase angelegt; Fahrerlaubnisklassen, Aufstieg, A80, Theorieunterricht mit Anwesenheit, R16–R19 und Ausbildungsstand als Checkliste ebenfalls am 15.12.2026 eingespielt | sql/01_schema.sql |
| 5 | Daten geladen (Musterdaten mit Skript und Begründung) | ✅ Skript an das überarbeitete Schema angepasst, Daten in Supabase geladen (15.12.2026); 🟡 Begründung der Annahmen fehlt | musterdaten/ |
| 6 | Abfragen, die fachliche Fragen beantworten | ⏳ Erste Bausteine vorhanden | 01 · Abschnitt 3 |
| – | KI-Transparenz | 🟡 Begonnen, Team muss ergänzen | ki_transparenz.md |

### BINT

| # | Abgabepunkt | Stand |
|---|---|---|
| 1 | Datenbasis beschrieben und aufbereitet | ⏳ Nach den Musterdaten |
| 2 | Kennzahlen definiert und begründet | 🟡 Kennzahlen im Modell schon ableitbar (01 · Abschnitt 7) |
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
- **Inhalt aktuell (Supabase, seit 15.12.2026):** Schema mit Voraussetzungen, Theorieunterricht und Ausbildungsstand, dazu die Musterdaten (Seed 2026):
  252 Schüler, 252 Ausbildungen, davon 55 mit begleitetem Fahren, 7.053 Fahrstunden, 620 Prüfungen, 418 Theoriestunden
  mit 3.126 Anwesenheiten, 436 Nachweise, 85 Begleitpersonen, 1.279 Zahlungen, 19 Fahrzeuge. Alle Regeln R1–R19 eingehalten.

```sql
-- Zum Ausprobieren
SELECT * FROM fahrschule.ausbildungsklasse;
SELECT * FROM fahrschule.pflichtstunden;
SELECT * FROM fahrschule.ausbildungsstand('2026-06-30');   -- Stand aller Ausbildungen zum Stichtag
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
│   ├── 01_miniwelt_er_modell.md
│   ├── er_diagramm.svg        ← ER-Diagramm, eingebunden in 01
│   ├── 02_normalisierung.md
│   └── ki_transparenz.md
├── sql/
│   └── 01_schema.sql
└── musterdaten/
    ├── README.md              ← was das Skript erzeugt, wie man es ausführt und nach Supabase lädt
    ├── musterdaten_fahrschule.py
    └── musterdaten_fahrschule.ipynb   ← dasselbe für Google Colab (aus der .py erzeugt)
```

## Nächste Schritte

1. **Team:** die offenen Punkte in `01_miniwelt_er_modell.md`, Abschnitt 8, entscheiden
2. **Team:** die Annahmen in Teil 1 des Musterdaten-Skripts prüfen und in eigenen Worten begründen
3. SQL-Abfragen für DABA-Punkt 6
4. BINT: Sternschema, Kennzahlen, Dashboard, Gegenrechnung
