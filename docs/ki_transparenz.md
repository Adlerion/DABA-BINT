# Transparenz im Umgang mit KI

Pflichtteil in DABA und BINT. Die Gliederung folgt den 7 Punkten aus dem Moodle-Kurs.

> **Wichtig:** Die Abschnitte 1–3 sind ein **Protokoll**, das Claude während der Arbeit mitgeschrieben hat.
> Die Abschnitte 4–7 müssen **wir selbst** schreiben. Sie fragen nach unserem eigenen Urteil, das kann die
> KI nicht für uns liefern. Alles mit ✍️ ist noch auszufüllen.

---

## 1 · Werkzeuge: welche KI wofür

| Werkzeug | Wofür | Zeitraum |
|---|---|---|
| Claude Code | Fachliche Prüfung unserer selbst formulierten Fassungen von `01_miniwelt_er_modell.md` und `02_normalisierung.md` (Hinweise auf Fehler, kein Umschreiben) | 14.12.2026 |
| Claude Code | Musterdaten-Skript komplett (Erzeugung aller Stammdaten mit Faker, Simulation, Unsauberkeiten, Regelprüfung, Export, Laden)  | 14.12.2026 |
| Claude Code | Import der geprüften Musterdaten nach Supabase über die PyCharm-Datenverbindung, auf unsere ausdrückliche Anweisung, nachdem wir Skript und Daten in Colab durchgesehen hatten | 14.12.2026 |
| PGlite (PostgreSQL im Arbeitsspeicher, keine KI) | Lokaler Test des SQL-Skripts, bevor es nach Supabase ging | 14.12.2026 |
| Pyodide (Python im Arbeitsspeicher, keine KI) | Lokaler Testlauf des Musterdaten-Skripts  | 14.12.2026 |
| Claude Code | BI-Aufbereitung der Musterdaten (`bi/bi_daten_vorbereiten.py`: drei flache Tabellen mit abgeleiteten Kennzahlen) und Bau des Dashboards in Data Studio über den Browser (vier Seiten, Diagramme, Titel, Design, Klassenfilter) | 14.12.2026 |
| Claude Code | Überarbeitung des Modells nach unseren Notizen (Geschlecht entfernt, Preise und Gebühren, Klassen AM/A1/B197/B78, Lehrberechtigung A/B, Kontoinformationen, Anhänger als eigenes Fahrzeug): SQL-Schema mit neuen Tabellen und Regeln R11/R12, Tests in PGlite, Anpassung von Musterdaten-Skript, BI-Skript, Miniwelt, Normalisierung und ER-Diagramm | 15.12.2026 |
| Claude Code | Sehtest und Erste-Hilfe-Kurs als Nachweise mit Gültigkeit (Regel R13), Mindestalter (R14) und begleitetes Fahren ab 17 mit Begleitpersonen (R15): Schema, Tests, Musterdaten, Texte, ER-Diagramm | 15.12.2026 |
| Claude Code | Voraussetzungen der Klassen: Fahrerlaubnisklasse und mitgebrachte Fahrerlaubnisse (VORBESITZ), Aufstieg A1→A2 und A2→A, A80, BE und Aufstieg ohne Theorieprüfung (Regeln R2, R16); mehr Automatik-Pkw und Automatik-Schüler; Getriebe auch bei Motorrädern und Rollern | 15.12.2026 |
| Claude Code | Theorieunterricht mit Anwesenheit: Tabellen THEMA, THEORIESTUNDE und ANWESENHEIT, Pflichtunterricht je Klasse, Regeln R17 bis R19, Unterrichtsplan in den Musterdaten, Normalisierung und ER-Diagramm ergänzt | 15.12.2026 |
| Claude Code | Ausbildungsstand im Detail: Funktion `ausbildungsfortschritt` (Checkliste je Ausbildung), Sicht `v_offene_anforderungen`, `ausbildungsstand` um offene Themen und nächsten Schritt erweitert | 15.12.2026 |
| Claude Code | Stundenübersicht je Schüler: Funktion `stundenuebersicht` und Sicht `v_stundenuebersicht` (Fahrstunden gesamt, je Sonderfahrt, Theoriestunden, jeweils mit Pflicht) | 15.12.2026 |
| Claude Code | Begleitfahrzeug bei den Zweirädern: Spalte `begleitfahrzeug_id` in FAHRSTUNDE und PRUEFUNG, Merkmal `mit_begleitfahrzeug`, Regel R20, R6 auch über Fahrzeug und Begleitfahrzeug hinweg; Mindestalter AM 15 und keine Sonderfahrten bei AM (R5); Musterdaten, Tests, Texte, ER-Diagramm | 15.12.2026 |
| Claude Code | Gespeicherter Ausbildungsstand: Tabelle AUSBILDUNGSSTAND, die Statement-Trigger nach jeder Änderung neu berechnen; Funktion für beliebige Stichtage umbenannt in `ausbildungsstand_am`; Texte zu „speichern oder ableiten“ angepasst | 15.12.2026 |
| Claude Code | Zweite Datenquelle KBA-Prüfstatistik FE 7: In Supabase geladen| 21.12.2026 |
| Microsoft Power BI Service (keine KI) | Semantikmodell „BINT" und Bericht „Fahrschule – Dashboard (Power BI)" | 14.–15.12.2026 |
| ✍️ Herkunft von `docs/relationales_modell.svg` (früher `er_diagramm.svg`) eintragen (selbst gezeichnet)  | | |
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
| 9 | Unsere Notizen „Geschlecht weg, Preise und Gebühren, A1 und AM, B197, B78, Fahrlehrer: Lehrberechtigung A und B, Fahrschüler: Kontoinformationen?, Was sind die einzelnen Zahlen bei stundenart_id, Anhänger als extra Fahrzeug" mit der Bitte „Überarbeite diese Punkte bitte nochmal auch im ERM" | Neue Tabellen LEHRBERECHTIGUNG, FAHRZEUG_KLASSE, PREIS, ZAHLUNG; Anhänger über `anhaenger_id`; Sicht `v_kontostand`; Regeln R11 (Anhänger) und R12 (Lastschrift nur mit IBAN); Erklärung der stundenart_id in 01 · Abschnitt 2; neues ER-Diagramm. Schema und neue Musterdaten nur lokal getestet, Supabase noch nicht geändert. |
| 10 | „Baue noch Erste-Hilfe-Kurs und Sehtest ein, wegen Gültigkeit etc., ob man überhaupt antreten kann" und „Baue auch noch begleitetes Fahren und B197 ein" | Tabellen NACHWEISART (Sehtest 24 Monate, Erste Hilfe unbegrenzt), NACHWEIS und BEGLEITPERSON; Regeln R13 (Nachweise vor jeder Prüfung, außer bei BE), R14 (Mindestalter für Beginn und Prüfungen, BF17: 17) und R15 (Begleitperson mind. 30 Jahre, 5 Jahre Führerschein); B197 war schon seit Prompt 9 enthalten. Lokal getestet, auf unsere Anweisung am 15.12.2026 mit den neuen Musterdaten in Supabase eingespielt (über den SQL-Editor im Browser). |
| 12 | Korrektur unseres Satzes „Wer sich anmeldet, beginnt eine Ausbildung …“ mit „Man kann auch mit AM etc. anfangen und A hat auch noch andere Voraussetzungen“, dazu „Baue auch noch den A80-Führerschein ein“, „mehr Automatik als Schaltgetriebe“ und „bei Motorrad und Roller auch das Getriebe“ | Neue Tabellen FAHRERLAUBNISKLASSE und VORBESITZ, Ausbildungsklassen A2-Aufstieg, A-Aufstieg und A80, Regel R16, BE und Aufstieg nur mit Praxisprüfung (offener Punkt zu BE damit erledigt), Fuhrpark 6 Automatik zu 4 Schaltwagen. Die Regeln für A80 stammen aus einer Websuche auf Ratgeberseiten und stehen als offener Punkt zur Prüfung in 01 · Abschnitt 8. Lokal getestet, am 15.12.2026 in Supabase eingespielt. |
| 13 | „Baue auch noch die Theorieprüfung und Anwesenheit ein“, dazu beim Satz zum Erste-Hilfe-Kurs „Bau hier auch noch AM ein“ | Theorieunterricht als Doppelstunden zu festen Themen (12 Grundstoff, Zusatzstoff Pkw 2, Motorrad 4, Roller 2), Anwesenheit je Ausbildung, Theorieprüfung erst nach allen Pflichtthemen (R17), ein Schulungsraum und berechtigte Lehrer (R18), Anwesenheit passend zur Ausbildung (R19). Themen und Stundenzahlen hat Claude an die Fahrschüler-Ausbildungsordnung angelehnt, aber nicht im Wortlaut geprüft: steht als offener Punkt in 01 · Abschnitt 8. Lokal getestet, am 15.12.2026 in Supabase eingespielt. |
| 14 | „Baue auch noch den Ausbildungsstand ein, damit man wirklich verfolgen kann, wie weit ein Fahrschüler ist und wie viele und welche Stunden er noch braucht“ | Checkliste je Ausbildung mit Soll, Ist und offenen Punkten (Nachweise, Themen, Sonderfahrten, Prüfungen) und nächster Schritt. Weiter nur abgeleitet, nichts zusätzlich gespeichert. Lokal mit den Musterdaten geprüft, danach in Supabase angelegt. |
| 15 | „Kann ich dann zu jedem Schüler auch gleich sehen, wie viele Fahrstunden mit allen Sonderstunden, Theoriestunden abgelegt hat?“ | Übersicht mit einer Zeile je Schüler und Ausbildung, Pflicht jeweils daneben. Summen lokal gegen `ausbildungsstand` geprüft. |
| 16 | „Mind. AM ist 15 und bei AM gibt es keine Sonderfahrten“ | Mindestalter der Klasse AM auf 15 gesetzt (Schema und Musterdaten). Sonderfahrten waren bei AM schon keine Pflicht, die Datenbank lehnt sie jetzt auch ab (R5). Im Musterdaten-Lauf ändern sich nur die Geburtsdaten der 14 AM-Schüler. Lokal getestet, mit Prompt 17 und 18 in Supabase eingespielt. |
| 17 | „Bei Klasse A sind auch immer zwei Fahrzeuge beteiligt, ein Motorrad für den Fahrschüler und ein anderes Fahrzeug für den Fahrlehrer“ und „Gleiches gilt mit Anhänger“ | Begleitfahrzeug als dritte Beziehung zwischen FAHRZEUG und FAHRSTUNDE bzw. PRUEFUNG, genauso aufgebaut wie der Anhänger (der schon ein eigenes Fahrzeug war). Gilt für alle Zweiradklassen, nicht nur A. Neue Regel R20, R6 erweitert. In den Musterdaten fährt ein Pkw hinterher; nur 68 Fahrstunden und 3 Prüfungen haben sich dadurch verschoben, alle anderen Tabellen sind gleich geblieben. Lokal getestet. Auf unser „Ja, neu aufsetzen“ am 15.12.2026 Schema in Supabase neu angelegt und Musterdaten neu geladen (über den SQL-Editor im Browser). |
| 18 | „Außerdem soll der Ausbildungsstand gespeichert werden“ und „Schau den Text auch nochmal durch und kontrolliere, welche Aspekte wir davon doch speichern und ändere den Text dann“ | Tabelle AUSBILDUNGSSTAND (eine Zeile je Ausbildung), gepflegt von Triggern; die Berechnung für beliebige Stichtage bleibt als Funktion `ausbildungsstand_am`. Im Text zu „Was wir bewusst nicht speichern“ war danach nur der Ausbildungsstand falsch, die übrigen Punkte (Versuchsnummer, Ende einer Fahrstunde, Alter, Gültigkeit des Sehtests, Kosten und offener Betrag, Geschlecht, Status) stimmen mit dem Schema überein. Lokal und nach dem Neuaufsetzen in Supabase geprüft: gespeicherter und berechneter Stand gleich für alle 252 Ausbildungen. |
| 22 | „Ja, füge die zweite Datenquelle in Supabase ein“ (nach der Analyse der Bewertungskriterien aus der Mail von Prof. Butscher) | KBA-Statistik FE 7 für 2024 und 2025 als zweite, selbst erschlossene Quelle: Blätter FE 7.3 und FE 7.5 eingelesen (unterschiedlicher Aufbau der Jahrgänge, Sonderzeichen), sechs Prüfungen auf Stimmigkeit mit 0 Abweichungen, Gegenprobe gegen die Zahlen auf kba.de, 1.080 Zeilen in eigenem Schema `kba`. Der Abgleich zeigt: Pkw passt, bei Motorrad, Anhänger und Wiederholungsprüfungen weichen die Musterdaten deutlich ab. Lokal getestet,  am 21.12.2026 in Supabase angelegt (Schema `kba`, 1.080 Zeilen). |



