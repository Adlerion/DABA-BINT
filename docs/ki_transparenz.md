# Transparenz im Umgang mit KI

Pflichtteil in DABA und BINT. Die Gliederung folgt den 7 Punkten aus dem Moodle-Kurs.

> **Wichtig:** Die Abschnitte 1–3 sind ein **Protokoll**, das Claude während der Arbeit mitgeschrieben hat.
> Die Abschnitte 4–7 müssen **wir selbst** schreiben. Sie fragen nach unserem eigenen Urteil, das kann die
> KI nicht für uns liefern. Alles mit ✍️ ist noch auszufüllen.

---

## 1 · Werkzeuge: welche KI wofür

| Werkzeug | Wofür | Zeitraum |
|---|---|---|
| Claude Code (Anthropic, Modell Claude Opus) in der Claude-Desktop-App und in PyCharm | SQL-Skript entworfen; Skript in Supabase ausgeführt und getestet | ab 14.12.2026 |
| Claude Code | Fachliche Prüfung unserer selbst formulierten Fassungen von `01_miniwelt_er_modell.md` und `02_normalisierung.md` (Hinweise auf Fehler, kein Umschreiben) | 14.12.2026 |
| Claude Code | Musterdaten-Skript komplett (Erzeugung aller Stammdaten mit Faker, Simulation, Unsauberkeiten, Regelprüfung, Export, Laden)  | 14.12.2026 |
| Claude Code | Import der geprüften Musterdaten nach Supabase über die PyCharm-Datenverbindung, auf unsere ausdrückliche Anweisung, nachdem wir Skript und Daten in Colab durchgesehen hatten | 14.12.2026 |
| PGlite (PostgreSQL im Arbeitsspeicher, keine KI) | lokaler Test des SQL-Skripts, bevor es nach Supabase ging | 14.12.2026 |
| Pyodide (Python im Arbeitsspeicher, keine KI) | lokaler Testlauf des Musterdaten-Skripts  | 14.12.2026 |
| ✍️ Herkunft von `docs/er_diagramm.svg` eintragen (selbst gezeichnet)  | | |
 | | |

## 2 · Die wichtigsten Prompts und was dabei herauskam

| # | Prompt (sinngemäß, von uns) | Ergebnis |
|---|---|---|
| 1| „Ja, loslegen" (Miniwelt und ER-Modell) | Erster Entwurf von `docs/01_miniwelt_er_modell.md`: Miniwelt, 10 Tabellen, Kardinalitäten, Entscheidung „Ausbildungsstand ableiten statt speichern", Geschäftsregeln. Den heutigen Text haben wir selbst neu formuliert (siehe Abschnitt 4). |
| 2 | „Übertrage alle deine Arbeit in Supabase und in das GitHub-Repo" | `docs/02_normalisierung.md`, `sql/01_schema.sql`, ORT-Tabelle ergänzt, Skript lokal getestet und in Supabase angelegt |
| 3 | „Schau dir die Arbeit bis jetzt nochmal an, damit ich alles klar und übersichtlich durchgehen kann" | README als Übersicht, Regeltabelle mit Teststand, veraltete SQL-Skizze ersetzt, dieses Protokoll |
| 4| „Hier ist meine Version" (Bitte um fachliche Prüfung unserer Neufassung von Miniwelt und ER-Modell) | Fünf Hinweise: falsche Zahl der von der DB geprüften Regeln, eine Annahme fälschlich als DB-Regel bezeichnet, widersprüchliche Zahl der n:m-Beziehungen, missverständlicher Satz zu Prüfungswiederholungen, überflüssige Layoutbeschreibung. Alle fünf haben wir in unserer Fassung korrigiert. |
| 5 | „Und hier ist die Normalisierung" (Bitte um fachliche Prüfung unserer Neufassung) | Drei Hinweise (Fehler 6–8 in Abschnitt 3). Wir haben alle drei in unserer Fassung behoben. Danach ein weiterer Hinweis zum Schlüssel von Fahrstunde und Prüfung im fertigen Schema (Fehler 9). |
| 6 | „Bereite bitte auch den Code für die Datenerstellung vor" | Zuerst ein Gerüst mit neutralen Platzhaltern. |


