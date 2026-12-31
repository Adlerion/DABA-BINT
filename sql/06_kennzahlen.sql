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
