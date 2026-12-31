# Schritt 7: Abfragen zu fachlichen Fragen

> **Worum es geht:** Eine Datenbank ist erst dann nützlich, wenn sie Fragen aus dem Betrieb beantwortet. Hier stehen zehn Fragen einer Fahrschule, jeweils mit SQL-Abfrage, Ergebnis und Interpretation (DABA-Punkt 6).

Alle Abfragen stehen auch gesammelt in [`sql/04_abfragen.sql`](../sql/04_abfragen.sql). Sie lesen nur und ändern nichts.

## 7.1 Überblick

| Nr. | Frage | Wofür die Fahrschule das braucht | SQL-Mittel |
|---|---|---|---|
| 1 | Wie entwickelt sich die Zahl der laufenden Ausbildungen? | Entwicklung des Betriebs | Funktion mit Stichtag, `LATERAL`, Fensterfunktion `LAG` |
| 2 | Wer ist reif für die Praxisprüfung? | Prüfungen anmelden | Funktion, `LEFT JOIN`, Unterabfrage |
| 3 | Welcher Fahrlehrer braucht die meisten Einheiten bis zur bestandenen Prüfung? | Leitfrage aus BINT | CTE, Durchschnitt und Median |
| 4 | Bei wem bestehen die meisten im ersten Versuch? | Qualität der Ausbildung | Sicht mit Fensterfunktion |
| 5 | Fallen bei uns mehr durch als im Bundesschnitt? | Einordnung von außen | Zwei Datenquellen in einer Abfrage |
| 6 | Wann ist noch Platz im Kalender? | Terminplanung | Pivot mit `FILTER` |
| 7 | Wie viele Stunden fallen aus und was kostet das? | Stornoregeln | `ROLLUP`, Preis zum Tag der Stunde |
| 8 | Was kostet ein Führerschein im Schnitt? | Beratung neuer Schüler | Sicht `v_kontostand`, Aggregate |
| 9 | Wie viel Geld ist noch offen? | Mahnungen | Sicht und Funktion verbunden |
| 10 | Welche Fahrzeuge stehen meistens? | Fuhrpark | `CROSS JOIN LATERAL` über drei Rollen |

Drei Festlegungen gelten für alle Abfragen:

- **Stichtag** ist der 30.06.2026, das Ende der Musterdaten. In den Abfragen steht `'2026-07-01'`, weil die Funktion alles *vor* dem Stichtag zählt. So kommt immer dasselbe Ergebnis heraus, egal wann man die Abfrage ausführt.
- **Eine Einheit** sind 45 Minuten. Eine Doppelstunde zählt als zwei Einheiten.
- **Die Daten sind erfunden.** Die Interpretation zeigt, was eine echte Fahrschule aus solchen Zahlen ablesen könnte. Wo ein Ergebnis nur aus dem Musterdaten-Skript kommt, sagen wir das dazu.

## 7.2 Die Abfragen

### Abfrage 1: Wie entwickelt sich die Zahl der laufenden Ausbildungen?

```sql
WITH stand AS (
    SELECT t.stichtag,
           count(*)                                                    AS begonnen,
           count(*) FILTER (WHERE s.phase = 'abgeschlossen')           AS abgeschlossen,
           count(*) FILTER (WHERE s.phase = 'abgebrochen')             AS abgebrochen,
           count(*) FILTER (WHERE s.phase = 'Grundausbildung')         AS grundausbildung,
           count(*) FILTER (WHERE s.phase = 'praktische Ausbildung')   AS praktische_ausbildung
    FROM (VALUES (DATE '2025-01-01'), (DATE '2025-07-01'), (DATE '2026-01-01'), (DATE '2026-07-01')) AS t(stichtag)
    CROSS JOIN LATERAL fahrschule.ausbildungsstand_am(t.stichtag::timestamp) s
    GROUP BY t.stichtag
)
SELECT (stichtag - 1)::date                                                  AS halbjahr_bis,
       lag(begonnen - abgeschlossen - abgebrochen, 1, 0::bigint) OVER w      AS laufend_am_anfang,
       begonnen      - lag(begonnen, 1, 0::bigint) OVER w                    AS neu,
       abgeschlossen - lag(abgeschlossen, 1, 0::bigint) OVER w               AS abgeschlossen,
       abgebrochen   - lag(abgebrochen, 1, 0::bigint) OVER w                 AS abgebrochen,
       begonnen - abgeschlossen - abgebrochen                                AS laufend_am_ende,
       grundausbildung,
       praktische_ausbildung
FROM stand
WINDOW w AS (ORDER BY stichtag)
ORDER BY stichtag;
```

| Halbjahr bis | Laufend am Anfang | + Neu | − Abgeschlossen | − Abgebrochen | = Laufend am Ende | davon Grundausbildung | davon praktische Ausbildung |
|---|---|---|---|---|---|---|---|
| 31.12.2024 | 0 | 64 | 14 | 2 | **48** | 25 | 23 |
| 30.06.2025 | 48 | 69 | 53 | 8 | **56** | 31 | 25 |
| 31.12.2025 | 56 | 65 | 64 | 6 | **51** | 26 | 25 |
| 30.06.2026 | 51 | 54 | 64 | 2 | **39** | 20 | 19 |

