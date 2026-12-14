# Fahrschule · Normalisierung bis zur 3. Normalform

DABA-Punkt 3 · Entwurf, Stand 14.12.2026

Ausgangspunkt ist die Art, wie eine kleine Fahrschule ohne Datenbank arbeitet: Für jeden Schüler gibt es eine
**Ausbildungskarte** (Papier oder Excel). In ihr werden Stammdaten, jede Fahrstunde und jede Prüfung
untereinander eingetragen. Diese Karte normalisieren wir Schritt für Schritt.

---

## 0 · Unnormalisierte Form (UNF)

Eine Zeile je Ausbildungskarte. `{…}` steht für Wiederholungsgruppen.

```
AUSBILDUNGSKARTE (
  SchuelerNr, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email,
  Klasse, Klassenbezeichnung, Mindestalter, Beginn, Abbruch,
  StammlehrerNr, StammlehrerName,
  { Datum, Uhrzeit, Dauer, Stundenart, IstSonderfahrt, Status,
    LehrerNr, LehrerName, Kennzeichen, Fahrzeugmodell, Getriebe, Fahrzeugklasse },
  { Pruefungsart, Pruefungsdatum, Pruefungsuhrzeit, Bestanden, PruefLehrerNr, PruefKennzeichen }
)
```

**Probleme:** Die Wiederholungsgruppen sind nicht atomar. Fahrlehrer- und Fahrzeugdaten stehen auf hunderten
Karten. Ändert sich das Kennzeichen eines Fahrzeugs, muss man jede Karte anfassen (Änderungsanomalie).
Ein neuer Fahrlehrer lässt sich erst erfassen, wenn er seine erste Stunde gegeben hat (Einfügeanomalie).

---

## 1 · Erste Normalform (1NF)

> Alle Attribute sind atomar, es gibt keine Wiederholungsgruppen.

Die zwei Wiederholungsgruppen werden zu eigenen Relationen. Ihr Schlüssel enthält den Schlüssel der Karte.
Eine Karte ist eine Ausbildung, also **(SchuelerNr, Klasse)**.

```
AUSBILDUNG_1NF ( SchuelerNr, Klasse, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email,
                 Klassenbezeichnung, Mindestalter, Beginn, Abbruch, StammlehrerNr, StammlehrerName )

FAHRSTUNDE_1NF ( SchuelerNr, Klasse, Datum, Uhrzeit,
                 Dauer, Stundenart, IstSonderfahrt, Status,
                 LehrerNr, LehrerName, Kennzeichen, Fahrzeugmodell, Getriebe, Fahrzeugklasse )

PRUEFUNG_1NF   ( SchuelerNr, Klasse, Pruefungsart, Pruefungsdatum, Pruefungsuhrzeit,
                 Bestanden, PruefLehrerNr, PruefKennzeichen )
```

Schlüssel: AUSBILDUNG_1NF (SchuelerNr, Klasse) · FAHRSTUNDE_1NF (SchuelerNr, Klasse, Datum, Uhrzeit) ·
PRUEFUNG_1NF (SchuelerNr, Klasse, Pruefungsart, Pruefungsdatum, Pruefungsuhrzeit). Ein Schüler hat zur gleichen
Zeit höchstens eine Fahrstunde, deshalb identifiziert (SchuelerNr, Klasse, Datum, Uhrzeit) eine Fahrstunde.

---

## 2 · Zweite Normalform (2NF)

> 1NF, und jedes Nichtschlüsselattribut hängt vom **ganzen** Schlüssel ab (keine partiellen Abhängigkeiten).

In `AUSBILDUNG_1NF` mit dem Schlüssel (SchuelerNr, Klasse) gibt es partielle Abhängigkeiten:

| Abhängigkeit | Problem |
|---|---|
| SchuelerNr → Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email | hängt nur vom Schüler ab |
| Klasse → Klassenbezeichnung, Mindestalter | hängt nur von der Klasse ab |

Abgespalten wird:

```
FAHRSCHUELER_2NF ( SchuelerNr, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email )
AUSBILDUNGSKLASSE ( Klasse, Klassenbezeichnung, Mindestalter )
AUSBILDUNG_2NF   ( SchuelerNr, Klasse, Beginn, Abbruch, StammlehrerNr, StammlehrerName )
```

`FAHRSTUNDE_1NF` und `PRUEFUNG_1NF` sind schon in 2NF. Alle ihre Nichtschlüsselattribute beschreiben genau
diese Stunde bzw. diesen Versuch und brauchen dafür den ganzen Schlüssel.

---

## 3 · Dritte Normalform (3NF)

> 2NF, und kein Nichtschlüsselattribut hängt transitiv (über ein anderes Nichtschlüsselattribut) vom Schlüssel ab.

