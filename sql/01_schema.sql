-- =====================================================================
-- Fahrschule · Datenbankschema (PostgreSQL / Supabase)
-- DABA-Punkt 4 · Relationales Modell in 3NF, siehe docs/04_relationales_modell.md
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
    ort_id         integer      REFERENCES ort,
    telefon        varchar(30),
    email          varchar(120),
    angemeldet_am  date         NOT NULL,
    -- Kontoinformationen für das Lastschriftmandat (freiwillig). Kontoinhaber z. B. die Eltern;
    -- leer heißt: Schüler ist selbst Kontoinhaber.
    iban           varchar(34)  CHECK (iban ~ '^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$'),
    kontoinhaber   varchar(100),
    CHECK (kontoinhaber IS NULL OR iban IS NOT NULL)
);

-- Fahrlehrerlaubnisklassen: A (Zweiräder) und B (Pkw, auch mit Anhänger)
CREATE TABLE lehrberechtigung (
    lehrberechtigung_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kuerzel              varchar(2)   NOT NULL UNIQUE,
    bezeichnung          varchar(80)  NOT NULL
);

-- Fahrerlaubnisklassen, wie sie im Führerschein stehen (AM, A1, A2, A, B, BE). Eine Ausbildungsklasse führt zu genau
-- einer davon; mehrere Ausbildungswege können zur selben führen (A als Direkteinstieg, als A80 oder als Aufstieg von A2).
CREATE TABLE fahrerlaubnisklasse (
    fahrerlaubnisklasse_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kuerzel                 varchar(3)   NOT NULL UNIQUE,
    bezeichnung             varchar(80)  NOT NULL
);

CREATE TABLE ausbildungsklasse (
    klasse_id            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kuerzel              varchar(12)  NOT NULL UNIQUE,
    bezeichnung          varchar(80)  NOT NULL,
    mindestalter         smallint     NOT NULL CHECK (mindestalter BETWEEN 15 AND 30),
    lehrberechtigung_id  integer      NOT NULL REFERENCES lehrberechtigung,   -- welche Lehrberechtigung man zum Ausbilden braucht
    mit_anhaenger        boolean      NOT NULL DEFAULT false,                 -- true: Fahrstunden und Praxisprüfung mit Anhänger (BE)
    mit_begleitfahrzeug  boolean      NOT NULL DEFAULT false,                 -- true: Fahrlehrer fährt im eigenen Fahrzeug hinterher (Zweiräder)
    bf17_moeglich        boolean      NOT NULL DEFAULT false,                 -- true: begleitetes Fahren ab 17 möglich (B, B197, B78)
    fahrerlaubnisklasse_id  integer   NOT NULL REFERENCES fahrerlaubnisklasse, -- welche Klasse man am Ende im Führerschein hat
    voraussetzung_id     integer      REFERENCES fahrerlaubnisklasse,         -- Fahrerlaubnis, die man schon haben muss (R16)
    voraussetzung_monate smallint     NOT NULL DEFAULT 0 CHECK (voraussetzung_monate >= 0),  -- wie lange schon (Aufstieg: 24)
    theorie_noetig       boolean      NOT NULL DEFAULT true,                  -- false: nur praktische Prüfung (BE, Aufstieg)
    theorie_grundstoff   smallint     NOT NULL DEFAULT 0 CHECK (theorie_grundstoff >= 0),    -- Pflicht-Doppelstunden Grundstoff
    theorie_zusatzstoff  smallint     NOT NULL DEFAULT 0 CHECK (theorie_zusatzstoff >= 0),   -- Pflicht-Doppelstunden Zusatzstoff
    CHECK (voraussetzung_id IS NOT NULL OR voraussetzung_monate = 0),
    CHECK (theorie_noetig OR (theorie_grundstoff = 0 AND theorie_zusatzstoff = 0))
);

-- Arten von Nachweisen für die Prüfung und wie lange sie gelten
CREATE TABLE nachweisart (
    nachweisart_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    bezeichnung     varchar(40)  NOT NULL UNIQUE,
    gueltig_monate  smallint     CHECK (gueltig_monate > 0)          -- leer heißt: unbegrenzt gültig
);

CREATE TABLE fahrlehrer (
    fahrlehrer_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vorname        varchar(50)  NOT NULL,
    nachname       varchar(50)  NOT NULL,
    eintritt_am    date         NOT NULL,
    austritt_am    date,
    CHECK (austritt_am IS NULL OR austritt_am >= eintritt_am)
);

-- Ein Anhänger ist ein eigenes Fahrzeug mit Kennzeichen, Marke und Modell (nicht "Pkw mit Anhänger").
CREATE TABLE fahrzeug (
    fahrzeug_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kennzeichen     varchar(12)  NOT NULL UNIQUE,
    fahrzeugart     varchar(15)  NOT NULL
                    CHECK (fahrzeugart IN ('Pkw', 'Motorrad', 'Leichtkraftrad', 'Kleinkraftrad', 'Anhänger')),
    marke           varchar(40)  NOT NULL,
    modell          varchar(40)  NOT NULL,
    getriebe        varchar(15)  CHECK (getriebe IN ('Schaltgetriebe', 'Automatik')),
    in_betrieb_ab   date         NOT NULL,
    in_betrieb_bis  date,
    CHECK ((fahrzeugart = 'Anhänger') = (getriebe IS NULL)),         -- jedes Kraftfahrzeug hat ein Getriebe, ein Anhänger nicht
    CHECK (in_betrieb_bis IS NULL OR in_betrieb_bis >= in_betrieb_ab)
);

CREATE TABLE stundenart (
    stundenart_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    bezeichnung        varchar(40)   NOT NULL UNIQUE,
    ist_sonderfahrt    boolean       NOT NULL,
    verguetungsfaktor  numeric(3,2)  NOT NULL DEFAULT 1.00 CHECK (verguetungsfaktor > 0)   -- Lohn des Fahrlehrers, 1.00 = normale Stunde
);

-- Themen des Theorieunterrichts (je 90 Minuten). Grundstoff gilt für alle, Zusatzstoff für Pkw (B) oder Zweirad (A).
CREATE TABLE thema (
    thema_id             integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nummer               smallint     NOT NULL UNIQUE,
    bezeichnung          varchar(80)  NOT NULL,
    stoff                varchar(12)  NOT NULL CHECK (stoff IN ('Grundstoff', 'Zusatzstoff')),
    lehrberechtigung_id  integer      REFERENCES lehrberechtigung,             -- nur bei Zusatzstoff
    CHECK ((stoff = 'Zusatzstoff') = (lehrberechtigung_id IS NOT NULL))
);

-- n:m Fahrlehrer <-> Lehrberechtigung (A, B)
CREATE TABLE fahrlehrer_berechtigung (
    fahrlehrer_id        integer  NOT NULL REFERENCES fahrlehrer,
    lehrberechtigung_id  integer  NOT NULL REFERENCES lehrberechtigung,
    erteilt_am           date     NOT NULL,
    PRIMARY KEY (fahrlehrer_id, lehrberechtigung_id)
);

-- n:m Fahrzeug <-> Ausbildungsklasse: Für welche Klassen darf ein Fahrzeug eingesetzt werden?
-- Beispiel: Ein Automatik-Pkw dient für B78 und B197, ein Schaltwagen für B, für die Schaltwagen-Stunden
-- von B197 und als Zugfahrzeug für BE. Ein Anhänger ist nur für BE zugelassen.
CREATE TABLE fahrzeug_klasse (
    fahrzeug_id  integer  NOT NULL REFERENCES fahrzeug,
    klasse_id    integer  NOT NULL REFERENCES ausbildungsklasse,
    PRIMARY KEY (fahrzeug_id, klasse_id)
);

-- n:m Ausbildungsklasse <-> Stundenart (Pflichtstunden)
CREATE TABLE pflichtstunden (
    klasse_id          integer   NOT NULL REFERENCES ausbildungsklasse,
    stundenart_id      integer   NOT NULL REFERENCES stundenart,
    mindest_einheiten  smallint  NOT NULL CHECK (mindest_einheiten > 0),  -- 45-Minuten-Einheiten
    PRIMARY KEY (klasse_id, stundenart_id)
);

-- Preise und Gebühren je Klasse mit Gültigkeitsbeginn (Preishistorie).
-- Was eine Ausbildung kostet, wird nicht gespeichert, sondern aus Leistungen und gültigem Preis berechnet (v_kontostand).
CREATE TABLE preis (
    preis_id       integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    klasse_id      integer       NOT NULL REFERENCES ausbildungsklasse,
    leistung       varchar(25)   NOT NULL
                   CHECK (leistung IN ('Grundbetrag', 'Fahrstunde',                       -- Preise der Fahrschule
                                       'Vorstellung Theorie', 'Vorstellung Praxis',
                                       'Prüfgebühr Theorie', 'Prüfgebühr Praxis')),      -- Gebühren von TÜV/DEKRA
    stundenart_id  integer       REFERENCES stundenart,                                   -- nur bei Fahrstunde
    betrag         numeric(7,2)  NOT NULL CHECK (betrag > 0),                           -- bei Fahrstunde je 45 Minuten
    gueltig_ab     date          NOT NULL,
    CHECK ((leistung = 'Fahrstunde') = (stundenart_id IS NOT NULL)),
    UNIQUE NULLS NOT DISTINCT (klasse_id, leistung, stundenart_id, gueltig_ab)
);

-- ---------------------------------------------------------------------
-- Bewegungsdaten
-- ---------------------------------------------------------------------

-- Nachweise eines Schülers (Sehtest, Erste-Hilfe-Kurs). Sie gehören zum Schüler, nicht zur Ausbildung:
-- Wer nach B noch A2 macht, legt keinen neuen Erste-Hilfe-Kurs vor, braucht aber unter Umständen einen neuen Sehtest.
CREATE TABLE nachweis (
    nachweis_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    schueler_id      integer      NOT NULL REFERENCES fahrschueler,
    nachweisart_id   integer      NOT NULL REFERENCES nachweisart,
    datum            date         NOT NULL,                            -- Tag des Sehtests bzw. des Kurses
    ausgestellt_von  varchar(80)  NOT NULL,                            -- Optiker, Hilfsorganisation
    UNIQUE (schueler_id, nachweisart_id, datum)
);

-- Fahrerlaubnisse, die ein Schüler mitbringt (woanders erworben). Was er bei uns bestanden hat, steht in PRUEFUNG.
CREATE TABLE vorbesitz (
    schueler_id             integer  NOT NULL REFERENCES fahrschueler,
    fahrerlaubnisklasse_id  integer  NOT NULL REFERENCES fahrerlaubnisklasse,
    erteilt_am              date     NOT NULL,
    PRIMARY KEY (schueler_id, fahrerlaubnisklasse_id)
);

