-- =====================================================================
-- Fahrschule · Zehn Abfragen zu fachlichen Fragen (DABA-Punkt 6)
-- Fragen, Ergebnisse und Interpretation stehen in docs/07_abfragen.md.
--
-- Das Skript liest nur und ändert nichts. Jede Abfrage läuft einzeln.
-- Stichtag ist überall das Ende der Musterdaten, der 30.06.2026. Die Ergebnisse
-- hängen deshalb nicht davon ab, an welchem Tag man die Abfragen ausführt.
-- '2026-07-01' heißt: alles vor diesem Tag, also einschließlich 30.06.2026.
-- Eine Einheit sind 45 Minuten, eine Doppelstunde zählt als zwei Einheiten.
-- =====================================================================


-- ---------------------------------------------------------------------
-- Abfrage 1 · Wie entwickelt sich die Zahl der laufenden Ausbildungen?
-- Bestandsrechnung je Halbjahr: laufend am Anfang + neu - abgeschlossen - abgebrochen = laufend am Ende.
-- Am Ende teilt sich der Bestand auf in Grundausbildung und praktische Ausbildung.
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 2 · Wer erfüllt alle Voraussetzungen für die Praxisprüfung und hat sie noch nicht bestanden?
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 3 · Welcher Fahrlehrer braucht im Schnitt die meisten Einheiten bis zur bestandenen Praxisprüfung?
-- Nur Pkw-Ausbildungen (B, B197, B78), damit gleiche Klassen verglichen werden.
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 4 · Bei welchem Fahrlehrer bestehen die meisten Schüler die Praxisprüfung im ersten Versuch?
-- Nur Pkw-Ausbildungen, wie in Abfrage 3.
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 5 · Fallen bei uns mehr Schüler im ersten Versuch durch als im Bundesschnitt?
-- Beide Quellen für das Jahr 2025, zusammengefasst zu drei Fahrzeuggruppen.
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 6 · Wann ist die Fahrschule ausgelastet und wann ist noch Platz?
-- Durchgeführte Einheiten je Wochentag und Tageszeit, zugeordnet nach dem Beginn der Stunde.
-- Praxisprüfungen zählen als Prüfungsfahrt mit zwei Einheiten mit, weil sie Fahrlehrer und Fahrzeug belegen.
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 7 · Wie viele Fahrstunden fallen aus und was kostet uns das?
-- Abgesagte Stunden berechnen wir nicht, bei Nichterscheinen zahlt der Schüler (siehe v_kontostand).
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 8 · Was kostet ein Führerschein bei uns im Schnitt bis zur bestandenen Prüfung?
-- Nur abgeschlossene Ausbildungen, einschließlich Prüfgebühren.
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 9 · Wie viel Geld ist noch offen und bei wem müssen wir nachhaken?
-- ---------------------------------------------------------------------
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


-- ---------------------------------------------------------------------
-- Abfrage 10 · Welche Fahrzeuge sind viel im Einsatz und welche stehen meistens?
-- Ein Fahrzeug zählt auch, wenn es als Anhänger oder als Begleitfahrzeug dabei ist. Praxisprüfungen zählen mit.
-- Gerechnet wird je Monat, in dem das Fahrzeug zwischen dem 01.07.2024 und dem 30.06.2026 in Betrieb war.
-- ---------------------------------------------------------------------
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