## 3 · Wo die KI falsch lag, und die Korrektur

| # | Fehler | Wie bemerkt | Korrektur |
|---|---|---|---|
| 1 | Im ersten Entwurf stand, ein partieller Unique-Index `UNIQUE (ausbildung_id, art) WHERE bestanden` verhindere jede weitere Prüfung nach dem Bestehen. Er verhindert aber nur einen **zweiten bestandenen** Versuch. Ein nicht bestandener Versuch danach wäre durchgegangen. | Claude beim Nachlesen der eigenen Regel | Zusätzlicher Trigger `pruefung_pruefen` (R3, Teil 2), getestet |
| 2 | In der Funktion `ausbildungsstand` lieferte `SUM()` über `bigint` den Typ `numeric`. Die Funktion verspricht aber `bigint`, deshalb wäre sie beim Anlegen mit einem Fehler abgebrochen. | Claude vor dem ersten Test | Explizite Umwandlung `::bigint` |
| 3 | Der Supabase-Zugang der KI zeigte auf ein **anderes, privates Projekt** (keine Uni-Datenbank). Hätte die KI dort das Skript ausgeführt, wären die Tabellen am falschen Ort gelandet. | Claude anhand der Tabellenliste | Stattdessen nur die PyCharm-Verbindung zur Uni-Datenbank benutzt; in `CLAUDE.md` festgehalten |
| 4 | Die erste SQL-Skizze für den Ausbildungsstand in `01_miniwelt_er_modell.md` war ungetestet und doppelte sich später mit der echten Funktion. | Claude bei der Durchsicht | Skizze durch Verweis auf die getestete Funktion ersetzt |
| 5 | Im Entwurf der Normalisierung war der Schlüssel von FAHRSTUNDE_1NF (Schüler, Klasse, Datum, Uhrzeit) **nicht minimal**: Schon (Schüler, Datum, Uhrzeit) bestimmt eine Fahrstunde. | **wir** beim Neuschreiben | Minimale Schlüssel gewählt: FAHRSTUNDE_1NF (SchuelerNr, Datum, Uhrzeit), PRUEFUNG_1NF (SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit); Klasse und Beginn sind normale Attribute |
| 6 | Folge aus Fehler 5: Mit einem nicht minimalen Schlüssel stimmt die Aussage „FAHRSTUNDE_1NF ist schon in 2NF, alles hängt vom ganzen Schlüssel ab" nicht mehr. Alle Attribute hängen dann schon von einem Teil des Schlüssels ab. | Claude bei der Prüfung unserer Fassung | Mit dem minimalen Schlüssel neu begründet: Kein Attribut folgt aus einem Teil davon, z. B. folgt die Klasse nicht aus der SchuelerNr allein |
| 7 | Im Entwurf wird PLZ → Ort als transitive Abhängigkeit aufgelöst, im selben Absatz steht aber, dass die PLZ den Ort **nicht** eindeutig bestimmt. Beides zusammen ist ein Widerspruch. | Claude bei der Prüfung unserer Fassung | Entschieden: Die Abhängigkeit gibt es nicht, FAHRSCHUELER ist schon in 3NF. ORT ist eine bewusste Designentscheidung gegen uneinheitliche Schreibweisen und keine Folge der 3NF |
| 8 | Im 3NF-Ergebnis tauchen Attribute auf, die auf der Ausbildungskarte (UNF) nicht vorkommen, z. B. geschlecht, angemeldet_am, marke, eintritt_am, in_betrieb_ab. | Claude bei der Prüfung unserer Fassung | Geschlecht, AngemeldetAm, Marke, Modell in die Karte aufgenommen; eintritt/austritt und in_betrieb_ab/bis als ergänzte Attribute begründet; Umbenennungen erklärt |
| 9 | Mit den minimalen Schlüsseln aus Fehler 5 zeigt sich: Im fertigen Schema ist „ein Schüler hat nie zwei Fahrstunden bzw. Prüfungen gleichzeitig" **nicht mehr abgesichert**. Bei FAHRSTUNDE gibt es kein UNIQUE und die Überschneidungsprüfung gilt nur je Fahrlehrer und Fahrzeug. Bei PRUEFUNG passt UNIQUE (ausbildung_id, art, datum, uhrzeit) nicht zum Schlüssel (SchuelerNr, Datum, Uhrzeit). | Claude bei der Prüfung unserer Fassung | Wir haben entschieden, eine neue Regel R10 einzuführen. Claude hat sie als Trigger umgesetzt (`fahrstunde_pruefen`, `pruefung_pruefen`) und lokal sowie in Supabase getestet. |
| ✍️ | **Weitere Fehler, die wir selbst gefunden haben** (z. B. beim Prüfen der Pflicht-Sonderfahrten, der Kardinalitäten oder der Musterdaten) | | |

