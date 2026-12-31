-- =====================================================================
-- Fahrschule · Kennzahlen für BINT (Definitionen in docs/08_kennzahlen.md)
-- Alle Abfragen lesen nur und ändern nichts.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Kennzahl 1 und 3 · Durchfallquote Praxis und Theorie je Monat, Quartal, Halbjahr und Jahr
-- Nicht bestandene Prüfungen geteilt durch alle Prüfungen. Jeder Versuch zählt, wie beim KBA.
-- ---------------------------------------------------------------------
WITH p AS (
    SELECT v.art, v.bestanden, v.versuch_nr, z.ebene, z.beginn, z.zeitraum
    FROM fahrschule.v_pruefung_versuch v
    CROSS JOIN LATERAL (VALUES
        ('1 Jahr',     date_trunc('year', v.datum)::date,    to_char(v.datum, 'YYYY')),
        ('2 Halbjahr', make_date(extract(year FROM v.datum)::int, CASE WHEN extract(month FROM v.datum) <= 6 THEN 1 ELSE 7 END, 1),
                       to_char(v.datum, 'YYYY') || CASE WHEN extract(month FROM v.datum) <= 6 THEN ' H1' ELSE ' H2' END),
        ('3 Quartal',  date_trunc('quarter', v.datum)::date, to_char(v.datum, 'YYYY "Q"Q')),
        ('4 Monat',    date_trunc('month', v.datum)::date,   to_char(v.datum, 'YYYY-MM'))
    ) AS z (ebene, beginn, zeitraum)
)
SELECT ebene, zeitraum,
       count(*) FILTER (WHERE art = 'Praxis')                                                         AS praxis_pruefungen,
       round(100.0 * count(*) FILTER (WHERE art = 'Praxis' AND NOT bestanden)
             / nullif(count(*) FILTER (WHERE art = 'Praxis'), 0), 1)                                  AS praxis_durchfall_prozent,
       round(100.0 * count(*) FILTER (WHERE art = 'Praxis' AND versuch_nr = 1 AND NOT bestanden)
             / nullif(count(*) FILTER (WHERE art = 'Praxis' AND versuch_nr = 1), 0), 1)               AS praxis_erster_versuch,
       count(*) FILTER (WHERE art = 'Theorie')                                                        AS theorie_pruefungen,
       round(100.0 * count(*) FILTER (WHERE art = 'Theorie' AND NOT bestanden)
             / nullif(count(*) FILTER (WHERE art = 'Theorie'), 0), 1)                                 AS theorie_durchfall_prozent,
       round(100.0 * count(*) FILTER (WHERE art = 'Theorie' AND versuch_nr = 1 AND NOT bestanden)
             / nullif(count(*) FILTER (WHERE art = 'Theorie' AND versuch_nr = 1), 0), 1)              AS theorie_erster_versuch
FROM p
GROUP BY ebene, beginn, zeitraum
ORDER BY ebene, beginn;


-- ---------------------------------------------------------------------
-- Kennzahl 2 · Neuanmeldungen je Monat, Quartal, Halbjahr und Jahr
-- Gezählt wird jede begonnene Ausbildung. Wer später eine zweite Klasse macht, zählt noch einmal.
-- ---------------------------------------------------------------------
SELECT z.ebene, z.zeitraum, count(*) AS neuanmeldungen
FROM fahrschule.ausbildung a
CROSS JOIN LATERAL (VALUES
    ('1 Jahr',     date_trunc('year', a.beginn_am)::date,    to_char(a.beginn_am, 'YYYY')),
    ('2 Halbjahr', make_date(extract(year FROM a.beginn_am)::int, CASE WHEN extract(month FROM a.beginn_am) <= 6 THEN 1 ELSE 7 END, 1),
                   to_char(a.beginn_am, 'YYYY') || CASE WHEN extract(month FROM a.beginn_am) <= 6 THEN ' H1' ELSE ' H2' END),
    ('3 Quartal',  date_trunc('quarter', a.beginn_am)::date, to_char(a.beginn_am, 'YYYY "Q"Q')),
    ('4 Monat',    date_trunc('month', a.beginn_am)::date,   to_char(a.beginn_am, 'YYYY-MM'))
) AS z (ebene, beginn, zeitraum)
GROUP BY z.ebene, z.beginn, z.zeitraum
ORDER BY z.ebene, z.beginn;


