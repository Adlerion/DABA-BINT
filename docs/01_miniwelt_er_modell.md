# Fahrschule: Miniwelt und ER-Modell (Entwurf)

DABA-Prüfungsleistung, Thema 01
Team: Alexander Adler, Marie Müller, Loris Starkmann
Stand: 14.12.2026. Ein paar Punkte müssen wir im Team noch klären, sie stehen in Abschnitt 8.

## Kurz zusammengefasst

Unser Modell besteht aus elf Tabellen: neun Entitäten und zwei Tabellen, die nur dazu da sind, n:m-Beziehungen aufzulösen. Die wichtigste Entscheidung betrifft den Ausbildungsstand. Wir speichern ihn nicht, wir berechnen ihn aus den Fahrstunden und Prüfungen, und zwar für jeden beliebigen Stichtag. Jeder Prüfungsversuch steht in einer eigenen Zeile, die Versuchsnummer ergibt sich aus der Reihenfolge.

Neun Geschäftsregeln (R1 bis R7, R9 und R10) prüft die Datenbank selbst, und alle neun haben wir getestet. Eine weitere Regel (R8) prüfen wir mit einer Abfrage, sobald die Musterdaten geladen sind.

## 1 Miniwelt

Unsere Fahrschule hat einen Standort, und wir betrachten einen Zeitraum von zwei Jahren. Ausgebildet wird vor allem für Klasse B, daneben für A/A2 und BE.

### Schüler und Ausbildungen

Wer sich anmeldet, beginnt eine Ausbildung in einer bestimmten Klasse. Dabei muss es nicht bleiben: Wer erst den Pkw-Führerschein (B) macht, hängt vielleicht ein Jahr später BE oder A an. In unserem Modell sind das dann zwei Ausbildungen desselben Schülers.

Jede Ausbildung hat einen Stammfahrlehrer. Fällt er wegen Urlaub oder Krankheit aus, übernimmt ein Kollege einzelne Stunden.

Erfolgreich abgeschlossen ist eine Ausbildung mit der bestandenen praktischen Prüfung. Manche Schüler brechen vorher ab, auch das muss das Modell abbilden können.

### Fahrlehrer und Fahrzeuge

Ein Fahrlehrer darf nur in den Klassen ausbilden, für die er eine Fahrlehrerlaubnis hat. Jedes Fahrzeug der Fahrschule ist genau einer Klasse zugeordnet. Es gibt Pkw mit Schaltgetriebe, Pkw mit Automatik, Motorräder und Pkw mit Anhänger.

### Fahrstunden

Eine Fahrstunde hat einen festen Termin. Beteiligt sind immer genau eine Ausbildung, ein Fahrlehrer und ein Fahrzeug. Eine Stunde dauert entweder 45 Minuten (Einzelstunde) oder 90 Minuten (Doppelstunde).

Die meisten Stunden sind normale Übungsfahrten. Dazu kommen die Sonderfahrten über Land, auf der Autobahn und bei Dämmerung oder Nacht. Wie viele Sonderfahrten mindestens nötig sind, hängt von der Klasse ab. Bei Klasse B sind es zum Beispiel 5 Überland-, 4 Autobahn- und 3 Nachtfahrten zu je 45 Minuten.

Nicht jede geplante Stunde findet auch statt. Wir halten deshalb fest, wenn eine Stunde abgesagt wird oder der Schüler nicht erscheint.

### Prüfungen

Zu jeder Ausbildung gehören eine theoretische und eine praktische Prüfung. Wer eine Prüfung nicht besteht, kann sie wiederholen. Zur praktischen Prüfung wird nur zugelassen, wer die Theorie schon bestanden hat. In der Praxisprüfung sitzt ein Fahrlehrer der Fahrschule mit im Auto, und gefahren wird mit einem Fahrzeug der Fahrschule.

### Was wir bewusst weglassen

Eine echte Fahrschule verwaltet noch einiges mehr. Diese Dinge haben wir absichtlich nicht modelliert:

