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
| Fahrlehrer | Name, Eintrittsdatum; alle haben die Lehrberechtigung B, die Lehrberechtigung A (Zweiräder) ist zufällig verteilt |
| Fahrzeuge | Marke/Modell zufällig aus einer Auswahl je Fahrzeugtyp (Schwerpunkt BMW, Mercedes-Benz und Audi), Kennzeichen aus dem Stadtnamen; der Anhänger ist ein eigenes Fahrzeug; welche Klassen ein Fahrzeug bedienen darf, steht in `fahrzeug_klasse` |
| Schüler | Name, Alter, Wohnort, Telefon, E-Mail, Anmeldedatum (Saisoneffekt), bei rund 65 % eine (erfundene) IBAN, bei jungen Schülern oft mit den Eltern als Kontoinhaber |
| Ausbildungen, Fahrstunden, Prüfungen | Simulation über zwei Jahre in acht Klassen (B, B197, B78, BE, A2, A, A1, AM), rund ein Drittel der Pkw-Anfänger mit begleitetem Fahren ab 17; hält die Regeln R1–R15 ein |
| Nachweise | Sehtest und Erste-Hilfe-Kurs je Schüler, meist kurz vor oder nach der Anmeldung; ein neuer Sehtest, wenn der alte bei einer Prüfung älter als 2 Jahre wäre; bei BE keine |
| Begleitpersonen | ein oder zwei Elternteile je BF17-Ausbildung, 38–56 Jahre alt, Führerschein seit dem 18.–25. Lebensjahr |
| Zahlungen | monatliche Abrechnung nach der Preisliste in `sql/01_schema.sql`; säumige Zahler hinterlassen offene Posten |
| Muster und Auffälligkeiten | **welcher** Fahrlehrer welche Rolle hat, **wie stark** der Effekt ist und **wann** etwas passiert, wird gezogen |
| Unsauberkeiten | Menge je Art zufällig, die genauen Zahlen stehen in `bericht.json` |

Fest vorgegeben sind nur die **Bereiche und Quoten** in Teil 1 (z. B. Bestehensquote, Stunden je Woche) und
die Referenzdaten, die schon in der Datenbank stehen (Klassen, Lehrberechtigungen, Nachweisarten, Stundenarten, Pflichtstunden, Preise).

## Ergebnis des aktuellen Laufs (Seed 2026)

| Tabelle | Zeilen |
|---|---|
| ort | 16 |
| fahrschueler | 253 (250 + 3 Dubletten) |
| nachweis | 474 |
| fahrlehrer | 12 |
| fahrzeug | 17 (10 Pkw, 4 Motorräder, 1 Leichtkraftrad, 1 Kleinkraftrad, 1 Anhänger) |
| fahrzeug_klasse | 34 |
| fahrlehrer_berechtigung | 16 |
| ausbildung | 255 (66 mit begleitetem Fahren) |
| begleitperson | 109 |
| fahrstunde | 7.299 |
| pruefung | 711 |
| zahlung | 1.289 |

Alle Regeln R1–R15 sind eingehalten. Die CSVs ließen sich fehlerfrei in eine frische Kopie des Schemas laden,
mit allen Triggern und Constraints.

Gezogene Rollen und Ereignisse in diesem Lauf (stehen auch in `bericht.json`):
- Fahrlehrer **7** schickt früh zur Prüfung (Bestehensquote im 1. Versuch 47 %, zusammen mit Fahrlehrer 6 der niedrigste Wert)
- Fahrlehrer **2** ist sehr gründlich (mehr Stunden, Quote 62 %; in diesem Lauf kaum sichtbar)
- Fahrlehrer **10** bekommt bevorzugt ältere Schüler (Störfaktor)
- Fahrlehrer **9** wird am 17.10.2024 neu eingestellt (Einarbeitung)
- Fahrlehrer **12** scheidet am 05.08.2025 aus (in diesem Lauf waren seine Ausbildungen bis dahin schon beendet)
- Pkw **CL-FS 103** fällt am 23.03.2025 aus und wird ersetzt
- Glatteiswoche ab 27.01.2025
- 17 säumige Zahler; insgesamt sind am 30.06.2026 rund 72.900 € offen (Sicht `v_kontostand`)

## Annahmen prüfen

⚠️ **Die Bereiche und Quoten in Teil 1 hat Claude vorgeschlagen.** Bewertet wird laut Kurs die Herleitung.
Prüft deshalb jede Annahme, ändert, was ihr anders seht, und begründet sie in eigenen Worten.

## Direkt nach Supabase laden (Teil 9)

`LADEN = True` ist eingeschaltet: Wer das Notebook ausführt, schreibt die Daten am Ende direkt in Supabase.

- **Mehrfach ausführen ist kein Problem.** Jeder Lauf leert die Tabellen mit Musterdaten und lädt alles neu.
  Mit gleichem Seed sieht die Datenbank danach genauso aus wie vorher. Klassen, Lehrberechtigungen, Nachweisarten,
  Stundenarten, Pflichtstunden und Preise bleiben unberührt.
- **Alles oder nichts:** Der Lauf ist eine einzige Transaktion. Bei einem Fehler (Passwort, Verbindung, Regel
  verletzt) wird alles zurückgerollt, die alten Daten bleiben stehen.
- **Passwort:** In Colab links unter „Secrets" (Schlüssel-Symbol) als `SUPABASE_PASSWORT` hinterlegen und den
  Notebook-Zugriff erlauben. Sonst fragt das Skript danach. Es steht nie im Code.
- `psycopg2` wird bei Bedarf automatisch installiert.
- ⚠️ Daten, die ihr von Hand in diese Tabellen eintragt, sind nach dem nächsten Lauf weg.
- Wer nur Daten erzeugen will, ohne zu laden, setzt `LADEN = False`.

## Begriffe in den Daten

Alle Werte sind deutsch: Status `durchgeführt` / `abgesagt` / `nicht erschienen`, Prüfungsart `Theorie` /
`Praxis`, Getriebe `Schaltgetriebe` / `Automatik`, Zahlart `Überweisung` / `Lastschrift` / `bar` / `EC-Karte`. Nur `bestanden` steht als `true`/`false` in der Datenbank,
weil es ein echter Wahrheitswert (boolean) ist.