-- ---------------------------------------------------------------------
-- Kennzahl 4 · Durchfallquote je Fahrlehrer (Praxis, erster Versuch, nur Pkw-Klassen)
-- Zugerechnet wird dem Stammfahrlehrer. Nur Pkw, weil bei Zweirädern viel weniger durchfallen.
-- ---------------------------------------------------------------------
SELECT l.fahrlehrer_id,
       l.nachname                                                              AS stammfahrlehrer,
       count(*)                                                                AS erstversuche,
       count(*) FILTER (WHERE NOT v.bestanden)                                 AS durchgefallen,
       round(100.0 * count(*) FILTER (WHERE NOT v.bestanden) / count(*), 1)    AS durchfall_prozent
FROM fahrschule.v_pruefung_versuch v
JOIN fahrschule.ausbildung a        USING (ausbildung_id)
JOIN fahrschule.ausbildungsklasse k USING (klasse_id)
JOIN fahrschule.fahrlehrer l        ON l.fahrlehrer_id = a.stammfahrlehrer_id
WHERE v.art = 'Praxis' AND v.versuch_nr = 1 AND k.kuerzel IN ('B', 'B197', 'B78')
GROUP BY l.fahrlehrer_id, l.nachname
ORDER BY durchfall_prozent DESC, l.fahrlehrer_id;


-- ---------------------------------------------------------------------
-- Kennzahl 5 · Durchlaufzeit in Tagen von Ausbildungsbeginn bis zur bestandenen Praxisprüfung
-- ---------------------------------------------------------------------
SELECT COALESCE(g.gruppe, 'gesamt')                                                        AS gruppe,
       count(*)                                                                            AS abgeschlossen,
       round(avg(p.datum - a.beginn_am))                                                   AS tage_schnitt,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY p.datum - a.beginn_am)::numeric)  AS tage_median,
       min(p.datum - a.beginn_am)                                                          AS tage_min,
       max(p.datum - a.beginn_am)                                                          AS tage_max
FROM fahrschule.ausbildung a
JOIN fahrschule.ausbildungsklasse k USING (klasse_id)
JOIN fahrschule.pruefung p          ON p.ausbildung_id = a.ausbildung_id AND p.art = 'Praxis' AND p.bestanden
CROSS JOIN LATERAL (SELECT CASE WHEN k.kuerzel IN ('B', 'B197', 'B78') AND a.begleitetes_fahren THEN 'Pkw mit BF17'
                                WHEN k.kuerzel IN ('B', 'B197', 'B78') THEN 'Pkw ohne BF17'
                                WHEN k.kuerzel = 'BE' THEN 'Anhänger'
                                WHEN k.kuerzel IN ('A-Aufstieg', 'A2-Aufstieg') THEN 'Zweirad Aufstieg'
                                ELSE 'Zweirad' END AS gruppe) g
GROUP BY ROLLUP (g.gruppe)
ORDER BY GROUPING(g.gruppe), tage_median DESC;


