# Projektkontext für Claude

Uni-Projekt an der THWS (Kurse von Prof. Butscher, WS 26/27). Antworte auf **Deutsch**.

## Worum es geht
- **DABA** (Datenbanken), Thema 01 „Fahrschule · Datenbank". Abzugeben: 1. Miniwelt (inkl. was bewusst
  nicht abgebildet wird), 2. ER-Modell mit Kardinalitäten, 3. Normalisierung bis 3NF mit dokumentierten
  Schritten, 4. relationales Modell und angelegte DB, 5. Daten geladen (Musterdaten mit Skript und
  Begründung), 6. SQL-Abfragen, die fachliche Fragen beantworten.
  Knacknuss laut Thema: Der Ausbildungsstand je Schüler muss zu jedem Zeitpunkt ablesbar sein, auch bei
  wiederholten Prüfungen.
- **BINT** (Business Intelligence), Thema 01 „Fahrschule · Auswertung", baut auf derselben DB auf.
  Kennzahlen: Bestehensquote im ersten Versuch, Fahrstunden bis zur Prüfung, Auslastung je Wochentag/Uhrzeit.
  Entscheidungsfrage: *Welcher Fahrlehrer braucht im Schnitt die meisten Stunden bis zur bestandenen
  Prüfung, und woran könnte das liegen?* Abgeben: Datenbasis, Kennzahlen mit Begründung, Sternschema,
  Dashboard, eine Kennzahl gegengerechnet, Grenzen benannt. Kein Data Mining.
- Team: Alexander Adler, Marie Müller, Loris Starkmann. **Abgabe beider Fächer: 19.01.2027** im Moodle
  (elearning.thws.de). Themenwechsel möglich bis 06.01.2027.

## Vorgaben aus den Kursen
- Musterdaten per **Python-Skript** erzeugen, nicht von einer KI ausgeben lassen. Fester Seed;
  Saison-, Wochentags- und Fahrlehrer-Effekte; bewusst eingebaute Lücken, Dubletten und Ausreißer in
  bekannter Menge; 3–5 versteckte Auffälligkeiten. Richtwert: 250 Fahrschüler, 12 Fahrlehrer,
  9.000 Fahrstunden, 400 Prüfungen, 2 Jahre (Abweichen mit Begründung erlaubt). Obergrenze 1 Mio. Zeilen.
  Dokumentiert und bewertet werden: Skript, Annahmen, Muster, Auffälligkeiten, Unsauberkeiten, Werkzeuge.
- **KI-Transparenz** ist Pflicht: Werkzeuge, 3–5 wichtigste Prompts mit Ergebnis, Fehler der KI mit
  Korrektur, Eigenanteil, Gegenprobe, jede Codezeile erklärbar, Ausblick. Bei Arbeit mit Claude daher
  Prompts und Korrekturen festhalten.

## Stand (14.12.2026)
- ✅ `docs/01_miniwelt_er_modell.md`: Entwurf Miniwelt, ER-Modell (10 Tabellen), Kardinalitäten,
  Geschäftsregeln R1–R8. Entscheidung: Ausbildungsstand wird **abgeleitet, nicht gespeichert**;
  jeder Prüfungsversuch ist eine Zeile, Versuchsnummer per `ROW_NUMBER()`; Ausbildung hat einen
  Stammfahrlehrer (wichtig für BINT). Offene Punkte fürs Team stehen in Abschnitt 8.
- ⏭ Nächster Schritt: Normalisierung bis 3NF dokumentieren und `CREATE TABLE`-Skript schreiben.
- Danach: Musterdaten-Skript (Python), Laden, SQL-Abfragen, BINT-Sternschema und Dashboard.

## Technik
- PostgreSQL auf **Supabase**. In PyCharm ist eine Datenverbindung dazu eingerichtet. Vor Änderungen an
  der Datenbank nachfragen.
- Git-Repo, Remote `github.com/Adlerion/DABA`, gearbeitet wird auf `main`.
- `.idea/` (enthält u. a. `dataSources.local.xml`) **nicht committen**.