Hinweis: Fehler 1–4 und 6–9 hat die KI selbst gefunden, Fehler 5 wir. Für die Abgabe zählen vor allem Fehler, die **wir** entdeckt
haben. Deshalb die Zeile ✍️.

---

## 4 · Eigenanteil: was wir bewusst ohne KI gemacht haben, und warum ✍️

- **Miniwelt und ER-Modell (`01_miniwelt_er_modell.md`):** Den Text hat Alexander Adler weitgehend selbst neu
  geschrieben. Inhaltlich (Modell, Tabellen, Kardinalitäten, Entscheidung „ableiten statt speichern", Regeln)
  ist von uns. Neu von uns sind die Formulierungen, die Gliederung mit
  Kurzzusammenfassung und die Erklärungen in eigenen Worten. Claude hat die Neufassung danach fachlich geprüft
  (siehe Prompt 4), die Korrekturen haben wir selbst eingearbeitet.
  ✍️ *Warum* wir den Text selbst schreiben wollten, in 1–2 Sätzen ergänzen.
- **Normalisierung (`02_normalisierung.md`):** Den Text hat Alexander Adler selbst neu geschrieben. Gliederung,
  Ausgangsbeispiel (Ausbildungskarte) und die Relationen bauen auf dem ersten Entwurf von Claude auf. Eigene
  Änderungen: Überblickstabelle der Schritte, Schlüssel der Karte um *Beginn* ergänzt (Neustart nach Abbruch),
  minimale Schlüssel für Fahrstunde und Prüfung (Abschnitt 3, Fehler 5), klare Trennung zwischen dem
  3NF-Ergebnis und den späteren Designentscheidungen (ORT, Regeltabellen, ergänzte Attribute, künstliche
  Schlüssel). Claude hat die Fassung fachlich geprüft (Prompt 5), die Korrekturen haben wir selbst eingearbeitet.
- ✍️ weitere Eigenanteile (Normalisierung, Entscheidungen zu den offenen Punkten, Musterdaten …)

## 5 · Gegenprobe ✍️

Eine zentrale Zahl auf einem zweiten Weg nachrechnen oder eine zentrale Aussage an der Quelle prüfen.

Vorschläge:
- **Pflicht-Sonderfahrten** (B, A2, A: 5/4/3 · BE: 3/1/1) in der Fahrschüler-Ausbildungsordnung nachschlagen
  und mit `fahrschule.pflichtstunden` vergleichen.
- Nach dem Laden der Musterdaten: die Bestehensquote im ersten Versuch für **einen** Fahrlehrer einmal per Hand
  bzw. in Excel nachzählen und mit dem SQL-Ergebnis vergleichen.

Unser Ergebnis:
-

## 6 · Verstehen ✍️

Jede Zeile Code und jedes Ergebnis in einem Satz erklären können. Vor der Abgabe gehen wir
`sql/01_schema.sql` gemeinsam durch, besonders diese Stellen:
- [ ] Exclusion-Constraint mit `tsrange` und `btree_gist` (R6)
- [ ] Trigger-Funktionen `fahrstunde_pruefen` und `pruefung_pruefen`
- [ ] Funktion `ausbildungsstand` (CTEs, `BOOL_OR`, `FILTER`, `GREATEST`)
- [ ] Sicht `v_pruefung_versuch` (`ROW_NUMBER() OVER (PARTITION BY …)`)

## 7 · Ausblick: wie KI diese Tätigkeit verändert, und welche Fähigkeiten wir ausbauen ✍️

-