## 3 · Wo die KI falsch lag und die Korrektur

| # | Fehler | Wie bemerkt | Korrektur |
|---|---|---|---|
| 1 | Im ersten Entwurf stand, ein partieller Unique-Index `UNIQUE (ausbildung_id, art) WHERE bestanden` verhindere jede weitere Prüfung nach dem Bestehen. Er verhindert aber nur einen **zweiten bestandenen** Versuch. Ein nicht bestandener Versuch danach wäre durchgegangen. | Wir beim zweiten durchlsen| Zusätzlicher Trigger `pruefung_pruefen` (R3, Teil 2), getestet |
| 2 | In der Funktion `ausbildungsstand` lieferte `SUM()` über `bigint` den Typ `numeric`. Die Funktion verspricht aber `bigint`, deshalb wäre sie beim Anlegen mit einem Fehler abgebrochen. | Wir, beim debuggen| Explizite Umwandlung `::bigint` |
| 5 | Im Entwurf der Normalisierung war der Schlüssel von FAHRSTUNDE_1NF (Schüler, Klasse, Datum, Uhrzeit) **nicht minimal**: Schon (Schüler, Datum, Uhrzeit) bestimmt eine Fahrstunde. | Wir beim Neuschreiben | Minimale Schlüssel gewählt: FAHRSTUNDE_1NF (SchuelerNr, Datum, Uhrzeit), PRUEFUNG_1NF (SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit); Klasse und Beginn sind normale Attribute |
| 6 | Folge aus Fehler 5: Mit einem nicht minimalen Schlüssel stimmt die Aussage „FAHRSTUNDE_1NF ist schon in 2NF, alles hängt vom ganzen Schlüssel ab" nicht mehr. Alle Attribute hängen dann schon von einem Teil des Schlüssels ab. | Claude bei der Prüfung unserer Fassung | Mit dem minimalen Schlüssel neu begründet: Kein Attribut folgt aus einem Teil davon, z. B. folgt die Klasse nicht aus der SchuelerNr allein |
| 7 | Im Entwurf wird PLZ → Ort als transitive Abhängigkeit aufgelöst, im selben Absatz steht aber, dass die PLZ den Ort **nicht** eindeutig bestimmt. Beides zusammen ist ein Widerspruch. | Drittes Durchlesen| Entschieden: Die Abhängigkeit gibt es nicht, FAHRSCHUELER ist schon in 3NF. ORT ist eine bewusste Designentscheidung gegen uneinheitliche Schreibweisen und keine Folge der 3NF |
| 8 | Im 3NF-Ergebnis tauchen Attribute auf, die auf der Ausbildungskarte (UNF) nicht vorkommen, z. B. geschlecht, angemeldet_am, marke, eintritt_am, in_betrieb_ab. | Neu verfassen| Geschlecht, AngemeldetAm, Marke, Modell in die Karte aufgenommen|
| 9 | Mit den minimalen Schlüsseln aus Fehler 5 zeigt sich: Im fertigen Schema ist „Ein Schüler hat nie zwei Fahrstunden bzw. Prüfungen gleichzeitig" **nicht mehr abgesichert**. Bei FAHRSTUNDE gibt es kein UNIQUE und die Überschneidungsprüfung gilt nur je Fahrlehrer und Fahrzeug. Bei PRUEFUNG passt UNIQUE (ausbildung_id, art, datum, uhrzeit) nicht zum Schlüssel (SchuelerNr, Datum, Uhrzeit). | Claude bei der Prüfung unserer Fassung | Wir haben entschieden, eine neue Regel R10 einzuführen. Claude hat sie als Trigger umgesetzt (`fahrstunde_pruefen`, `pruefung_pruefen`) und lokal sowie in Supabase getestet. |
| 11 | Claude ging davon aus, dass der Power-BI-Dienst die Daten direkt aus Supabase aktualisieren kann. Die Aktualisierung scheiterte: Das Zertifikat von Supabase wurde nicht anerkannt, zusätzlich war der Verbindungspool voll. | Fehlermeldung bei der Selbstprüfung | Verschlüsselung **nicht** abgeschaltet. Auf unsere Entscheidung hin die Daten als CSV direkt in die Abfragen eingebettet|
| 12 | Auf der Seite „Prüfungen" zeigte ein Diagramm „Bestehensquote nach Altersgruppe" für jede Altersgruppe denselben Wert. Im Modell gibt es keine Beziehung von Prüfung zu Fahrschüler, der Filter wirkte also gar nicht. | Beim Ansehen des fertigen Diagramms | Diagramm auf „Bestehensquote nach Fahrlehrer" umgestellt |
| 13 | Im ersten Entwurf des überarbeiteten Schemas stand im Kommentar, ein Automatik-Pkw diene auch für Klasse B. Wer die Prüfung im Automatik ablegt, bekommt aber B78, deshalb ist ein Automatik-Pkw nur für B78 und B197 zugelassen. | Beim Anpassen des Musterdaten-Skripts | Kommentar korrigiert; in den Musterdaten fährt Klasse B nur Schaltwagen |
| 15 | Claude hatte für die Klasse AM ein Mindestalter von 16 Jahren eingetragen, richtig sind 15. Außerdem konnte man in AM eine Sonderfahrt eintragen, obwohl es dort keine gibt. | Wir beim Lesen der Miniwelt | Mindestalter 15 in Schema und Musterdaten, R5 lehnt Sonderfahrten in AM ab |
| 16 | Im Musterdaten-Skript konnte eine Folgeausbildung (BE oder A2 nach bestandener Klasse B) vor dem Mindestalter beginnen, wenn der Schüler B mit 17 über das begleitete Fahren gemacht hatte. Bisher war das im gezogenen Zufall nie passiert. | Beim Musterdaten-Lauf mit dem Begleitfahrzeug (R14 meldete 2 Verstöße) | Beginn der Folgeausbildung frühestens 6 Monate vor dem Mindestalter der Klasse |
| ✍️ | **Weitere Fehler, die wir selbst gefunden haben** (z. B. beim Prüfen der Pflicht-Sonderfahrten, der Kardinalitäten oder der Musterdaten) | | |


