-- =====================================================================
-- Fahrschule · Datenqualität der Musterdaten prüfen und bereinigen
-- Eigenes Schema "bereinigt" mit Sichten auf das Schema fahrschule.
-- Die Rohdaten in fahrschule bleiben unverändert. So sieht man jederzeit vorher und nachher.
--
-- Reihenfolge: zuerst sql/01_schema.sql und die Musterdaten, dann diese Datei.
-- Das Skript kann mehrfach ausgeführt werden: Es löscht zuerst NUR das Schema bereinigt.
--
-- Ergebnis ansehen:
--   SELECT * FROM bereinigt.v_datenqualitaet;   -- je Prüfregel: Befunde vorher und nachher
--   SELECT * FROM bereinigt.v_gegenprobe;       -- geht beim Bereinigen etwas verloren?
--   SELECT * FROM bereinigt.v_ort_pruefung;     -- passen PLZ und Ort zusammen?
-- =====================================================================

DROP SCHEMA IF EXISTS bereinigt CASCADE;
CREATE SCHEMA bereinigt;

SET search_path = bereinigt, fahrschule, public;

-- ---------------------------------------------------------------------
-- Teil 1 · Prüfregeln als Hilfssichten
-- ---------------------------------------------------------------------

-- Gültige E-Mail: ein @, davor nur einfache Zeichen ohne Akzente, dahinter eine Domain mit Endung.
CREATE FUNCTION email_gueltig(e text) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$
    SELECT e ~ '^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$'
$$;

-- Einheitliches Telefonformat: Vorwahl mit 0, ein Leerzeichen, dann die Rufnummer.
CREATE FUNCTION telefon_einheitlich(t text) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$
    SELECT t ~ '^0[0-9]{2,4} [0-9]{4,9}$'
$$;

-- Dubletten: gleicher Vorname, Nachname und Geburtsdatum. Der älteste Datensatz bleibt (haupt_id).
CREATE VIEW v_schueler_zuordnung AS
SELECT schueler_id,
       min(schueler_id) OVER (PARTITION BY vorname, nachname, geburtsdatum) AS haupt_id
FROM fahrschule.fahrschueler;

-- Domains, die in gültigen Adressen vorkommen. Damit reparieren wir Adressen ohne @.
CREATE VIEW v_email_domain AS
SELECT DISTINCT split_part(email, '@', 2) AS domain
FROM fahrschule.fahrschueler
WHERE email_gueltig(email);

-- Referenz zum Ort: das Bundesland je Ortsname.
-- Die PLZ-Leitregion (erste zwei Ziffern) gehört zu genau einem Bundesland.
-- Die Paare aus PLZ und Ort haben wir am 31.12.2026 mit openplzapi.org geprüft.
CREATE TABLE ort_referenz (
    ortsname    varchar(80) PRIMARY KEY,
    bundesland  varchar(30) NOT NULL
);
INSERT INTO ort_referenz VALUES
    ('Suhl', 'Thüringen'),
    ('Zella-Mehlis', 'Thüringen'),
    ('Schleusingen', 'Thüringen'),
    ('Schwarza', 'Thüringen'),
    ('Rohr', 'Thüringen'),
    ('Oberhof', 'Thüringen'),
    ('Steinbach-Hallenberg', 'Thüringen'),
    ('Schmalkalden', 'Thüringen'),
    ('Hildburghausen', 'Thüringen'),
    ('Themar', 'Thüringen'),
    ('Ilmenau', 'Thüringen'),
    ('Kühndorf', 'Thüringen'),
    ('Meiningen', 'Thüringen'),
    ('Untermaßfeld', 'Thüringen');

CREATE TABLE plz_leitregion (
    leitregion  char(2)     PRIMARY KEY,
    bundesland  varchar(30) NOT NULL
);
INSERT INTO plz_leitregion VALUES ('98', 'Thüringen');

CREATE VIEW v_ort_pruefung AS
SELECT o.ort_id, o.plz, o.ortsname,
       l.bundesland AS bundesland_laut_plz,
       r.bundesland AS bundesland_laut_ort,
       l.bundesland IS NOT DISTINCT FROM r.bundesland AND r.bundesland IS NOT NULL AS bundesland_passt,
       (SELECT count(*) FROM fahrschule.fahrschueler s WHERE s.ort_id = o.ort_id) AS schueler
FROM fahrschule.ort o
LEFT JOIN plz_leitregion l ON l.leitregion = left(o.plz, 2)
LEFT JOIN ort_referenz r ON r.ortsname = o.ortsname
ORDER BY o.ort_id;

-- ---------------------------------------------------------------------
-- Teil 2 · Bereinigte Sichten
-- ---------------------------------------------------------------------