-- ---------------------------------------------------------------------
-- Kennzahl 6 · Anteil am Umsatz je Fahrlehrer
-- Zugerechnet wird, wer die Stunde gefahren oder die Praxisprüfung begleitet hat (nicht der Stammfahrlehrer).
-- Grundbetrag und Vorstellung zur Theorieprüfung gehören zu keinem Fahrlehrer.
-- Prüfgebühren sind kein Umsatz, die Fahrschule reicht sie an TÜV und DEKRA weiter.
-- ---------------------------------------------------------------------
WITH umsatz AS (
    SELECT f.fahrlehrer_id, 'Fahrstunden' AS herkunft,
           fahrschule.preis_am(a.klasse_id, 'Fahrstunde', f.stundenart_id, f.beginn::date) * f.dauer_min / 45 AS betrag
    FROM fahrschule.fahrstunde f
    JOIN fahrschule.ausbildung a USING (ausbildung_id)
    WHERE f.status IN ('durchgeführt', 'nicht erschienen')
    UNION ALL
    SELECT p.fahrlehrer_id, 'Vorstellung ' || p.art,
           fahrschule.preis_am(a.klasse_id, 'Vorstellung ' || p.art, NULL, p.datum)
    FROM fahrschule.pruefung p
    JOIN fahrschule.ausbildung a USING (ausbildung_id)
    UNION ALL
    SELECT NULL, 'Grundbetrag', fahrschule.preis_am(a.klasse_id, 'Grundbetrag', NULL, a.beginn_am)
    FROM fahrschule.ausbildung a
)
SELECT COALESCE(l.nachname, 'keinem Fahrlehrer zugeordnet')                                              AS fahrlehrer,
       round(sum(u.betrag), 2)                                                                           AS umsatz_euro,
       round(100 * sum(u.betrag) / sum(sum(u.betrag)) OVER (), 1)                                        AS anteil_am_gesamtumsatz,
       CASE WHEN u.fahrlehrer_id IS NOT NULL
            THEN round(100 * sum(u.betrag) / sum(sum(u.betrag)) FILTER (WHERE u.fahrlehrer_id IS NOT NULL) OVER (), 1) END
                                                                                                         AS anteil_unter_fahrlehrern
FROM umsatz u
LEFT JOIN fahrschule.fahrlehrer l USING (fahrlehrer_id)
GROUP BY u.fahrlehrer_id, l.nachname
ORDER BY u.fahrlehrer_id IS NULL, umsatz_euro DESC;


-- ---------------------------------------------------------------------
-- Kennzahl 7 · Kosten je Fahrzeug
-- Die Kosten sind Annahmen (docs/08_kennzahlen.md, Abschnitt 8.3) und stehen nur hier, nicht in der Datenbank.
-- Gezählt werden alle drei Rollen: vom Schüler gefahren, als Anhänger und als Begleitfahrzeug.
-- ---------------------------------------------------------------------
WITH annahme (fahrzeugart, fest_je_monat, je_km) AS (
    VALUES ('Pkw',            580.00, 0.25),    -- aus der ADAC-Tabelle berechnet
           ('Motorrad',       150.00, 0.15),    -- Schätzung ohne Quelle
           ('Leichtkraftrad',  60.00, 0.15),    -- Schätzung ohne Quelle
           ('Kleinkraftrad',   60.00, 0.15),    -- Schätzung ohne Quelle
           ('Anhänger',        30.00, 0.02)     -- Schätzung ohne Quelle
), strecke (km_je_einheit) AS (
    VALUES (25)                                 -- MOVING-Branchenreport 2018
), betrieb AS (
    SELECT fahrzeug_id, kennzeichen, fahrzeugart,
           (LEAST(COALESCE(in_betrieb_bis, DATE '2026-06-30'), DATE '2026-06-30')
            - GREATEST(in_betrieb_ab, DATE '2024-07-01') + 1) / 30.4375 AS monate
    FROM fahrschule.fahrzeug
), nutzung AS (
    SELECT r.fahrzeug_id, sum(e.einheiten) AS einheiten
    FROM fahrschule.v_einsatz e
    CROSS JOIN LATERAL (VALUES (e.fahrzeug_id), (e.anhaenger_id), (e.begleitfahrzeug_id)) AS r (fahrzeug_id)
    WHERE e.status = 'durchgeführt' AND r.fahrzeug_id IS NOT NULL
    GROUP BY r.fahrzeug_id
), kosten AS (
    SELECT b.kennzeichen, b.fahrzeugart, b.monate, COALESCE(n.einheiten, 0) AS einheiten,
           b.monate * a.fest_je_monat                                   AS fest,
           COALESCE(n.einheiten, 0) * s.km_je_einheit * a.je_km         AS variabel
    FROM betrieb b
    JOIN annahme a USING (fahrzeugart)
    CROSS JOIN strecke s
    LEFT JOIN nutzung n USING (fahrzeug_id)
)
SELECT COALESCE(kennzeichen, 'gesamt')                                  AS kennzeichen,
       CASE WHEN kennzeichen IS NOT NULL THEN min(fahrzeugart) END      AS fahrzeugart,
       round(sum(monate), 1)                                            AS monate,
       sum(einheiten)                                                   AS einheiten,
       round(sum(fest))                                                 AS fest_euro,
       round(sum(variabel))                                             AS variabel_euro,
       round(sum(fest + variabel))                                      AS kosten_euro,
       round(sum(fest + variabel) / nullif(sum(einheiten), 0), 2)       AS euro_je_einheit