**Interpretation:** Bis Mitte 2025 kamen mehr Schüler dazu, als fertig wurden oder abbrachen. Seitdem ist es umgekehrt und der Bestand sinkt von 56 auf 39 laufende Ausbildungen. Im letzten Halbjahr standen 54 neuen Ausbildungen 66 beendete gegenüber. Eine echte Fahrschule müsste sich um neue Anmeldungen kümmern, sonst fehlen bald Fahrstunden und Einnahmen. Bei uns liegt der Rückgang zumindest teilweise am Skript, denn die Simulation startet in den letzten 45 Tagen keine neuen Ausbildungen mehr. Die letzte beginnt am 15.05.2026.

**Grenze der Musterdaten:** Die Simulation beginnt am 01.07.2024 mit null Schülern. Eine Fahrschule, deren Fahrlehrer zum Teil seit 2000 dabei sind, hätte an diesem Tag schon laufende Ausbildungen. Die ersten Monate sind deshalb zu leer: Am 01.08.2024 laufen 12 Ausbildungen, am 01.12.2024 sind es 48. Das betrifft auch die ersten Quartale in Abfrage 7. Vergleiche über die Zeit sind erst ab Anfang 2025 sinnvoll.

Die Abfrage zeigt auch den Nutzen der Funktion `ausbildungsstand_am`: Der Stand lässt sich für jeden vergangenen Tag berechnen, ohne dass wir ihn damals gespeichert hätten.

### Abfrage 2: Wer erfüllt alle Voraussetzungen für die Praxisprüfung und hat sie noch nicht bestanden?

```sql
SELECT s.ausbildung_id,
       fs.vorname || ' ' || fs.nachname     AS schueler,
       s.klasse,
       l.nachname                           AS stammfahrlehrer,
       s.einheiten_gesamt                   AS einheiten,
       s.praxis_versuche                    AS bisherige_versuche,
       lf.letzte_fahrstunde
FROM fahrschule.ausbildungsstand_am('2026-07-01') s
JOIN fahrschule.ausbildung a     ON a.ausbildung_id = s.ausbildung_id
JOIN fahrschule.fahrschueler fs  ON fs.schueler_id = a.schueler_id
JOIN fahrschule.fahrlehrer l     ON l.fahrlehrer_id = a.stammfahrlehrer_id
LEFT JOIN (
    SELECT ausbildung_id, max(beginn)::date AS letzte_fahrstunde
    FROM fahrschule.fahrstunde
    WHERE status = 'durchgeführt' AND beginn < '2026-07-01'
    GROUP BY ausbildung_id
) lf ON lf.ausbildung_id = s.ausbildung_id
WHERE s.naechster_schritt = 'Praxisprüfung'
ORDER BY s.einheiten_gesamt DESC, s.ausbildung_id;
```

| Ausbildung | Schüler | Klasse | Stammfahrlehrer | Einheiten | Bisherige Versuche | Letzte Fahrstunde |
|---|---|---|---|---|---|---|
| 187 | Edith Hesse | B | Adler | 46 | 0 | 25.06.2026 |
| 13 | Johan Haering | B78 | Stiebitz | 32 | 2 | 22.06.2026 |
| 125 | Heiner Kroker | B | Butte | 29 | 1 | 30.06.2026 |

**Interpretation:** Drei Schüler haben gültige Nachweise, die Theorieprüfung und alle Sonderfahrten. Edith Hesse war noch nie in der Praxisprüfung und hat mit 46 Einheiten mehr als der Durchschnitt der Pkw-Schüler (41,2, siehe Abfrage 3). Hier sollte der Fahrlehrer klären, was noch fehlt. Die beiden anderen sind schon durchgefallen und brauchen einen neuen Termin.

„Alle Voraussetzungen“ meint nur, was die Regeln verlangen. Ob jemand sicher genug fährt, entscheidet der Fahrlehrer. Das steht nicht in der Datenbank.

### Abfrage 3: Welcher Fahrlehrer braucht im Schnitt die meisten Einheiten bis zur bestandenen Praxisprüfung?

Wir vergleichen nur Pkw-Ausbildungen (B, B197, B78). Ein Aufstieg beim Motorrad braucht viel weniger Stunden und würde Fahrlehrer mit vielen Zweiradschülern besser aussehen lassen.