-- Ein Datensatz je Schüler. Fehlende Werte füllen wir aus der Dublette, wenn sie dort stehen.
-- Telefon: +49 wird zu 0. E-Mail: Akzente werden ersetzt, ein fehlendes @ wird vor der bekannten Domain eingefügt.
-- Was sich nicht reparieren lässt, bleibt leer und ist markiert.
CREATE VIEW fahrschueler AS
WITH roh AS (
    SELECT z.haupt_id, s.*,
           regexp_replace(s.telefon, '^\+49 ?', '0') AS telefon_neu,
           translate(lower(s.email), 'áàâéèêëíìîïóòôúùûñç', 'aaaeeeeiiiiooouuunc') AS email_ohne_akzent
    FROM fahrschule.fahrschueler s
    JOIN v_schueler_zuordnung z USING (schueler_id)
), repariert AS (
    SELECT r.*,
           CASE WHEN email_gueltig(r.email_ohne_akzent) THEN r.email_ohne_akzent
                ELSE (SELECT left(r.email_ohne_akzent, length(r.email_ohne_akzent) - length(d.domain)) || '@' || d.domain
                      FROM v_email_domain d
                      WHERE r.email_ohne_akzent NOT LIKE '%@%' AND r.email_ohne_akzent LIKE '%' || d.domain
                      ORDER BY length(d.domain) DESC LIMIT 1)
           END AS email_neu
    FROM roh r
)
SELECT h.haupt_id AS schueler_id,
       h.vorname, h.nachname, h.geburtsdatum, h.ort_id,
       coalesce(h.telefon_neu, (SELECT d.telefon_neu FROM repariert d WHERE d.haupt_id = h.haupt_id AND d.telefon_neu IS NOT NULL LIMIT 1)) AS telefon,
       coalesce(h.email_neu,   (SELECT d.email_neu   FROM repariert d WHERE d.haupt_id = h.haupt_id AND d.email_neu   IS NOT NULL LIMIT 1)) AS email,
       (SELECT min(d.angemeldet_am) FROM repariert d WHERE d.haupt_id = h.haupt_id) AS angemeldet_am,
       h.iban, h.kontoinhaber,
       -- Kennzeichen für die Auswertung
       (SELECT count(*) FROM repariert d WHERE d.haupt_id = h.haupt_id) - 1 AS zusammengefuehrte_dubletten,
       CASE WHEN h.telefon IS NULL THEN 'fehlt'
            WHEN h.telefon <> h.telefon_neu THEN 'vereinheitlicht'
            ELSE 'unverändert' END AS telefon_status,
       CASE WHEN h.email IS NULL THEN 'fehlt'
            WHEN h.email_neu IS NULL THEN 'ungültig, geleert'
            WHEN h.email <> h.email_neu THEN 'repariert'
            ELSE 'unverändert' END AS email_status,
       extract(year FROM age(h.angemeldet_am, h.geburtsdatum))::int >= 65 AS alter_auffaellig
FROM repariert h
WHERE h.schueler_id = h.haupt_id;

-- Ausbildungen und Nachweise hängen am bereinigten Schüler.
CREATE VIEW ausbildung AS
SELECT a.ausbildung_id, z.haupt_id AS schueler_id, a.klasse_id, a.stammfahrlehrer_id,
       a.beginn_am, a.abbruch_am, a.begleitetes_fahren
FROM fahrschule.ausbildung a
JOIN v_schueler_zuordnung z USING (schueler_id);

CREATE VIEW nachweis AS
SELECT n.nachweis_id, z.haupt_id AS schueler_id, n.nachweisart_id, n.datum, n.ausgestellt_von
FROM fahrschule.nachweis n
JOIN v_schueler_zuordnung z USING (schueler_id);

-- Mitgebrachte Fahrerlaubnisse. Bei einer Dublette steht hier oft eine Fahrerlaubnis,
-- die der Schüler in Wirklichkeit bei uns erworben hat. Die lassen wir weg.
CREATE VIEW vorbesitz AS
SELECT z.haupt_id AS schueler_id, v.fahrerlaubnisklasse_id, v.erteilt_am
FROM fahrschule.vorbesitz v
JOIN v_schueler_zuordnung z USING (schueler_id)
WHERE NOT EXISTS (
    SELECT 1
    FROM ausbildung a
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    JOIN fahrschule.pruefung p ON p.ausbildung_id = a.ausbildung_id AND p.art = 'Praxis' AND p.bestanden
    WHERE a.schueler_id = z.haupt_id
      AND k.fahrerlaubnisklasse_id = v.fahrerlaubnisklasse_id
      AND p.datum = v.erteilt_am);

-- Alle anderen Tabellen (Fahrstunden, Prüfungen, Zahlungen usw.) hängen an der Ausbildung.
-- Sie brauchen keine eigene Bereinigung.

-- ---------------------------------------------------------------------
-- Teil 3 · Befunde vorher und nachher
-- ---------------------------------------------------------------------