FROM kosten
GROUP BY ROLLUP (kennzeichen)
ORDER BY GROUPING(kennzeichen), kosten_euro DESC;


-- ---------------------------------------------------------------------
-- Kennzahl 8 · Kosten je Fahrlehrer und was vom Umsatz übrig bleibt
-- Kosten: vergütete Einheiten (Prüfungsfahrt mit 25 % Zuschlag) und Theorieunterricht, jeweils zum selben Satz.
-- Umsatz wie in Kennzahl 6, hier ohne 19 % Umsatzsteuer. Vom Rest gehen noch Fahrzeuge, Räume und Verwaltung ab.
-- ---------------------------------------------------------------------
WITH annahme (lohn_je_einheit, arbeitgeber_faktor, umsatzsteuer) AS (
    VALUES (21.60, 1.4455, 1.19)                -- MOVING 2025, DVPI 2024, gesetzlicher Steuersatz
), praxis AS (
    SELECT fahrlehrer_id, sum(verguetete_einheiten) AS einheiten
    FROM fahrschule.v_einsatz
    WHERE status = 'durchgeführt'
    GROUP BY fahrlehrer_id
), theorie AS (
    SELECT fahrlehrer_id, sum(dauer_min) / 45.0 AS einheiten
    FROM fahrschule.theoriestunde
    GROUP BY fahrlehrer_id
), umsatz AS (
    SELECT u.fahrlehrer_id, sum(u.betrag) AS betrag
    FROM (
        SELECT f.fahrlehrer_id,
               fahrschule.preis_am(a.klasse_id, 'Fahrstunde', f.stundenart_id, f.beginn::date) * f.dauer_min / 45 AS betrag
        FROM fahrschule.fahrstunde f
        JOIN fahrschule.ausbildung a USING (ausbildung_id)
        WHERE f.status IN ('durchgeführt', 'nicht erschienen')
        UNION ALL
        SELECT p.fahrlehrer_id, fahrschule.preis_am(a.klasse_id, 'Vorstellung Praxis', NULL, p.datum)
        FROM fahrschule.pruefung p
        JOIN fahrschule.ausbildung a USING (ausbildung_id)
        WHERE p.art = 'Praxis'
    ) u
    GROUP BY u.fahrlehrer_id
), je_fahrlehrer AS (
    SELECT l.nachname,
           COALESCE(p.einheiten, 0)                                                          AS praxis_einheiten,
           COALESCE(t.einheiten, 0)                                                          AS theorie_einheiten,
           (COALESCE(p.einheiten, 0) + COALESCE(t.einheiten, 0)) * n.lohn_je_einheit * n.arbeitgeber_faktor AS kosten,
           COALESCE(u.betrag, 0) / n.umsatzsteuer                                            AS umsatz_netto
    FROM fahrschule.fahrlehrer l
    CROSS JOIN annahme n
    LEFT JOIN praxis p  USING (fahrlehrer_id)
    LEFT JOIN theorie t USING (fahrlehrer_id)
    LEFT JOIN umsatz u  USING (fahrlehrer_id)
)
SELECT COALESCE(nachname, 'gesamt')                AS fahrlehrer,
       sum(praxis_einheiten)                       AS verguetete_einheiten,
       round(sum(theorie_einheiten))               AS theorie_einheiten,
       round(sum(kosten))                          AS kosten_euro,
       round(sum(umsatz_netto))                    AS umsatz_netto_euro,
       round(sum(umsatz_netto - kosten))           AS rest_euro
FROM je_fahrlehrer
GROUP BY ROLLUP (nachname)
ORDER BY GROUPING(nachname), rest_euro DESC;


