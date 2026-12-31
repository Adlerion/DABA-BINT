# Schritt 5: Physischer Entwurf in PostgreSQL (Supabase)

> **Worum es geht:** Das relationale Modell aus [Schritt 4](04_relationales_modell.md) wird zu SQL für ein konkretes Datenbanksystem. Dazu kommen die Funktionen für den Ausbildungsstand und alle Regeln, die das ER-Modell nicht ausdrücken kann.

Das ganze Schema steht in [`sql/01_schema.sql`](../sql/01_schema.sql). Es läuft auf PostgreSQL bei Supabase und legt alles im eigenen Schema `fahrschule` an. Das Skript kann mehrfach ausgeführt werden: Es löscht zuerst nur dieses Schema und baut es neu auf.

## 5.1 Geschäftsregeln, die das ER-Modell nicht abbildet

Manche Regeln lassen sich im ER-Diagramm nicht ausdrücken. Zwanzig davon prüft die Datenbank selbst. Falsche Daten lehnt sie schon beim Einfügen ab, auch bei den Musterdaten.

| Nr. | Regel | Umsetzung |
|---|---|---|
| R1 | Eine Theorieprüfung hat keinen Fahrlehrer, kein Fahrzeug, keinen Anhänger und kein Begleitfahrzeug, eine Praxisprüfung hat Fahrlehrer und Fahrzeug. | CHECK auf PRUEFUNG |
| R2 | Eine Theorieprüfung gibt es nur in Klassen, die sie verlangen (nicht bei BE und beim Aufstieg); die Praxisprüfung erst nach bestandener Theorie, falls es eine gibt. | Trigger `pruefung_pruefen` |
| R3 | Nach einem bestandenen Versuch keine weitere Prüfung derselben Art | partieller Unique-Index `pruefung_einmal_bestanden` und Trigger `pruefung_pruefen` |
| R4 | Der Fahrlehrer hat die Lehrberechtigung, die die Klasse der Ausbildung verlangt (Fahrstunde und Praxisprüfung). | Funktion `einsatz_pruefen`, aufgerufen von den Triggern `fahrstunde_pruefen` und `pruefung_pruefen` |
| R5 | Das Fahrzeug ist für die Klasse zugelassen (FAHRZEUG_KLASSE) und kein Anhänger. Schaltwagen-Stunden finden im Schaltwagen statt. In Klasse AM gibt es keine Sonderfahrten. | Funktion `einsatz_pruefen` |
| R6 | Ein Fahrlehrer, Fahrzeug, Anhänger oder Begleitfahrzeug hat keine zwei Fahrstunden zur selben Zeit (abgesagte zählen nicht). Ein Pkw fährt also nicht gleichzeitig in einer Pkw-Stunde und als Begleitfahrzeug hinter einem Motorrad. | Exclusion-Constraint mit `tsrange` (Erweiterung `btree_gist`), Trigger `fahrstunde_pruefen` |
| R7 | dauer_min ist 45 oder 90, status stammt aus einer festen Liste. | CHECK auf FAHRSTUNDE |
| R9 | Wiederholungsfrist: frühestens 14 Tage nach einem nicht bestandenen Versuch | Trigger `pruefung_pruefen` |
| R10 | Ein Schüler hat keine zwei Fahrstunden und keine zwei Prüfungen zur selben Zeit, auch nicht über verschiedene Ausbildungen (abgesagte Stunden zählen nicht). | Trigger `fahrstunde_pruefen` und `pruefung_pruefen` |
| R11 | In Klassen mit Anhänger (BE) gehört zu jeder Fahrstunde und Praxisprüfung genau ein Anhänger, der für die Klasse zugelassen ist, in allen anderen Klassen keiner. | Funktion `einsatz_pruefen` |
| R12 | Eine Lastschrift ist nur möglich, wenn beim Schüler eine IBAN hinterlegt ist. | Trigger `zahlung_pruefen` |
| R13 | Zur Prüfung tritt nur an, wer vor dem Prüfungstag einen Erste-Hilfe-Kurs gemacht hat und dessen Sehtest am Prüfungstag höchstens zwei Jahre alt ist. Bei Klassen mit Voraussetzung (BE, Aufstieg) entfällt das. | Funktion `nachweise_gueltig`, Trigger `pruefung_pruefen` |
| R14 | Mindestalter: Ausbildungsbeginn frühestens 6 Monate, Theorieprüfung 3 Monate, Praxisprüfung 1 Monat vor dem Mindestalter der Klasse (bei BF17: 17 Jahre). | Trigger `ausbildung_pruefen` und `pruefung_pruefen` |
| R15 | Begleitetes Fahren nur in B, B197 und B78; eine Begleitperson ist mindestens 30 Jahre alt und hat seit mindestens 5 Jahren den Führerschein B; vor der Praxisprüfung ist mindestens eine eingetragen. | Trigger `ausbildung_pruefen`, `begleitperson_pruefen` und `pruefung_pruefen` |
| R16 | Zur Praxisprüfung in BE oder beim Aufstieg hat der Schüler die vorausgesetzte Fahrerlaubnis (B, A1 bzw. A2) schon lange genug, beim Aufstieg seit mindestens 24 Monaten. Mitgebracht (VORBESITZ) oder bei uns bestanden. | Funktion `fahrerlaubnis_seit`, Trigger `pruefung_pruefen` |
| R17 | Zur Theorieprüfung nur, wer vorher alle Pflichtthemen besucht hat: die 12 Themen des Grundstoffs und die nötige Zahl passender Zusatzstoff-Themen (Pkw 2, Motorrad 4, Roller 2). | Funktion `themen_besucht`, Trigger `pruefung_pruefen` |
| R18 | Es gibt nur einen Schulungsraum, also nie zwei Theoriestunden gleichzeitig. Zusatzstoff hält nur ein Fahrlehrer mit der passenden Lehrberechtigung und wer unterrichtet, hat zur selben Zeit keine Fahrstunde. | Exclusion-Constraint, Trigger `theoriestunde_pruefen` und `fahrstunde_pruefen` |
| R19 | Anwesenheit nur in Ausbildungen mit Theorie, nur zwischen Beginn und Abbruch, beim Zusatzstoff nur das passende Thema und nicht während einer eigenen Fahrstunde. | Trigger `anwesenheit_pruefen` und `fahrstunde_pruefen` |
| R20 | Bei den Zweirädern gehört zu jeder Fahrstunde und Praxisprüfung genau ein Begleitfahrzeug (Pkw oder Motorrad), in dem der Fahrlehrer hinterherfährt. Es ist nicht das Fahrzeug des Schülers. In allen anderen Klassen gibt es keins. | Funktion `einsatz_pruefen`, CHECK auf FAHRSTUNDE und PRUEFUNG |
| R21 | Während einer Praxisprüfung (90 Minuten) haben Fahrlehrer, Schüler und Fahrzeuge keinen anderen Termin: keine Fahrstunde und keine zweite Praxisprüfung, der Fahrlehrer auch keinen Theorieunterricht. Eine Prüfungsfahrt steht nur in PRUEFUNG und nie in FAHRSTUNDE. | Funktion `pruefungsfahrt_im_weg`, Trigger `pruefung_belegung_pruefen`, `fahrstunde_belegung_pruefen` und `theoriestunde_belegung_pruefen` |

