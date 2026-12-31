# Musterdaten Fahrschule (DABA-Punkt 5)

| Datei / Ordner | Inhalt |
|---|---|
| `musterdaten_fahrschule.ipynb` | Notebook für Google Colab (*Datei → Notebook hochladen*, dann *Laufzeit → Alle ausführen*) |
| `musterdaten_fahrschule.py` | Derselbe Code als Python-Skript (PyCharm). Das Notebook wird daraus erzeugt. |
| `musterdaten_csv/` | Die damit erzeugten Daten: eine CSV je Tabelle und `bericht.json` |

## Skript ist neuer als die geladenen Daten

Am 31.12.2026 haben wir das Skript umgebaut. **Supabase, die SQL-Dateien in `sql/` und alle Zahlen in den Dokumenten zeigen noch den Lauf davor.** Wer das Notebook jetzt mit `LADEN = True` ausführt, ersetzt die Daten in Supabase. Das machen wir erst, wenn das Team es beschlossen hat.

**Wie das Bestehen jetzt entsteht**

| | vorher | jetzt |
|---|---|---|
| Theorie | 58 % für alle | KBA-Wert je Klasse und Versuch |
| Praxis | 65 % für alle, mal Faktor des Fahrlehrers | KBA-Wert je Klasse und Versuch, verschoben durch den Übungsgrad |
| Fahrlehrer | eigener Faktor auf das Bestehen | wirkt nur darüber, wie viel er vor der Prüfung üben lässt |

Der Übungsgrad sind die geleisteten Einheiten geteilt durch die Einheiten, die der Schüler braucht. Wer 10 % zu wenig geübt hat, besteht in Klasse B rund 10 Prozentpunkte seltener. **Diese Stärke ist eine Annahme ohne Quelle.** Die KBA-Werte sind dagegen echt (FE 7.3, Deutschland 2025).

Auch so bleiben es künstliche Daten. Die Muster haben wir vorgegeben, sie sind keine Erkenntnis über echte Fahrschulen.

**Probelauf mit Seed 2026 (nur lokal):** 253 Schüler, 254 Ausbildungen, 7.140 Fahrstunden, 639 Prüfungen, 1.299 Zahlungen. Alle Regeln R1–R21 sind eingehalten, die Datenbank hat alle Zeilen angenommen. Durchfallquoten: Theorie 42,8 %, Praxis 30,5 % (Deutschland 2025: 40,6 % und 30,6 %). Bei kleinen Klassen schwanken die Quoten durch Zufall weiter stark.

**Orte:** Die Fahrschule liegt in Suhl. Alle 16 Paare aus Postleitzahl und Ort sind echt, geprüft mit openplzapi.org. Die Kennzeichen beginnen mit SHL.

Beim neuen Laden gehört auch die Tabelle `ort_referenz` in `sql/03_datenqualitaet.sql` angepasst, sie kennt nur die alten Orte.

## Alles zufallsgeneriert

Das Skript erzeugt alle Daten per Zufall, mit festem Startwert (Seed 2026). Bei gleichem Seed und gleicher
Faker-Version (`faker==40.69.0`) entsteht exakt derselbe Datenbestand. Ein anderer Seed liefert einen neuen,
ebenso stimmigen Datenbestand.

