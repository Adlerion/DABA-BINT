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
| 31.12.2024 | 0 | 75 | 17 | 4 | **54** | 32 | 22 |
| 30.06.2025 | 54 | 54 | 56 | 2 | **50** | 30 | 20 |
| 31.12.2025 | 50 | 70 | 57 | 7 | **56** | 33 | 23 |
| 30.06.2026 | 56 | 55 | 64 | 7 | **40** | 21 | 19 |

**Interpretation:** Der Bestand schwankt zwischen 50 und 56 laufenden Ausbildungen und fällt im letzten Halbjahr auf 40. Dort standen 55 neuen Ausbildungen 71 beendete gegenüber. Eine echte Fahrschule müsste sich um neue Anmeldungen kümmern, sonst fehlen bald Fahrstunden und Einnahmen. Bei uns liegt der Rückgang zumindest teilweise am Skript, denn die Simulation startet in den letzten 45 Tagen keine neuen Ausbildungen mehr. Die letzte beginnt am 13.05.2026.

**Grenze der Musterdaten:** Die Simulation beginnt am 01.07.2024 mit null Schülern. Eine Fahrschule, deren Fahrlehrer zum Teil seit 2000 dabei sind, hätte an diesem Tag schon laufende Ausbildungen. Die ersten Monate sind deshalb zu leer: Am 01.08.2024 laufen 19 Ausbildungen, am 01.12.2024 sind es 54. Das betrifft auch die ersten Quartale in Abfrage 7. Vergleiche über die Zeit sind erst ab Anfang 2025 sinnvoll.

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
| 19 | Andy Dietz | B197 | Ziegert | 38 | 2 | 16.06.2026 |
| 144 | Helen Walter | B197 | Hauffer | 37 | 1 | 22.06.2026 |
| 154 | Dietmar Bauer | B197 | Schinke | 33 | 2 | 16.06.2026 |
| 251 | Malte Schomber | A2 | Rogge | 32 | 0 | 26.06.2026 |
| 114 | Christiane Kreusel | A-Aufstieg | Wagenknecht | 14 | 0 | 18.06.2026 |
| 253 | Luciano Ladeck | BE | Hauffer | 9 | 0 | 28.03.2026 |

**Interpretation:** Sechs Schüler erfüllen alles, was die Regeln verlangen. Drei von ihnen sind schon durchgefallen und brauchen einen neuen Termin. Die drei anderen waren noch nie in der Praxisprüfung. Bei Malte Schomber fällt auf, dass er mit 32 Einheiten schon über dem Durchschnitt der Klasse A2 liegt (23,2, siehe Abfrage 8). Luciano Ladeck hatte seine letzte Fahrstunde am 28.03.2026, also drei Monate vor dem Stichtag. Hier sollte die Fahrschule nachfragen, ob die Ausbildung noch läuft.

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
| 9 | Wagenknecht | 4 | 49,8 | 49,5 | 5,0 |
| 2 | Peukert | 5 | 49,2 | 52,0 | 10,2 |
| 6 | Röhricht | 10 | 46,4 | 42,0 | 13,6 |
| 5 | Schinke | 8 | 42,9 | 38,0 | 7,3 |
| 10 | Wilmsen | 7 | 42,1 | 41,0 | 10,2 |
| 4 | Hauffer | 20 | 41,8 | 42,5 | 8,7 |
| 11 | Weitzel | 14 | 41,8 | 40,0 | 10,6 |
| 12 | Schaaf | 7 | 39,1 | 37,0 | 9,1 |
| 3 | Dobes | 8 | 37,9 | 35,5 | 6,3 |
| 7 | Ziegert | 15 | 37,1 | 33,0 | 5,9 |
| 8 | Rogge | 15 | 36,9 | 39,0 | 9,0 |
| 1 | Juncken | 13 | 35,0 | 33,0 | 9,7 |