Alle zwanzig Regeln haben wir getestet. Für jede haben wir absichtlich einen falschen Datensatz eingefügt und die Datenbank hat ihn jedes Mal abgelehnt. Getestet haben wir lokal mit PGlite, R2, R5 und R6 zusätzlich in Supabase. Die Testdaten haben wir danach wieder gelöscht. Die überarbeitete Fassung (Lehrberechtigung, Fahrzeug je Klasse, Anhänger, Preise und Kontostand, Nachweise, begleitetes Fahren, R11 bis R15) haben wir lokal getestet und am 15.12.2026 mit den neuen Musterdaten in Supabase angelegt. Die Fahrerlaubnisklassen, den Aufstieg, A80, den Theorieunterricht und R16 bis R19 haben wir danach ergänzt, lokal getestet und ebenfalls am 15.12.2026 in Supabase eingespielt. Das Begleitfahrzeug (R20), das Mindestalter 15 für AM und den gespeicherten Ausbildungsstand haben wir lokal getestet und am 15.12.2026 mit neu geladenen Musterdaten in Supabase eingespielt. Die Prüfungsfahrt (R21) haben wir am 31.12.2026 ergänzt und lokal getestet. In Supabase fehlt sie noch, dafür gibt es das Skript [`sql/05_pruefungsfahrt.sql`](../sql/05_pruefungsfahrt.sql). Es lässt alle vorhandenen Daten stehen.