| Was | Wie es entsteht |
|---|---|
| Namen, Mail-Anbieter | Bibliothek Faker (deutsch) |
| Orte | Nicht zufällig: Suhl mit drei PLZ und Orte aus der Umgebung als feste Liste; zufällig ist nur, wer wo wohnt |
| Fahrlehrer | Name, Eintrittsdatum; alle haben die Lehrberechtigung B, die Lehrberechtigung A (Zweiräder) ist zufällig verteilt |
| Fahrzeuge | Marke/Modell zufällig aus einer Auswahl je Fahrzeugtyp (Schwerpunkt BMW, Mercedes-Benz und Audi), Kennzeichen mit SHL für Suhl; der Anhänger ist ein eigenes Fahrzeug; bei Zweirädern fährt der Fahrlehrer in einem Pkw hinterher (Begleitfahrzeug, täglich wechselnd); welche Klassen ein Fahrzeug bedienen darf, steht in `fahrzeug_klasse` |
| Schüler | Name, Alter, Wohnort, Telefon, E-Mail, Anmeldedatum (Saisoneffekt), bei rund 65 % eine (erfundene) IBAN, bei jungen Schülern oft mit den Eltern als Kontoinhaber |
| Ausbildungen, Fahrstunden, Prüfungen | Simulation über zwei Jahre in elf Ausbildungsklassen (B, B197, B78, BE, AM, A1, A2, A, A80 und die Aufstiege A1→A2, A2→A); mehr Pkw-Schüler lernen auf Automatik (B197, B78) als auf Schaltwagen; rund ein Drittel der Pkw-Anfänger mit begleitetem Fahren ab 17; hält die Regeln R1–R20 ein |
| Mitgebrachte Fahrerlaubnisse | Wer BE oder einen Aufstieg ohne passende Ausbildung bei uns beginnt, bringt B, A1 bzw. A2 mit (beim Aufstieg seit mindestens 2 Jahren) |
| Nachweise | Sehtest und Erste-Hilfe-Kurs je Schüler, meist kurz vor oder nach der Anmeldung; ein neuer Sehtest, wenn der alte bei einer Prüfung älter als 2 Jahre wäre; bei BE keine |
| Theorieunterricht | Fester Wochenplan im einzigen Schulungsraum, 18:15–19:45: Mo und Mi Grundstoff (12 Themen reihum), Di Zusatzstoff Zweirad, Do Zusatzstoff Pkw; Lehrer zufällig unter den passend berechtigten; Schüler besuchen die noch fehlenden Themen und verpassen 15 % der Termine; die Theorieprüfung erst nach dem letzten Pflichtthema |
| Begleitpersonen | Ein oder zwei Elternteile je BF17-Ausbildung, 38–56 Jahre alt, Führerschein seit dem 18.–25. Lebensjahr |
| Zahlungen | Monatliche Abrechnung nach der Preisliste in `sql/01_schema.sql`; säumige Zahler hinterlassen offene Posten |
| Muster und Auffälligkeiten | **Welcher** Fahrlehrer welche Rolle hat, **wie stark** der Effekt ist und **wann** etwas passiert, wird gezogen |
| Unsauberkeiten | Menge je Art zufällig, die genauen Zahlen stehen in `bericht.json`; gefunden und bereinigt in [`sql/03_datenqualitaet.sql`](../sql/03_datenqualitaet.sql), Zahlen in [Schritt 6, Abschnitt 6.5](../docs/06_daten.md) |

Fest vorgegeben sind nur die **Bereiche und Quoten** in Teil 1 (z. B. KBA-Durchfallquoten, Stunden je Woche), die Orte und
die Referenzdaten, die schon in der Datenbank stehen (Klassen, Lehrberechtigungen, Themen, Nachweisarten, Stundenarten, Pflichtstunden, Preise).

## Ergebnis des geladenen Laufs vom 15.12.2026 (Seed 2026, Skript vor dem Umbau)

| Tabelle | Zeilen |
|---|---|
| ort | 16 |
| fahrschueler | 252 (250 + 2 Dubletten) |
| nachweis | 436 |
| vorbesitz | 33 |
| fahrlehrer | 12 |
| fahrzeug | 19 (6 Pkw mit Automatik, 5 mit Schaltgetriebe davon 1 Ersatzwagen, 5 Motorräder, 1 Leichtkraftrad, 1 Roller, 1 Anhänger) |
| fahrzeug_klasse | 43 |
| fahrlehrer_berechtigung | 16 |
| theoriestunde | 418 |
| ausbildung | 252 (55 mit begleitetem Fahren) |
| begleitperson | 85 |
| anwesenheit | 3.126 |
| fahrstunde | 7.053 |
| pruefung | 620 |
| zahlung | 1.279 |

Alle Regeln R1–R21 sind eingehalten. Die CSVs ließen sich fehlerfrei in eine frische Kopie des Schemas laden,
mit allen Triggern und Constraints.

Gezogene Rollen und Ereignisse in diesem Lauf (stehen auch in `bericht.json`):
- Fahrlehrer **7** schickt früh zur Prüfung (Bestehensquote im 1. Versuch 46 %; in diesem Lauf liegen 3 und 5 mit 44 % ähnlich niedrig)
- Fahrlehrer **2** ist sehr gründlich (30 Einheiten bis zur Prüfung, Quote 69 %; in diesem Lauf kaum sichtbar)
- Fahrlehrer **10** bekommt bevorzugt ältere Schüler (Störfaktor)
- Fahrlehrer **9** wird am 17.10.2024 neu eingestellt (Einarbeitung)
- Fahrlehrer **12** scheidet am 05.08.2025 aus (danach 22 Fahrstunden seiner Schüler, alle mit Vertretung)
- Pkw **CL-FS 101** fällt am 23.03.2025 aus und wird ersetzt
- Glatteiswoche ab 27.01.2025
- 18 säumige Zahler; insgesamt sind am 30.06.2026 rund 68.200 € offen (Sicht `v_kontostand`)