| Relation | Transitive Abhängigkeit | Auflösung |
|---|---|---|
| FAHRSCHUELER_2NF | SchuelerNr → PLZ → Ort | eigene Relation ORT |
| AUSBILDUNG_2NF | (SchuelerNr, Klasse) → StammlehrerNr → StammlehrerName | eigene Relation FAHRLEHRER |
| FAHRSTUNDE_1NF | … → LehrerNr → LehrerName | FAHRLEHRER |
| FAHRSTUNDE_1NF | … → Kennzeichen → Fahrzeugmodell, Getriebe, Fahrzeugklasse | eigene Relation FAHRZEUG |
| FAHRSTUNDE_1NF | … → Stundenart → IstSonderfahrt | eigene Relation STUNDENART |

**Sonderfall PLZ → Ort.** In Deutschland gilt das nicht immer: Eine PLZ kann mehrere Orte abdecken, und eine
Stadt hat viele PLZ. Deshalb bekommt ORT einen eigenen Schlüssel `ort_id`, und das Paar (PLZ, Ortsname) ist
eindeutig. Damit ist die transitive Abhängigkeit aufgelöst, ohne eine falsche Regel „PLZ bestimmt Ort" ins Modell
zu schreiben.

**Ergebnis in 3NF:**

```
ORT                 ( ort_id, plz, ortsname )
FAHRSCHUELER        ( schueler_id, vorname, nachname, geburtsdatum, geschlecht, ort_id→ORT, telefon, email, angemeldet_am )
AUSBILDUNGSKLASSE   ( klasse_id, kuerzel, bezeichnung, mindestalter )
FAHRLEHRER          ( fahrlehrer_id, vorname, nachname, eintritt_am, austritt_am )
FAHRZEUG            ( fahrzeug_id, kennzeichen, marke, modell, getriebe, klasse_id→AUSBILDUNGSKLASSE, in_betrieb_ab, in_betrieb_bis )
STUNDENART          ( stundenart_id, bezeichnung, ist_sonderfahrt )
AUSBILDUNG          ( ausbildung_id, schueler_id→FAHRSCHUELER, klasse_id→AUSBILDUNGSKLASSE,
                      stammfahrlehrer_id→FAHRLEHRER, beginn_am, abbruch_am )
FAHRSTUNDE          ( fahrstunde_id, ausbildung_id→AUSBILDUNG, fahrlehrer_id→FAHRLEHRER, fahrzeug_id→FAHRZEUG,
                      stundenart_id→STUNDENART, beginn, dauer_min, status )
PRUEFUNG            ( pruefung_id, ausbildung_id→AUSBILDUNG, art, datum, uhrzeit, bestanden,
                      fahrlehrer_id→FAHRLEHRER, fahrzeug_id→FAHRZEUG )
FAHRLEHRER_BERECHTIGUNG ( fahrlehrer_id→FAHRLEHRER, klasse_id→AUSBILDUNGSKLASSE, erteilt_am )
PFLICHTSTUNDEN      ( klasse_id→AUSBILDUNGSKLASSE, stundenart_id→STUNDENART, mindest_einheiten )
```

Die letzten beiden Relationen stammen nicht aus der Karte. Sie bilden Regeln ab, die auf der Karte nur im Kopf
des Fahrlehrers existieren: wer welche Klasse ausbilden darf und wie viele Sonderfahrten Pflicht sind.

---

## 4 · Künstliche Schlüssel

Die natürlichen Schlüssel aus der Karte, etwa (SchuelerNr, Klasse, Datum, Uhrzeit), werden durch künstliche
Ganzzahl-Schlüssel (`… GENERATED ALWAYS AS IDENTITY`) ersetzt. Die fachliche Eindeutigkeit bleibt über
UNIQUE-Constraints erhalten:

| Tabelle | Fachlicher Schlüssel (UNIQUE) |
|---|---|
| FAHRZEUG | kennzeichen |
| AUSBILDUNGSKLASSE | kuerzel |
| ORT | (plz, ortsname) |
| AUSBILDUNG | (schueler_id, klasse_id, beginn_am) – dieselbe Klasse kann nach einem Abbruch neu begonnen werden |
| FAHRSTUNDE | Überschneidungen verhindert ein Exclusion-Constraint je Fahrlehrer und je Fahrzeug |
| PRUEFUNG | (ausbildung_id, art, datum, uhrzeit) |

## 5 · Bewusst nicht normalisiert bzw. bewusst nicht gespeichert

- **Ausbildungsstand, Versuchsnummer, Ende einer Fahrstunde:** werden abgeleitet und nicht gespeichert.
  Gespeichert wären sie redundant (Begründung in `01_miniwelt_er_modell.md`, Abschnitt 3).
- **Alter des Schülers:** folgt aus Geburtsdatum und Stichtag und wird nicht gespeichert.
- **Status als Text** (`durchgefuehrt`, `abgesagt`, `nicht_erschienen`) statt eigener Tabelle: Die Werte sind
  fest und haben keine weiteren Attribute. Ein CHECK-Constraint sichert sie ab. Für drei feste Werte wäre eine
  eigene Tabelle Überaufwand.