R8 funktioniert anders: Fahrstunden darf es nur zwischen `beginn_am` und dem Abbruch bzw. der bestandenen Praxisprüfung geben. Das prüft die Datenbank nicht beim Einfügen. Stattdessen lassen wir eine Prüfabfrage laufen, nachdem die Musterdaten geladen sind. Diese Abfrage steht noch aus.

## 5.2 Ausbildungsstand in der Datenbank

Warum wir den Stand speichern und trotzdem für jeden Stichtag berechnen können, steht in Schritt 2, Abschnitt 2.6. In der Datenbank gehören drei Teile zusammen:

- Die Funktion `fahrschule.ausbildungsstand_am(stichtag)` berechnet den Stand zu einem beliebigen Stichtag. Sie zählt alle durchgeführten Fahrstunden und alle Prüfungsversuche davor.
- Die Tabelle `fahrschule.ausbildungsstand` speichert den heutigen Stand, eine Zeile je begonnener Ausbildung. Dazu kommt die Spalte `aktualisiert_am`.
- Die Funktion `ausbildungsstand_aktualisieren()` füllt die Tabelle neu. Trigger rufen sie nach jeder Anweisung auf, die Ausbildungen, Fahrstunden, Prüfungen, Anwesenheit, Theoriestunden, Nachweise, Pflichtstunden oder Klassen ändert. Sie laufen einmal je Anweisung und nicht je Zeile, damit auch ein Import von 7.000 Fahrstunden schnell bleibt.

Tabelle und Funktion haben dieselben Spalten:

| Spalte | Bedeutung |
|---|---|
| einheiten_gesamt | Absolvierte 45-Minuten-Einheiten (eine Doppelstunde zählt doppelt) |
| pflichtstunden_offen | Pflichtstunden (Sonderfahrten, bei B197 auch Schaltwagen), die laut PFLICHTSTUNDEN noch fehlen |
| theorie_bestanden, praxis_bestanden | Ob die jeweilige Prüfung bis zum Stichtag bestanden war |
| praxis_versuche | Zahl der Praxisversuche bis zum Stichtag |
| theoriestunden | Besuchte Theoriestunden bis zum Stichtag |
| theorie_themen_offen | Pflichtthemen im Theorieunterricht, die noch fehlen |
| nachweise_ok | Ob der Schüler am Stichtag einen gültigen Sehtest und einen Erste-Hilfe-Kurs hat (bei Klassen mit Voraussetzung immer ja) |
| phase | Grundausbildung, praktische Ausbildung, abgeschlossen oder abgebrochen |
| naechster_schritt | Was als Nächstes ansteht, in der Reihenfolge der Regeln: Nachweise, Theorieunterricht, Theorieprüfung, Sonderfahrten, Praxisprüfung |

Die Sicht `v_ausbildungsstand_heute` zeigt den gespeicherten Stand zusammen mit Schüler und Klasse.

Wie viele und welche Stunden einem Schüler noch fehlen, zeigt die Funktion `fahrschule.ausbildungsfortschritt(stichtag)`. Sie liefert für jede Ausbildung eine Checkliste mit einer Zeile je Anforderung: die beiden Nachweise, Grund- und Zusatzstoff im Theorieunterricht, die Theorieprüfung, die Begleitperson bei BF17, die Übungsfahrten, jede Pflicht-Stundenart und die Praxisprüfung. Jede Zeile hat `soll`, `ist`, `offen` und `erledigt`. In `fehlt` steht, was genau noch fehlt, beim Theorieunterricht etwa „4 Vorfahrt und Verkehrsregelungen, 6 Andere Verkehrsteilnehmer“. Für Übungsfahrten gibt es keine Mindestzahl: Wann ein Schüler reif für die Prüfung ist, entscheidet der Fahrlehrer. Die Nachweise zählen bis zur bestandenen Praxisprüfung; läuft der Sehtest danach ab, bleibt die Ausbildung trotzdem vollständig. Die Sicht `v_offene_anforderungen` zeigt für alle laufenden Ausbildungen nur die Punkte, die heute noch offen sind.