```sql
WITH bestanden AS (
    SELECT p.ausbildung_id, p.datum + p.uhrzeit AS zeitpunkt
    FROM fahrschule.pruefung p
    WHERE p.art = 'Praxis' AND p.bestanden
),
je_ausbildung AS (
    SELECT a.ausbildung_id, a.stammfahrlehrer_id,
           sum(f.dauer_min) / 45.0                                                             AS einheiten,
           sum(f.dauer_min) FILTER (WHERE f.fahrlehrer_id <> a.stammfahrlehrer_id) / 45.0      AS vertretung
    FROM bestanden b
    JOIN fahrschule.ausbildung a        ON a.ausbildung_id = b.ausbildung_id
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    JOIN fahrschule.fahrstunde f        ON f.ausbildung_id = a.ausbildung_id
                                       AND f.status = 'durchgeführt'
                                       AND f.beginn < b.zeitpunkt
    WHERE k.kuerzel IN ('B', 'B197', 'B78')
    GROUP BY a.ausbildung_id, a.stammfahrlehrer_id
)
SELECT l.fahrlehrer_id, l.nachname                                                     AS stammfahrlehrer,
       count(*)                                                                        AS bestandene_ausbildungen,
       round(avg(j.einheiten), 1)                                                      AS einheiten_schnitt,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY j.einheiten))::numeric, 1)   AS einheiten_median,
       round(100.0 * sum(COALESCE(j.vertretung, 0)) / sum(j.einheiten), 1)             AS vertretung_prozent
FROM je_ausbildung j
JOIN fahrschule.fahrlehrer l ON l.fahrlehrer_id = j.stammfahrlehrer_id
GROUP BY l.fahrlehrer_id, l.nachname
ORDER BY einheiten_schnitt DESC;
```

| Nr. | Stammfahrlehrer | Bestandene Ausbildungen | Einheiten im Schnitt | Median | Anteil Vertretung in % |
|---|---|---|---|---|---|
| 9 | Hermann | 4 | 51,5 | 54,5 | 5,8 |
| 5 | Atzler | 12 | 45,8 | 45,5 | 8,0 |
| 2 | Butte | 10 | 45,6 | 46,5 | 6,4 |
| 10 | Klemm | 12 | 44,2 | 42,0 | 9,4 |
| 1 | Adler | 15 | 43,0 | 38,0 | 8,5 |
| 12 | Peukert | 4 | 42,5 | 35,5 | 17,6 |
| 3 | Hövel | 7 | 41,4 | 40,0 | 11,0 |
| 8 | Häring | 17 | 39,4 | 40,0 | 7,8 |
| 6 | Stolze | 13 | 38,9 | 40,0 | 8,1 |
| 11 | Kohl | 11 | 38,5 | 36,0 | 6,1 |
| 4 | Dippel | 9 | 37,7 | 41,0 | 8,0 |
| 7 | Stiebitz | 12 | 33,7 | 31,5 | 10,6 |

**Interpretation:** Hermann braucht mit 51,5 Einheiten die meisten. Dahinter stehen aber nur vier bestandene Ausbildungen. Unter den Fahrlehrern mit mindestens zehn bestandenen Ausbildungen liegen Atzler und Butte vorn, fast gleichauf. Am wenigsten braucht Stiebitz mit 33,7. Der Durchschnitt aller 126 Ausbildungen ist 41,2.

Das heißt nicht, dass Hermann schlecht unterrichtet. Vier Dinge sind zu beachten:

- **Kleine Gruppen:** Die Einheiten streuen innerhalb eines Fahrlehrers stark. Bei Atzler beträgt die Standardabweichung 15,5 Einheiten. Unterschiede von zwei oder drei Einheiten sagen deshalb nichts aus.
- **Andere Schüler:** Die Schüler von Klemm sind zu Beginn im Schnitt 32 Jahre alt, bei den meisten anderen Fahrlehrern 17 bis 24. Im Musterdaten-Skript brauchen Ältere mehr Stunden.
- **Erfahrung:** Hermann ist erst seit dem 17.10.2024 dabei.
- **Vertretung:** Je nach Fahrlehrer kamen 6 bis 18 % der Einheiten von einer Vertretung. Wir rechnen sie trotzdem dem Stammfahrlehrer zu.

Außerdem zählen hier nur Schüler, die bestanden haben. Wer abgebrochen hat oder noch übt, fehlt.

### Abfrage 4: Bei welchem Fahrlehrer bestehen die meisten Schüler die Praxisprüfung im ersten Versuch?

```sql
SELECT l.fahrlehrer_id, l.nachname                                       AS stammfahrlehrer,
       count(*)                                                          AS erstversuche,
       count(*) FILTER (WHERE v.bestanden)                               AS bestanden,
       round(100.0 * count(*) FILTER (WHERE v.bestanden) / count(*), 1)  AS quote_prozent
FROM fahrschule.v_pruefung_versuch v
JOIN fahrschule.ausbildung a        ON a.ausbildung_id = v.ausbildung_id
JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
JOIN fahrschule.fahrlehrer l        ON l.fahrlehrer_id = a.stammfahrlehrer_id
WHERE v.art = 'Praxis' AND v.versuch_nr = 1
  AND k.kuerzel IN ('B', 'B197', 'B78')
GROUP BY l.fahrlehrer_id, l.nachname
ORDER BY quote_prozent DESC, erstversuche DESC;
```

