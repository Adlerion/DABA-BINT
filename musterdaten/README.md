# Musterdaten Fahrschule (DABA-Punkt 5)

| Datei / Ordner | Inhalt |
|---|---|
| `musterdaten_fahrschule.ipynb` | Notebook für Google Colab (*Datei → Notebook hochladen*, dann *Laufzeit → Alle ausführen*) |
| `musterdaten_fahrschule.py` | Derselbe Code als Python-Skript (PyCharm). Das Notebook wird daraus erzeugt. |
| `musterdaten_csv/` | Die damit erzeugten Daten: eine CSV je Tabelle und `bericht.json` |

## Alles zufallsgeneriert

Das Skript erzeugt alle Daten per Zufall, mit festem Startwert (Seed 2026). Bei gleichem Seed und gleicher
Faker-Version (`faker==40.69.0`) entsteht exakt derselbe Datenbestand. Ein anderer Seed liefert einen neuen,
ebenso stimmigen Datenbestand.

| Was | Wie es entsteht |
|---|---|
| Namen, Städte, Mail-Anbieter | Bibliothek Faker (deutsch) |
| Orte | eine Zufallsstadt mit mehreren PLZ, dazu Umlandgemeinden; eine PLZ deckt zwei Orte ab |
| Fahrlehrer | Name, Eintrittsdatum, Berechtigungen für Motorrad/Anhänger zufällig verteilt |
| Fahrzeuge | Marke/Modell zufällig aus einer Auswahl je Klasse, Kennzeichen aus dem Stadtnamen |
| Schüler | Name, Alter, Geschlecht, Wohnort, Telefon, E-Mail, Anmeldedatum (Saisoneffekt) |
| Ausbildungen, Fahrstunden, Prüfungen | Simulation über zwei Jahre, hält die Regeln R1–R10 ein |
| Muster und Auffälligkeiten | **welcher** Fahrlehrer welche Rolle hat, **wie stark** der Effekt ist und **wann** etwas passiert, wird gezogen |
| Unsauberkeiten | Menge je Art zufällig, die genauen Zahlen stehen in `bericht.json` |

Fest vorgegeben sind nur die **Bereiche und Quoten** in Teil 1 (z. B. Bestehensquote, Stunden je Woche) und
die Referenzdaten, die schon in der Datenbank stehen (Klassen, Stundenarten, Pflichtstunden).

## Ergebnis des aktuellen Laufs (Seed 2026)

| Tabelle | Zeilen |
|---|---|
| ort | 16 |
| fahrschueler | 252 (250 + 2 Dubletten) |
| fahrlehrer | 12 |
| fahrzeug | 14 |
| fahrlehrer_berechtigung | 23 |
| ausbildung | 255 |
| fahrstunde | 7.357 |
| pruefung | 718 |

Alle Regeln R1–R10 sind eingehalten. Die CSVs ließen sich fehlerfrei in eine frische Kopie des Schemas laden,
mit allen Triggern und Constraints.

Gezogene Rollen und Ereignisse in diesem Lauf (stehen auch in `bericht.json`):
- Fahrlehrer **7** schickt früh zur Prüfung (Bestehensquote im 1. Versuch nur 15 %)
- Fahrlehrer **2** ist sehr gründlich (mehr Stunden, Quote 80 %)
- Fahrlehrer **10** bekommt bevorzugt ältere Schüler (Störfaktor)
- Fahrlehrer **9** wird am 17.10.2024 neu eingestellt (Einarbeitung)
- Fahrlehrer **12** scheidet am 05.08.2025 aus (danach nur Vertretung für seine Schüler)
- Pkw **CL-FS 103** fällt am 23.03.2025 aus und wird ersetzt
- Glatteiswoche ab 27.01.2025

## Annahmen prüfen

⚠️ **Die Bereiche und Quoten in Teil 1 hat Claude vorgeschlagen.** Bewertet wird laut Kurs die Herleitung.
Prüft deshalb jede Annahme, ändert, was ihr anders seht, und begründet sie in eigenen Worten.

## Direkt nach Supabase laden (Teil 9)

`LADEN = True` ist eingeschaltet: Wer das Notebook ausführt, schreibt die Daten am Ende direkt in Supabase.

- **Mehrfach ausführen ist kein Problem.** Jeder Lauf leert die Tabellen mit Musterdaten und lädt alles neu.
  Mit gleichem Seed sieht die Datenbank danach genauso aus wie vorher. Klassen, Stundenarten und Pflichtstunden
  bleiben unberührt.
- **Alles oder nichts:** Der Lauf ist eine einzige Transaktion. Bei einem Fehler (Passwort, Verbindung, Regel
  verletzt) wird alles zurückgerollt, die alten Daten bleiben stehen.
- **Passwort:** In Colab links unter „Secrets" (Schlüssel-Symbol) als `SUPABASE_PASSWORT` hinterlegen und den
  Notebook-Zugriff erlauben. Sonst fragt das Skript danach. Es steht nie im Code.
- `psycopg2` wird bei Bedarf automatisch installiert.
- ⚠️ Daten, die ihr von Hand in diese Tabellen eintragt, sind nach dem nächsten Lauf weg.
- Wer nur Daten erzeugen will, ohne zu laden, setzt `LADEN = False`.

## Begriffe in den Daten

Alle Werte sind deutsch: Status `durchgeführt` / `abgesagt` / `nicht erschienen`, Prüfungsart `Theorie` /
`Praxis`, Getriebe `Schaltgetriebe` / `Automatik`. Nur `bestanden` steht als `true`/`false` in der Datenbank,
weil es ein echter Wahrheitswert (boolean) ist.