CREATE TABLE ausbildung (
    ausbildung_id       integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    schueler_id         integer  NOT NULL REFERENCES fahrschueler,
    klasse_id           integer  NOT NULL REFERENCES ausbildungsklasse,
    stammfahrlehrer_id  integer  NOT NULL REFERENCES fahrlehrer,
    beginn_am           date     NOT NULL,
    abbruch_am          date,
    begleitetes_fahren  boolean  NOT NULL DEFAULT false,      -- BF17: Mindestalter 17 statt 18, bis 18 nur mit Begleitperson
    UNIQUE (schueler_id, klasse_id, beginn_am),
    CHECK (abbruch_am IS NULL OR abbruch_am >= beginn_am)
);

CREATE TABLE fahrstunde (
    fahrstunde_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ausbildung_id  integer    NOT NULL REFERENCES ausbildung,
    fahrlehrer_id  integer    NOT NULL REFERENCES fahrlehrer,
    fahrzeug_id    integer    NOT NULL REFERENCES fahrzeug,
    anhaenger_id   integer    REFERENCES fahrzeug,                                                       -- nur bei Klassen mit Anhänger (R11)
    begleitfahrzeug_id integer REFERENCES fahrzeug,                                                      -- nur bei Zweirädern: Fahrzeug des Fahrlehrers (R20)
    stundenart_id  integer    NOT NULL REFERENCES stundenart,
    beginn         timestamp  NOT NULL,
    dauer_min      smallint   NOT NULL CHECK (dauer_min IN (45, 90)),                                     -- R7
    status         varchar(20) NOT NULL DEFAULT 'durchgeführt'
                   CHECK (status IN ('durchgeführt', 'abgesagt', 'nicht erschienen')),                    -- R7
    -- R6: kein Fahrlehrer, kein Fahrzeug, kein Anhänger und kein Begleitfahrzeug in zwei Stunden gleichzeitig
    -- (abgesagte zählen nicht). Ob ein Fahrzeug zugleich Begleitfahrzeug einer anderen Stunde ist, prüft der Trigger.
    EXCLUDE USING gist (fahrlehrer_id WITH =,
                        tsrange(beginn, beginn + dauer_min * interval '1 minute') WITH &&)
            WHERE (status <> 'abgesagt'),
    EXCLUDE USING gist (fahrzeug_id WITH =,
                        tsrange(beginn, beginn + dauer_min * interval '1 minute') WITH &&)
            WHERE (status <> 'abgesagt'),
    EXCLUDE USING gist (anhaenger_id WITH =,
                        tsrange(beginn, beginn + dauer_min * interval '1 minute') WITH &&)
            WHERE (status <> 'abgesagt' AND anhaenger_id IS NOT NULL),
    EXCLUDE USING gist (begleitfahrzeug_id WITH =,
                        tsrange(beginn, beginn + dauer_min * interval '1 minute') WITH &&)
            WHERE (status <> 'abgesagt' AND begleitfahrzeug_id IS NOT NULL),
    CHECK (anhaenger_id IS NULL OR anhaenger_id <> fahrzeug_id),
    CHECK (begleitfahrzeug_id IS NULL OR begleitfahrzeug_id <> fahrzeug_id)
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
    anhaenger_id   integer      REFERENCES fahrzeug,                    -- nur Praxis in Klassen mit Anhänger (R11)
    begleitfahrzeug_id integer  REFERENCES fahrzeug,                    -- nur Praxis bei Zweirädern (R20)
    UNIQUE (ausbildung_id, art, datum, uhrzeit),
    -- R1: Theorie ohne, Praxis mit Fahrlehrer und Fahrzeug
    CHECK (   (art = 'Theorie' AND fahrlehrer_id IS NULL     AND fahrzeug_id IS NULL AND anhaenger_id IS NULL
                               AND begleitfahrzeug_id IS NULL)
           OR (art = 'Praxis'  AND fahrlehrer_id IS NOT NULL AND fahrzeug_id IS NOT NULL)),
    CHECK (begleitfahrzeug_id IS NULL OR begleitfahrzeug_id <> fahrzeug_id)
);

-- Theorieunterricht: eine Doppelstunde im Schulungsraum. Es gibt nur einen Raum, also nie zwei Stunden gleichzeitig.
CREATE TABLE theoriestunde (
    theoriestunde_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    thema_id          integer    NOT NULL REFERENCES thema,
    fahrlehrer_id     integer    NOT NULL REFERENCES fahrlehrer,
    beginn            timestamp  NOT NULL,
    dauer_min         smallint   NOT NULL DEFAULT 90 CHECK (dauer_min = 90),
    EXCLUDE USING gist (tsrange(beginn, beginn + dauer_min * interval '1 minute') WITH &&)       -- R18: ein Raum
);

-- n:m Ausbildung <-> Theoriestunde: wer an welcher Theoriestunde teilgenommen hat
CREATE TABLE anwesenheit (
    ausbildung_id     integer  NOT NULL REFERENCES ausbildung,
    theoriestunde_id  integer  NOT NULL REFERENCES theoriestunde,
    PRIMARY KEY (ausbildung_id, theoriestunde_id)
);

-- Begleitpersonen beim begleiteten Fahren ab 17 (BF17). Sie stehen in der Prüfungsbescheinigung,
-- deshalb hängen sie an der Ausbildung. Bedingungen siehe R15.
CREATE TABLE begleitperson (
    begleitperson_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ausbildung_id         integer      NOT NULL REFERENCES ausbildung,
    vorname               varchar(50)  NOT NULL,
    nachname              varchar(50)  NOT NULL,
    geburtsdatum          date         NOT NULL,
    fuehrerschein_b_seit  date         NOT NULL,
    CHECK (fuehrerschein_b_seit > geburtsdatum)
);

-- Zahlungseingänge je Ausbildung. Der offene Betrag wird berechnet (v_kontostand), nicht gespeichert.
CREATE TABLE zahlung (
    zahlung_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ausbildung_id  integer       NOT NULL REFERENCES ausbildung,
    datum          date          NOT NULL,
    betrag         numeric(8,2)  NOT NULL CHECK (betrag > 0),
    zahlart        varchar(15)   NOT NULL CHECK (zahlart IN ('Überweisung', 'Lastschrift', 'bar', 'EC-Karte'))
);