| Nr. | Stammfahrlehrer | Erstversuche | Bestanden | Quote in % |
|---|---|---|---|---|
| 12 | Peukert | 4 | 4 | 100,0 |
| 6 | Stolze | 13 | 12 | 92,3 |
| 2 | Butte | 11 | 9 | 81,8 |
| 4 | Dippel | 9 | 7 | 77,8 |
| 10 | Klemm | 12 | 9 | 75,0 |
| 11 | Kohl | 11 | 8 | 72,7 |
| 8 | Häring | 17 | 12 | 70,6 |
| 1 | Adler | 15 | 10 | 66,7 |
| 7 | Stiebitz | 13 | 6 | 46,2 |
| 3 | Hövel | 7 | 3 | 42,9 |
| 5 | Atzler | 12 | 5 | 41,7 |
| 9 | Hermann | 4 | 1 | 25,0 |

**Interpretation:** Insgesamt bestehen 86 von 128 Schülern im ersten Versuch, das sind 67,2 %. Interessant wird es zusammen mit Abfrage 3:

- **Stiebitz** braucht die wenigsten Einheiten, aber nicht einmal die Hälfte der Schüler besteht sofort. Das passt zum Muster „schickt früh zur Prüfung“, das im Musterdaten-Skript für diesen Fahrlehrer eingebaut ist.
- **Stolze** kommt mit 38,9 Einheiten aus, also etwas weniger als der Durchschnitt. Trotzdem bestehen zwölf von dreizehn. Hier könnte die Fahrschule nachfragen, was anders läuft.
- **Atzler** braucht viele Einheiten und hat trotzdem eine niedrige Quote.

Wenige Stunden sind also allein kein gutes Zeichen. Auch hier sind die Gruppen klein: Bei Peukert und Hermann stehen nur vier Prüfungen hinter der Quote.

### Abfrage 5: Fallen bei uns mehr Schüler im ersten Versuch durch als im Bundesschnitt?

Diese Abfrage verbindet unsere Daten mit der KBA-Statistik. Damit genug Prüfungen zusammenkommen, fassen wir die Klassen zu drei Gruppen zusammen. Den Vergleich je Klasse gibt es in [Schritt 6](06_daten.md), Abschnitt 6.4.

```sql
WITH gruppe AS (
    SELECT kk.kuerzel, kk.fahrerlaubnisklasse_id, kk.begleitetes_fahren,
           CASE WHEN fe.kuerzel = 'B'  THEN 'Pkw'
                WHEN fe.kuerzel = 'BE' THEN 'Pkw mit Anhänger'
                ELSE 'Zweirad' END AS fahrzeuggruppe
    FROM kba.klasse kk
    JOIN fahrschule.fahrerlaubnisklasse fe ON fe.fahrerlaubnisklasse_id = kk.fahrerlaubnisklasse_id
),
wir AS (
    SELECT g.fahrzeuggruppe, v.art, count(*) AS pruefungen, count(*) FILTER (WHERE NOT v.bestanden) AS durchgefallen
    FROM fahrschule.v_pruefung_versuch v
    JOIN fahrschule.ausbildung a        ON a.ausbildung_id = v.ausbildung_id
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    JOIN gruppe g                       ON g.fahrerlaubnisklasse_id = k.fahrerlaubnisklasse_id
                                       AND g.begleitetes_fahren = a.begleitetes_fahren
    WHERE v.versuch_nr = 1 AND v.datum >= '2025-01-01' AND v.datum < '2026-01-01'
    GROUP BY g.fahrzeuggruppe, v.art
),
deutschland AS (
    SELECT g.fahrzeuggruppe, p.art, sum(p.pruefungen) AS pruefungen, sum(p.nicht_bestanden) AS durchgefallen
    FROM kba.pruefung p
    JOIN gruppe g ON g.kuerzel = p.kba_klasse
    WHERE p.gebiet = 'Deutschland' AND p.versuch = 'Erstprüfung' AND p.jahr = 2025
    GROUP BY g.fahrzeuggruppe, p.art
)
SELECT d.fahrzeuggruppe, d.art,
       w.pruefungen                                              AS unsere_pruefungen,
       round(100.0 * w.durchgefallen / w.pruefungen, 1)          AS unsere_quote,
       round(100.0 * d.durchgefallen / d.pruefungen, 1)          AS deutschland_quote,
       round(100.0 * w.durchgefallen / w.pruefungen
             - 100.0 * d.durchgefallen / d.pruefungen, 1)        AS differenz
FROM deutschland d
JOIN wir w USING (fahrzeuggruppe, art)
ORDER BY d.art DESC, d.fahrzeuggruppe;
```

| Gruppe | Prüfung | Unsere Erstprüfungen 2025 | Unsere Durchfallquote in % | Deutschland in % | Differenz in Prozentpunkten |
|---|---|---|---|---|---|
| Pkw | Theorie | 100 | 38,0 | 37,0 | +1,0 |
| Zweirad | Theorie | 25 | 48,0 | 26,3 | +21,7 |
| Pkw | Praxis | 84 | 32,1 | 34,7 | −2,6 |
| Pkw mit Anhänger | Praxis | 8 | 37,5 | 12,0 | +25,5 |
| Zweirad | Praxis | 25 | 44,0 | 11,4 | +32,6 |

