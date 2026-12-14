-- =====================================================================
-- Fahrschule · Datenbankschema (PostgreSQL / Supabase)
-- DABA-Punkt 4 · Relationales Modell in 3NF, siehe docs/02_normalisierung.md
--
-- Alles liegt im eigenen Schema "fahrschule". Das Skript kann mehrfach
-- ausgeführt werden: Es löscht zuerst NUR dieses Schema und legt es neu an.
-- =====================================================================

DROP SCHEMA IF EXISTS fahrschule CASCADE;
CREATE SCHEMA fahrschule;

-- Für das Überschneidungsverbot (R6) braucht GiST Gleichheit auf integer.
CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA extensions;

SET search_path = fahrschule, public, extensions;

-- ---------------------------------------------------------------------
-- Stammdaten
-- ---------------------------------------------------------------------

CREATE TABLE ort (
    ort_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plz         char(5)      NOT NULL CHECK (plz ~ '^[0-9]{5}$'),
    ortsname    varchar(80)  NOT NULL,
    UNIQUE (plz, ortsname)
);

CREATE TABLE fahrschueler (
    schueler_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vorname        varchar(50)  NOT NULL,
    nachname       varchar(50)  NOT NULL,
    geburtsdatum   date         NOT NULL,
    geschlecht     char(1)      CHECK (geschlecht IN ('w', 'm', 'd')),
    ort_id         integer      REFERENCES ort,
    telefon        varchar(30),
    email          varchar(120),
    angemeldet_am  date         NOT NULL
);

CREATE TABLE ausbildungsklasse (
    klasse_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kuerzel       varchar(4)   NOT NULL UNIQUE,
    bezeichnung   varchar(80)  NOT NULL,
    mindestalter  smallint     NOT NULL CHECK (mindestalter BETWEEN 16 AND 30)
);

CREATE TABLE fahrlehrer (
    fahrlehrer_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vorname        varchar(50)  NOT NULL,
    nachname       varchar(50)  NOT NULL,
    eintritt_am    date         NOT NULL,
    austritt_am    date,
    CHECK (austritt_am IS NULL OR austritt_am >= eintritt_am)
);

CREATE TABLE fahrzeug (
    fahrzeug_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kennzeichen     varchar(12)  NOT NULL UNIQUE,
    marke           varchar(40)  NOT NULL,
    modell          varchar(40)  NOT NULL,
    getriebe        varchar(15)  CHECK (getriebe IN ('Schaltgetriebe', 'Automatik')),
    klasse_id       integer      NOT NULL REFERENCES ausbildungsklasse,
    in_betrieb_ab   date         NOT NULL,
    in_betrieb_bis  date,
    CHECK (in_betrieb_bis IS NULL OR in_betrieb_bis >= in_betrieb_ab)
);

CREATE TABLE stundenart (
    stundenart_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    bezeichnung      varchar(40)  NOT NULL UNIQUE,
    ist_sonderfahrt  boolean      NOT NULL
);

-- n:m Fahrlehrer <-> Ausbildungsklasse
CREATE TABLE fahrlehrer_berechtigung (
    fahrlehrer_id  integer  NOT NULL REFERENCES fahrlehrer,
    klasse_id      integer  NOT NULL REFERENCES ausbildungsklasse,
    erteilt_am     date     NOT NULL,
    PRIMARY KEY (fahrlehrer_id, klasse_id)
);

-- n:m Ausbildungsklasse <-> Stundenart (Pflicht-Sonderfahrten)
CREATE TABLE pflichtstunden (
    klasse_id          integer   NOT NULL REFERENCES ausbildungsklasse,
    stundenart_id      integer   NOT NULL REFERENCES stundenart,
    mindest_einheiten  smallint  NOT NULL CHECK (mindest_einheiten > 0),  -- 45-Minuten-Einheiten
    PRIMARY KEY (klasse_id, stundenart_id)
);

-- ---------------------------------------------------------------------
-- Bewegungsdaten
-- ---------------------------------------------------------------------

CREATE TABLE ausbildung (
    ausbildung_id       integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    schueler_id         integer  NOT NULL REFERENCES fahrschueler,
    klasse_id           integer  NOT NULL REFERENCES ausbildungsklasse,
    stammfahrlehrer_id  integer  NOT NULL REFERENCES fahrlehrer,
    beginn_am           date     NOT NULL,
    abbruch_am          date,
    UNIQUE (schueler_id, klasse_id, beginn_am),
    CHECK (abbruch_am IS NULL OR abbruch_am >= beginn_am)
);