-- Gespeicherter Ausbildungsstand: eine Zeile je begonnener Ausbildung. Die Werte sind redundant, sie ergeben sich
-- aus Fahrstunden, Prüfungen, Anwesenheit und Nachweisen. Trigger halten die Tabelle nach jeder Änderung aktuell
-- (ausbildungsstand_aktualisieren), von Hand schreibt niemand hinein. aktualisiert_am sagt, auf welchen Zeitpunkt
-- sich der Stand bezieht; den Stand zu einem anderen Stichtag berechnet die Funktion ausbildungsstand_am.
CREATE TABLE ausbildungsstand (
    ausbildung_id         integer      PRIMARY KEY REFERENCES ausbildung ON DELETE CASCADE,
    einheiten_gesamt      integer      NOT NULL CHECK (einheiten_gesamt >= 0),        -- durchgeführte 45-Minuten-Einheiten
    pflichtstunden_offen  integer      NOT NULL CHECK (pflichtstunden_offen >= 0),    -- fehlende Pflicht-Einheiten
    theorie_bestanden     boolean      NOT NULL,
    praxis_bestanden      boolean      NOT NULL,
    praxis_versuche       integer      NOT NULL CHECK (praxis_versuche >= 0),
    theoriestunden        integer      NOT NULL CHECK (theoriestunden >= 0),          -- besuchte Theoriestunden
    theorie_themen_offen  integer      NOT NULL CHECK (theorie_themen_offen >= 0),    -- fehlende Pflichtthemen
    nachweise_ok          boolean      NOT NULL,                                      -- Sehtest und Erste Hilfe gültig
    phase                 varchar(25)  NOT NULL
                          CHECK (phase IN ('Grundausbildung', 'praktische Ausbildung', 'abgeschlossen', 'abgebrochen')),
    naechster_schritt     varchar(60),                                                -- leer, wenn abgeschlossen oder abgebrochen
    aktualisiert_am       timestamp    NOT NULL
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
CREATE INDEX ON zahlung (ausbildung_id);
CREATE INDEX ON nachweis (schueler_id, nachweisart_id, datum);
CREATE INDEX ON begleitperson (ausbildung_id);
CREATE INDEX ON theoriestunde (fahrlehrer_id, beginn);
CREATE INDEX ON anwesenheit (theoriestunde_id);

-- ---------------------------------------------------------------------
-- Geschäftsregeln als Trigger
-- ---------------------------------------------------------------------

-- Seit wann hat ein Schüler eine Fahrerlaubnisklasse? Mitgebracht (VORBESITZ) oder bei uns bestanden (Praxisprüfung).
CREATE FUNCTION fahrerlaubnis_seit(p_schueler integer, p_fahrerlaubnisklasse integer) RETURNS date
LANGUAGE sql STABLE AS $$
    SELECT LEAST(
        (SELECT v.erteilt_am FROM fahrschule.vorbesitz v
         WHERE v.schueler_id = p_schueler AND v.fahrerlaubnisklasse_id = p_fahrerlaubnisklasse),
        (SELECT min(p.datum)
         FROM fahrschule.pruefung p
         JOIN fahrschule.ausbildung a        ON a.ausbildung_id = p.ausbildung_id
         JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
         WHERE a.schueler_id = p_schueler AND k.fahrerlaubnisklasse_id = p_fahrerlaubnisklasse
           AND p.art = 'Praxis' AND p.bestanden))
$$;

-- Hat ein Schüler an einem Tag alle Nachweise und sind sie noch gültig?
-- Ein Nachweis zählt, wenn er vor dem Tag liegt und (falls befristet) am Tag noch nicht abgelaufen ist.
CREATE FUNCTION nachweise_gueltig(p_schueler integer, p_tag date) RETURNS boolean
LANGUAGE sql STABLE AS $$
    SELECT NOT EXISTS (
        SELECT 1
        FROM fahrschule.nachweisart na
        WHERE NOT EXISTS (
            SELECT 1
            FROM fahrschule.nachweis n
            WHERE n.schueler_id = p_schueler
              AND n.nachweisart_id = na.nachweisart_id
              AND n.datum < p_tag
              AND (na.gueltig_monate IS NULL
                   OR n.datum + na.gueltig_monate * interval '1 month' >= p_tag)))
$$;

-- Ab welchem Tag ist ein Schüler für seine Ausbildung alt genug? Bei BF17 gilt 17 statt des Mindestalters der Klasse.
CREATE FUNCTION mindestalter_erreicht_am(p_ausbildung integer) RETURNS date
LANGUAGE sql STABLE AS $$
    SELECT (s.geburtsdatum
            + (CASE WHEN a.begleitetes_fahren THEN 17 ELSE k.mindestalter END) * interval '1 year')::date
    FROM fahrschule.ausbildung a
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    JOIN fahrschule.fahrschueler s      ON s.schueler_id = a.schueler_id
    WHERE a.ausbildung_id = p_ausbildung
$$;

-- R14 (Teil 1): Ausbildungsbeginn frühestens 6 Monate vor dem Mindestalter
-- R15 (Teil 1): begleitetes Fahren nur in Klassen, die es erlauben
CREATE FUNCTION ausbildung_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_mindestalter  smallint;
    v_bf17          boolean;
    v_geburt        date;
BEGIN
    SELECT k.mindestalter, k.bf17_moeglich INTO v_mindestalter, v_bf17
    FROM fahrschule.ausbildungsklasse k WHERE k.klasse_id = NEW.klasse_id;
    SELECT geburtsdatum INTO v_geburt FROM fahrschule.fahrschueler WHERE schueler_id = NEW.schueler_id;

    IF NEW.begleitetes_fahren AND NOT v_bf17 THEN
        RAISE EXCEPTION 'R15: Klasse % erlaubt kein begleitetes Fahren', NEW.klasse_id;
    END IF;
    IF NEW.beginn_am < v_geburt + (CASE WHEN NEW.begleitetes_fahren THEN 17 ELSE v_mindestalter END) * interval '1 year'
                                - interval '6 months' THEN
        RAISE EXCEPTION 'R14: Ausbildungsbeginn am % liegt mehr als 6 Monate vor dem Mindestalter', NEW.beginn_am;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER ausbildung_pruefen
    BEFORE INSERT OR UPDATE ON ausbildung
    FOR EACH ROW EXECUTE FUNCTION ausbildung_pruefen();

-- R15 (Teil 2): Begleitperson nur bei BF17, mindestens 30 Jahre alt und seit mindestens 5 Jahren Führerschein B
-- (jeweils zu Beginn der Ausbildung)
CREATE FUNCTION begleitperson_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_bf17    boolean;
    v_beginn  date;
BEGIN
    SELECT begleitetes_fahren, beginn_am INTO v_bf17, v_beginn
    FROM fahrschule.ausbildung WHERE ausbildung_id = NEW.ausbildung_id;
    IF NOT v_bf17 THEN
        RAISE EXCEPTION 'R15: Ausbildung % ist kein begleitetes Fahren', NEW.ausbildung_id;
    END IF;
    IF NEW.geburtsdatum > v_beginn - interval '30 years' THEN
        RAISE EXCEPTION 'R15: Begleitperson ist jünger als 30 Jahre';
    END IF;
    IF NEW.fuehrerschein_b_seit > v_beginn - interval '5 years' THEN
        RAISE EXCEPTION 'R15: Begleitperson hat den Führerschein B noch keine 5 Jahre';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER begleitperson_pruefen
    BEFORE INSERT OR UPDATE ON begleitperson
    FOR EACH ROW EXECUTE FUNCTION begleitperson_pruefen();

-- R4, R5, R11, R20 für Fahrstunden und Praxisprüfungen: Fahrlehrer berechtigt, Fahrzeug, Anhänger,
-- Begleitfahrzeug und Stundenart passen zur Klasse
CREATE FUNCTION einsatz_pruefen(p_klasse integer, p_fahrlehrer integer, p_fahrzeug integer,
                                p_anhaenger integer, p_begleitfahrzeug integer,
                                p_stundenart integer DEFAULT NULL) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE
    v_art       varchar;
    v_getriebe  varchar;
BEGIN
    -- R4: Fahrlehrer hat die Lehrberechtigung (A oder B), die die Klasse verlangt
    IF NOT EXISTS (SELECT 1
                   FROM fahrschule.fahrlehrer_berechtigung b
                   JOIN fahrschule.ausbildungsklasse k ON k.lehrberechtigung_id = b.lehrberechtigung_id
                   WHERE b.fahrlehrer_id = p_fahrlehrer AND k.klasse_id = p_klasse) THEN
        RAISE EXCEPTION 'R4: Fahrlehrer % hat keine Lehrberechtigung für Klasse %', p_fahrlehrer, p_klasse;
    END IF;

    -- R5: Fahrzeug ist für die Klasse zugelassen und kein Anhänger; Schaltwagen-Stunden (B197) im Schaltwagen;
    -- bei AM keine Sonderfahrten (der Roller fährt höchstens 45 km/h)
    SELECT fahrzeugart, getriebe INTO v_art, v_getriebe FROM fahrschule.fahrzeug WHERE fahrzeug_id = p_fahrzeug;
    IF v_art = 'Anhänger' OR NOT EXISTS (SELECT 1 FROM fahrschule.fahrzeug_klasse
                                         WHERE fahrzeug_id = p_fahrzeug AND klasse_id = p_klasse) THEN
        RAISE EXCEPTION 'R5: Fahrzeug % ist für Klasse % nicht zugelassen', p_fahrzeug, p_klasse;
    END IF;
    IF p_stundenart IS NOT NULL
       AND (SELECT bezeichnung FROM fahrschule.stundenart WHERE stundenart_id = p_stundenart) = 'Schaltwagen'
       AND v_getriebe IS DISTINCT FROM 'Schaltgetriebe' THEN
        RAISE EXCEPTION 'R5: Schaltwagen-Stunde mit Fahrzeug % ohne Schaltgetriebe', p_fahrzeug;
    END IF;
    IF p_stundenart IS NOT NULL
       AND (SELECT ist_sonderfahrt FROM fahrschule.stundenart WHERE stundenart_id = p_stundenart)
       AND (SELECT kuerzel FROM fahrschule.ausbildungsklasse WHERE klasse_id = p_klasse) = 'AM' THEN
        RAISE EXCEPTION 'R5: In Klasse AM gibt es keine Sonderfahrten';
    END IF;

    -- R11: Klassen mit Anhänger brauchen genau einen Anhänger, der für die Klasse zugelassen ist, alle anderen keinen
    IF (SELECT mit_anhaenger FROM fahrschule.ausbildungsklasse WHERE klasse_id = p_klasse) THEN
        IF p_anhaenger IS NULL
           OR (SELECT fahrzeugart FROM fahrschule.fahrzeug WHERE fahrzeug_id = p_anhaenger) <> 'Anhänger'
           OR NOT EXISTS (SELECT 1 FROM fahrschule.fahrzeug_klasse
                          WHERE fahrzeug_id = p_anhaenger AND klasse_id = p_klasse) THEN
            RAISE EXCEPTION 'R11: Klasse % braucht einen zugelassenen Anhänger', p_klasse;
        END IF;
    ELSIF p_anhaenger IS NOT NULL THEN
        RAISE EXCEPTION 'R11: Klasse % wird ohne Anhänger ausgebildet', p_klasse;
    END IF;

    -- R20: Bei Zweirädern fährt der Fahrlehrer in einem eigenen Pkw oder auf einem Motorrad hinterher,
    -- in allen anderen Klassen sitzt er mit im Fahrzeug
    IF (SELECT mit_begleitfahrzeug FROM fahrschule.ausbildungsklasse WHERE klasse_id = p_klasse) THEN
        IF p_begleitfahrzeug IS NULL
           OR (SELECT fahrzeugart FROM fahrschule.fahrzeug WHERE fahrzeug_id = p_begleitfahrzeug)
              NOT IN ('Pkw', 'Motorrad') THEN
            RAISE EXCEPTION 'R20: Klasse % braucht ein Begleitfahrzeug (Pkw oder Motorrad)', p_klasse;
        END IF;
    ELSIF p_begleitfahrzeug IS NOT NULL THEN
        RAISE EXCEPTION 'R20: Klasse % wird ohne Begleitfahrzeug ausgebildet', p_klasse;
    END IF;
END $$;

-- R4, R5, R11, R20 (über einsatz_pruefen)
-- R6 (Teil 2): ein Fahrzeug ist nicht zugleich Fahrzeug der einen und Begleitfahrzeug einer anderen Stunde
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

    -- R18/R19: Fahrlehrer unterrichtet nicht gerade Theorie, Schüler sitzt nicht gerade im Theorieunterricht
    IF NEW.status <> 'abgesagt' AND EXISTS (
           SELECT 1
           FROM fahrschule.theoriestunde t
           LEFT JOIN fahrschule.anwesenheit an ON an.theoriestunde_id = t.theoriestunde_id
           LEFT JOIN fahrschule.ausbildung a   ON a.ausbildung_id = an.ausbildung_id
           WHERE (t.fahrlehrer_id = NEW.fahrlehrer_id OR a.schueler_id = v_schueler)
             AND tsrange(t.beginn, t.beginn + t.dauer_min * interval '1 minute')
              && tsrange(NEW.beginn, NEW.beginn + NEW.dauer_min * interval '1 minute')) THEN
        RAISE EXCEPTION 'R18/R19: Fahrlehrer oder Schüler ist zur selben Zeit im Theorieunterricht';
    END IF;

    IF NEW.status <> 'abgesagt' AND EXISTS (
           SELECT 1
           FROM fahrschule.fahrstunde f
           WHERE f.fahrstunde_id <> NEW.fahrstunde_id
             AND f.status <> 'abgesagt'
             AND (f.fahrzeug_id = NEW.begleitfahrzeug_id OR f.begleitfahrzeug_id = NEW.fahrzeug_id)
             AND tsrange(f.beginn, f.beginn + f.dauer_min * interval '1 minute')
              && tsrange(NEW.beginn, NEW.beginn + NEW.dauer_min * interval '1 minute')) THEN
        RAISE EXCEPTION 'R6: Fahrzeug ist zur selben Zeit schon als Fahrzeug oder Begleitfahrzeug im Einsatz';
    END IF;

    PERFORM fahrschule.einsatz_pruefen(v_klasse, NEW.fahrlehrer_id, NEW.fahrzeug_id,
                                       NEW.anhaenger_id, NEW.begleitfahrzeug_id, NEW.stundenart_id);

    RETURN NEW;
END $$;

CREATE TRIGGER fahrstunde_pruefen
    BEFORE INSERT OR UPDATE ON fahrstunde
    FOR EACH ROW EXECUTE FUNCTION fahrstunde_pruefen();

-- R18: Zusatzstoff unterrichtet nur, wer die passende Lehrberechtigung hat; der Fahrlehrer hat zur selben Zeit
--      keine Fahrstunde (den Raum gibt es nur einmal, das sichert der Exclusion-Constraint)
CREATE FUNCTION theoriestunde_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM fahrschule.thema th
               WHERE th.thema_id = NEW.thema_id AND th.lehrberechtigung_id IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM fahrschule.fahrlehrer_berechtigung b
                                 WHERE b.fahrlehrer_id = NEW.fahrlehrer_id
                                   AND b.lehrberechtigung_id = th.lehrberechtigung_id)) THEN
        RAISE EXCEPTION 'R18: Fahrlehrer % darf diesen Zusatzstoff nicht unterrichten', NEW.fahrlehrer_id;
    END IF;
    IF EXISTS (SELECT 1 FROM fahrschule.fahrstunde f
               WHERE f.fahrlehrer_id = NEW.fahrlehrer_id AND f.status <> 'abgesagt'
                 AND tsrange(f.beginn, f.beginn + f.dauer_min * interval '1 minute')
                  && tsrange(NEW.beginn, NEW.beginn + NEW.dauer_min * interval '1 minute')) THEN
        RAISE EXCEPTION 'R18: Fahrlehrer % hat zur selben Zeit eine Fahrstunde', NEW.fahrlehrer_id;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER theoriestunde_pruefen
    BEFORE INSERT OR UPDATE ON theoriestunde
    FOR EACH ROW EXECUTE FUNCTION theoriestunde_pruefen();