**Interpretation:** Beim Pkw liegen wir sehr nah am Bundesschnitt. Beim Zweirad und beim Anhänger fallen viel mehr Schüler durch. Eine echte Fahrschule müsste ihre Zweiradausbildung dringend überprüfen. Bei uns kennen wir die Ursache: Das Musterdaten-Skript nimmt für alle Klassen dieselbe Bestehensquote an. Der Abgleich mit einer echten Quelle zeigt hier also eine Schwäche unserer Musterdaten und nicht der Ausbildung. Beim Anhänger sind acht Prüfungen ohnehin zu wenig für eine Aussage.

### Abfrage 6: Wann ist die Fahrschule ausgelastet und wann ist noch Platz?

```sql
SELECT CASE EXTRACT(ISODOW FROM f.beginn)
           WHEN 1 THEN 'Montag'     WHEN 2 THEN 'Dienstag' WHEN 3 THEN 'Mittwoch'
           WHEN 4 THEN 'Donnerstag' WHEN 5 THEN 'Freitag'  WHEN 6 THEN 'Samstag'
           ELSE 'Sonntag' END                                                                        AS wochentag,
       sum(f.dauer_min) / 45                                                                         AS einheiten,
       COALESCE(sum(f.dauer_min) FILTER (WHERE f.beginn::time <  '10:00'), 0) / 45                    AS bis_10_uhr,
       COALESCE(sum(f.dauer_min) FILTER (WHERE f.beginn::time >= '10:00' AND f.beginn::time < '13:00'), 0) / 45 AS von_10_bis_13,
       COALESCE(sum(f.dauer_min) FILTER (WHERE f.beginn::time >= '13:00' AND f.beginn::time < '16:00'), 0) / 45 AS von_13_bis_16,
       COALESCE(sum(f.dauer_min) FILTER (WHERE f.beginn::time >= '16:00' AND f.beginn::time < '19:00'), 0) / 45 AS von_16_bis_19,
       COALESCE(sum(f.dauer_min) FILTER (WHERE f.beginn::time >= '19:00'), 0) / 45                    AS ab_19_uhr,
       COALESCE(sum(f.dauer_min) FILTER (WHERE f.stundenart = 'Prüfungsfahrt'), 0) / 45               AS davon_pruefungen
FROM fahrschule.v_einsatz f
WHERE f.status = 'durchgeführt'
GROUP BY EXTRACT(ISODOW FROM f.beginn)
ORDER BY EXTRACT(ISODOW FROM f.beginn);
```

| Wochentag | Einheiten | bis 10 Uhr | 10 bis 13 | 13 bis 16 | 16 bis 19 | ab 19 Uhr | davon Prüfungen |
|---|---|---|---|---|---|---|---|
| Montag | 1.520 | 189 | 249 | 459 | 404 | 219 | 156 |
| Dienstag | 1.512 | 163 | 224 | 454 | 435 | 236 | 84 |
| Mittwoch | 1.457 | 174 | 214 | 436 | 407 | 226 | 90 |
| Donnerstag | 1.429 | 158 | 217 | 403 | 438 | 213 | 64 |
| Freitag | 1.567 | 181 | 245 | 437 | 438 | 266 | 88 |
| Samstag | 1.012 | 270 | 397 | 279 | 14 | 52 | 96 |

**Interpretation:** Etwas mehr als die Hälfte aller Einheiten (4.311 von 8.497, 51 %) liegt montags bis freitags zwischen 13 und 19 Uhr. Dann haben Schüler und Berufstätige Zeit. An den Vormittagen ist unter der Woche noch viel Platz. Die Fahrschule könnte dort gezielt Termine anbieten, zum Beispiel für Schüler mit Schichtarbeit oder in den Ferien. Die Wochentage selbst unterscheiden sich kaum, nur der Samstag ist kürzer und liegt vor allem am Vormittag.

Die Verteilung über Woche und Tag geben wir im Musterdaten-Skript vor. Ein echter Befund wäre sie erst mit echten Daten.

Gezählt sind durchgeführte Fahrstunden (7.919 Einheiten) und alle 289 Praxisprüfungen. Eine Praxisprüfung zählt als Prüfungsfahrt mit zwei Einheiten, zusammen sind das 578. Der Theorieunterricht bindet ebenfalls Fahrlehrer, steckt hier aber nicht drin.

### Abfrage 7: Wie viele Fahrstunden fallen aus und was kostet uns das?