**Interpretation:** Wagenknecht braucht mit 49,8 Einheiten die meisten, dicht dahinter liegt Peukert mit 49,2. Hinter beiden Werten stehen aber nur vier und fünf bestandene Ausbildungen. Unter den Fahrlehrern mit mindestens zehn bestandenen Ausbildungen liegt Röhricht mit 46,4 vorn. Am wenigsten braucht Juncken mit 35,0. Der Durchschnitt aller 126 Ausbildungen ist 40,6.

Das heißt nicht, dass Wagenknecht schlecht unterrichtet. Vier Dinge sind zu beachten:

- **Kleine Gruppen:** Die Einheiten streuen innerhalb eines Fahrlehrers stark. Bei Röhricht beträgt die Standardabweichung 16,9 Einheiten. Unterschiede von zwei oder drei Einheiten sagen deshalb nichts aus.
- **Andere Schüler:** Die Schüler von Röhricht, Wilmsen und Schaaf sind zu Beginn im Schnitt über 25 Jahre alt, die von Weitzel 18. Im Musterdaten-Skript brauchen Ältere mehr Stunden.
- **Erfahrung:** Wagenknecht ist erst seit dem 17.10.2024 dabei.
- **Vertretung:** Je nach Fahrlehrer kamen 5 bis 14 % der Einheiten von einer Vertretung. Wir rechnen sie trotzdem dem Stammfahrlehrer zu.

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
| 10 | Wilmsen | 7 | 6 | 85,7 |
| 8 | Rogge | 16 | 13 | 81,3 |
| 2 | Peukert | 5 | 4 | 80,0 |
| 3 | Dobes | 9 | 7 | 77,8 |
| 1 | Juncken | 13 | 10 | 76,9 |
| 4 | Hauffer | 21 | 14 | 66,7 |
| 11 | Weitzel | 15 | 10 | 66,7 |
| 6 | Röhricht | 10 | 5 | 50,0 |
| 5 | Schinke | 10 | 5 | 50,0 |
| 12 | Schaaf | 7 | 3 | 42,9 |
| 9 | Wagenknecht | 5 | 2 | 40,0 |
| 7 | Ziegert | 16 | 6 | 37,5 |

**Interpretation:** Insgesamt bestehen 85 von 134 Schülern im ersten Versuch, das sind 63,4 %. Interessant wird es zusammen mit Abfrage 3:

- **Ziegert** hat die niedrigste Quote. Seine Schüler haben vor dem ersten Versuch im Schnitt nur 33,9 Einheiten gefahren, so wenige wie bei keinem anderen (Durchschnitt 38,9). Das passt zum Muster „schickt früh zur Prüfung“, das im Musterdaten-Skript für diesen Fahrlehrer eingebaut ist.
- **Juncken** und **Rogge** kommen mit wenigen Einheiten aus (35,0 und 36,9). Trotzdem bestehen drei von vier Schülern oder mehr sofort. Hier könnte die Fahrschule nachfragen, was anders läuft.
- **Peukert** lässt am meisten üben, 48,6 Einheiten vor dem ersten Versuch. Vier von fünf Schülern bestehen sofort. Auch dieses Muster („sehr gründlich“) ist eingebaut.

Wenige Stunden sind also allein kein gutes Zeichen. Auch hier sind die Gruppen klein: Bei Peukert und Wagenknecht stehen nur fünf Prüfungen hinter der Quote.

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
| Pkw | Theorie | 84 | 33,3 | 37,0 | −3,6 |
| Zweirad | Theorie | 23 | 26,1 | 26,3 | −0,3 |
| Pkw | Praxis | 74 | 44,6 | 34,7 | +9,9 |
| Pkw mit Anhänger | Praxis | 10 | 10,0 | 12,0 | −2,0 |
| Zweirad | Praxis | 33 | 9,1 | 11,4 | −2,3 |