-- ---------------------------------------------------------------------
-- Kennzahl 9 · Verbrauch an Materialien je Quartal
-- Annahme: ein App-Zugang je begonnener Ausbildung, ein Antrag je Ausbildung mit begleitetem Fahren (BF17).
-- BE und die Aufstiege haben keine Theorie. Deshalb steht die Zahl der Ausbildungen mit Theorie daneben.
-- Gezählt wird im Quartal des Beginns. Unterschriftenfelder stehen nicht in der Datenbank.
-- ---------------------------------------------------------------------
WITH a AS (
    SELECT date_trunc('quarter', a.beginn_am) AS quartal, a.begleitetes_fahren, k.theorie_noetig
    FROM fahrschule.ausbildung a
    JOIN fahrschule.ausbildungsklasse k USING (klasse_id)
)
SELECT COALESCE(to_char(quartal, 'YYYY "Q"Q'), 'gesamt')      AS quartal,
       count(*)                                               AS app_zugaenge,
       count(*) FILTER (WHERE theorie_noetig)                 AS davon_mit_theorie,
       count(*) FILTER (WHERE begleitetes_fahren)             AS antraege_bf17
FROM a
GROUP BY ROLLUP (a.quartal)
ORDER BY GROUPING(a.quartal), a.quartal;


-- ---------------------------------------------------------------------
-- Kennzahl 10 · Umsatz je Monat, Quartal, Halbjahr und Jahr
-- Umsatz ist, was die Fahrschule berechnet, auch wenn es noch nicht bezahlt ist. Prüfgebühren sind nicht enthalten.
-- ---------------------------------------------------------------------
WITH umsatz AS (
    SELECT a.beginn_am AS tag, 'Grundbetrag' AS herkunft,
           fahrschule.preis_am(a.klasse_id, 'Grundbetrag', NULL, a.beginn_am) AS betrag
    FROM fahrschule.ausbildung a
    UNION ALL
    SELECT f.beginn::date, 'Fahrstunden',
           fahrschule.preis_am(a.klasse_id, 'Fahrstunde', f.stundenart_id, f.beginn::date) * f.dauer_min / 45
    FROM fahrschule.fahrstunde f
    JOIN fahrschule.ausbildung a USING (ausbildung_id)
    WHERE f.status IN ('durchgeführt', 'nicht erschienen')
    UNION ALL
    SELECT p.datum, 'Vorstellung', fahrschule.preis_am(a.klasse_id, 'Vorstellung ' || p.art, NULL, p.datum)
    FROM fahrschule.pruefung p
    JOIN fahrschule.ausbildung a USING (ausbildung_id)
)
SELECT z.ebene, z.zeitraum,
       round(sum(u.betrag), 2)                                                    AS umsatz_euro,
       round(COALESCE(sum(u.betrag) FILTER (WHERE u.herkunft = 'Fahrstunden'), 0), 2) AS fahrstunden,
       round(COALESCE(sum(u.betrag) FILTER (WHERE u.herkunft = 'Grundbetrag'), 0), 2) AS grundbetrag,
       round(COALESCE(sum(u.betrag) FILTER (WHERE u.herkunft = 'Vorstellung'), 0), 2) AS vorstellung
FROM umsatz u
CROSS JOIN LATERAL (VALUES
    ('0 gesamt',   DATE '2024-07-01',                    'gesamt'),
    ('1 Jahr',     date_trunc('year', u.tag)::date,      to_char(u.tag, 'YYYY')),
    ('2 Halbjahr', make_date(extract(year FROM u.tag)::int, CASE WHEN extract(month FROM u.tag) <= 6 THEN 1 ELSE 7 END, 1),
                   to_char(u.tag, 'YYYY') || CASE WHEN extract(month FROM u.tag) <= 6 THEN ' H1' ELSE ' H2' END),
    ('3 Quartal',  date_trunc('quarter', u.tag)::date,   to_char(u.tag, 'YYYY "Q"Q')),
    ('4 Monat',    date_trunc('month', u.tag)::date,     to_char(u.tag, 'YYYY-MM'))
) AS z (ebene, beginn, zeitraum)
GROUP BY z.ebene, z.beginn, z.zeitraum
ORDER BY z.ebene, z.beginn;