CREATE TABLE fahrstunde (
    fahrstunde_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ausbildung_id  integer    NOT NULL REFERENCES ausbildung,
    fahrlehrer_id  integer    NOT NULL REFERENCES fahrlehrer,
    fahrzeug_id    integer    NOT NULL REFERENCES fahrzeug,
    stundenart_id  integer    NOT NULL REFERENCES stundenart,
    beginn         timestamp  NOT NULL,
    dauer_min      smallint   NOT NULL CHECK (dauer_min IN (45, 90)),                                     -- R7
    status         varchar(20) NOT NULL DEFAULT 'durchgeführt'
                   CHECK (status IN ('durchgeführt', 'abgesagt', 'nicht erschienen')),                    -- R7
    -- R6: kein Fahrlehrer und kein Fahrzeug in zwei Stunden gleichzeitig (abgesagte zählen nicht)
    EXCLUDE USING gist (fahrlehrer_id WITH =,
                        tsrange(beginn, beginn + dauer_min * interval '1 minute') WITH &&)
            WHERE (status <> 'abgesagt'),
    EXCLUDE USING gist (fahrzeug_id WITH =,
                        tsrange(beginn, beginn + dauer_min * interval '1 minute') WITH &&)
            WHERE (status <> 'abgesagt')
);

CREATE TABLE pruefung (
    pruefung_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ausbildung_id  integer      NOT NULL REFERENCES ausbildung,
    art            varchar(10)  NOT NULL CHECK (art IN ('Theorie', 'Praxis')),
    datum          date         NOT NULL,
    uhrzeit        time         NOT NULL,
    bestanden      boolean      NOT NULL,
    fahrlehrer_id  integer      REFERENCES fahrlehrer,
    fahrzeug_id    integer      REFERENCES fahrzeug,
    UNIQUE (ausbildung_id, art, datum, uhrzeit),
    -- R1: Theorie ohne, Praxis mit Fahrlehrer und Fahrzeug
    CHECK (   (art = 'Theorie' AND fahrlehrer_id IS NULL     AND fahrzeug_id IS NULL)
           OR (art = 'Praxis'  AND fahrlehrer_id IS NOT NULL AND fahrzeug_id IS NOT NULL))
);

-- R3 (Teil 1): höchstens ein bestandener Versuch je Ausbildung und Prüfungsart
CREATE UNIQUE INDEX pruefung_einmal_bestanden
    ON pruefung (ausbildung_id, art)
    WHERE bestanden;

-- Indizes für die typischen Auswertungen
CREATE INDEX ON fahrstunde (ausbildung_id, beginn);
CREATE INDEX ON fahrstunde (fahrlehrer_id, beginn);
CREATE INDEX ON pruefung (ausbildung_id, art, datum);
CREATE INDEX ON ausbildung (stammfahrlehrer_id);
CREATE INDEX ON ausbildung (schueler_id);   -- für R10 (Überschneidung je Schüler)

-- ---------------------------------------------------------------------
-- Geschäftsregeln als Trigger
-- ---------------------------------------------------------------------

-- R4 + R5: Fahrlehrer berechtigt, Fahrzeug passt zur Klasse der Ausbildung
-- R10: ein Schüler hat keine zwei Fahrstunden zur selben Zeit, auch nicht über verschiedene Ausbildungen
CREATE FUNCTION fahrstunde_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_klasse   integer;
    v_schueler integer;
BEGIN
    SELECT klasse_id, schueler_id INTO v_klasse, v_schueler
    FROM fahrschule.ausbildung WHERE ausbildung_id = NEW.ausbildung_id;

    IF NEW.status <> 'abgesagt' AND EXISTS (
           SELECT 1
           FROM fahrschule.fahrstunde f
           JOIN fahrschule.ausbildung a ON a.ausbildung_id = f.ausbildung_id
           WHERE a.schueler_id = v_schueler
             AND f.fahrstunde_id <> NEW.fahrstunde_id
             AND f.status <> 'abgesagt'
             AND tsrange(f.beginn, f.beginn + f.dauer_min * interval '1 minute')
              && tsrange(NEW.beginn, NEW.beginn + NEW.dauer_min * interval '1 minute')) THEN
        RAISE EXCEPTION 'R10: Schüler % hat zur selben Zeit schon eine Fahrstunde', v_schueler;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM fahrschule.fahrlehrer_berechtigung
                   WHERE fahrlehrer_id = NEW.fahrlehrer_id AND klasse_id = v_klasse) THEN
        RAISE EXCEPTION 'R4: Fahrlehrer % hat keine Berechtigung für Klasse %', NEW.fahrlehrer_id, v_klasse;
    END IF;

    IF (SELECT klasse_id FROM fahrschule.fahrzeug WHERE fahrzeug_id = NEW.fahrzeug_id) <> v_klasse THEN
        RAISE EXCEPTION 'R5: Fahrzeug % passt nicht zur Klasse %', NEW.fahrzeug_id, v_klasse;
    END IF;

    RETURN NEW;