**Interpretation:** In vier von fünf Gruppen liegen wir höchstens 4 Prozentpunkte neben dem Bundesschnitt. Das ist kein Verdienst unserer Fahrschule: Die Bestehenschancen im Musterdaten-Skript kommen seit dem 31.12.2026 je Klasse und Versuch aus derselben KBA-Statistik. Der Vergleich prüft hier also vor allem, ob das Skript richtig arbeitet.

Auffällig ist nur die Pkw-Praxis. Dort sind 33 von 74 Schülern durchgefallen, nach dem Bundesschnitt wären etwa 26 zu erwarten. Bei so wenigen Prüfungen kann das Zufall sein. Eine echte Fahrschule sollte die Quote trotzdem beobachten.

**Was wir hier gelernt haben:** Im ersten Lauf der Musterdaten fielen beim Zweirad 32,6 und beim Anhänger 25,5 Prozentpunkte mehr durch als in Deutschland. Diese Abfrage hat uns gezeigt, dass das Skript für alle Klassen dieselbe Bestehensquote annahm. Das haben wir danach behoben (siehe [Schritt 6](06_daten.md), Abschnitt 6.4).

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
| Montag | 1.558 | 189 | 221 | 473 | 437 | 238 | 134 |
| Dienstag | 1.515 | 163 | 210 | 477 | 410 | 255 | 98 |
| Mittwoch | 1.428 | 155 | 240 | 434 | 380 | 219 | 74 |
| Donnerstag | 1.427 | 164 | 229 | 426 | 401 | 207 | 76 |
| Freitag | 1.561 | 164 | 228 | 439 | 487 | 243 | 104 |
| Samstag | 1.064 | 267 | 460 | 263 | 22 | 52 | 72 |

**Interpretation:** Etwas mehr als die Hälfte aller Einheiten (4.364 von 8.553, 51 %) liegt montags bis freitags zwischen 13 und 19 Uhr. Dann haben Schüler und Berufstätige Zeit. An den Vormittagen ist unter der Woche noch viel Platz. Die Fahrschule könnte dort gezielt Termine anbieten, zum Beispiel für Schüler mit Schichtarbeit oder in den Ferien. Die Wochentage selbst unterscheiden sich kaum, nur der Samstag ist kürzer und liegt vor allem am Vormittag.

Die Verteilung über Woche und Tag geben wir im Musterdaten-Skript vor. Ein echter Befund wäre sie erst mit echten Daten.

Gezählt sind durchgeführte Fahrstunden (7.995 Einheiten) und alle 279 Praxisprüfungen. Eine Praxisprüfung zählt als Prüfungsfahrt mit zwei Einheiten, zusammen sind das 558. Der Theorieunterricht bindet ebenfalls Fahrlehrer, steckt hier aber nicht drin.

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
| 2024 Q3 | 454 | 30 | 6,6 | 15 | 3,3 | 2.525,00 |
| 2024 Q4 | 951 | 50 | 5,3 | 36 | 3,8 | 5.010,00 |
| 2025 Q1 | 805 | 91 | 11,3 | 29 | 3,6 | 8.055,00 |
| 2025 Q2 | 755 | 36 | 4,8 | 21 | 2,8 | 3.095,00 |
| 2025 Q3 | 1.012 | 42 | 4,2 | 27 | 2,7 | 3.800,00 |
| 2025 Q4 | 1.203 | 87 | 7,2 | 43 | 3,6 | 7.390,00 |
| 2026 Q1 | 1.021 | 67 | 6,6 | 25 | 2,4 | 5.985,00 |
| 2026 Q2 | 939 | 37 | 3,9 | 31 | 3,3 | 3.045,00 |
| **gesamt** | **7.140** | **440** | **6,2** | **227** | **3,2** | **38.905,00** |

**Interpretation:** Jede sechzehnte Stunde wird abgesagt. Am höchsten ist der Anteil Anfang 2025 mit 11,3 %. Dort kommen zwei Dinge zusammen: der Winterzuschlag, den wir im Musterdaten-Skript eingebaut haben, und eine Glatteiswoche. Vom 06.01. bis zum 12.01.2025 wurden 45 von 83 Stunden abgesagt. Gegen Wetter hilft keine Stornoregel, gegen kurzfristige Absagen schon.

