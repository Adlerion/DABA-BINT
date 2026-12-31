-- =====================================================================
-- Fahrschule · Prüfungsfahrt nachrüsten (Regel R21, Sicht v_einsatz)
-- Für eine Datenbank, in der das Schema fahrschule schon mit Daten steht, zum Beispiel in Supabase.
-- Alle vorhandenen Daten bleiben erhalten. In sql/01_schema.sql ist die Änderung schon enthalten,
-- wer neu aufsetzt, braucht diese Datei nicht.
--
-- Alles oder nichts: Passt eine vorhandene Prüfung nicht zu R21, bricht das Skript ab und ändert nichts.
-- Das Skript läuft nur einmal, beim zweiten Mal meldet es, dass die Spalte schon da ist.
-- =====================================================================

BEGIN;

SET LOCAL search_path = fahrschule, public, extensions;

-- Neue Stundenart und Zuschlag für den Fahrlehrer (1.00 = normale Stunde). Die 25 % sind eine Annahme.
ALTER TABLE stundenart
    ADD COLUMN verguetungsfaktor numeric(3,2) NOT NULL DEFAULT 1.00 CHECK (verguetungsfaktor > 0);
INSERT INTO stundenart (bezeichnung, ist_sonderfahrt, verguetungsfaktor) VALUES ('Prüfungsfahrt', false, 1.25);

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

-- Vorhandene Praxisprüfungen gegen R21 prüfen: Das UPDATE ändert nichts, löst aber die Trigger aus.
UPDATE pruefung SET uhrzeit = uhrzeit WHERE art = 'Praxis';

COMMIT;