CREATE VIEW v_datenqualitaet AS
SELECT nr, pruefung, regel, vorher, nachher, behandlung FROM (VALUES
    (1, 'Dubletten', 'gleicher Vorname, Nachname und Geburtsdatum',
        (SELECT count(*) FROM v_schueler_zuordnung WHERE schueler_id <> haupt_id),
        (SELECT count(*) FROM (SELECT 1 FROM fahrschueler GROUP BY vorname, nachname, geburtsdatum HAVING count(*) > 1) x),
        'zusammengeführt, Ausbildungen und Nachweise hängen am ältesten Datensatz'),
    (2, 'Telefon fehlt', 'telefon ist leer',
        (SELECT count(*) FROM fahrschule.fahrschueler WHERE telefon IS NULL),
        (SELECT count(*) FROM fahrschueler WHERE telefon IS NULL),
        'nicht reparierbar, markiert (telefon_status = fehlt)'),
    (3, 'Telefon uneinheitlich', 'nicht im Format 0… mit Leerzeichen',
        (SELECT count(*) FROM fahrschule.fahrschueler WHERE NOT telefon_einheitlich(telefon)),
        (SELECT count(*) FROM fahrschueler WHERE NOT telefon_einheitlich(telefon)),
        '+49 durch 0 ersetzt'),
    (4, 'E-Mail fehlt', 'email ist leer',
        (SELECT count(*) FROM fahrschule.fahrschueler WHERE email IS NULL),
        (SELECT count(*) FROM fahrschueler WHERE email IS NULL),
        'nicht reparierbar, markiert (email_status = fehlt)'),
    (5, 'E-Mail ohne @', 'kein @ in der Adresse',
        (SELECT count(*) FROM fahrschule.fahrschueler WHERE email NOT LIKE '%@%'),
        (SELECT count(*) FROM fahrschueler WHERE email NOT LIKE '%@%'),
        '@ vor der bekannten Domain eingefügt'),
    (6, 'E-Mail mit Akzent', 'é, á usw. vor dem @',
        (SELECT count(*) FROM fahrschule.fahrschueler WHERE email ~ '[^\x01-\x7f]'),
        (SELECT count(*) FROM fahrschueler WHERE email ~ '[^\x01-\x7f]'),
        'Akzent durch einfachen Buchstaben ersetzt'),
    (7, 'Alter auffällig', '65 Jahre oder älter bei der Anmeldung',
        (SELECT count(*) FROM fahrschule.fahrschueler WHERE extract(year FROM age(angemeldet_am, geburtsdatum)) >= 65),
        (SELECT count(*) FROM fahrschueler WHERE alter_auffaellig),
        'möglich, aber selten: bleibt, ist markiert (alter_auffaellig)'),
    (8, 'Vorbesitz doppelt', 'mitgebrachte Fahrerlaubnis wurde in Wirklichkeit bei uns erworben',
        (SELECT count(*) FROM fahrschule.vorbesitz) - (SELECT count(*) FROM vorbesitz),
        0::bigint,
        'Folge der Dubletten, Zeile entfällt'),
    (9, 'PLZ passt nicht zum Ort', 'Bundesland laut PLZ ungleich Bundesland laut Ort',
        (SELECT count(*) FROM v_ort_pruefung WHERE NOT bundesland_passt),
        (SELECT count(*) FROM v_ort_pruefung WHERE NOT bundesland_passt),
        'nicht bereinigt: Fehler im Generator, nur dort behebbar')
) AS t(nr, pruefung, regel, vorher, nachher, behandlung)
ORDER BY nr;

-- ---------------------------------------------------------------------
-- Teil 4 · Gegenprobe: Beim Bereinigen darf nichts verloren gehen
-- ---------------------------------------------------------------------

CREATE VIEW v_gegenprobe AS
SELECT 'Schüler' AS was,
       (SELECT count(*) FROM fahrschule.fahrschueler) AS roh,
       (SELECT count(*) FROM fahrschueler) AS bereinigt,
       'weniger um die Zahl der Dubletten' AS erwartung
UNION ALL
SELECT 'Ausbildungen', (SELECT count(*) FROM fahrschule.ausbildung), (SELECT count(*) FROM ausbildung), 'gleich'
UNION ALL
SELECT 'Ausbildungen ohne Schüler', 0,
       (SELECT count(*) FROM ausbildung a WHERE NOT EXISTS (SELECT 1 FROM fahrschueler s WHERE s.schueler_id = a.schueler_id)), '0'
UNION ALL
SELECT 'Nachweise', (SELECT count(*) FROM fahrschule.nachweis), (SELECT count(*) FROM nachweis), 'gleich'
UNION ALL
SELECT 'Schüler mit mehreren Ausbildungen',
       (SELECT count(*) FROM (SELECT 1 FROM fahrschule.ausbildung GROUP BY schueler_id HAVING count(*) > 1) x),
       (SELECT count(*) FROM (SELECT 1 FROM ausbildung GROUP BY schueler_id HAVING count(*) > 1) x),
       'mehr um die Zahl der Dubletten';