-- ---------------------------------------------------------------------
-- Kennzahl 11 · Durchschnittliche Führerscheinkosten je Klasse und über alle Klassen
-- Sicht des Schülers: alles, was er der Fahrschule zahlt, mit Prüfgebühren. Nur abgeschlossene Ausbildungen.
-- ---------------------------------------------------------------------
SELECT COALESCE(k.kuerzel, 'alle Klassen')                                                       AS klasse,
       count(*)                                                                                  AS abgeschlossen,
       round(avg(ko.forderung), 2)                                                               AS kosten_schnitt,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY ko.forderung)::numeric, 2)              AS kosten_median
FROM fahrschule.v_kontostand ko
JOIN fahrschule.ausbildung a        USING (ausbildung_id)
JOIN fahrschule.ausbildungsklasse k USING (klasse_id)
JOIN fahrschule.pruefung p          ON p.ausbildung_id = a.ausbildung_id AND p.art = 'Praxis' AND p.bestanden
GROUP BY ROLLUP (k.kuerzel)
ORDER BY GROUPING(k.kuerzel), kosten_schnitt DESC;


-- ---------------------------------------------------------------------
-- Kennzahl 12 · Abbruchquote nach Halbjahr des Ausbildungsbeginns
-- Abgebrochene geteilt durch beendete Ausbildungen (abgeschlossen oder abgebrochen). Laufende zählen nicht mit.
-- ---------------------------------------------------------------------
SELECT COALESCE(to_char(a.beginn_am, 'YYYY') || CASE WHEN extract(month FROM a.beginn_am) <= 6 THEN ' H1' ELSE ' H2' END,
                'gesamt')                                                              AS beginn,
       count(*)                                                                        AS begonnen,
       count(p.ausbildung_id)                                                          AS abgeschlossen,
       count(a.abbruch_am)                                                             AS abgebrochen,
       count(*) - count(p.ausbildung_id) - count(a.abbruch_am)                         AS laeuft_noch,
       round(100.0 * count(a.abbruch_am)
             / nullif(count(a.abbruch_am) + count(p.ausbildung_id), 0), 1)             AS abbruch_prozent
FROM fahrschule.ausbildung a
LEFT JOIN fahrschule.pruefung p ON p.ausbildung_id = a.ausbildung_id AND p.art = 'Praxis' AND p.bestanden
GROUP BY ROLLUP (to_char(a.beginn_am, 'YYYY') || CASE WHEN extract(month FROM a.beginn_am) <= 6 THEN ' H1' ELSE ' H2' END)
ORDER BY 1;


-- ---------------------------------------------------------------------
-- Kennzahl 13 · Absagequote je Monat, Quartal, Halbjahr und Jahr
-- Abgesagte geteilt durch alle geplanten Fahrstunden. Nicht erschienen steht getrennt, weil der Schüler dann zahlt.
-- ---------------------------------------------------------------------
SELECT z.ebene, z.zeitraum,
       count(*)                                                                         AS geplant,
       count(*) FILTER (WHERE f.status = 'abgesagt')                                    AS abgesagt,
       round(100.0 * count(*) FILTER (WHERE f.status = 'abgesagt') / count(*), 1)       AS absage_prozent,
       round(100.0 * count(*) FILTER (WHERE f.status = 'nicht erschienen') / count(*), 1) AS nicht_erschienen_prozent
FROM fahrschule.fahrstunde f
CROSS JOIN LATERAL (VALUES
    ('0 gesamt',   DATE '2024-07-01',                       'gesamt'),
    ('1 Jahr',     date_trunc('year', f.beginn)::date,      to_char(f.beginn, 'YYYY')),
    ('2 Halbjahr', make_date(extract(year FROM f.beginn)::int, CASE WHEN extract(month FROM f.beginn) <= 6 THEN 1 ELSE 7 END, 1),
                   to_char(f.beginn, 'YYYY') || CASE WHEN extract(month FROM f.beginn) <= 6 THEN ' H1' ELSE ' H2' END),
    ('3 Quartal',  date_trunc('quarter', f.beginn)::date,   to_char(f.beginn, 'YYYY "Q"Q')),
    ('4 Monat',    date_trunc('month', f.beginn)::date,     to_char(f.beginn, 'YYYY-MM'))
) AS z (ebene, beginn, zeitraum)
GROUP BY z.ebene, z.beginn, z.zeitraum
ORDER BY z.ebene, z.beginn;