Die 38.905 € sind eine Obergrenze. Manche abgesagte Stunde wird später nachgeholt oder der Termin geht an einen anderen Schüler. Das können wir nicht erkennen, weil wir keinen Grund und keinen Zeitpunkt der Absage speichern. Wer nicht erscheint, zahlt trotzdem. Diese Stunden zählen deshalb nicht als entgangen.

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
| B197 | 53 | 4.387,09 | 2.915,41 | 7.582,48 | 43,9 |
| B | 59 | 4.032,61 | 2.530,41 | 6.106,23 | 38,7 |
| A80 | 6 | 3.806,47 | 3.005,41 | 4.830,41 | 32,8 |
| A | 5 | 3.687,28 | 3.156,16 | 4.870,49 | 31,0 |
| B78 | 14 | 3.628,50 | 2.530,41 | 5.230,49 | 35,4 |
| A1 | 11 | 3.048,91 | 2.575,41 | 4.130,41 | 25,0 |
| A2 | 11 | 2.890,68 | 2.290,49 | 3.872,41 | 23,2 |
| A-Aufstieg | 6 | 2.071,66 | 1.820,33 | 2.860,33 | 18,0 |
| BE | 12 | 1.783,77 | 1.370,33 | 2.545,66 | 12,2 |
| A2-Aufstieg | 7 | 1.718,08 | 1.106,83 | 2.410,33 | 13,9 |
| AM | 10 | 1.603,17 | 1.015,41 | 2.171,90 | 10,9 |

**Interpretation:** Ein Pkw-Führerschein kostet bei uns im Schnitt rund 4.050 € (B) bis 4.400 € (B197). B197 ist teurer und braucht im Schnitt fünf Einheiten mehr. Zum Weg über B197 gehören zehn Pflichteinheiten auf dem Schaltwagen. Der Durchschnitt allein wäre in der Beratung aber irreführend: Bei B liegen zwischen dem günstigsten und dem teuersten Fall fast 3.600 €, bei B197 sogar über 4.600 €. Ehrlicher ist es, eine Spanne zu nennen.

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
| abgeschlossen | 194 | 22 | 35.852,49 | 1.629,66 | 12 |
| Grundausbildung | 21 | 20 | 14.830,65 | 741,53 | 3 |
| praktische Ausbildung | 19 | 18 | 10.371,56 | 576,20 | 1 |
| abgebrochen | 20 | 2 | 7.884,81 | 3.942,41 | 2 |

**Interpretation:** Insgesamt sind 68.939,51 € offen. Bei laufenden Ausbildungen ist das normal, weil wir monatlich abrechnen. Kritisch sind die 24 Ausbildungen, die abgeschlossen oder abgebrochen sind: Dort stehen zusammen 43.737,30 € aus, fast zwei Drittel. Diese Schüler kommen nicht mehr in die Fahrschule und haben ihren Führerschein zum Teil schon. Die Fahrschule sollte zuerst dort nachhaken und künftig vor der Praxisprüfung prüfen, ob das Konto ausgeglichen ist.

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
| SHL-FS 101 | Pkw | Schaltgetriebe | 24,0 | 3.086 | 108 | 133,2 |
| SHL-FS 205 | Pkw | Automatik | 24,0 | 2.511 | 94 | 108,6 |
| SHL-FS 103 | Pkw | Schaltgetriebe | 24,0 | 738 | 163 | 37,6 |
| SHL-FS 206 | Pkw | Automatik | 24,0 | 513 | 127 | 26,7 |
| SHL-FS 514 | Motorrad | Schaltgetriebe | 24,0 | 540 | 0 | 22,5 |
| SHL-FS 412 | Motorrad | Schaltgetriebe | 24,0 | 450 | 0 | 18,8 |
| SHL-FS 617 | Leichtkraftrad | Schaltgetriebe | 24,0 | 299 | 0 | 12,5 |
| SHL-FS 104 | Pkw | Schaltgetriebe | 24,0 | 115 | 174 | 12,1 |
| SHL-FS 102 | Pkw | Schaltgetriebe | 3,2 | 15 | 20 | 10,9 |
| SHL-FS 207 | Pkw | Automatik | 24,0 | 86 | 156 | 10,1 |
| SHL-FS 208 | Pkw | Automatik | 24,0 | 17 | 180 | 8,2 |
| SHL-FS 311 | Anhänger | – | 24,0 | 181 | 0 | 7,5 |
| SHL-FS 119 | Pkw | Schaltgetriebe | 20,6 | 14 | 136 | 7,3 |
| SHL-FS 209 | Pkw | Automatik | 24,0 | 1 | 159 | 6,7 |
| SHL-FS 718 | Kleinkraftrad | Automatik | 24,0 | 147 | 0 | 6,1 |
| SHL-FS 210 | Pkw | Automatik | 24,0 | 0 | 140 | 5,8 |
| SHL-FS 515 | Motorrad | Schaltgetriebe | 24,0 | 13 | 0 | 0,5 |
| SHL-FS 413 | Motorrad | Schaltgetriebe | 24,0 | 8 | 0 | 0,3 |
| SHL-FS 516 | Motorrad | Schaltgetriebe | 24,0 | 0 | 0 | 0,0 |