## Annahmen prüfen

⚠️ **Die Bereiche und Quoten in Teil 1 hat Claude vorgeschlagen.** Bewertet wird laut Kurs die Herleitung.
Prüft deshalb jede Annahme. Was ihr anders seht, ändert ihr und begründet es in eigenen Worten.

## Direkt nach Supabase laden (Teil 9)

`LADEN = True` ist eingeschaltet: Wer das Notebook ausführt, schreibt die Daten am Ende direkt in Supabase.

- **Mehrfach ausführen ist kein Problem.** Jeder Lauf leert die Tabellen mit Musterdaten und lädt alles neu.
  Mit gleichem Seed sieht die Datenbank danach genauso aus wie vorher. Klassen, Lehrberechtigungen, Themen, Nachweisarten,
  Stundenarten, Pflichtstunden und Preise bleiben unberührt.
- **Alles oder nichts:** Der Lauf ist eine einzige Transaktion. Bei einem Fehler (Passwort, Verbindung, Regel
  verletzt) wird alles zurückgerollt, die alten Daten bleiben stehen.
- **Passwort:** In Colab links unter „Secrets" (Schlüssel-Symbol) als `SUPABASE_PASSWORT` hinterlegen und den
  Notebook-Zugriff erlauben. Sonst fragt das Skript danach. Es steht nie im Code.
- `psycopg2` wird bei Bedarf automatisch installiert.
- ⚠️ Daten, die ihr von Hand in diese Tabellen eintragt, sind nach dem nächsten Lauf weg.
- Wer nur Daten erzeugen will, ohne zu laden, setzt `LADEN = False`.

## Ohne Python laden: SQL-Dateien im Ordner `sql/`

Für den SQL-Editor von Supabase liegen die Musterdaten des geladenen Laufs (Seed 2026, vor dem Umbau) auch als fertige SQL-Dateien vor. So haben wir die Datenbank am 15.12.2026 neu aufgesetzt:

1. [`sql/01_schema.sql`](../sql/01_schema.sql) ausführen. ⚠️ Das löscht das Schema `fahrschule` samt Daten und legt es neu an.
2. [`sql/daten_1.sql`](sql/daten_1.sql) ausführen: Orte, Schüler, Nachweise, mitgebrachte Fahrerlaubnisse, Fahrlehrer, Fahrzeuge, Theoriestunden, Ausbildungen, Begleitpersonen und Anwesenheit.
3. [`sql/daten_2.sql`](sql/daten_2.sql) ausführen: alle Fahrstunden.
4. [`sql/daten_3.sql`](sql/daten_3.sql) ausführen: Prüfungen und Zahlungen.

Jede Datei läuft in einer eigenen Transaktion, die Reihenfolge ist wichtig (Fremdschlüssel). Supabase fragt beim Schema nach Row Level Security, dort „Run without RLS“ wählen. Den gespeicherten Ausbildungsstand füllen die Trigger beim Laden selbst.

Erzeugt werden die Dateien aus den CSV-Dateien des Skripts mit [`sql/csv_zu_sql.mjs`](sql/csv_zu_sql.mjs) (Node.js):

```
node musterdaten/sql/csv_zu_sql.mjs musterdaten_csv musterdaten/sql
```

Wer die Annahmen ändert und das Skript neu laufen lässt, muss die SQL-Dateien danach neu erzeugen. Sonst passen sie nicht mehr zu den CSV-Dateien.

## Begriffe in den Daten

Alle Werte sind deutsch: Status `durchgeführt` / `abgesagt` / `nicht erschienen`, Prüfungsart `Theorie` /
`Praxis`, Getriebe `Schaltgetriebe` / `Automatik`, Zahlart `Überweisung` / `Lastschrift` / `bar` / `EC-Karte`. Nur `bestanden` steht als `true`/`false` in der Datenbank,
weil es ein echter Wahrheitswert (boolean) ist.