```sql
SELECT CASE WHEN GROUPING(date_trunc('quarter', f.beginn)) = 1 THEN 'gesamt'
            ELSE to_char(date_trunc('quarter', f.beginn), 'YYYY "Q"Q') END                 AS quartal,
       count(*)                                                                            AS geplant,
       count(*) FILTER (WHERE f.status = 'abgesagt')                                       AS abgesagt,
       round(100.0 * count(*) FILTER (WHERE f.status = 'abgesagt') / count(*), 1)          AS abgesagt_prozent,
       count(*) FILTER (WHERE f.status = 'nicht erschienen')                               AS nicht_erschienen,
       round(100.0 * count(*) FILTER (WHERE f.status = 'nicht erschienen') / count(*), 1)  AS nicht_erschienen_prozent,
       round(sum(fahrschule.preis_am(a.klasse_id, 'Fahrstunde', f.stundenart_id, f.beginn::date)
                 * f.dauer_min / 45) FILTER (WHERE f.status = 'abgesagt'), 2)              AS entgangen_euro
FROM fahrschule.fahrstunde f
JOIN fahrschule.ausbildung a ON a.ausbildung_id = f.ausbildung_id
GROUP BY ROLLUP (date_trunc('quarter', f.beginn))
ORDER BY date_trunc('quarter', f.beginn) NULLS LAST;
```

| Quartal | Geplant | Abgesagt | in % | Nicht erschienen | in % | Entgangen in € |
|---|---|---|---|---|---|---|
| 2024 Q3 | 315 | 16 | 5,1 | 4 | 1,3 | 1.475,00 |
| 2024 Q4 | 842 | 56 | 6,7 | 18 | 2,1 | 5.230,00 |
| 2025 Q1 | 895 | 100 | 11,2 | 32 | 3,6 | 9.235,00 |
| 2025 Q2 | 943 | 44 | 4,7 | 35 | 3,7 | 3.545,00 |
| 2025 Q3 | 1.260 | 68 | 5,4 | 29 | 2,3 | 6.305,00 |
| 2025 Q4 | 1.032 | 76 | 7,4 | 28 | 2,7 | 6.640,00 |
| 2026 Q1 | 844 | 78 | 9,2 | 23 | 2,7 | 7.638,75 |
| 2026 Q2 | 922 | 58 | 6,3 | 21 | 2,3 | 5.019,00 |
| **gesamt** | **7.053** | **496** | **7,0** | **190** | **2,7** | **45.087,75** |

**Interpretation:** Jede vierzehnte Stunde wird abgesagt. In beiden Wintern ist der Anteil im ersten Quartal am höchsten. Diesen Winterzuschlag haben wir im Musterdaten-Skript eingebaut. Anfang 2025 kommt eine Glatteiswoche dazu: Vom 27.01. bis zum 02.02.2025 wurden 43 von 64 Stunden abgesagt. Gegen Wetter hilft keine Stornoregel, gegen kurzfristige Absagen schon.

Die 45.088 € sind eine Obergrenze. Manche abgesagte Stunde wird später nachgeholt oder der Termin geht an einen anderen Schüler. Das können wir nicht erkennen, weil wir keinen Grund und keinen Zeitpunkt der Absage speichern. Wer nicht erscheint, zahlt trotzdem. Diese Stunden zählen deshalb nicht als entgangen.

### Abfrage 8: Was kostet ein Führerschein bei uns im Schnitt bis zur bestandenen Prüfung?

```sql
SELECT k.kuerzel                          AS klasse,
       count(*)                           AS abgeschlossen,
       round(avg(ko.forderung), 2)        AS kosten_schnitt,
       min(ko.forderung)::numeric(10,2)   AS kosten_min,
       max(ko.forderung)::numeric(10,2)   AS kosten_max,
       round(avg(s.einheiten_gesamt), 1)  AS einheiten_schnitt
FROM fahrschule.ausbildungsstand_am('2026-07-01') s
JOIN fahrschule.v_kontostand ko     ON ko.ausbildung_id = s.ausbildung_id
JOIN fahrschule.ausbildung a        ON a.ausbildung_id = s.ausbildung_id
JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
WHERE s.phase = 'abgeschlossen'
GROUP BY k.kuerzel
ORDER BY kosten_schnitt DESC;
```

| Klasse | Abgeschlossen | Kosten im Schnitt in € | Minimum in € | Maximum in € | Einheiten im Schnitt |
|---|---|---|---|---|---|
| B197 | 56 | 4.351,67 | 2.997,41 | 7.060,23 | 43,8 |
| A80 | 5 | 4.124,64 | 2.815,41 | 5.521,07 | 33,8 |
| B | 59 | 4.015,30 | 2.270,41 | 6.916,07 | 39,9 |
| A2 | 11 | 3.995,32 | 2.601,91 | 5.565,23 | 31,8 |
| A1 | 6 | 3.909,10 | 2.859,16 | 5.282,15 | 32,3 |
| B78 | 11 | 3.653,01 | 2.415,41 | 5.820,74 | 34,7 |
| A | 6 | 3.337,87 | 2.880,16 | 3.815,49 | 27,3 |
| BE | 13 | 2.150,94 | 1.370,33 | 4.041,32 | 14,2 |
| A-Aufstieg | 9 | 2.132,90 | 1.180,33 | 3.280,99 | 15,7 |
| A2-Aufstieg | 7 | 1.840,04 | 1.106,83 | 3.070,66 | 13,6 |
| AM | 12 | 1.576,75 | 1.184,41 | 2.165,74 | 10,8 |