**Interpretation:** Der Fuhrpark ist zu groß. Drei von fünf Motorrädern stehen fast nur herum, SHL-FS 516 wurde in zwei Jahren kein einziges Mal gefahren. Zwei Automatik-Pkw (209 und 210) dienen fast nur als Begleitfahrzeug. Die Fahrschule könnte Fahrzeuge verkaufen und Versicherung und Wartung sparen.

Wie ungleich die Stunden verteilt sind, liegt allerdings an unseren Musterdaten: Das Skript geht die passenden Fahrzeuge immer in derselben Reihenfolge durch und nimmt das erste freie. Deshalb fährt SHL-FS 205 mit Schülern 2.511 Einheiten und SHL-FS 210 keine einzige. In Wirklichkeit fährt jeder Fahrlehrer meist sein eigenes Auto. Wie viele Fahrzeuge **gleichzeitig** gebraucht werden, müsste man vor einem Verkauf extra prüfen.

## 7.3 Wie wir die Ergebnisse geprüft haben

Alle Abfragen liefen auf einer lokalen Kopie der Datenbank. Die Musterdaten sind dieselben wie in Supabase, dort am 31.12.2026 neu geladen (Prüfsumme über alle Tabellen verglichen). Die wichtigsten Zahlen haben wir auf einem zweiten Weg nachgerechnet: ohne SQL-Auswertung, mit einem kleinen JavaScript-Programm, das nur die Rohzeilen der Tabellen liest.

| Abfrage | Was nachgerechnet wurde | Ergebnis |
|---|---|---|
| 1 | Neue, abgeschlossene und abgebrochene Ausbildungen je Halbjahr | gleich |
| 3 | Zahl der Ausbildungen und Einheiten im Schnitt, alle 12 Fahrlehrer | gleich |
| 4 | Erstversuche und bestandene Erstversuche, alle 12 Fahrlehrer | gleich |
| 5 | Erstprüfungen und nicht bestandene Prüfungen 2025, alle fünf Gruppen | gleich |
| 6 | Einheiten je Wochentag (zusammen 8.553) und in der Kernzeit (4.364) | gleich |
| 7 | Entgangener Betrag (38.905,00 €) | gleich |
| 8 | Kosten im Schnitt für B, B197 und BE | gleich |
| 9 | Offener Betrag gesamt, abgeschlossen und abgebrochen | gleich |
| 10 | Einheiten mit Schüler und als Begleitung, alle Fahrzeuge | gleich |

**Weiter:** [Schritt 8: Kennzahlen (BINT)](08_kennzahlen.md)