-- R19: Anwesenheit nur in Ausbildungen mit Theorie, während der Ausbildung, beim Zusatzstoff nur das passende
--      (Pkw oder Zweirad) und nicht während einer eigenen Fahrstunde
CREATE FUNCTION anwesenheit_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_a  record;
    v_t  record;
BEGIN
    SELECT a.schueler_id, a.beginn_am, a.abbruch_am, k.theorie_noetig, k.lehrberechtigung_id INTO v_a
    FROM fahrschule.ausbildung a JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    WHERE a.ausbildung_id = NEW.ausbildung_id;
    SELECT t.beginn, t.dauer_min, th.lehrberechtigung_id INTO v_t
    FROM fahrschule.theoriestunde t JOIN fahrschule.thema th ON th.thema_id = t.thema_id
    WHERE t.theoriestunde_id = NEW.theoriestunde_id;

    IF NOT v_a.theorie_noetig THEN
        RAISE EXCEPTION 'R19: Ausbildung % hat keinen Theorieunterricht', NEW.ausbildung_id;
    END IF;
    IF v_t.beginn::date < v_a.beginn_am OR v_t.beginn::date > v_a.abbruch_am THEN
        RAISE EXCEPTION 'R19: Theoriestunde liegt außerhalb der Ausbildung %', NEW.ausbildung_id;
    END IF;
    IF v_t.lehrberechtigung_id IS NOT NULL AND v_t.lehrberechtigung_id <> v_a.lehrberechtigung_id THEN
        RAISE EXCEPTION 'R19: Zusatzstoff passt nicht zur Klasse der Ausbildung %', NEW.ausbildung_id;
    END IF;
    IF EXISTS (SELECT 1 FROM fahrschule.fahrstunde f
               JOIN fahrschule.ausbildung a ON a.ausbildung_id = f.ausbildung_id
               WHERE a.schueler_id = v_a.schueler_id AND f.status <> 'abgesagt'
                 AND tsrange(f.beginn, f.beginn + f.dauer_min * interval '1 minute')
                  && tsrange(v_t.beginn, v_t.beginn + v_t.dauer_min * interval '1 minute')) THEN
        RAISE EXCEPTION 'R19: Schüler hat zur selben Zeit eine Fahrstunde';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER anwesenheit_pruefen
    BEFORE INSERT OR UPDATE ON anwesenheit
    FOR EACH ROW EXECUTE FUNCTION anwesenheit_pruefen();

-- Wie viele verschiedene Themen hat eine Ausbildung bis zu einem Tag besucht? (Grundstoff bzw. passender Zusatzstoff)
CREATE FUNCTION themen_besucht(p_ausbildung integer, p_tag date, p_stoff varchar) RETURNS bigint
LANGUAGE sql STABLE AS $$
    SELECT count(DISTINCT t.thema_id)
    FROM fahrschule.anwesenheit an
    JOIN fahrschule.theoriestunde t ON t.theoriestunde_id = an.theoriestunde_id
    JOIN fahrschule.thema th        ON th.thema_id = t.thema_id
    WHERE an.ausbildung_id = p_ausbildung AND th.stoff = p_stoff AND t.beginn::date < p_tag
$$;