**Interpretation:** Ein Pkw-Führerschein kostet bei uns im Schnitt rund 4.000 € (B) bis 4.350 € (B197). B197 ist teurer und braucht im Schnitt vier Einheiten mehr. Zum Weg über B197 gehören zehn Pflichteinheiten auf dem Schaltwagen. Der Durchschnitt allein wäre in der Beratung aber irreführend: Bei B liegen zwischen dem günstigsten und dem teuersten Fall über 4.600 €. Ehrlicher ist es, eine Spanne zu nennen.

Der Betrag enthält Grundbetrag, Fahrstunden, Vorstellung zur Prüfung und Prüfgebühren aller Versuche, jeweils zum Preis am Tag der Leistung. Kosten für Sehtest, Erste-Hilfe-Kurs und Antrag fehlen, weil sie nicht an die Fahrschule gehen.

### Abfrage 9: Wie viel Geld ist noch offen und bei wem müssen wir nachhaken?

```sql
SELECT s.phase,
       count(*)                                                       AS ausbildungen,
       count(*) FILTER (WHERE ko.offen > 0)                           AS mit_offenem_betrag,
       sum(ko.offen) FILTER (WHERE ko.offen > 0)::numeric(10,2)       AS offen_euro,
       round(avg(ko.offen) FILTER (WHERE ko.offen > 0), 2)            AS offen_schnitt,
       count(*) FILTER (WHERE ko.offen > 1000)                        AS ueber_1000_euro
FROM fahrschule.ausbildungsstand_am('2026-07-01') s
JOIN fahrschule.v_kontostand ko ON ko.ausbildung_id = s.ausbildung_id
GROUP BY s.phase
ORDER BY offen_euro DESC NULLS LAST;
```

| Phase | Ausbildungen | Mit offenem Betrag | Offen in € | Offen im Schnitt in € | Über 1.000 € |
|---|---|---|---|---|---|
| abgeschlossen | 195 | 15 | 27.778,67 | 1.851,91 | 8 |
| Grundausbildung | 20 | 20 | 20.442,07 | 1.022,10 | 6 |
| praktische Ausbildung | 19 | 19 | 15.882,14 | 835,90 | 6 |
| abgebrochen | 18 | 3 | 4.086,72 | 1.362,24 | 2 |

**Interpretation:** Insgesamt sind 68.189,60 € offen. Bei laufenden Ausbildungen ist das normal, weil wir monatlich abrechnen. Kritisch sind die 18 Ausbildungen, die abgeschlossen oder abgebrochen sind: Dort stehen zusammen 31.865,39 € aus, fast die Hälfte. Diese Schüler kommen nicht mehr in die Fahrschule und haben ihren Führerschein zum Teil schon. Die Fahrschule sollte zuerst dort nachhaken und künftig vor der Praxisprüfung prüfen, ob das Konto ausgeglichen ist.

Die einzelnen Schuldner liefert `SELECT * FROM fahrschule.v_kontostand WHERE offen > 0 ORDER BY offen DESC;`.

### Abfrage 10: Welche Fahrzeuge sind viel im Einsatz und welche stehen meistens?

Ein Fahrzeug kann in einer Fahrstunde oder Praxisprüfung drei Rollen haben: Der Schüler fährt es, es hängt als Anhänger dran oder der Fahrlehrer fährt damit hinter dem Motorrad her. Die Abfrage zählt alle drei.

```sql
WITH einsatz AS (
    SELECT e.fahrzeug_id, e.rolle, f.dauer_min
    FROM fahrschule.v_einsatz f
    CROSS JOIN LATERAL (VALUES (f.fahrzeug_id,        'Schüler'),
                               (f.anhaenger_id,       'Schüler'),
                               (f.begleitfahrzeug_id, 'Begleitung')) AS e(fahrzeug_id, rolle)
    WHERE f.status = 'durchgeführt' AND e.fahrzeug_id IS NOT NULL
),
zeitraum AS (
    SELECT fahrzeug_id,
           (LEAST(COALESCE(in_betrieb_bis, DATE '2026-06-30'), DATE '2026-06-30')
            - GREATEST(in_betrieb_ab, DATE '2024-07-01') + 1) / 30.44 AS monate
    FROM fahrschule.fahrzeug
)
SELECT fz.kennzeichen, fz.fahrzeugart, fz.getriebe,
       round(z.monate, 1)                                                            AS monate,
       COALESCE(sum(e.dauer_min) FILTER (WHERE e.rolle = 'Schüler'), 0) / 45         AS einheiten_schueler,
       COALESCE(sum(e.dauer_min) FILTER (WHERE e.rolle = 'Begleitung'), 0) / 45      AS einheiten_begleitung,
       round(COALESCE(sum(e.dauer_min), 0) / 45.0 / z.monate, 1)                     AS einheiten_je_monat
FROM fahrschule.fahrzeug fz
JOIN zeitraum z     ON z.fahrzeug_id = fz.fahrzeug_id
LEFT JOIN einsatz e ON e.fahrzeug_id = fz.fahrzeug_id
GROUP BY fz.fahrzeug_id, fz.kennzeichen, fz.fahrzeugart, fz.getriebe, z.monate
ORDER BY einheiten_je_monat DESC;
```