Für den schnellen Überblick gibt es die Funktion `fahrschule.stundenuebersicht(stichtag)` und die Sicht `v_stundenuebersicht`: eine Zeile je Schüler und Ausbildung mit allen abgelegten Fahrstunden (gesamt, Übungsfahrten und jede Sonderfahrt einzeln) und den besuchten Theoriestunden. Wo die Klasse eine Pflicht hat, steht sie daneben, etwa „4 / 5“ für vier von fünf Überlandfahrten oder „11 / 14“ für elf von vierzehn Pflichtthemen.

Die Checkliste und die Stundenübersicht speichern wir nicht. Sie rechnen alles aus Anwesenheiten, Fahrstunden, Prüfungen und Nachweisen aus und passen deshalb zu jedem Stichtag.

## 5.3 Beispielabfragen

```sql
-- Heutiger Stand aller Ausbildungen (gespeichert)
SELECT * FROM fahrschule.v_ausbildungsstand_heute;

-- Wie weit waren alle Schüler am 30.06.2026? (berechnet)
SELECT * FROM fahrschule.ausbildungsstand_am('2026-06-30');

-- Gespeicherten Stand ohne Änderung auf heute bringen (z. B. wegen abgelaufener Sehtests)
SELECT fahrschule.ausbildungsstand_aktualisieren();

-- Checkliste einer Ausbildung: Was ist erledigt, was fehlt noch?
SELECT schritt, bereich, anforderung, soll, ist, offen, fehlt
FROM fahrschule.ausbildungsfortschritt('2026-06-30')
WHERE ausbildung_id = 42
ORDER BY schritt;

-- Wie viele Fahrstunden (mit allen Sonderfahrten) und Theoriestunden hat jeder Schüler abgelegt?
SELECT * FROM fahrschule.stundenuebersicht('2026-06-30') ORDER BY schueler;

-- Was fehlt allen laufenden Ausbildungen heute noch?
SELECT * FROM fahrschule.v_offene_anforderungen ORDER BY ausbildung_id, schritt;

-- Versuchsnummer je Prüfung (für die BINT-Kennzahl „Bestehensquote im ersten Versuch")
SELECT * FROM fahrschule.v_pruefung_versuch WHERE versuch_nr = 1;

-- Wie viele Einheiten war jeder Fahrlehrer im Einsatz, mit Prüfungsfahrten und mit Zuschlag für den Lohn?
SELECT fahrlehrer_id, sum(einheiten) AS einheiten, sum(verguetete_einheiten) AS verguetete_einheiten
FROM fahrschule.v_einsatz
WHERE status = 'durchgeführt'
GROUP BY fahrlehrer_id
ORDER BY einheiten DESC;

-- Wer hat noch offene Beträge?
SELECT * FROM fahrschule.v_kontostand WHERE offen > 0 ORDER BY offen DESC;
```

Zehn ausgearbeitete Abfragen mit Ergebnis und Interpretation (DABA-Punkt 6) stehen in [Schritt 7](07_abfragen.md).

## 5.4 Zweites Schema für die KBA-Statistik

Die amtliche Prüfstatistik des KBA (zweite Datenquelle, siehe [Schritt 6](06_daten.md)) liegt in einem eigenen Schema `kba`, getrennt vom Betriebsmodell der Fahrschule. Das Skript [`sql/02_kba.sql`](../sql/02_kba.sql) legt zwei Tabellen und zwei Sichten an:

| Objekt | Inhalt |
|---|---|
| `kba.klasse` | Klassen, wie sie in der KBA-Statistik stehen, mit Verweis auf unsere FAHRERLAUBNISKLASSE (BF17 zählt zu B mit begleitetem Fahren) |
| `kba.pruefung` | Durchgeführte und nicht bestandene Prüfungen je Jahr, Gebiet, Klasse, Prüfungsart und Versuch |
| `kba.v_vergleich` | Unsere Durchfallquoten neben denen für Deutschland |
| `kba.v_bundeslaender` | Durchfallquoten je Bundesland |

Das Schema `fahrschule` bleibt dadurch unverändert: Die vierundzwanzig Tabellen aus Schritt 4 beschreiben weiter nur den Betrieb der Fahrschule.

**Weiter:** [Schritt 6: Daten beschaffen, prüfen und abgleichen](06_daten.md)
