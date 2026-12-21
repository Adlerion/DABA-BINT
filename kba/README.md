# KBA-Prüfstatistik (zweite Datenquelle)

Amtliche Statistik des Kraftfahrt-Bundesamts zu Fahrerlaubnisprüfungen (FE 7) für 2024 und 2025. Wofür wir sie brauchen und was der Abgleich ergeben hat, steht in [docs/06_daten.md](../docs/06_daten.md).

Quelle: Kraftfahrt-Bundesamt, Flensburg, [Statistik Fahrerlaubnisprüfungen](https://www.kba.de/DE/Statistik/Kraftfahrer/Fahrerlaubnisse/Fahrerlaubnispruefungen/fahrerlaubnispruefungen_node.html), Datenlizenz Deutschland – Namensnennung – Version 2.0. Geladen am 21.12.2026.

## Dateien

| Datei | Inhalt |
|---|---|
| `rohdaten/fe7_2024.xlsx`, `rohdaten/fe7_2025.xlsx` | Die Excel-Dateien vom KBA, unverändert |
| `kba_pruefstatistik.py` | Liest die Dateien, prüft sie und schreibt `kba_pruefung.csv` und `kba_daten.sql` |
| `kba_pruefstatistik.ipynb` | Dasselbe als Notebook für Google Colab (aus der .py erzeugt) |
| `kba_pruefung.csv` | Aufbereitete Daten, eine Zeile je Jahr, Gebiet, Klasse, Prüfungsart und Versuch (1.080 Zeilen) |
| `kba_daten.sql` | Dieselben Daten als SQL für den SQL-Editor von Supabase |

Das Schema dazu steht in [`sql/02_kba.sql`](../sql/02_kba.sql): die Tabellen `kba.klasse` und `kba.pruefung` sowie die Sichten `kba.v_vergleich` und `kba.v_bundeslaender`.

## In Supabase laden

1. [`sql/01_schema.sql`](../sql/01_schema.sql) muss schon gelaufen sein, denn `kba.klasse` verweist auf `fahrschule.fahrerlaubnisklasse`.
2. [`sql/02_kba.sql`](../sql/02_kba.sql) ausführen. Das löscht nur das Schema `kba` und legt es neu an.
3. `kba/kba_daten.sql` ausführen.

## Neu erzeugen

```
pip install pandas openpyxl
python kba/kba_pruefstatistik.py
```

Liegen die Excel-Dateien in `rohdaten/`, nimmt das Skript diese. Fehlt eine, lädt es sie von kba.de. Für ein neues Jahr reicht es, die Liste `JAHRE` im Skript zu ergänzen. Das Skript bricht ab, wenn eine der Prüfungen auf Stimmigkeit nicht aufgeht. Dann wird nichts geschrieben.