-- ---------------------------------------------------------------------
-- Kennzahl 14 und 15 · Einheiten bis zur bestandenen Praxisprüfung und Einheiten je Woche, je Fahrlehrer
-- 14 ist die Leitfrage: nur Pkw, zugerechnet dem Stammfahrlehrer (wie Abfrage 3 in 04_abfragen.sql).
-- 15 zählt, was der Fahrlehrer selbst gefahren ist, mit Praxisprüfungen und geteilt durch seine Wochen im Betrieb.
-- ---------------------------------------------------------------------
WITH bis_bestanden AS (
    SELECT a.ausbildung_id, a.stammfahrlehrer_id AS fahrlehrer_id, sum(f.dauer_min) / 45.0 AS einheiten
    FROM fahrschule.ausbildung a
    JOIN fahrschule.ausbildungsklasse k USING (klasse_id)
    JOIN fahrschule.pruefung p   ON p.ausbildung_id = a.ausbildung_id AND p.art = 'Praxis' AND p.bestanden
    JOIN fahrschule.fahrstunde f ON f.ausbildung_id = a.ausbildung_id AND f.status = 'durchgeführt'
                                AND f.beginn < p.datum + p.uhrzeit
    WHERE k.kuerzel IN ('B', 'B197', 'B78')
    GROUP BY a.ausbildung_id, a.stammfahrlehrer_id
), einsatz AS (
    SELECT fahrlehrer_id, sum(einheiten) AS einheiten
    FROM fahrschule.v_einsatz
    WHERE status = 'durchgeführt'
    GROUP BY fahrlehrer_id
)
SELECT l.nachname                                                     AS fahrlehrer,
       (SELECT count(*) FROM bis_bestanden b WHERE b.fahrlehrer_id = l.fahrlehrer_id)                AS bestanden,
       (SELECT round(avg(b.einheiten), 1) FROM bis_bestanden b WHERE b.fahrlehrer_id = l.fahrlehrer_id) AS einheiten_bis_bestanden,
       e.einheiten                                                    AS gefahrene_einheiten,
       round(e.einheiten / ((LEAST(COALESCE(l.austritt_am, DATE '2026-06-30'), DATE '2026-06-30')
                             - GREATEST(l.eintritt_am, DATE '2024-07-01') + 1) / 7.0), 1)            AS einheiten_je_woche
FROM fahrschule.fahrlehrer l
JOIN einsatz e USING (fahrlehrer_id)
ORDER BY einheiten_bis_bestanden DESC;


-- ---------------------------------------------------------------------
-- Kennzahl 16 · Anteil der offenen Beträge an allen Forderungen
-- ---------------------------------------------------------------------
SELECT CASE WHEN p.ausbildung_id IS NOT NULL THEN 'abgeschlossen'
            WHEN a.abbruch_am IS NOT NULL    THEN 'abgebrochen'
            ELSE 'läuft noch' END                                     AS status,
       sum(ko.forderung)::numeric(12,2)                               AS forderung_euro,
       sum(ko.offen)::numeric(12,2)                                   AS offen_euro,
       round(100 * sum(ko.offen) / sum(ko.forderung), 1)              AS offen_prozent
FROM fahrschule.v_kontostand ko
JOIN fahrschule.ausbildung a USING (ausbildung_id)
LEFT JOIN fahrschule.pruefung p ON p.ausbildung_id = a.ausbildung_id AND p.art = 'Praxis' AND p.bestanden
GROUP BY 1
ORDER BY offen_euro DESC;


-- ---------------------------------------------------------------------
-- Kennzahl 17 · Abstand der Durchfallquote zum Bundesschnitt (KBA) steht in Abfrage 5 in 04_abfragen.sql
-- ---------------------------------------------------------------------