-- R2 + R3 (Teil 2) + R9 Wiederholungsfrist; bei Praxis R4, R5, R11, R20 (über einsatz_pruefen)
-- R10: ein Schüler hat keine zwei Prüfungen zur selben Zeit (natürlicher Schlüssel SchuelerNr, Datum, Uhrzeit)
-- R13: zur Prüfung nur mit gültigem Sehtest und Erste-Hilfe-Kurs (außer bei Klassen mit Voraussetzung, z. B. BE, Aufstieg)
-- R16: Praxisprüfung nur, wenn die vorausgesetzte Fahrerlaubnis lange genug vorhanden ist
-- R14 (Teil 2): Theorie frühestens 3 Monate, Praxis frühestens 1 Monat vor dem Mindestalter
-- R15 (Teil 3): Praxisprüfung bei BF17 nur mit mindestens einer Begleitperson
CREATE FUNCTION pruefung_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.datum < fahrschule.mindestalter_erreicht_am(NEW.ausbildung_id)
                   - (CASE WHEN NEW.art = 'Theorie' THEN interval '3 months' ELSE interval '1 month' END) THEN
        RAISE EXCEPTION 'R14: % am % ist zu früh für das Mindestalter (Ausbildung %)', NEW.art, NEW.datum, NEW.ausbildung_id;
    END IF;

    IF NEW.art = 'Praxis' AND EXISTS (
           SELECT 1
           FROM fahrschule.ausbildung a
           JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
           WHERE a.ausbildung_id = NEW.ausbildung_id
             AND k.voraussetzung_id IS NOT NULL
             AND (fahrschule.fahrerlaubnis_seit(a.schueler_id, k.voraussetzung_id) IS NULL
                  OR fahrschule.fahrerlaubnis_seit(a.schueler_id, k.voraussetzung_id)
                     > NEW.datum - k.voraussetzung_monate * interval '1 month')) THEN
        RAISE EXCEPTION 'R16: vorausgesetzte Fahrerlaubnis fehlt oder besteht noch nicht lange genug (Ausbildung %)',
                        NEW.ausbildung_id;
    END IF;

    IF NEW.art = 'Praxis'
       AND (SELECT begleitetes_fahren FROM fahrschule.ausbildung WHERE ausbildung_id = NEW.ausbildung_id)
       AND NOT EXISTS (SELECT 1 FROM fahrschule.begleitperson WHERE ausbildung_id = NEW.ausbildung_id) THEN
        RAISE EXCEPTION 'R15: Praxisprüfung BF17 ohne eingetragene Begleitperson (Ausbildung %)', NEW.ausbildung_id;
    END IF;

    IF EXISTS (SELECT 1
               FROM fahrschule.ausbildung a
               JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
               WHERE a.ausbildung_id = NEW.ausbildung_id
                 AND k.voraussetzung_id IS NULL
                 AND NOT fahrschule.nachweise_gueltig(a.schueler_id, NEW.datum)) THEN
        RAISE EXCEPTION 'R13: Sehtest oder Erste-Hilfe-Kurs fehlt oder ist abgelaufen (Ausbildung %, Prüfung am %)',
                        NEW.ausbildung_id, NEW.datum;
    END IF;

    IF NEW.art = 'Praxis' THEN
        PERFORM fahrschule.einsatz_pruefen(
            (SELECT klasse_id FROM fahrschule.ausbildung WHERE ausbildung_id = NEW.ausbildung_id),
            NEW.fahrlehrer_id, NEW.fahrzeug_id, NEW.anhaenger_id, NEW.begleitfahrzeug_id);
    END IF;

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

    -- R17: zur Theorieprüfung nur, wer den Pflichtunterricht besucht hat (verschiedene Themen Grund- und Zusatzstoff)
    IF NEW.art = 'Theorie' AND EXISTS (
           SELECT 1
           FROM fahrschule.ausbildung a
           JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
           WHERE a.ausbildung_id = NEW.ausbildung_id
             AND (fahrschule.themen_besucht(NEW.ausbildung_id, NEW.datum, 'Grundstoff')  < k.theorie_grundstoff
               OR fahrschule.themen_besucht(NEW.ausbildung_id, NEW.datum, 'Zusatzstoff') < k.theorie_zusatzstoff)) THEN
        RAISE EXCEPTION 'R17: Pflicht-Theorieunterricht noch nicht vollständig (Ausbildung %)', NEW.ausbildung_id;
    END IF;

    -- R2: Theorie gibt es nur, wo sie verlangt ist; Praxis nur nach bestandener Theorie (falls verlangt)
    IF NEW.art = 'Theorie' AND NOT (SELECT k.theorie_noetig
                                    FROM fahrschule.ausbildung a
                                    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
                                    WHERE a.ausbildung_id = NEW.ausbildung_id) THEN
        RAISE EXCEPTION 'R2: Klasse der Ausbildung % hat keine Theorieprüfung', NEW.ausbildung_id;
    END IF;
    IF NEW.art = 'Praxis'
       AND (SELECT k.theorie_noetig
            FROM fahrschule.ausbildung a
            JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
            WHERE a.ausbildung_id = NEW.ausbildung_id)
       AND NOT EXISTS (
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

-- R12: Lastschrift nur, wenn beim Schüler eine IBAN hinterlegt ist
CREATE FUNCTION zahlung_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.zahlart = 'Lastschrift' AND (SELECT s.iban
                                        FROM fahrschule.ausbildung a
                                        JOIN fahrschule.fahrschueler s ON s.schueler_id = a.schueler_id
                                        WHERE a.ausbildung_id = NEW.ausbildung_id) IS NULL THEN
        RAISE EXCEPTION 'R12: Lastschrift ohne IBAN beim Schüler (Ausbildung %)', NEW.ausbildung_id;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER zahlung_pruefen
    BEFORE INSERT OR UPDATE ON zahlung
    FOR EACH ROW EXECUTE FUNCTION zahlung_pruefen();

-- ---------------------------------------------------------------------
-- Abgeleitete Sichten (Knacknuss: Ausbildungsstand wird nicht gespeichert)
-- ---------------------------------------------------------------------

-- Versuchsnummer je Prüfungsart
CREATE VIEW v_pruefung_versuch AS
SELECT p.*,
       ROW_NUMBER() OVER (PARTITION BY p.ausbildung_id, p.art
                          ORDER BY p.datum, p.uhrzeit) AS versuch_nr
FROM pruefung p;

-- Ausbildungsstand zu einem beliebigen Stichtag (berechnet; der heutige Stand steht zusätzlich in der Tabelle ausbildungsstand)
CREATE FUNCTION ausbildungsstand_am(p_stichtag timestamp DEFAULT now()::timestamp)
RETURNS TABLE (
    ausbildung_id         integer,
    schueler_id           integer,
    klasse                varchar,
    einheiten_gesamt      bigint,
    pflichtstunden_offen  bigint,
    theorie_bestanden     boolean,
    praxis_bestanden      boolean,
    praxis_versuche       bigint,
    theoriestunden        bigint,
    theorie_themen_offen  bigint,
    nachweise_ok          boolean,
    phase                 text,
    naechster_schritt     text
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
               SUM(GREATEST(pf.mindest_einheiten - COALESCE(st.einheiten, 0), 0))::bigint AS pflichtstunden_offen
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
    ),
    tu AS (   -- Theorieunterricht: besuchte Stunden und verschiedene Themen je Stoff
        SELECT an.ausbildung_id,
               COUNT(*)                                                       AS stunden,
               COUNT(DISTINCT t.thema_id) FILTER (WHERE th.stoff = 'Grundstoff')  AS grund,
               COUNT(DISTINCT t.thema_id) FILTER (WHERE th.stoff = 'Zusatzstoff') AS zusatz
        FROM fahrschule.anwesenheit an
        JOIN fahrschule.theoriestunde t ON t.theoriestunde_id = an.theoriestunde_id
        JOIN fahrschule.thema th        ON th.thema_id = t.thema_id
        WHERE t.beginn < p_stichtag
        GROUP BY an.ausbildung_id
    ),
    x AS (
    SELECT a.ausbildung_id,
           a.schueler_id,
           k.kuerzel,
           COALESCE(g.einheiten, 0)                AS einheiten_gesamt,
           COALESCE(o.pflichtstunden_offen, 0)     AS pflichtstunden_offen,
           COALESCE(pr.theorie_bestanden, false)   AS theorie_bestanden,
           COALESCE(pr.praxis_bestanden, false)    AS praxis_bestanden,
           COALESCE(pr.praxis_versuche, 0)         AS praxis_versuche,
           COALESCE(tu.stunden, 0)                 AS theoriestunden,
           GREATEST(k.theorie_grundstoff - COALESCE(tu.grund, 0), 0)
             + GREATEST(k.theorie_zusatzstoff - COALESCE(tu.zusatz, 0), 0) AS theorie_themen_offen,
           k.voraussetzung_id IS NOT NULL OR fahrschule.nachweise_gueltig(a.schueler_id, p_stichtag::date) AS nachweise_ok,
           CASE
               WHEN COALESCE(pr.praxis_bestanden, false)               THEN 'abgeschlossen'
               WHEN a.abbruch_am IS NOT NULL AND a.abbruch_am < p_stichtag THEN 'abgebrochen'
               WHEN COALESCE(pr.theorie_bestanden, false) OR NOT k.theorie_noetig THEN 'praktische Ausbildung'
               ELSE 'Grundausbildung'
           END AS phase,
           k.theorie_noetig
    FROM fahrschule.ausbildung a
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    LEFT JOIN gesamt g ON g.ausbildung_id = a.ausbildung_id
    LEFT JOIN offen  o ON o.ausbildung_id = a.ausbildung_id
    LEFT JOIN pr        ON pr.ausbildung_id = a.ausbildung_id
    LEFT JOIN tu        ON tu.ausbildung_id = a.ausbildung_id
    WHERE a.beginn_am < p_stichtag
    )
    -- Was als Nächstes ansteht, in der Reihenfolge, in der die Regeln es verlangen
    SELECT x.ausbildung_id, x.schueler_id, x.kuerzel, x.einheiten_gesamt, x.pflichtstunden_offen,
           x.theorie_bestanden, x.praxis_bestanden, x.praxis_versuche, x.theoriestunden, x.theorie_themen_offen,
           x.nachweise_ok, x.phase,
           CASE
               WHEN x.phase IN ('abgeschlossen', 'abgebrochen') THEN NULL
               WHEN NOT x.nachweise_ok THEN 'Sehtest bzw. Erste-Hilfe-Kurs nachweisen'
               WHEN x.theorie_noetig AND NOT x.theorie_bestanden AND x.theorie_themen_offen > 0
                   THEN 'Theorieunterricht: noch ' || x.theorie_themen_offen || ' Themen'
               WHEN x.theorie_noetig AND NOT x.theorie_bestanden THEN 'Theorieprüfung'
               WHEN x.pflichtstunden_offen > 0
                   THEN 'Sonderfahrten: noch ' || x.pflichtstunden_offen || ' Einheiten'
               ELSE 'Praxisprüfung'
           END
    FROM x
$$;

-- Ausbildungsstand im Detail: eine Zeile je Anforderung einer Ausbildung (Checkliste).
-- soll/ist/offen zählen Nachweise, Themen, 45-Minuten-Einheiten bzw. Prüfungen; fehlt nennt, was noch fehlt.
-- Beispiel: SELECT * FROM fahrschule.ausbildungsfortschritt('2026-06-30') WHERE ausbildung_id = 42 ORDER BY schritt;
CREATE FUNCTION ausbildungsfortschritt(p_stichtag timestamp DEFAULT now()::timestamp)
RETURNS TABLE (
    ausbildung_id  integer,
    schueler_id    integer,
    klasse         varchar,
    schritt        integer,
    bereich        text,
    anforderung    text,
    soll           integer,
    ist            integer,
    offen          integer,
    erledigt       boolean,
    fehlt          text
)
LANGUAGE sql STABLE AS $$
    WITH a AS (
        SELECT a.ausbildung_id, a.schueler_id, a.begleitetes_fahren, k.klasse_id, k.kuerzel, k.lehrberechtigung_id,
               k.voraussetzung_id, k.theorie_noetig, k.theorie_grundstoff, k.theorie_zusatzstoff
        FROM fahrschule.ausbildung a
        JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
        WHERE a.beginn_am < p_stichtag
    ),
    besucht AS (
        SELECT DISTINCT an.ausbildung_id, t.thema_id
        FROM fahrschule.anwesenheit an
        JOIN fahrschule.theoriestunde t ON t.theoriestunde_id = an.theoriestunde_id
        WHERE t.beginn < p_stichtag
    ),
    theorie AS (   -- je Stoff: Pflichtzahl, besuchte Themen und die noch fehlenden Themen
        SELECT a.ausbildung_id, th.stoff,
               MAX(CASE th.stoff WHEN 'Grundstoff' THEN a.theorie_grundstoff ELSE a.theorie_zusatzstoff END) AS soll,
               COUNT(b.thema_id)::int AS ist,
               COUNT(*)::int          AS angebot,
               string_agg(th.nummer || ' ' || th.bezeichnung, ', ' ORDER BY th.nummer)
                   FILTER (WHERE b.thema_id IS NULL) AS fehlende
        FROM a
        JOIN fahrschule.thema th ON th.lehrberechtigung_id IS NULL OR th.lehrberechtigung_id = a.lehrberechtigung_id
        LEFT JOIN besucht b ON b.ausbildung_id = a.ausbildung_id AND b.thema_id = th.thema_id
        WHERE a.theorie_noetig
        GROUP BY a.ausbildung_id, th.stoff
    ),
    fahrten AS (
        SELECT f.ausbildung_id, f.stundenart_id, (SUM(f.dauer_min) / 45)::int AS einheiten
        FROM fahrschule.fahrstunde f
        WHERE f.status = 'durchgeführt' AND f.beginn < p_stichtag
        GROUP BY f.ausbildung_id, f.stundenart_id
    ),
    pr AS (
        SELECT p.ausbildung_id, p.art, BOOL_OR(p.bestanden) AS bestanden, COUNT(*)::int AS versuche
        FROM fahrschule.pruefung p
        WHERE p.datum + p.uhrzeit < p_stichtag
        GROUP BY p.ausbildung_id, p.art
    ),
    bis AS (   -- Nachweise zählen bis zur bestandenen Praxisprüfung, danach ist ihr Ablauf egal
        SELECT a.ausbildung_id,
               COALESCE((SELECT MIN(p.datum) FROM fahrschule.pruefung p
                         WHERE p.ausbildung_id = a.ausbildung_id AND p.art = 'Praxis' AND p.bestanden
                           AND p.datum + p.uhrzeit < p_stichtag), p_stichtag::date) AS tag
        FROM a
    ),
    liste AS (
        -- 1: Sehtest und Erste-Hilfe-Kurs (nicht bei BE und Aufstieg), gültig am Stichtag bzw. bei der Praxisprüfung
        SELECT a.ausbildung_id, 1 AS schritt, 'Nachweis' AS bereich, na.bezeichnung::text AS anforderung, 1 AS soll,
               (EXISTS (SELECT 1 FROM fahrschule.nachweis n
                        WHERE n.schueler_id = a.schueler_id AND n.nachweisart_id = na.nachweisart_id
                          AND n.datum < bis.tag
                          AND (na.gueltig_monate IS NULL
                               OR n.datum + na.gueltig_monate * interval '1 month' >= bis.tag)))::int AS ist,
               NULL::text AS fehlt
        FROM a JOIN bis ON bis.ausbildung_id = a.ausbildung_id CROSS JOIN fahrschule.nachweisart na
        WHERE a.voraussetzung_id IS NULL
        UNION ALL
        -- 2: Theorieunterricht, Grund- und Zusatzstoff
        SELECT t.ausbildung_id, 2, 'Theorieunterricht', t.stoff, t.soll, t.ist,
               CASE WHEN t.ist >= t.soll THEN NULL
                    WHEN t.angebot > t.soll THEN (t.soll - t.ist) || ' aus: ' || t.fehlende
                    ELSE t.fehlende END
        FROM theorie t
        UNION ALL
        -- 3: Theorieprüfung
        SELECT a.ausbildung_id, 3, 'Prüfung', 'Theorieprüfung', 1, COALESCE(pr.bestanden, false)::int,
               CASE WHEN NOT COALESCE(pr.bestanden, false) AND pr.versuche > 0
                    THEN pr.versuche || ' Versuch(e) nicht bestanden' END
        FROM a LEFT JOIN pr ON pr.ausbildung_id = a.ausbildung_id AND pr.art = 'Theorie'
        WHERE a.theorie_noetig
        UNION ALL
        -- 4: Begleitperson bei BF17 (vor der Praxisprüfung)
        SELECT a.ausbildung_id, 4, 'Begleitperson', 'mindestens eine Begleitperson', 1,
               LEAST((SELECT COUNT(*) FROM fahrschule.begleitperson bp WHERE bp.ausbildung_id = a.ausbildung_id), 1)::int,
               NULL
        FROM a WHERE a.begleitetes_fahren
        UNION ALL
        -- 5: Übungsfahrten ohne Mindestzahl (über die Prüfungsreife entscheidet der Fahrlehrer)
        SELECT a.ausbildung_id, 5, 'Fahrstunden', s.bezeichnung::text, NULL, COALESCE(f.einheiten, 0),
               'keine Mindestzahl, der Fahrlehrer entscheidet über die Prüfungsreife'
        FROM a
        JOIN fahrschule.stundenart s ON s.bezeichnung = 'Übungsfahrt'
        LEFT JOIN fahrten f ON f.ausbildung_id = a.ausbildung_id AND f.stundenart_id = s.stundenart_id
        UNION ALL
        -- 6: Pflichtstunden je Stundenart (Sonderfahrten, bei B197 die Schaltwagen-Stunden)
        SELECT a.ausbildung_id, 6, 'Fahrstunden', s.bezeichnung::text, pf.mindest_einheiten, COALESCE(f.einheiten, 0), NULL
        FROM a
        JOIN fahrschule.pflichtstunden pf ON pf.klasse_id = a.klasse_id
        JOIN fahrschule.stundenart s      ON s.stundenart_id = pf.stundenart_id
        LEFT JOIN fahrten f ON f.ausbildung_id = a.ausbildung_id AND f.stundenart_id = pf.stundenart_id
        UNION ALL
        -- 7: Praxisprüfung
        SELECT a.ausbildung_id, 7, 'Prüfung', 'Praxisprüfung', 1, COALESCE(pr.bestanden, false)::int,
               CASE WHEN NOT COALESCE(pr.bestanden, false) AND pr.versuche > 0
                    THEN pr.versuche || ' Versuch(e) nicht bestanden' END
        FROM a LEFT JOIN pr ON pr.ausbildung_id = a.ausbildung_id AND pr.art = 'Praxis'
    )
    SELECT l.ausbildung_id, a.schueler_id, a.kuerzel, l.schritt, l.bereich, l.anforderung, l.soll, l.ist,
           CASE WHEN l.soll IS NOT NULL THEN GREATEST(l.soll - l.ist, 0) END,
           l.ist >= l.soll,
           l.fehlt
    FROM liste l
    JOIN a ON a.ausbildung_id = l.ausbildung_id
$$;

-- Stundenübersicht: eine Zeile je Ausbildung mit allen abgelegten Fahr- und Theoriestunden bis zum Stichtag.
-- Fahrstunden in 45-Minuten-Einheiten, nur durchgeführte (eine Doppelstunde zählt 2). In Klammern die Pflicht.
CREATE FUNCTION stundenuebersicht(p_stichtag timestamp DEFAULT now()::timestamp)
RETURNS TABLE (
    ausbildung_id    integer,
    schueler_id      integer,
    schueler         text,
    klasse           varchar,
    fahrstunden      integer,
    uebungsfahrt     integer,
    ueberland        text,
    autobahn         text,
    nacht            text,
    schaltwagen      text,
    theoriestunden   integer,
    themen           text
)
LANGUAGE sql STABLE AS $$
    WITH f AS (
        SELECT f.ausbildung_id, f.stundenart_id, (SUM(f.dauer_min) / 45)::int AS einheiten
        FROM fahrschule.fahrstunde f
        WHERE f.status = 'durchgeführt' AND f.beginn < p_stichtag
        GROUP BY f.ausbildung_id, f.stundenart_id
    ),
    t AS (
        SELECT an.ausbildung_id, COUNT(*)::int AS stunden, COUNT(DISTINCT th.thema_id) AS themen
        FROM fahrschule.anwesenheit an
        JOIN fahrschule.theoriestunde th ON th.theoriestunde_id = an.theoriestunde_id
        WHERE th.beginn < p_stichtag
        GROUP BY an.ausbildung_id
    ),
    -- "ist" bzw. "ist / pflicht", wenn die Klasse für diese Stundenart eine Pflicht hat
    je_art AS (
        SELECT a.ausbildung_id, s.bezeichnung,
               COALESCE(f.einheiten, 0) AS ist,
               COALESCE(f.einheiten, 0) || COALESCE(' / ' || pf.mindest_einheiten, '') AS anzeige
        FROM fahrschule.ausbildung a
        CROSS JOIN fahrschule.stundenart s
        LEFT JOIN f  ON f.ausbildung_id = a.ausbildung_id AND f.stundenart_id = s.stundenart_id
        LEFT JOIN fahrschule.pflichtstunden pf ON pf.klasse_id = a.klasse_id AND pf.stundenart_id = s.stundenart_id
    )
    SELECT a.ausbildung_id, a.schueler_id, fs.vorname || ' ' || fs.nachname, k.kuerzel,
           (SELECT SUM(j.ist)::int FROM je_art j WHERE j.ausbildung_id = a.ausbildung_id),
           (SELECT j.ist     FROM je_art j WHERE j.ausbildung_id = a.ausbildung_id AND j.bezeichnung = 'Übungsfahrt'),
           (SELECT j.anzeige FROM je_art j WHERE j.ausbildung_id = a.ausbildung_id AND j.bezeichnung = 'Überland'),
           (SELECT j.anzeige FROM je_art j WHERE j.ausbildung_id = a.ausbildung_id AND j.bezeichnung = 'Autobahn'),
           (SELECT j.anzeige FROM je_art j WHERE j.ausbildung_id = a.ausbildung_id AND j.bezeichnung = 'Dämmerung/Nacht'),
           (SELECT j.anzeige FROM je_art j WHERE j.ausbildung_id = a.ausbildung_id AND j.bezeichnung = 'Schaltwagen'),
           COALESCE(t.stunden, 0),
           CASE WHEN k.theorie_noetig
                THEN COALESCE(t.themen, 0) || ' / ' || (k.theorie_grundstoff + k.theorie_zusatzstoff) END
    FROM fahrschule.ausbildung a
    JOIN fahrschule.fahrschueler fs     ON fs.schueler_id = a.schueler_id
    JOIN fahrschule.ausbildungsklasse k ON k.klasse_id = a.klasse_id
    LEFT JOIN t ON t.ausbildung_id = a.ausbildung_id
    WHERE a.beginn_am < p_stichtag
$$;

-- Gespeicherten Ausbildungsstand neu berechnen: für alle Ausbildungen zum jetzigen Zeitpunkt.
-- Läuft automatisch nach jeder Änderung (Trigger unten). Was sich allein durch die Zeit ändert, etwa ein ablaufender
-- Sehtest, holt ein Aufruf ohne Änderung nach: SELECT fahrschule.ausbildungsstand_aktualisieren();
CREATE FUNCTION ausbildungsstand_aktualisieren() RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM fahrschule.ausbildungsstand;
    INSERT INTO fahrschule.ausbildungsstand
           (ausbildung_id, einheiten_gesamt, pflichtstunden_offen, theorie_bestanden, praxis_bestanden,
            praxis_versuche, theoriestunden, theorie_themen_offen, nachweise_ok, phase, naechster_schritt,
            aktualisiert_am)
    SELECT s.ausbildung_id, s.einheiten_gesamt, s.pflichtstunden_offen, s.theorie_bestanden, s.praxis_bestanden,
           s.praxis_versuche, s.theoriestunden, s.theorie_themen_offen, s.nachweise_ok, s.phase, s.naechster_schritt,
           now()::timestamp
    FROM fahrschule.ausbildungsstand_am(now()::timestamp) s;
END $$;

CREATE FUNCTION ausbildungsstand_nachziehen() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fahrschule.ausbildungsstand_aktualisieren();
    RETURN NULL;
END $$;

-- Nach jeder Anweisung, die den Stand verändern kann, einmal nachziehen (nicht je Zeile, damit ein Import schnell bleibt)
CREATE TRIGGER ausbildungsstand_nachziehen AFTER INSERT OR UPDATE OR DELETE ON ausbildung
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();
CREATE TRIGGER ausbildungsstand_nachziehen AFTER INSERT OR UPDATE OR DELETE ON fahrstunde
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();
CREATE TRIGGER ausbildungsstand_nachziehen AFTER INSERT OR UPDATE OR DELETE ON pruefung
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();
CREATE TRIGGER ausbildungsstand_nachziehen AFTER INSERT OR UPDATE OR DELETE ON anwesenheit
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();
CREATE TRIGGER ausbildungsstand_nachziehen AFTER INSERT OR UPDATE OR DELETE ON theoriestunde
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();
CREATE TRIGGER ausbildungsstand_nachziehen AFTER INSERT OR UPDATE OR DELETE ON nachweis
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();
CREATE TRIGGER ausbildungsstand_nachziehen AFTER INSERT OR UPDATE OR DELETE ON pflichtstunden
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();
CREATE TRIGGER ausbildungsstand_nachziehen AFTER UPDATE ON ausbildungsklasse
    FOR EACH STATEMENT EXECUTE FUNCTION ausbildungsstand_nachziehen();

-- Der gespeicherte Stand mit Schüler und Klasse, so wie die Funktion ausbildungsstand_am ihn liefert
CREATE VIEW v_ausbildungsstand_heute AS
SELECT s.ausbildung_id, a.schueler_id, k.kuerzel AS klasse, s.einheiten_gesamt, s.pflichtstunden_offen,
       s.theorie_bestanden, s.praxis_bestanden, s.praxis_versuche, s.theoriestunden, s.theorie_themen_offen,
       s.nachweise_ok, s.phase, s.naechster_schritt, s.aktualisiert_am
FROM ausbildungsstand s
JOIN ausbildung a        ON a.ausbildung_id = s.ausbildung_id
JOIN ausbildungsklasse k ON k.klasse_id = a.klasse_id;

-- Stundenübersicht aller Schüler zum heutigen Tag
CREATE VIEW v_stundenuebersicht AS
SELECT * FROM stundenuebersicht();

-- Was laufenden Ausbildungen heute noch fehlt (offene Punkte der Checkliste)
CREATE VIEW v_offene_anforderungen AS
SELECT f.*
FROM ausbildungsfortschritt() f
JOIN ausbildungsstand s ON s.ausbildung_id = f.ausbildung_id
WHERE s.phase IN ('Grundausbildung', 'praktische Ausbildung')
  AND NOT f.erledigt;

-- Alle Nachweise mit ihrem Ablaufdatum (leer = unbegrenzt gültig)
CREATE VIEW v_nachweis AS
SELECT n.*, na.bezeichnung AS art,
       (n.datum + na.gueltig_monate * interval '1 month')::date AS gueltig_bis
FROM nachweis n
JOIN nachweisart na USING (nachweisart_id);

-- Gültiger Preis einer Leistung an einem Tag (der jüngste Preis mit gueltig_ab <= Tag)
CREATE FUNCTION preis_am(p_klasse integer, p_leistung varchar, p_stundenart integer, p_tag date)
RETURNS numeric
LANGUAGE sql STABLE AS $$
    SELECT betrag
    FROM fahrschule.preis
    WHERE klasse_id = p_klasse AND leistung = p_leistung
      AND stundenart_id IS NOT DISTINCT FROM p_stundenart
      AND gueltig_ab <= p_tag
    ORDER BY gueltig_ab DESC
    LIMIT 1
$$;

-- Kontostand je Ausbildung: Die Forderungen werden aus den Leistungen berechnet, nicht gespeichert.
-- Berechnet werden der Grundbetrag, durchgeführte und nicht wahrgenommene Fahrstunden (abgesagte nicht)
-- sowie je Prüfungsversuch die Vorstellung durch die Fahrschule und die Prüfgebühr.
CREATE VIEW v_kontostand AS
WITH forderung AS (
    SELECT a.ausbildung_id, preis_am(a.klasse_id, 'Grundbetrag', NULL, a.beginn_am) AS betrag
    FROM ausbildung a
    UNION ALL
    SELECT f.ausbildung_id,
           preis_am(a.klasse_id, 'Fahrstunde', f.stundenart_id, f.beginn::date) * f.dauer_min / 45
    FROM fahrstunde f
    JOIN ausbildung a USING (ausbildung_id)
    WHERE f.status IN ('durchgeführt', 'nicht erschienen')
    UNION ALL
    SELECT p.ausbildung_id,
           preis_am(a.klasse_id, 'Vorstellung ' || p.art, NULL, p.datum)
         + preis_am(a.klasse_id, 'Prüfgebühr ' || p.art, NULL, p.datum)
    FROM pruefung p
    JOIN ausbildung a USING (ausbildung_id)
),
summe_forderung AS (
    SELECT ausbildung_id, SUM(betrag) AS forderung FROM forderung GROUP BY ausbildung_id
),
summe_zahlung AS (
    SELECT ausbildung_id, SUM(betrag) AS bezahlt FROM zahlung GROUP BY ausbildung_id
)
SELECT a.ausbildung_id,
       a.schueler_id,
       COALESCE(f.forderung, 0)                           AS forderung,
       COALESCE(z.bezahlt, 0)                             AS bezahlt,
       COALESCE(f.forderung, 0) - COALESCE(z.bezahlt, 0)  AS offen
FROM ausbildung a
LEFT JOIN summe_forderung f USING (ausbildung_id)
LEFT JOIN summe_zahlung   z USING (ausbildung_id);

-- ---------------------------------------------------------------------
-- Prüfungsfahrt: Eine Praxisprüfung belegt Fahrlehrer, Schüler und Fahrzeuge wie eine Fahrstunde (R21)
-- Sie steht weiter nur in PRUEFUNG und nicht zusätzlich in FAHRSTUNDE, sonst wäre sie doppelt gespeichert.
-- ---------------------------------------------------------------------

-- So lange ist eine Prüfungsfahrt eingeplant: Prüfung samt Hin- und Rückfahrt, eine Doppelstunde
CREATE FUNCTION pruefungsfahrt_min() RETURNS integer
LANGUAGE sql IMMUTABLE AS $$ SELECT 90 $$;

-- Läuft in einem Zeitraum eine Praxisprüfung mit diesem Fahrlehrer, einem dieser Fahrzeuge oder diesem Schüler?
CREATE FUNCTION pruefungsfahrt_im_weg(p_zeitraum tsrange, p_fahrlehrer integer, p_fahrzeuge integer[],
                                      p_schueler integer, p_ausser integer DEFAULT NULL) RETURNS boolean
LANGUAGE sql STABLE AS $$
    SELECT EXISTS (
        SELECT 1
        FROM fahrschule.pruefung p
        JOIN fahrschule.ausbildung a ON a.ausbildung_id = p.ausbildung_id
        WHERE p.art = 'Praxis'
          AND p.pruefung_id IS DISTINCT FROM p_ausser
          AND p.datum BETWEEN lower(p_zeitraum)::date - 1 AND upper(p_zeitraum)::date
          AND tsrange(p.datum + p.uhrzeit,
                      p.datum + p.uhrzeit + fahrschule.pruefungsfahrt_min() * interval '1 minute') && p_zeitraum
          AND (p.fahrlehrer_id = p_fahrlehrer
               OR a.schueler_id = p_schueler
               OR ARRAY[p.fahrzeug_id, p.anhaenger_id, p.begleitfahrzeug_id] && p_fahrzeuge))
$$;

-- R21 für Fahrstunden; außerdem steht die Stundenart Prüfungsfahrt nie in FAHRSTUNDE
CREATE FUNCTION fahrstunde_belegung_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF (SELECT bezeichnung FROM fahrschule.stundenart WHERE stundenart_id = NEW.stundenart_id) = 'Prüfungsfahrt' THEN
        RAISE EXCEPTION 'R21: Eine Prüfungsfahrt wird als Praxisprüfung in PRUEFUNG eingetragen';
    END IF;
    IF NEW.status <> 'abgesagt' AND fahrschule.pruefungsfahrt_im_weg(
           tsrange(NEW.beginn, NEW.beginn + NEW.dauer_min * interval '1 minute'), NEW.fahrlehrer_id,
           array_remove(ARRAY[NEW.fahrzeug_id, NEW.anhaenger_id, NEW.begleitfahrzeug_id], NULL),
           (SELECT schueler_id FROM fahrschule.ausbildung WHERE ausbildung_id = NEW.ausbildung_id)) THEN
        RAISE EXCEPTION 'R21: Fahrlehrer, Fahrzeug oder Schüler ist zur selben Zeit in einer Praxisprüfung';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER fahrstunde_belegung_pruefen
    BEFORE INSERT OR UPDATE ON fahrstunde
    FOR EACH ROW EXECUTE FUNCTION fahrstunde_belegung_pruefen();

-- R21 für Praxisprüfungen: gegen andere Praxisprüfungen, Fahrstunden und den Theorieunterricht des Fahrlehrers
CREATE FUNCTION pruefung_belegung_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_zeitraum   tsrange;
    v_fahrzeuge  integer[];
    v_schueler   integer;
BEGIN
    IF NEW.art <> 'Praxis' THEN
        RETURN NEW;
    END IF;
    v_zeitraum  := tsrange(NEW.datum + NEW.uhrzeit,
                           NEW.datum + NEW.uhrzeit + fahrschule.pruefungsfahrt_min() * interval '1 minute');
    v_fahrzeuge := array_remove(ARRAY[NEW.fahrzeug_id, NEW.anhaenger_id, NEW.begleitfahrzeug_id], NULL);
    SELECT schueler_id INTO v_schueler FROM fahrschule.ausbildung WHERE ausbildung_id = NEW.ausbildung_id;

    IF fahrschule.pruefungsfahrt_im_weg(v_zeitraum, NEW.fahrlehrer_id, v_fahrzeuge, v_schueler, NEW.pruefung_id) THEN
        RAISE EXCEPTION 'R21: Fahrlehrer, Fahrzeug oder Schüler ist zur selben Zeit in einer anderen Praxisprüfung';
    END IF;
    IF EXISTS (SELECT 1
               FROM fahrschule.fahrstunde f
               JOIN fahrschule.ausbildung a ON a.ausbildung_id = f.ausbildung_id
               WHERE f.status <> 'abgesagt'
                 AND tsrange(f.beginn, f.beginn + f.dauer_min * interval '1 minute') && v_zeitraum
                 AND (f.fahrlehrer_id = NEW.fahrlehrer_id
                      OR a.schueler_id = v_schueler
                      OR ARRAY[f.fahrzeug_id, f.anhaenger_id, f.begleitfahrzeug_id] && v_fahrzeuge)) THEN
        RAISE EXCEPTION 'R21: Fahrlehrer, Fahrzeug oder Schüler hat zur selben Zeit eine Fahrstunde';
    END IF;
    IF EXISTS (SELECT 1
               FROM fahrschule.theoriestunde t
               WHERE t.fahrlehrer_id = NEW.fahrlehrer_id
                 AND tsrange(t.beginn, t.beginn + t.dauer_min * interval '1 minute') && v_zeitraum) THEN
        RAISE EXCEPTION 'R21: Fahrlehrer % unterrichtet zur selben Zeit Theorie', NEW.fahrlehrer_id;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER pruefung_belegung_pruefen
    BEFORE INSERT OR UPDATE ON pruefung
    FOR EACH ROW EXECUTE FUNCTION pruefung_belegung_pruefen();

-- R21 für den Theorieunterricht: Der Fahrlehrer begleitet nicht gerade eine Praxisprüfung
CREATE FUNCTION theoriestunde_belegung_pruefen() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF fahrschule.pruefungsfahrt_im_weg(tsrange(NEW.beginn, NEW.beginn + NEW.dauer_min * interval '1 minute'),
                                        NEW.fahrlehrer_id, NULL, NULL) THEN
        RAISE EXCEPTION 'R21: Fahrlehrer % begleitet zur selben Zeit eine Praxisprüfung', NEW.fahrlehrer_id;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER theoriestunde_belegung_pruefen
    BEFORE INSERT OR UPDATE ON theoriestunde
    FOR EACH ROW EXECUTE FUNCTION theoriestunde_belegung_pruefen();

-- Alle Einsätze von Fahrlehrern und Fahrzeugen: Fahrstunden und Praxisprüfungen (als Stundenart Prüfungsfahrt).
-- Grundlage für die Auslastung. einheiten zählt 45 Minuten, verguetete_einheiten rechnet den Zuschlag des
-- Fahrlehrers ein.
CREATE VIEW v_einsatz AS
SELECT e.quelle, e.quelle_id, e.ausbildung_id, e.fahrlehrer_id, e.fahrzeug_id, e.anhaenger_id, e.begleitfahrzeug_id,
       s.stundenart_id, s.bezeichnung AS stundenart, e.beginn, e.dauer_min, e.status,
       e.dauer_min / 45                                 AS einheiten,
       e.dauer_min / 45 * s.verguetungsfaktor           AS verguetete_einheiten
FROM (
    SELECT 'Fahrstunde' AS quelle, f.fahrstunde_id AS quelle_id, f.ausbildung_id, f.fahrlehrer_id, f.fahrzeug_id,
           f.anhaenger_id, f.begleitfahrzeug_id, f.stundenart_id, f.beginn, f.dauer_min::integer AS dauer_min, f.status
    FROM fahrstunde f
    UNION ALL
    SELECT 'Praxisprüfung', p.pruefung_id, p.ausbildung_id, p.fahrlehrer_id, p.fahrzeug_id,
           p.anhaenger_id, p.begleitfahrzeug_id,
           (SELECT stundenart_id FROM stundenart WHERE bezeichnung = 'Prüfungsfahrt'),
           p.datum + p.uhrzeit, pruefungsfahrt_min(), 'durchgeführt'
    FROM pruefung p
    WHERE p.art = 'Praxis'
) e
JOIN stundenart s ON s.stundenart_id = e.stundenart_id;

-- ---------------------------------------------------------------------
-- Referenzdaten (fest, keine Musterdaten)
-- Die IDs (1, 2, 3, ...) entstehen aus der Reihenfolge der Zeilen. Reihenfolge nicht ändern,
-- das Musterdaten-Skript verlässt sich darauf. Neue Werte immer hinten anhängen.
-- ---------------------------------------------------------------------

INSERT INTO lehrberechtigung (kuerzel, bezeichnung) VALUES
    ('A', 'Fahrlehrerlaubnis Klasse A (Zweiräder)'),                -- lehrberechtigung_id 1
    ('B', 'Fahrlehrerlaubnis Klasse B (Pkw, auch mit Anhänger)');   -- lehrberechtigung_id 2

INSERT INTO fahrerlaubnisklasse (kuerzel, bezeichnung) VALUES
    ('AM', 'Kleinkrafträder'),      -- fahrerlaubnisklasse_id 1
    ('A1', 'Leichtkrafträder'),     -- 2
    ('A2', 'Krafträder bis 35 kW'), -- 3
    ('A',  'Krafträder'),           -- 4
    ('B',  'Pkw bis 3,5 t'),        -- 5
    ('BE', 'Pkw mit Anhänger');     -- 6

-- Spalten: Kürzel, Bezeichnung, Mindestalter, Lehrberechtigung, mit Anhänger, BF17 möglich,
--          Fahrerlaubnisklasse, Voraussetzung, seit Monaten, Theorie nötig
INSERT INTO ausbildungsklasse (kuerzel, bezeichnung, mindestalter, lehrberechtigung_id, mit_anhaenger, bf17_moeglich,
                               fahrerlaubnisklasse_id, voraussetzung_id, voraussetzung_monate, theorie_noetig) VALUES
    ('B',    'Pkw bis 3,5 t',                                        18, 2, false, true,  5, NULL, 0,  true),   -- klasse_id 1
    ('BE',   'Pkw mit Anhänger (Erweiterung von B)',                 18, 2, true,  false, 6, 5,    0,  false),  -- 2
    ('A2',   'Motorrad bis 35 kW (Direkteinstieg)',                  18, 1, false, false, 3, NULL, 0,  true),   -- 3
    ('A',    'Motorrad unbeschränkt (Direkteinstieg)',               24, 1, false, false, 4, NULL, 0,  true),   -- 4
    ('AM',   'Kleinkraftrad bis 45 km/h',                            15, 1, false, false, 1, NULL, 0,  true),   -- 5
    ('A1',   'Leichtkraftrad bis 125 cm³',                           16, 1, false, false, 2, NULL, 0,  true),   -- 6
    ('B197', 'Pkw, Ausbildung auf Automatik mit Schaltberechtigung', 18, 2, false, true,  5, NULL, 0,  true),   -- 7 (Schlüsselzahl 197)
    ('B78',  'Pkw, beschränkt auf Automatik',                        18, 2, false, true,  5, NULL, 0,  true),   -- 8 (Schlüsselzahl 78)
    ('A2-Aufstieg', 'Motorrad bis 35 kW, Aufstieg nach 2 Jahren A1',  18, 1, false, false, 3, 2,    24, false),  -- 9
    ('A-Aufstieg',  'Motorrad unbeschränkt, Aufstieg nach 2 Jahren A2', 20, 1, false, false, 4, 3,  24, false),  -- 10
    ('A80',  'Motorrad, Klasse A mit Schlüsselzahl 80 (ab 21)',      21, 1, false, false, 4, NULL, 0,  true);   -- 11

-- Zweiräder (Lehrberechtigung A): Der Fahrlehrer fährt im Begleitfahrzeug hinterher und gibt per Funk Anweisungen.
UPDATE ausbildungsklasse SET mit_begleitfahrzeug = (lehrberechtigung_id = 1);

-- Pflicht-Theorieunterricht in Doppelstunden: 12 Grundstoff für alle Klassen mit Theorie,
-- Zusatzstoff Pkw 2, Motorrad 4, Roller (AM) 2. BE und Aufstieg ohne Theorieunterricht.
UPDATE ausbildungsklasse SET theorie_grundstoff = 12,
                             theorie_zusatzstoff = CASE WHEN kuerzel = 'AM' OR lehrberechtigung_id = 2 THEN 2 ELSE 4 END
WHERE theorie_noetig;

INSERT INTO thema (nummer, bezeichnung, stoff, lehrberechtigung_id) VALUES
    ( 1, 'Persönliche Voraussetzungen, Risikofaktor Mensch',     'Grundstoff', NULL),   -- thema_id 1
    ( 2, 'Rechtliche Rahmenbedingungen',                         'Grundstoff', NULL),
    ( 3, 'Straße, Straßenverkehr und Verkehrsteilnehmer',        'Grundstoff', NULL),
    ( 4, 'Vorfahrt und Verkehrsregelungen',                      'Grundstoff', NULL),
    ( 5, 'Verkehrszeichen und Verkehrseinrichtungen',            'Grundstoff', NULL),
    ( 6, 'Andere Verkehrsteilnehmer',                            'Grundstoff', NULL),
    ( 7, 'Geschwindigkeit und Abstand',                          'Grundstoff', NULL),
    ( 8, 'Verkehrsbeobachtung und Fahrmanöver',                  'Grundstoff', NULL),
    ( 9, 'Ruhender Verkehr',                                     'Grundstoff', NULL),
    (10, 'Verhalten in besonderen Situationen',                  'Grundstoff', NULL),
    (11, 'Umweltschonende Fahrweise',                            'Grundstoff', NULL),
    (12, 'Folgen von Verstößen',                                 'Grundstoff', NULL),   -- 12
    (13, 'Pkw: Technik und Fahrphysik',                          'Zusatzstoff', 2),     -- 13
    (14, 'Pkw: Personen und Ladung',                             'Zusatzstoff', 2),     -- 14
    (15, 'Zweirad: Technik und Fahrphysik',                      'Zusatzstoff', 1),     -- 15
    (16, 'Zweirad: Schutzkleidung und Sicherheit',               'Zusatzstoff', 1),
    (17, 'Zweirad: Kurvenfahren und Fahren in der Gruppe',       'Zusatzstoff', 1),
    (18, 'Zweirad: besondere Gefahren',                          'Zusatzstoff', 1);     -- 18

-- Sehtest: Die Bescheinigung darf höchstens 2 Jahre alt sein. Erste-Hilfe-Kurs: unbegrenzt gültig.
INSERT INTO nachweisart (bezeichnung, gueltig_monate) VALUES
    ('Sehtest',          24),     -- nachweisart_id 1
    ('Erste-Hilfe-Kurs', NULL);   -- nachweisart_id 2

INSERT INTO stundenart (bezeichnung, ist_sonderfahrt, verguetungsfaktor) VALUES
    ('Übungsfahrt',     false, 1.00),   -- stundenart_id 1: normale Fahrstunde
    ('Überland',        true,  1.00),    -- 2: Sonderfahrt über Land
    ('Autobahn',        true,  1.00),    -- 3: Sonderfahrt auf der Autobahn
    ('Dämmerung/Nacht', true,  1.00),    -- 4: Sonderfahrt bei Dämmerung oder Dunkelheit
    ('Schaltwagen',     false, 1.00),   -- 5: Pflichtstunde im Schaltwagen, nur B197
    ('Prüfungsfahrt',   false, 1.25);   -- 6: Praxisprüfung, steht nur in PRUEFUNG (R21); der Zuschlag von 25 % ist eine Annahme

-- Pflichtstunden nach Fahrschüler-Ausbildungsordnung, je 45 Minuten
INSERT INTO pflichtstunden (klasse_id, stundenart_id, mindest_einheiten)
SELECT k.klasse_id, s.stundenart_id, v.anzahl
FROM (VALUES ('B',    'Überland', 5), ('B',    'Autobahn', 4), ('B',    'Dämmerung/Nacht', 3),
             ('B197', 'Überland', 5), ('B197', 'Autobahn', 4), ('B197', 'Dämmerung/Nacht', 3),
             ('B197', 'Schaltwagen', 10),
             ('B78',  'Überland', 5), ('B78',  'Autobahn', 4), ('B78',  'Dämmerung/Nacht', 3),
             ('A1',   'Überland', 5), ('A1',   'Autobahn', 4), ('A1',   'Dämmerung/Nacht', 3),
             ('A2',   'Überland', 5), ('A2',   'Autobahn', 4), ('A2',   'Dämmerung/Nacht', 3),
             ('A',    'Überland', 5), ('A',    'Autobahn', 4), ('A',    'Dämmerung/Nacht', 3),
             ('A80',  'Überland', 5), ('A80',  'Autobahn', 4), ('A80',  'Dämmerung/Nacht', 3),
             ('BE',   'Überland', 3), ('BE',   'Autobahn', 1), ('BE',   'Dämmerung/Nacht', 1)
             -- AM und Aufstieg: keine Pflicht-Sonderfahrten
     ) AS v(kuerzel, art, anzahl)
JOIN ausbildungsklasse k ON k.kuerzel = v.kuerzel
JOIN stundenart s        ON s.bezeichnung = v.art;

-- Preisliste der Fahrschule (Annahme, übliche Preise 2024) und Gebühren von TÜV/DEKRA.
-- Zum 01.01.2026 erhöht die Fahrschule ihre eigenen Preise um 5 %, die Prüfgebühren bleiben gleich.
-- Fahrstunden: Preis je 45 Minuten. Sonderfahrten kosten mehr als Übungsfahrten.
INSERT INTO preis (klasse_id, leistung, stundenart_id, betrag, gueltig_ab)
SELECT k.klasse_id, l.leistung, s.stundenart_id,
       round(l.betrag * g.faktor, 2), g.gueltig_ab
FROM (VALUES
        --  Klasse  Grund  Übung  Sonder  Vorst.Th.  Vorst.Pr.
        ('B',    450,  65,  80,  80, 220),
        ('B197', 450,  65,  80,  80, 250),     -- Vorstellung Praxis inkl. Testfahrt im Schaltwagen
        ('B78',  450,  65,  80,  80, 220),
        ('BE',   250,  85,  95, NULL, 250),    -- BE: keine Theorieprüfung
        ('A2',   400,  75,  90,  80, 230),
        ('A',    400,  80,  95,  80, 240),
        ('A1',   400,  70,  85,  80, 220),
        ('AM',   300,  60,  60,  80, 180),
        ('A2-Aufstieg', 250, 75, 90, NULL, 230),     -- Aufstieg: nur praktische Prüfung
        ('A-Aufstieg',  250, 80, 95, NULL, 240),
        ('A80',  400,  80,  95,  80, 240)
     ) AS v(kuerzel, grund, uebung, sonder, vorst_theorie, vorst_praxis)
JOIN ausbildungsklasse k ON k.kuerzel = v.kuerzel
CROSS JOIN LATERAL (VALUES
        ('Grundbetrag',         NULL,              v.grund),
        ('Fahrstunde',          'Übungsfahrt',     v.uebung),
        ('Fahrstunde',          'Überland',        v.sonder),
        ('Fahrstunde',          'Autobahn',        v.sonder),
        ('Fahrstunde',          'Dämmerung/Nacht', v.sonder),
        ('Fahrstunde',          'Schaltwagen',     v.uebung),
        ('Vorstellung Theorie', NULL,              v.vorst_theorie),
        ('Vorstellung Praxis',  NULL,              v.vorst_praxis)
     ) AS l(leistung, art, betrag)
CROSS JOIN (VALUES (date '2020-01-01', 1.00), (date '2026-01-01', 1.05)) AS g(gueltig_ab, faktor)
LEFT JOIN stundenart s ON s.bezeichnung = l.art
WHERE l.betrag IS NOT NULL
  AND (l.art IS NULL
   OR l.art = 'Übungsfahrt'
   OR (l.art = 'Schaltwagen' AND v.kuerzel = 'B197')
   OR (l.art IN ('Überland', 'Autobahn', 'Dämmerung/Nacht') AND v.kuerzel <> 'AM'))
UNION ALL
-- Prüfgebühren von TÜV/DEKRA, gleich für alle Klassen
SELECT k.klasse_id, g.leistung, NULL, g.betrag, date '2020-01-01'
FROM ausbildungsklasse k
CROSS JOIN (VALUES ('Prüfgebühr Theorie', 25.08), ('Prüfgebühr Praxis', 130.33)) AS g(leistung, betrag);