END $$;

CREATE TRIGGER fahrstunde_pruefen
    BEFORE INSERT OR UPDATE ON fahrstunde
    FOR EACH ROW EXECUTE FUNCTION fahrstunde_pruefen();

-- R2 + R3 (Teil 2) + R9 Wiederholungsfrist
-- R10: ein Schüler hat keine zwei Prüfungen zur selben Zeit (natürlicher Schlüssel SchuelerNr, Datum, Uhrzeit)
CREATE FUNCTION pruefung_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT 1
               FROM fahrschule.pruefung p
               JOIN fahrschule.ausbildung a     ON a.ausbildung_id = p.ausbildung_id
               JOIN fahrschule.ausbildung a_neu ON a_neu.ausbildung_id = NEW.ausbildung_id
               WHERE a.schueler_id = a_neu.schueler_id
                 AND p.pruefung_id <> NEW.pruefung_id
                 AND p.datum = NEW.datum AND p.uhrzeit = NEW.uhrzeit) THEN
        RAISE EXCEPTION 'R10: Schüler hat am % um % schon eine Prüfung', NEW.datum, NEW.uhrzeit;
    END IF;

    -- R3: nach einem bestandenen Versuch kein weiterer Versuch derselben Art
    IF EXISTS (SELECT 1 FROM fahrschule.pruefung p
               WHERE p.ausbildung_id = NEW.ausbildung_id AND p.art = NEW.art
                 AND p.bestanden AND p.pruefung_id <> NEW.pruefung_id
                 AND (p.datum, p.uhrzeit) < (NEW.datum, NEW.uhrzeit)) THEN
        RAISE EXCEPTION 'R3: % ist für Ausbildung % bereits bestanden', NEW.art, NEW.ausbildung_id;
    END IF;

    -- R2: Praxis nur nach bestandener Theorie
    IF NEW.art = 'Praxis' AND NOT EXISTS (
               SELECT 1 FROM fahrschule.pruefung p
               WHERE p.ausbildung_id = NEW.ausbildung_id AND p.art = 'Theorie'
                 AND p.bestanden AND p.datum < NEW.datum) THEN
        RAISE EXCEPTION 'R2: Praxisprüfung ohne bestandene Theorie (Ausbildung %)', NEW.ausbildung_id;
    END IF;

    -- R9: Wiederholungsfrist, mindestens 14 Tage nach einem nicht bestandenen Versuch
    IF EXISTS (SELECT 1 FROM fahrschule.pruefung p
               WHERE p.ausbildung_id = NEW.ausbildung_id AND p.art = NEW.art
                 AND NOT p.bestanden AND p.pruefung_id <> NEW.pruefung_id
                 AND p.datum <= NEW.datum AND p.datum > NEW.datum - 14) THEN
        RAISE EXCEPTION 'R9: Wiederholungsfrist von 14 Tagen nicht eingehalten (Ausbildung %)', NEW.ausbildung_id;
    END IF;

    RETURN NEW;
END $$;

CREATE TRIGGER pruefung_pruefen
    BEFORE INSERT OR UPDATE ON pruefung
    FOR EACH ROW EXECUTE FUNCTION pruefung_pruefen();

-- ---------------------------------------------------------------------
-- Abgeleitete Sichten (Knacknuss: Ausbildungsstand wird nicht gespeichert)
-- ---------------------------------------------------------------------

-- Versuchsnummer je Prüfungsart
CREATE VIEW v_pruefung_versuch AS
SELECT p.*,
       ROW_NUMBER() OVER (PARTITION BY p.ausbildung_id, p.art
                          ORDER BY p.datum, p.uhrzeit) AS versuch_nr
FROM pruefung p;