| Nicht abgebildet | Grund |
|---|---|
| Theorieunterricht und Anwesenheit | Für Ausbildungsstand und Stunden bis zur Prüfung brauchen wir das nicht, und das Modell würde deutlich größer. |
| Preise, Rechnungen, Zahlungen | Ein eigenes Thema mit Preishistorie und Teilzahlungen, das BINT nicht braucht. |
| Prüforganisation (TÜV/DEKRA, Prüfer) | Liegt außerhalb der Fahrschule. Uns interessiert nur das Ergebnis. |
| Sehtest, Erste-Hilfe-Kurs, Antrag bei der Führerscheinstelle | Formale Voraussetzungen, die wir nicht auswerten. |
| Mehrere Standorte | Die Themenbeschreibung sieht einen Standort vor. |
| Arbeitszeiten und Urlaub der Fahrlehrer, Fahrzeugwartung | Sieht man nur indirekt, an Vertretungsstunden und Ausfällen. |
| Begleitetes Fahren ab 17, Schlüsselzahl B197 | Sonderfälle, die die Klassenlogik komplizierter machen, ohne fachlich etwas Neues zu zeigen. |

## 2 Tabellen und Attribute

Alle Primärschlüssel sind künstliche Ganzzahl-IDs. Warum wir die natürlichen Schlüssel ersetzt haben, erklären wir in der Normalisierung (`02_normalisierung.md`, Abschnitt 4).

### Entitäten

| Tabelle | PK | Weitere Attribute | Hinweise |
|---|---|---|---|
| ORT | ort_id | plz, ortsname | Das Paar (plz, ortsname) ist eindeutig, siehe Normalisierung |
| FAHRSCHUELER | schueler_id | vorname, nachname, geburtsdatum, geschlecht, ort_id (FK), telefon, email, angemeldet_am | |
| FAHRLEHRER | fahrlehrer_id | vorname, nachname, eintritt_am, austritt_am | austritt_am leer heißt: noch aktiv |
| AUSBILDUNGSKLASSE | klasse_id | kuerzel, bezeichnung, mindestalter | kuerzel z. B. B, A, A2, BE |
| FAHRZEUG | fahrzeug_id | kennzeichen, marke, modell, getriebe, klasse_id (FK), in_betrieb_ab, in_betrieb_bis | kennzeichen ist eindeutig; getriebe ist Schaltgetriebe, Automatik oder leer |
| STUNDENART | stundenart_id | bezeichnung, ist_sonderfahrt | Übungsfahrt, Überland, Autobahn, Dämmerung/Nacht |
| AUSBILDUNG | ausbildung_id | schueler_id (FK), klasse_id (FK), stammfahrlehrer_id (FK), beginn_am, abbruch_am | abbruch_am leer heißt: nicht abgebrochen |
| FAHRSTUNDE | fahrstunde_id | ausbildung_id (FK), fahrlehrer_id (FK), fahrzeug_id (FK), stundenart_id (FK), beginn, dauer_min, status | beginn mit Datum und Uhrzeit; dauer_min 45 oder 90; status durchgeführt, abgesagt oder nicht erschienen |
| PRUEFUNG | pruefung_id | ausbildung_id (FK), art, datum, uhrzeit, bestanden, fahrlehrer_id (FK), fahrzeug_id (FK) | art ist Theorie oder Praxis; fahrlehrer_id und fahrzeug_id nur bei Praxis |

### Beziehungstabellen

| Tabelle | Verbindet | PK (zugleich FK) | Eigenes Attribut |
|---|---|---|---|
| FAHRLEHRER_BERECHTIGUNG | Fahrlehrer und Ausbildungsklasse | fahrlehrer_id, klasse_id | erteilt_am |
| PFLICHTSTUNDEN | Ausbildungsklasse und Stundenart | klasse_id, stundenart_id | mindest_einheiten (in 45-Minuten-Einheiten) |

Im Modell gibt es drei n:m-Beziehungen, und alle drei sind über eigene Tabellen aufgelöst. Für zwei davon reicht eine schlanke Beziehungstabelle: Fahrlehrer und Klasse (FAHRLEHRER_BERECHTIGUNG) sowie Klasse und Stundenart (PFLICHTSTUNDEN). Die dritte, zwischen Fahrschüler und Ausbildungsklasse, lösen wir über die Entität AUSBILDUNG auf. Eine Ausbildung hat eigene Attribute und eine Zeitachse und ist damit mehr als eine reine Verbindung.

## 3 Ausbildungsstand: speichern oder ableiten?

Die Aufgabe fragt:

> Der Ausbildungsstand je Schüler muss zu jedem Zeitpunkt ablesbar sein. Speichern oder ableiten –
> und was passiert, wenn ein Schüler die Prüfung wiederholt?

### Wir leiten ab

Eine Spalte wie `ausbildung.status` oder `ausbildung.anzahl_stunden` gibt es bei uns nicht. Will jemand wissen, wie weit ein Schüler ist, rechnet die Datenbank es aus den Fahrstunden und Prüfungen und deren Zeitstempeln aus.

Der wichtigste Grund steckt schon in der Aufgabe: „Zu jedem Zeitpunkt" heißt auch rückwirkend. Ein gespeicherter Status kennt immer nur den aktuellen Stand. Wie weit Schüler 17 am 30.06.2026 war, wüsste man nach der nächsten Änderung nicht mehr. Haben dagegen alle Fahrstunden und Prüfungen einen Zeitstempel, zählt man einfach alles, was vor dem Stichtag lag.

Dazu kommt die Redundanz. Einen gespeicherten Zähler müsste man bei jeder neuen, gelöschten oder abgesagten Fahrstunde anpassen. Vergisst man das ein einziges Mal, widersprechen sich Zähler und Fahrstunden. Genau solche Änderungsanomalien soll die 3NF verhindern.

Außerdem ist die Datenmenge klein. Rund 9.000 Fahrstunden rechnet PostgreSQL ohne Mühe durch. Sollte es trotzdem einmal langsam werden, legen wir eine (materialisierte) View an. An der ereignisbasierten Datenhaltung ändert das nichts.

Gespeichert wird nur, was sich nicht ausrechnen lässt, nämlich `beginn_am` und `abbruch_am`. Einen Abbruch sieht man den Fahrstunden nicht an. Wenn ein Schüler wochenlang nicht fährt, ist er vielleicht einfach im Urlaub.

### Was passiert bei einer Wiederholung?

Jeder Prüfungsversuch bekommt eine eigene Zeile in PRUEFUNG. Überschrieben wird nichts, auch ein nicht bestandener Versuch bleibt also erhalten. Eine Versuchsnummer speichern wir nicht. Sie ergibt sich aus der zeitlichen Reihenfolge:

`ROW_NUMBER() OVER (PARTITION BY ausbildung_id, art ORDER BY datum, uhrzeit)`

Diese Nummer braucht BINT später für die Bestehensquote im ersten Versuch.

Drei Regeln für Wiederholungen sichert die Datenbank über Constraints und Trigger ab:

- Nach einem bestandenen Versuch gibt es keinen weiteren Versuch derselben Art.
- Die Praxisprüfung ist erst möglich, wenn die Theorie bestanden ist.
- Zwischen zwei Versuchen liegen mindestens 14 Tage (Wiederholungsfrist).

Eine vierte Annahme ist keine Datenbankregel, sie gilt nur für unsere Musterdaten: Zwischen zwei Praxisversuchen nimmt der Schüler in der Regel weitere Fahrstunden. Die zählen ganz normal zur Ausbildung. Wer durchfällt, braucht also mehr Stunden bis zur bestandenen Prüfung, und das soll man in den Auswertungen später auch sehen.

### Umsetzung in der Datenbank

Die Funktion `fahrschule.ausbildungsstand(stichtag)` in [`sql/01_schema.sql`](../sql/01_schema.sql) berechnet den Stand zu einem Stichtag. Sie zählt alle durchgeführten Fahrstunden und alle Prüfungsversuche davor und gibt je Ausbildung zurück:

| Spalte | Bedeutung |
|---|---|
| einheiten_gesamt | absolvierte 45-Minuten-Einheiten (eine Doppelstunde zählt doppelt) |
| sonderfahrten_offen | Pflicht-Sonderfahrten, die laut PFLICHTSTUNDEN noch fehlen |
| theorie_bestanden, praxis_bestanden | ob die jeweilige Prüfung bis zum Stichtag bestanden war |
| praxis_versuche | Zahl der Praxisversuche bis zum Stichtag |
| phase | Grundausbildung, praktische Ausbildung, abgeschlossen oder abgebrochen |

