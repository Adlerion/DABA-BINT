-- =====================================================================
-- Fahrschule · Zweite Datenquelle: KBA-Statistik der Fahrerlaubnisprüfungen (FE 7)
-- Eigenes Schema "kba", getrennt vom Betriebsmodell der Fahrschule.
--
-- Reihenfolge: zuerst sql/01_schema.sql, dann diese Datei, dann kba/kba_daten.sql.
-- Das Skript kann mehrfach ausgeführt werden: Es löscht zuerst NUR das Schema kba.
-- Quelle: Kraftfahrt-Bundesamt, Flensburg; Datenlizenz Deutschland – Namensnennung – Version 2.0
-- =====================================================================

DROP SCHEMA IF EXISTS kba CASCADE;
CREATE SCHEMA kba;

SET search_path = kba, fahrschule, public;

-- Klassen, wie sie in der KBA-Statistik stehen. Das KBA zählt das begleitete Fahren ab 17 als eigene Zeile
-- (BF17, BEF17). Die Zuordnung zu unseren Fahrerlaubnisklassen ist leer, wo wir nicht ausbilden (C, D, L, T).
CREATE TABLE klasse (
    kuerzel                 varchar(6)   PRIMARY KEY,
    fahrerlaubnisklasse_id  integer      REFERENCES fahrschule.fahrerlaubnisklasse,
    begleitetes_fahren      boolean      NOT NULL DEFAULT false,
    UNIQUE (fahrerlaubnisklasse_id, begleitetes_fahren)
);

-- Durchgeführte und nicht bestandene Prüfungen je Jahr, Gebiet, Klasse, Prüfungsart und Versuch.
-- Für Deutschland stehen Erst- und Wiederholungsprüfungen getrennt (FE 7.3), für die Bundesländer gibt es nur
-- die Summe aller Versuche (FE 7.5, versuch = 'alle'). Summenzeilen der Excel-Dateien speichern wir nicht,
-- sie lassen sich ausrechnen.
CREATE TABLE pruefung (
    jahr             smallint     NOT NULL CHECK (jahr BETWEEN 2000 AND 2100),
    gebiet           varchar(30)  NOT NULL,                       -- 'Deutschland' oder ein Bundesland
    kba_klasse       varchar(6)   NOT NULL REFERENCES klasse,
    art              varchar(10)  NOT NULL CHECK (art IN ('Theorie', 'Praxis')),
    versuch          varchar(25)  NOT NULL CHECK (versuch IN ('Erstprüfung', 'Wiederholungsprüfung', 'alle')),
    pruefungen       integer      NOT NULL CHECK (pruefungen >= 0),
    nicht_bestanden  integer      NOT NULL CHECK (nicht_bestanden BETWEEN 0 AND pruefungen),
    quelle           varchar(10)  NOT NULL CHECK (quelle IN ('FE 7.3', 'FE 7.5')),   -- Tabellenblatt der KBA-Datei
    PRIMARY KEY (jahr, gebiet, kba_klasse, art, versuch),
    CHECK ((gebiet = 'Deutschland') = (versuch <> 'alle'))
);

INSERT INTO klasse (kuerzel, fahrerlaubnisklasse_id, begleitetes_fahren)
SELECT v.kuerzel, f.fahrerlaubnisklasse_id, v.bf17
FROM (VALUES ('AM', 'AM', false), ('A1', 'A1', false), ('A2', 'A2', false), ('A', 'A', false),
             ('B', 'B', false), ('BF17', 'B', true), ('BE', 'BE', false), ('BEF17', 'BE', true),
             ('C1', NULL, false), ('C1E', NULL, false), ('C', NULL, false), ('CE', NULL, false),
             ('D1', NULL, false), ('D1E', NULL, false), ('D', NULL, false), ('DE', NULL, false),
             ('L', NULL, false), ('T', NULL, false)) AS v(kuerzel, fe, bf17)
LEFT JOIN fahrschule.fahrerlaubnisklasse f ON f.kuerzel = v.fe;

-- Durchfallquoten unserer Fahrschule neben denen in ganz Deutschland, je Jahr, Klasse, Prüfungsart und Versuch.
-- Unsere Prüfungen ordnen wir über die Fahrerlaubnisklasse der Ausbildung und das begleitete Fahren den
-- KBA-Klassen zu (B197 und B78 zählen zu B). Erstprüfung heißt bei uns: Versuchsnummer 1.
CREATE VIEW v_vergleich AS
WITH unsere AS (
    SELECT EXTRACT(YEAR FROM v.datum)::smallint AS jahr, kk.kuerzel AS kba_klasse, v.art,
           CASE WHEN v.versuch_nr = 1 THEN 'Erstprüfung' ELSE 'Wiederholungsprüfung' END AS versuch,
           v.bestanden
    FROM fahrschule.v_pruefung_versuch v
    JOIN fahrschule.ausbildung a        ON a.ausbildung_id = v.ausbildung_id
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    JOIN klasse kk                      ON kk.fahrerlaubnisklasse_id = k.fahrerlaubnisklasse_id
                                       AND kk.begleitetes_fahren = a.begleitetes_fahren
),
fs AS (
    SELECT jahr, kba_klasse, art, versuch, count(*) AS pruefungen, count(*) FILTER (WHERE NOT bestanden) AS nicht_bestanden
    FROM unsere GROUP BY jahr, kba_klasse, art, versuch
    UNION ALL
    SELECT jahr, kba_klasse, art, 'alle', count(*), count(*) FILTER (WHERE NOT bestanden)
    FROM unsere GROUP BY jahr, kba_klasse, art
),
de AS (
    SELECT jahr, kba_klasse, art, versuch, pruefungen, nicht_bestanden
    FROM pruefung WHERE gebiet = 'Deutschland'
    UNION ALL
    SELECT jahr, kba_klasse, art, 'alle', sum(pruefungen), sum(nicht_bestanden)
    FROM pruefung WHERE gebiet = 'Deutschland' GROUP BY jahr, kba_klasse, art
)
SELECT de.jahr, de.kba_klasse, de.art, de.versuch,
       fs.pruefungen                                                        AS fahrschule_pruefungen,
       round(100.0 * fs.nicht_bestanden / NULLIF(fs.pruefungen, 0), 1)      AS fahrschule_durchfallquote,
       de.pruefungen                                                        AS deutschland_pruefungen,
       round(100.0 * de.nicht_bestanden / de.pruefungen, 1)                 AS deutschland_durchfallquote,
       round(100.0 * fs.nicht_bestanden / NULLIF(fs.pruefungen, 0)
             - 100.0 * de.nicht_bestanden / de.pruefungen, 1)               AS differenz_prozentpunkte
FROM de
JOIN klasse kk ON kk.kuerzel = de.kba_klasse AND kk.fahrerlaubnisklasse_id IS NOT NULL
LEFT JOIN fs USING (jahr, kba_klasse, art, versuch);

-- Durchfallquoten je Bundesland, Klasse und Prüfungsart (alle Versuche)
CREATE VIEW v_bundeslaender AS
SELECT jahr, gebiet AS bundesland, kba_klasse, art, pruefungen, nicht_bestanden,
       round(100.0 * nicht_bestanden / NULLIF(pruefungen, 0), 1) AS durchfallquote
FROM pruefung
WHERE gebiet <> 'Deutschland';