-- Ausbildungsstand zu einem beliebigen Stichtag
CREATE FUNCTION ausbildungsstand(p_stichtag timestamp DEFAULT now()::timestamp)
RETURNS TABLE (
    ausbildung_id        integer,
    schueler_id          integer,
    klasse               varchar,
    einheiten_gesamt     bigint,
    sonderfahrten_offen  bigint,
    theorie_bestanden    boolean,
    praxis_bestanden     boolean,
    praxis_versuche      bigint,
    phase                text
)
LANGUAGE sql STABLE AS $$
    WITH st AS (
        SELECT f.ausbildung_id, f.stundenart_id, SUM(f.dauer_min) / 45 AS einheiten
        FROM fahrschule.fahrstunde f
        WHERE f.status = 'durchgeführt'
          AND f.beginn < p_stichtag
        GROUP BY f.ausbildung_id, f.stundenart_id
    ),
    gesamt AS (
        SELECT st.ausbildung_id, SUM(st.einheiten)::bigint AS einheiten
        FROM st
        GROUP BY st.ausbildung_id
    ),
    offen AS (
        SELECT a.ausbildung_id,
               SUM(GREATEST(pf.mindest_einheiten - COALESCE(st.einheiten, 0), 0))::bigint AS sonderfahrten_offen
        FROM fahrschule.ausbildung a
        JOIN fahrschule.pflichtstunden pf ON pf.klasse_id = a.klasse_id
        LEFT JOIN st ON st.ausbildung_id = a.ausbildung_id
                    AND st.stundenart_id = pf.stundenart_id
        GROUP BY a.ausbildung_id
    ),
    pr AS (
        SELECT p.ausbildung_id,
               BOOL_OR(p.art = 'Theorie' AND p.bestanden)   AS theorie_bestanden,
               BOOL_OR(p.art = 'Praxis'  AND p.bestanden)   AS praxis_bestanden,
               COUNT(*) FILTER (WHERE p.art = 'Praxis')     AS praxis_versuche
        FROM fahrschule.pruefung p
        WHERE p.datum + p.uhrzeit < p_stichtag
        GROUP BY p.ausbildung_id
    )
    SELECT a.ausbildung_id,
           a.schueler_id,
           k.kuerzel,
           COALESCE(g.einheiten, 0),
           COALESCE(o.sonderfahrten_offen, 0),
           COALESCE(pr.theorie_bestanden, false),
           COALESCE(pr.praxis_bestanden, false),
           COALESCE(pr.praxis_versuche, 0),
           CASE
               WHEN COALESCE(pr.praxis_bestanden, false)               THEN 'abgeschlossen'
               WHEN a.abbruch_am IS NOT NULL AND a.abbruch_am < p_stichtag THEN 'abgebrochen'
               WHEN COALESCE(pr.theorie_bestanden, false)              THEN 'praktische Ausbildung'
               ELSE 'Grundausbildung'
           END
    FROM fahrschule.ausbildung a
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    LEFT JOIN gesamt g ON g.ausbildung_id = a.ausbildung_id
    LEFT JOIN offen  o ON o.ausbildung_id = a.ausbildung_id
    LEFT JOIN pr        ON pr.ausbildung_id = a.ausbildung_id
    WHERE a.beginn_am < p_stichtag
$$;

-- Bequeme Sicht auf den heutigen Stand
CREATE VIEW v_ausbildungsstand_heute AS
SELECT * FROM ausbildungsstand();

-- ---------------------------------------------------------------------
-- Referenzdaten (fest, keine Musterdaten)
-- Pflicht-Sonderfahrten nach Fahrschüler-Ausbildungsordnung, je 45 Minuten
-- ---------------------------------------------------------------------

INSERT INTO ausbildungsklasse (kuerzel, bezeichnung, mindestalter) VALUES
    ('B',  'Pkw bis 3,5 t',                       18),
    ('BE', 'Pkw mit Anhänger',                    18),
    ('A2', 'Motorrad bis 35 kW',                  18),
    ('A',  'Motorrad unbeschränkt (Direkteinstieg)', 24);

INSERT INTO stundenart (bezeichnung, ist_sonderfahrt) VALUES
    ('Übungsfahrt',     false),
    ('Überland',        true),
    ('Autobahn',        true),
    ('Dämmerung/Nacht', true);

INSERT INTO pflichtstunden (klasse_id, stundenart_id, mindest_einheiten)
SELECT k.klasse_id, s.stundenart_id, v.anzahl
FROM (VALUES ('B',  'Überland', 5), ('B',  'Autobahn', 4), ('B',  'Dämmerung/Nacht', 3),
             ('A2', 'Überland', 5), ('A2', 'Autobahn', 4), ('A2', 'Dämmerung/Nacht', 3),
             ('A',  'Überland', 5), ('A',  'Autobahn', 4), ('A',  'Dämmerung/Nacht', 3),
             ('BE', 'Überland', 3), ('BE', 'Autobahn', 1), ('BE', 'Dämmerung/Nacht', 1)
     ) AS v(kuerzel, art, anzahl)
JOIN ausbildungsklasse k ON k.kuerzel = v.kuerzel
JOIN stundenart s        ON s.bezeichnung = v.art;