```sql
-- Wie weit waren alle Schüler am 30.06.2026?
SELECT * FROM fahrschule.ausbildungsstand('2026-06-30');

-- Heutiger Stand
SELECT * FROM fahrschule.v_ausbildungsstand_heute;

-- Versuchsnummer je Prüfung (für die BINT-Kennzahl „Bestehensquote im ersten Versuch")
SELECT * FROM fahrschule.v_pruefung_versuch WHERE versuch_nr = 1;
```

Diese Abfragen können wir für DABA-Punkt 6 („Abfragen, die fachliche Fragen beantworten") direkt wiederverwenden.

## 4 ER-Diagramm

Die Zahl an einem Linienende gibt an, mit wie vielen Datensätzen dieser Tabelle ein Datensatz der Gegenseite verbunden ist (1, 0..1, 1..n oder 0..n).

![ER-Diagramm der Fahrschule](er_diagramm.svg)

## 5 Kardinalitäten in (min,max)-Notation

Die (min,max)-Notation liest man andersherum als das Diagramm: Bei jeder Entität steht, wie oft sie selbst an der Beziehung teilnimmt.

| Entität A | (min,max) A | Beziehung | (min,max) B | Entität B |
|---|---|---|---|---|
| Ort | (0,n) | Wohnort von | (0,1) | Fahrschüler |
| Fahrschüler | (1,n) | absolviert | (1,1) | Ausbildung |
| Ausbildungsklasse | (0,n) | in Klasse | (1,1) | Ausbildung |
| Fahrlehrer | (0,n) | ist Stammfahrlehrer von | (1,1) | Ausbildung |
| Ausbildung | (0,n) | umfasst | (1,1) | Fahrstunde |
| Fahrlehrer | (0,n) | erteilt | (1,1) | Fahrstunde |
| Fahrzeug | (0,n) | wird genutzt in | (1,1) | Fahrstunde |
| Stundenart | (0,n) | ist Art von | (1,1) | Fahrstunde |
| Ausbildung | (0,n) | hat Versuch | (1,1) | Prüfung |
| Fahrlehrer | (0,n) | begleitet | (0,1) | Prüfung |
| Fahrzeug | (0,n) | genutzt in | (0,1) | Prüfung |
| Ausbildungsklasse | (0,n) | Fahrzeugklasse von | (1,1) | Fahrzeug |
| Fahrlehrer | (1,n) | berechtigt für | (0,n) | Ausbildungsklasse |
| Ausbildungsklasse | (0,n) | fordert (mindest_einheiten) | (0,n) | Stundenart |

Die wichtigsten Kardinalitäten begründen wir so:

- Fahrschüler ist nur, wer mindestens eine Ausbildung macht. Es können auch mehrere sein. Umgekehrt gehört jede Ausbildung zu genau einem Schüler.
- Wer sich gerade erst angemeldet hat, hat noch keine Fahrstunde. Eine Ausbildung kann also null Fahrstunden haben, jede Fahrstunde gehört aber zu genau einer Ausbildung.
- Eine Ausbildung hat null bis viele Prüfungsversuche. Über diese Beziehung bilden wir die Wiederholungen ab.
- Bei der Theorieprüfung ist kein Fahrlehrer dabei, bei der Praxisprüfung genau einer. Deshalb hat ein Prüfungsversuch keinen oder einen begleitenden Fahrlehrer.
- Ein Fahrlehrer ohne Berechtigung für irgendeine Klasse wäre kein Fahrlehrer, er braucht also mindestens eine. Für eine Klasse kann es dagegen auch gar keinen berechtigten Fahrlehrer geben.

## 6 Geschäftsregeln, die das ER-Modell nicht abbildet

Manche Regeln lassen sich im ER-Diagramm nicht ausdrücken. Neun davon prüft die Datenbank selbst (siehe [`sql/01_schema.sql`](../sql/01_schema.sql)). Falsche Daten lehnt sie schon beim Einfügen ab, auch bei den Musterdaten.

| Nr. | Regel | Umsetzung |
|---|---|---|
| R1 | Eine Theorieprüfung hat keinen Fahrlehrer und kein Fahrzeug, eine Praxisprüfung hat beides. | CHECK auf PRUEFUNG |
| R2 | Praxisprüfung nur nach bestandener Theorie | Trigger `pruefung_pruefen` |
| R3 | Nach einem bestandenen Versuch keine weitere Prüfung derselben Art | partieller Unique-Index `pruefung_einmal_bestanden` und Trigger `pruefung_pruefen` |
| R4 | Der Fahrlehrer braucht eine Berechtigung für die Klasse der Ausbildung. | Trigger `fahrstunde_pruefen` |
| R5 | Die Fahrzeugklasse passt zur Ausbildungsklasse. | Trigger `fahrstunde_pruefen` |
| R6 | Ein Fahrlehrer oder Fahrzeug hat keine zwei Fahrstunden zur selben Zeit (abgesagte zählen nicht). | Exclusion-Constraint mit `tsrange` (Erweiterung `btree_gist`) |
| R7 | dauer_min ist 45 oder 90, status stammt aus einer festen Liste. | CHECK auf FAHRSTUNDE |
| R9 | Wiederholungsfrist: frühestens 14 Tage nach einem nicht bestandenen Versuch | Trigger `pruefung_pruefen` |
| R10 | Ein Schüler hat keine zwei Fahrstunden und keine zwei Prüfungen zur selben Zeit, auch nicht über verschiedene Ausbildungen (abgesagte Stunden zählen nicht). | Trigger `fahrstunde_pruefen` und `pruefung_pruefen` |

Alle acht Regeln haben wir getestet. Für jede haben wir absichtlich einen falschen Datensatz eingefügt, und die Datenbank hat ihn jedes Mal abgelehnt. Getestet haben wir lokal mit PGlite, R2, R5 und R6 zusätzlich in Supabase. Die Testdaten haben wir danach wieder gelöscht.

R8 funktioniert anders: Fahrstunden darf es nur zwischen `beginn_am` und dem Abbruch bzw. der bestandenen Praxisprüfung geben. Das prüft die Datenbank nicht beim Einfügen. Stattdessen lassen wir eine Prüfabfrage laufen, nachdem die Musterdaten geladen sind. Diese Abfrage steht noch aus.

## 7 Vorbereitung für BINT

In BINT wollen wir die Frage beantworten: *„Welcher Fahrlehrer braucht im Schnitt die meisten Stunden bis zur bestandenen Prüfung?"*

Dafür brauchen wir den Stammfahrlehrer in AUSBILDUNG. Ohne ihn wäre unklar, welchem Fahrlehrer wir eine Ausbildung zurechnen, wenn mehrere daran beteiligt waren. Das hat allerdings eine Grenze, die wir in BINT offen ansprechen sollten: Vertretungsstunden rechnen wir trotzdem dem Stammfahrlehrer zu, und das verwässert die Zurechnung.

Die Kennzahlen aus dem BINT-Thema lassen sich alle aus dem Modell berechnen:

| Kennzahl | Woraus sie berechnet wird |
|---|---|
| Bestehensquote im ersten Versuch | PRUEFUNG mit der berechneten Versuchsnummer |
| Fahrstunden bis zur Prüfung | FAHRSTUNDE vor dem Datum der bestandenen Praxisprüfung |
| Auslastung je Wochentag und Uhrzeit | FAHRSTUNDE.beginn, dauer_min und status |

## 8 Offene Punkte fürs Team

1. Welche Klassen nehmen wir auf? Wir könnten bei B, A/A2 und BE bleiben oder uns auf B beschränken. Nur B wäre einfacher, aber dann sagt die n:m-Beziehung zwischen Fahrlehrer und Klasse kaum noch etwas aus. Vorläufig sind alle vier Klassen im Schema angelegt. In den Musterdaten kann B trotzdem den Großteil ausmachen, etwa 80 % der Ausbildungen.
2. Zählen Prüfungen zur Auslastung? Eine Praxisprüfung belegt ja auch einen Fahrlehrer und ein Fahrzeug. Bisher zählen wir sie nicht als Fahrstunde.
3. Wie gehen wir mit dem Richtwert von 400 Prüfungen um? Bei rund 250 Schülern mit Theorie, Praxis und Wiederholungen kommen wir eher auf 400 bis 550 Versuche. Abweichen dürfen wir, wir müssen es nur begründen.

Schon entschieden ist der Wohnort. Er bekommt eine eigene Tabelle ORT mit eigenem Schlüssel, eindeutig ist das Paar (plz, ortsname). Die Begründung steht in `02_normalisierung.md`.
