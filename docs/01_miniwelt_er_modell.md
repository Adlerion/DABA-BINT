# Fahrschule · Miniwelt und ER-Modell (Entwurf)

DABA-Prüfungsleistung, Thema 01 · Team: Alexander Adler, Marie Müller, Loris Starkmann
Stand: 14.12.2026 · Entwurf, im Team noch abzustimmen (siehe „Offene Punkte" am Ende)

---

## 1 · Miniwelt

Eine Fahrschule mit **einem Standort** bildet Fahrschülerinnen und Fahrschüler für verschiedene
Führerscheinklassen aus (vor allem **B**, daneben **A/A2** und **BE**). Betrachtet werden zwei Jahre.

- Ein **Fahrschüler** meldet sich für eine **Ausbildung** in einer bestimmten **Ausbildungsklasse** an.
  Er kann im Lauf der Zeit mehrere Ausbildungen machen, z. B. erst B und ein Jahr später BE oder A.
- Jede Ausbildung hat einen **Stammfahrlehrer**. Einzelne Fahrstunden darf aber auch ein anderer
  Fahrlehrer übernehmen, etwa bei Urlaub oder Krankheit.
- Ein **Fahrlehrer** darf nur in den Klassen ausbilden, für die er eine **Fahrlehrerlaubnis** besitzt.
- Die Fahrschule besitzt **Fahrzeuge**. Jedes Fahrzeug gehört zu genau einer Klasse
  (Pkw mit Schalt- oder Automatikgetriebe, Motorrad, Pkw mit Anhänger).
- Eine **Fahrstunde** findet zu einem festen Zeitpunkt statt. Beteiligt sind genau eine Ausbildung,
  ein Fahrlehrer und ein Fahrzeug. Sie dauert 45 Minuten (Einzelstunde) oder 90 Minuten (Doppelstunde).
  Eine Fahrstunde hat eine **Stundenart**: Übungsfahrt oder eine der Sonderfahrten Überland,
  Autobahn bzw. Dämmerung/Nacht.
  Fahrstunden können abgesagt werden oder der Schüler erscheint nicht. Auch das wird erfasst.
- Je Ausbildungsklasse ist eine **Mindestanzahl an Sonderfahrten** vorgeschrieben,
  bei Klasse B z. B. 5× Überland, 4× Autobahn und 3× Nacht à 45 Minuten.
- Zu jeder Ausbildung gehören eine **theoretische** und eine **praktische Prüfung**. Beide können
  nicht bestanden und wiederholt werden. Die praktische Prüfung setzt eine bestandene Theorieprüfung
  voraus. Bei der praktischen Prüfung sitzen ein Fahrlehrer und ein Fahrzeug der Fahrschule mit drin.
- Eine Ausbildung endet erfolgreich mit der bestandenen praktischen Prüfung.
  Sie kann auch vorher abgebrochen werden.

### Bewusst nicht abgebildet

| Nicht abgebildet | Warum |
|---|---|
| Theorieunterricht und Anwesenheit | Für die Fragestellung „Ausbildungsstand / Stunden bis Prüfung" nicht nötig, würde das Modell stark aufblähen |
| Preise, Rechnungen, Zahlungen | Eigener Themenkomplex (Preishistorie, Teilzahlungen), für BINT nicht gefragt |
| Prüforganisation (TÜV/DEKRA, Prüfer) | Liegt außerhalb der Fahrschule; nur das Ergebnis ist relevant |
| Sehtest, Erste-Hilfe-Kurs, Antrag bei der Führerscheinstelle | Formale Voraussetzungen ohne Auswertungsbezug |
| Mehrere Standorte / Filialen | Eine Fahrschule mit einem Standort, laut Themenbeschreibung |
| Arbeitszeiten, Urlaub der Fahrlehrer, Fahrzeugwartung | Zeigen sich nur indirekt (Vertretungsstunden, Ausfälle) |
| Begleitetes Fahren ab 17, Schlüsselzahl B197 | Sonderfälle, die die Klassenlogik verkomplizieren, ohne Neues zu zeigen |

---

## 2 · Entitäten und Attribute

PK = Primärschlüssel, FK = Fremdschlüssel. Alle Schlüssel sind künstliche Ganzzahl-IDs.

**ORT**: ort_id (PK), plz, ortsname *(das Paar ist eindeutig, siehe Normalisierung)*

**FAHRSCHUELER**: schueler_id (PK), vorname, nachname, geburtsdatum, geschlecht, ort_id (FK), telefon, email, angemeldet_am

**FAHRLEHRER**: fahrlehrer_id (PK), vorname, nachname, eintritt_am, austritt_am *(leer = aktiv)*

**AUSBILDUNGSKLASSE**: klasse_id (PK), kuerzel *(B, A, A2, BE …)*, bezeichnung, mindestalter

**FAHRZEUG**: fahrzeug_id (PK), kennzeichen *(eindeutig)*, marke, modell, getriebe *(schalt / automatik / –)*, klasse_id (FK), in_betrieb_ab, in_betrieb_bis

**STUNDENART**: stundenart_id (PK), bezeichnung *(Übungsfahrt, Überland, Autobahn, Dämmerung/Nacht)*, ist_sonderfahrt

**AUSBILDUNG**: ausbildung_id (PK), schueler_id (FK), klasse_id (FK), stammfahrlehrer_id (FK), beginn_am, abbruch_am *(leer = nicht abgebrochen)*

**FAHRSTUNDE**: fahrstunde_id (PK), ausbildung_id (FK), fahrlehrer_id (FK), fahrzeug_id (FK), stundenart_id (FK), beginn *(Datum + Uhrzeit)*, dauer_min *(45 / 90)*, status *(durchgefuehrt / abgesagt / nicht_erschienen)*

**PRUEFUNG**: pruefung_id (PK), ausbildung_id (FK), art *(theorie / praxis)*, datum, uhrzeit, bestanden, fahrlehrer_id (FK, *nur Praxis*), fahrzeug_id (FK, *nur Praxis*)

### Beziehungen mit eigenen Attributen (n:m)

**FAHRLEHRER_BERECHTIGUNG** (Fahrlehrer ↔ Ausbildungsklasse): fahrlehrer_id (PK, FK), klasse_id (PK, FK), erteilt_am

**PFLICHTSTUNDEN** (Ausbildungsklasse ↔ Stundenart): klasse_id (PK, FK), stundenart_id (PK, FK), mindest_einheiten *(45-Minuten-Einheiten)*

Das Modell hat also **zwei echte n:m-Beziehungen**. Dazu kommt **Fahrschüler ↔ Ausbildungsklasse**,
die über die Entität AUSBILDUNG aufgelöst wird, weil sie eigene Attribute und eine Zeitachse hat.

---

## 3 · Die Knacknuss: Ausbildungsstand speichern oder ableiten?

> Der Ausbildungsstand je Schüler muss zu jedem Zeitpunkt ablesbar sein. Speichern oder ableiten –
> und was passiert, wenn ein Schüler die Prüfung wiederholt?

### Entscheidung: **ableiten, nicht speichern**

Der Ausbildungsstand wird **nicht** als Spalte gespeichert (etwa `ausbildung.status` oder
`ausbildung.anzahl_stunden`). Er wird jedes Mal aus den Ereignissen berechnet, also aus den
Fahrstunden und Prüfungen mit ihren Zeitstempeln.

**Begründung**

1. **„Zu jedem Zeitpunkt" heißt auch: rückwirkend.** Ein gespeicherter Status kennt nur den
   aktuellen Stand. Wie weit war Schüler 17 am 30.06.2026? Das wäre verloren, sobald jemand
   den Status überschreibt. Aus Ereignissen mit Zeitstempel lässt sich dagegen **jeder Stichtag** rekonstruieren:
   Man zählt einfach alles, was vor dem Stichtag lag.
2. **Keine Redundanz, keine Anomalien.** Ein gespeicherter Zähler müsste bei jeder neuen, gelöschten
   oder abgesagten Fahrstunde mitgepflegt werden. Vergisst man das einmal, widersprechen sich
   Zähler und Fahrstunden. Das wäre ein typisches Problem für die 3NF bzw. eine Änderungsanomalie.
3. **Die Datenmenge ist klein.** Bei rund 9.000 Fahrstunden ist die Berechnung für PostgreSQL
   trivial. Falls es doch einmal langsam wird, hilft eine (materialisierte) View. Die Daten
   selbst bleiben dabei ereignisbasiert.

**Was gespeichert wird:** nur, was sich *nicht* ableiten lässt, nämlich `beginn_am` und `abbruch_am`.
Einen Abbruch kann man nicht aus Fahrstunden erkennen, denn „keine Fahrstunden mehr" könnte auch Urlaub bedeuten.

### Prüfungswiederholung

- **Jeder Prüfungsversuch ist eine eigene Zeile** in PRUEFUNG. Nichts wird überschrieben.
- Die **Versuchsnummer wird abgeleitet**, nicht gespeichert:
  `ROW_NUMBER() OVER (PARTITION BY ausbildung_id, art ORDER BY datum, uhrzeit)`.
  Das ist genau die Zahl, die BINT für die „Bestehensquote im ersten Versuch" braucht.
- **Regeln**, abgesichert über Constraints/Trigger oder spätestens beim Erzeugen der Daten:
  - Nach einem *bestandenen* Versuch derselben Art gibt es keinen weiteren.
  - Eine Praxisprüfung erst, wenn die Theorie bestanden ist.
  - Zwischen zwei Versuchen liegen mindestens 14 Tage (Wiederholungsfrist).
  - Zwischen zwei Praxisversuchen liegen in der Regel weitere Fahrstunden. Die zählen ganz normal
    zur Ausbildung, und genau deshalb treiben Wiederholungen die „Stunden bis zur Prüfung" nach oben.

### So sieht die Ableitung aus (SQL-Skizze, PostgreSQL)

Die fertige Fassung steht als Funktion `fahrschule.ausbildungsstand(stichtag)` in `sql/01_schema.sql`.

```sql
-- Ausbildungsstand aller Ausbildungen zu einem beliebigen Stichtag
WITH st AS (            -- absolvierte 45-Minuten-Einheiten je Ausbildung und Stundenart
  SELECT ausbildung_id, stundenart_id, SUM(dauer_min) / 45 AS einheiten
  FROM fahrstunde
  WHERE status = 'durchgefuehrt'
    AND beginn < TIMESTAMP '2026-06-30 00:00'
  GROUP BY ausbildung_id, stundenart_id
),
offen AS (              -- noch fehlende Pflicht-Sonderfahrten
  SELECT a.ausbildung_id,
         SUM(GREATEST(p.mindest_einheiten - COALESCE(st.einheiten, 0), 0)) AS sonderfahrten_offen
  FROM ausbildung a
  JOIN pflichtstunden p ON p.klasse_id = a.klasse_id
  LEFT JOIN st ON st.ausbildung_id = a.ausbildung_id
              AND st.stundenart_id = p.stundenart_id
  GROUP BY a.ausbildung_id
),
pr AS (                 -- Prüfungsstand
  SELECT ausbildung_id,
         BOOL_OR(art = 'theorie' AND bestanden) AS theorie_bestanden,
         BOOL_OR(art = 'praxis'  AND bestanden) AS praxis_bestanden,
         COUNT(*) FILTER (WHERE art = 'praxis') AS praxis_versuche
  FROM pruefung
  WHERE datum < DATE '2026-06-30'
  GROUP BY ausbildung_id
)
SELECT a.ausbildung_id,
       COALESCE((SELECT SUM(einheiten) FROM st WHERE st.ausbildung_id = a.ausbildung_id), 0) AS einheiten_gesamt,
       COALESCE(o.sonderfahrten_offen, 0)  AS sonderfahrten_offen,
       COALESCE(pr.theorie_bestanden, false) AS theorie_bestanden,
       COALESCE(pr.praxis_bestanden,  false) AS praxis_bestanden,
       COALESCE(pr.praxis_versuche, 0)       AS praxis_versuche
FROM ausbildung a
LEFT JOIN offen o ON o.ausbildung_id = a.ausbildung_id
LEFT JOIN pr      ON pr.ausbildung_id = a.ausbildung_id
WHERE a.beginn_am <= DATE '2026-06-30';
```

Später wird daraus eine Funktion `ausbildungsstand(stichtag)` oder eine View. Das Ergebnis ist auch
gleich ein Baustein für DABA-Punkt 6 („Abfragen, die fachliche Fragen beantworten").

---

## 4 · ER-Diagramm

Krähenfuß-Notation (Mermaid). Die zwei n:m-Beziehungen sind schon als eigene Tabellen dargestellt.

```mermaid
erDiagram
    ORT |o--o{ FAHRSCHUELER : "wohnt in"
    FAHRSCHUELER ||--|{ AUSBILDUNG : "absolviert"
    AUSBILDUNGSKLASSE ||--o{ AUSBILDUNG : "in Klasse"
    FAHRLEHRER ||--o{ AUSBILDUNG : "ist Stammfahrlehrer"
    AUSBILDUNG ||--o{ FAHRSTUNDE : "umfasst"
    FAHRLEHRER ||--o{ FAHRSTUNDE : "erteilt"
    FAHRZEUG ||--o{ FAHRSTUNDE : "wird genutzt in"
    STUNDENART ||--o{ FAHRSTUNDE : "ist Art von"
    AUSBILDUNG ||--o{ PRUEFUNG : "hat Versuch"
    FAHRLEHRER |o--o{ PRUEFUNG : "begleitet (nur Praxis)"
    FAHRZEUG |o--o{ PRUEFUNG : "genutzt in (nur Praxis)"
    AUSBILDUNGSKLASSE ||--o{ FAHRZEUG : "Fahrzeugklasse"
    FAHRLEHRER ||--|{ FAHRLEHRER_BERECHTIGUNG : "besitzt"
    AUSBILDUNGSKLASSE ||--o{ FAHRLEHRER_BERECHTIGUNG : "erlaubt"
    AUSBILDUNGSKLASSE ||--o{ PFLICHTSTUNDEN : "fordert"
    STUNDENART ||--o{ PFLICHTSTUNDEN : "gefordert als"

    FAHRSCHUELER {
        int schueler_id PK
        string vorname
        string nachname
        date geburtsdatum
        string geschlecht
        int ort_id FK
        string telefon
        string email
        date angemeldet_am
    }
    ORT {
        int ort_id PK
        string plz
        string ortsname
    }
    FAHRLEHRER {
        int fahrlehrer_id PK
        string vorname
        string nachname
        date eintritt_am
        date austritt_am
    }
    AUSBILDUNGSKLASSE {
        int klasse_id PK
        string kuerzel
        string bezeichnung
        int mindestalter
    }
    FAHRZEUG {
        int fahrzeug_id PK
        string kennzeichen
        string marke
        string modell
        string getriebe
        int klasse_id FK
        date in_betrieb_ab
        date in_betrieb_bis
    }
    STUNDENART {
        int stundenart_id PK
        string bezeichnung
        boolean ist_sonderfahrt
    }
    AUSBILDUNG {
        int ausbildung_id PK
        int schueler_id FK
        int klasse_id FK
        int stammfahrlehrer_id FK
        date beginn_am
        date abbruch_am
    }
    FAHRSTUNDE {
        int fahrstunde_id PK
        int ausbildung_id FK
        int fahrlehrer_id FK
        int fahrzeug_id FK
        int stundenart_id FK
        timestamp beginn
        int dauer_min
        string status
    }
    PRUEFUNG {
        int pruefung_id PK
        int ausbildung_id FK
        string art
        date datum
        time uhrzeit
        boolean bestanden
        int fahrlehrer_id FK
        int fahrzeug_id FK
    }
    FAHRLEHRER_BERECHTIGUNG {
        int fahrlehrer_id PK
        int klasse_id PK
        date erteilt_am
    }
    PFLICHTSTUNDEN {
        int klasse_id PK
        int stundenart_id PK
        int mindest_einheiten
    }
```

---

## 5 · Kardinalitäten in (min,max)-Notation

In der (min,max)-Notation steht an jeder Entität, **wie oft sie selbst** an der Beziehung teilnimmt.
Die Sätze darunter sind die fachliche Begründung, die in die Abgabe gehört.

| Entität A | (min,max) A | Beziehung | (min,max) B | Entität B |
|---|---|---|---|---|
| Ort | (0,n) | Wohnort von | (0,1) | Fahrschüler |
| Fahrschüler | (1,n) | absolviert | (1,1) | Ausbildung |
| Ausbildungsklasse | (0,n) | in Klasse | (1,1) | Ausbildung |
| Fahrlehrer | (0,n) | ist Stammfahrlehrer von | (1,1) | Ausbildung |
| Ausbildung | (0,n) | umfasst | (1,1) | Fahrstunde |
| Fahrlehrer | (0,n) | erteilt | (1,1) | Fahrstunde |
| Fahrzeug | (0,n) | wird genutzt in | (1,1) | Fahrstunde |
| Stundenart | (0,n) | ist Art von | (1,1) | Fahrstunde |
| Ausbildung | (0,n) | hat Versuch | (1,1) | Prüfung |
| Fahrlehrer | (0,n) | begleitet | (0,1) | Prüfung |
| Fahrzeug | (0,n) | genutzt in | (0,1) | Prüfung |
| Ausbildungsklasse | (0,n) | Fahrzeugklasse von | (1,1) | Fahrzeug |
| Fahrlehrer | (1,n) | berechtigt für | (0,n) | Ausbildungsklasse |
| Ausbildungsklasse | (0,n) | fordert (mindest_einheiten) | (0,n) | Stundenart |

**In Worten (Auswahl):**

- Ein Fahrschüler absolviert **mindestens eine, ggf. mehrere** Ausbildungen. Wer keine Ausbildung hat,
  ist kein Fahrschüler. Jede Ausbildung gehört zu **genau einem** Fahrschüler.
- Eine Ausbildung kann **noch keine** Fahrstunde haben (frisch angemeldet). Jede Fahrstunde gehört zu **genau einer** Ausbildung.
- Eine Ausbildung hat **null bis viele** Prüfungsversuche, und genau hier steckt die Wiederholung.
- Ein Prüfungsversuch hat **keinen oder einen** begleitenden Fahrlehrer: Bei der Theorie ist keiner dabei, bei der Praxis genau einer.
- Ein Fahrlehrer ist für **mindestens eine** Klasse berechtigt (sonst wäre er kein Fahrlehrer). Für eine
  Klasse kann es **keinen oder viele** berechtigte Fahrlehrer geben.

---

## 6 · Geschäftsregeln, die das ER-Modell allein nicht ausdrückt

Diese Regeln setzen wir später als CHECK-Constraints oder Trigger um, oder wir halten sie
zumindest beim Erzeugen der Musterdaten ein. Sie sind gute Punkte für die Dokumentation.

| # | Regel | Umsetzung (Vorschlag) |
|---|---|---|
| R1 | Theorieprüfung hat keinen Fahrlehrer und kein Fahrzeug, Praxisprüfung hat beides | `CHECK ((art='theorie' AND fahrlehrer_id IS NULL AND fahrzeug_id IS NULL) OR (art='praxis' AND fahrlehrer_id IS NOT NULL AND fahrzeug_id IS NOT NULL))` |
| R2 | Praxisprüfung nur nach bestandener Theorie | Trigger auf PRUEFUNG |
| R3 | Nach bestandenem Versuch keine weitere Prüfung derselben Art | Partieller Unique-Index `UNIQUE (ausbildung_id, art) WHERE bestanden` verhindert zwei bestandene Versuche. Dass danach gar kein Versuch mehr folgt, braucht zusätzlich einen Trigger. |
| R4 | Fahrlehrer braucht eine Berechtigung für die Klasse der Ausbildung | Trigger auf FAHRSTUNDE |
| R5 | Fahrzeugklasse passt zur Ausbildungsklasse | Trigger auf FAHRSTUNDE |
| R6 | Ein Fahrlehrer bzw. ein Fahrzeug hat keine zwei sich überschneidenden Fahrstunden | PostgreSQL Exclusion-Constraint mit `tsrange` (Erweiterung `btree_gist`) |
| R7 | dauer_min ∈ {45, 90}, status aus festgelegter Liste | `CHECK` |
| R8 | Fahrstunden nur zwischen beginn_am und Abbruch bzw. bestandener Praxisprüfung | Trigger oder Prüfabfrage |

---

## 7 · Schon mitgedacht für BINT

Die BINT-Frage lautet: *„Welcher Fahrlehrer braucht im Schnitt die meisten Stunden bis zur bestandenen
Prüfung?"* Dafür ist der **Stammfahrlehrer** in AUSBILDUNG entscheidend. Ohne ihn wüsste man nicht,
wem man eine Ausbildung zurechnen soll, wenn mehrere Fahrlehrer daran beteiligt waren.
Daraus ergibt sich auch eine Grenze, die wir in BINT benennen sollten: Vertretungsstunden
verwässern die Zurechnung.

Die Kennzahlen aus dem BINT-Thema lassen sich alle aus diesem Modell ableiten:
- *Bestehensquote im ersten Versuch* → PRUEFUNG + abgeleitete Versuchsnummer
- *Fahrstunden bis zur Prüfung* → FAHRSTUNDE vor dem Datum der bestandenen Praxisprüfung
- *Auslastung je Wochentag/Uhrzeit* → FAHRSTUNDE.beginn, dauer_min, status

---

## 8 · Offene Punkte fürs Team

1. **Klassen:** Reichen B, A/A2 und BE, oder nur B? Nur B wäre einfacher, aber dann verliert die
   n:m-Beziehung Fahrlehrer ↔ Klasse an Aussagekraft.
2. ~~**Wohnort**~~ **entschieden:** eigene Tabelle ORT mit eigenem Schlüssel, das Paar (plz, ortsname) ist
   eindeutig. Begründung in `02_normalisierung.md`.
3. **Prüfung in die Auslastung einrechnen?** Eine Praxisprüfung belegt Fahrlehrer und Fahrzeug ebenfalls.
   Bisher ist sie keine Fahrstunde.
4. **Richtwert 400 Prüfungen:** Bei rund 250 Schülern mit Theorie + Praxis + Wiederholungen kommen eher
   400–550 Versuche zusammen. Abweichen ist erlaubt, wir müssen es nur begründen.

---

> **KI-Transparenz:** Dieser Entwurf wurde mit Claude (Anthropic) erstellt. Für die KI-Doku festhalten:
> den Prompt, was übernommen wurde und was wir geändert haben, nachdem wir es geprüft hatten.