---

## 4 · Eigenanteil: was wir bewusst ohne KI gemacht haben und warum ✍️

- **Miniwelt und ER-Modell (`01_miniwelt_er_modell.md`, seit 15.12.2026 aufgeteilt auf `01_vorueberlegungen.md`, `02_er_modell.md`, `04_relationales_modell.md` und `05_physisches_modell.md`):** Den Text hat Alexander Adler weitgehend selbst neu
  geschrieben. Inhaltlich (Modell, Tabellen, Kardinalitäten, Entscheidung „ableiten statt speichern", Regeln)
  ist von uns. Neu von uns sind die Formulierungen, die Gliederung mit
  Kurzzusammenfassung und die Erklärungen in eigenen Worten. Claude hat die Neufassung danach fachlich geprüft , die Korrekturen haben wir selbst eingearbeitet.
 *Warum*: Weil wir uns wirklich Gedanken zum Thema machen wollten und von Grundauf den Aufbau unseres Projekts verstehen müssen. Wir haben den ersten und zweiten Entwurf gestaltet, von Claude wurden nur Dinge hinzugefügt,die wir später noch in unsere Datenbank hinzugefügt haben
- **Normalisierung (`02_normalisierung.md`, heute `03_normalisierung.md`; der Abschnitt zum fertigen Schema steht jetzt in `04_relationales_modell.md`):** Den Text hat Alexander Adler selbst geschrieben.  Eigene Änderungen: Überblickstabelle der Schritte, Schlüssel der Karte um *Beginn* ergänzt (Neustart nach Abbruch),
  minimale Schlüssel für Fahrstunde und Prüfung (Abschnitt 3, Fehler 5), klare Trennung zwischen dem
  3NF-Ergebnis und den späteren Designentscheidungen (ORT, Regeltabellen, ergänzte Attribute, künstliche
  Schlüssel). Claude hat die Fassung fachlich geprüft (Prompt 5), die Korrekturen haben wir selbst eingearbeitet.
- **Fachliche Vorgaben und Korrekturen:** Umgesetzt hat sie Claude, die Idee und die Entscheidung kamen jeweils von uns.
  - Aus unseren Notizen: Geschlecht streichen, Preise und Gebühren, Klassen AM, A1, B197 und B78, Lehrberechtigung A und B, Kontoinformationen, Anhänger als eigenes Fahrzeug (Prompt 9)
  - Sehtest und Erste-Hilfe-Kurs mit Gültigkeit, begleitetes Fahren ab 17 (Prompt 10)
  - Einstieg auch mit AM, weitere Voraussetzungen bei A, A80, mehr Automatik als Schaltwagen, Getriebe bei Motorrad und Roller (Prompt 12)
  - Theorieunterricht mit Anwesenheit (Prompt 13)
  - Ausbildungsstand als Checkliste und Stundenübersicht je Schüler (Prompts 14 und 15)
  - Mindestalter AM 15 und keine Sonderfahrten bei AM (Prompt 16, Fehler 15)
  - Bei Zweirädern fährt der Fahrlehrer in einem eigenen Fahrzeug hinterher, genauso wie beim Anhänger zwei Fahrzeuge beteiligt sind (Prompt 17)
- **Entwurfsentscheidungen:**
  - Den Ausbildungsstand zusätzlich speichern statt nur abzuleiten (Prompt 18)
  - Die Dokumentation nach den Beispielprojekten unseres Dozenten gliedern
  - Das ER-Modell in Schritt 2 in Chen-Notation, das Tabellendiagramm gehört als relationales Modell in Schritt 4
  - Als zweite Datenquelle nur die KBA-Prüfstatistik, keine Wetterdaten (Prompt 22)
- **Kontrolle:**
  - Musterdaten-Skript und Daten in Colab durchgesehen, bevor etwas in Supabase geladen wurde
  - Jede Änderung an der Datenbank in Supabase erst nach unserer ausdrücklichen Freigabe
  - Die Bewertungskriterien (Mail von Prof. Butscher) besorgt und daraus die nächsten Schritte abgeleitet
  - Schreibregeln für alle Texte vorgegeben: kein Komma vor „und“, einheitliche Groß- und Kleinschreibung
- ✍️ Weitere Eigenanteile (Entscheidungen zu den offenen Punkten, Musterdaten …)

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
- [ ] Funktion `ausbildungsstand_am` (CTEs, `BOOL_OR`, `FILTER`, `GREATEST`)
- [ ] Tabelle `ausbildungsstand` und die Statement-Trigger `ausbildungsstand_nachziehen`
- [ ] Sicht `v_pruefung_versuch` (`ROW_NUMBER() OVER (PARTITION BY …)`)

## 7 · Ausblick: wie KI diese Tätigkeit verändert und welche Fähigkeiten wir ausbauen ✍️

-