| Kennzeichen | Art | Getriebe | Monate | Einheiten mit Schüler | Einheiten als Begleitung | Einheiten je Monat |
|---|---|---|---|---|---|---|
| CL-FS 205 | Pkw | Automatik | 24,0 | 2.486 | 133 | 109,2 |
| CL-FS 101 | Pkw | Schaltgetriebe | 8,7 | 888 | 38 | 106,0 |
| CL-FS 102 | Pkw | Schaltgetriebe | 24,0 | 2.219 | 147 | 98,7 |
| CL-FS 206 | Pkw | Automatik | 24,0 | 555 | 194 | 31,2 |
| CL-FS 103 | Pkw | Schaltgetriebe | 24,0 | 523 | 165 | 28,7 |
| CL-FS 514 | Motorrad | Schaltgetriebe | 24,0 | 595 | 0 | 24,8 |
| CL-FS 412 | Motorrad | Schaltgetriebe | 24,0 | 539 | 0 | 22,5 |
| CL-FS 104 | Pkw | Schaltgetriebe | 24,0 | 105 | 184 | 12,1 |
| CL-FS 617 | Leichtkraftrad | Schaltgetriebe | 24,0 | 269 | 0 | 11,2 |
| CL-FS 207 | Pkw | Automatik | 24,0 | 85 | 174 | 10,8 |
| CL-FS 311 | Anhänger | – | 24,0 | 235 | 0 | 9,8 |
| CL-FS 119 | Pkw | Schaltgetriebe | 15,0 | 10 | 115 | 8,3 |
| CL-FS 208 | Pkw | Automatik | 24,0 | 5 | 188 | 8,0 |
| CL-FS 718 | Kleinkraftrad | Automatik | 24,0 | 181 | 0 | 7,5 |
| CL-FS 210 | Pkw | Automatik | 24,0 | 0 | 149 | 6,2 |
| CL-FS 209 | Pkw | Automatik | 24,0 | 0 | 134 | 5,6 |
| CL-FS 515 | Motorrad | Schaltgetriebe | 24,0 | 25 | 0 | 1,0 |
| CL-FS 413 | Motorrad | Schaltgetriebe | 24,0 | 12 | 0 | 0,5 |
| CL-FS 516 | Motorrad | Schaltgetriebe | 24,0 | 0 | 0 | 0,0 |

**Interpretation:** Der Fuhrpark ist zu groß. Drei von fünf Motorrädern stehen fast nur herum, CL-FS 516 wurde in zwei Jahren kein einziges Mal gefahren. Zwei Automatik-Pkw (209 und 210) dienen nur als Begleitfahrzeug. Die Fahrschule könnte Fahrzeuge verkaufen und Versicherung und Wartung sparen.

Wie ungleich die Stunden verteilt sind, liegt allerdings an unseren Musterdaten: Das Skript geht die passenden Fahrzeuge immer in derselben Reihenfolge durch und nimmt das erste freie. Deshalb fährt CL-FS 205 mit Schülern 2.486 Einheiten und CL-FS 210 keine einzige. In Wirklichkeit fährt jeder Fahrlehrer meist sein eigenes Auto. Wie viele Fahrzeuge **gleichzeitig** gebraucht werden, müsste man vor einem Verkauf extra prüfen.

## 7.3 Wie wir die Ergebnisse geprüft haben

Alle Abfragen liefen auf einer lokalen Kopie der Datenbank. Die Musterdaten sind dieselben wie in Supabase. Die Abfragen 6 und 10 nutzen die Sicht `v_einsatz`. Sie ist seit dem 31.12.2026 auch in Supabase und liefert dort dieselben Zeilen (Prüfsumme verglichen). Die wichtigsten Zahlen haben wir auf einem zweiten Weg nachgerechnet: ohne SQL-Auswertung, mit einem kleinen JavaScript-Programm, das nur die Rohzeilen der Tabellen liest.

| Abfrage | Was nachgerechnet wurde | Ergebnis |
|---|---|---|
| 1 | Abgeschlossene (195) und abgebrochene (18) Ausbildungen, Summe der vier Halbjahre | gleich |
| 3 | Zahl der Ausbildungen und Einheiten im Schnitt, alle 12 Fahrlehrer | gleich |
| 4 | Erstversuche und bestandene Erstversuche, alle 12 Fahrlehrer | gleich |
| 6 | Summe aller Einheiten (7.919 aus Fahrstunden und 578 aus Praxisprüfungen) | gleich |
| 7 | Entgangener Betrag (45.087,75 €) | gleich |
| 8 | Kosten im Schnitt für B, B197 und BE | gleich |
| 9 | Offener Betrag gesamt, abgeschlossen und abgebrochen | gleich |
| 10 | Einheiten mit Schüler, alle Fahrzeuge | gleich |

**Weiter:** [Schritt 8: Auswertung (BINT)](../bi/)
