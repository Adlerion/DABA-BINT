# Fahrschule: Normalisierung bis zur 3. Normalform

DABA-Punkt 3
Stand: 14.12.2026, Entwurf

Für die Normalisierung stellen wir uns vor, wie eine kleine Fahrschule ohne Datenbank arbeitet. Für jeden Schüler gibt es eine Ausbildungskarte, auf Papier oder als Excel-Tabelle. Oben stehen die Daten des Schülers, darunter wird jede Fahrstunde und jede Prüfung eingetragen. Diese Karte bringen wir Schritt für Schritt in die dritte Normalform und machen danach daraus unser fertiges Schema.

## Überblick

| Schritt | Was wir tun | Ergebnis |
|---|---|---|
| UNF | Die Karte als eine einzige Zeile mit Wiederholungsgruppen | 1 Relation |
| 1NF | Fahrstunden und Prüfungen in eigene Relationen auslagern | 3 Relationen |
| 2NF | Schüler- und Klassendaten abspalten, weil sie nur von einem Teil des Schlüssels abhängen | 5 Relationen |
| 3NF | Fahrlehrer, Fahrzeug und Stundenart abspalten, weil sie transitiv abhängen | 8 Relationen |
| Schema | Tabelle ORT, zwei Regeltabellen, ergänzte Attribute, künstliche Schlüssel | 11 Tabellen |

## 0 Unnormalisierte Form (UNF)

Als Relation geschrieben ist jede Karte eine einzige Zeile. Die geschweiften Klammern `{…}` markieren die Wiederholungsgruppen, also die Teile, die auf einer Karte beliebig oft vorkommen.

```
AUSBILDUNGSKARTE (
  SchuelerNr, Vorname, Nachname, Geburtsdatum, Geschlecht, PLZ, Ort, Telefon, Email, AngemeldetAm,
  Klasse, Klassenbezeichnung, Mindestalter, Beginn, Abbruch,
  StammlehrerNr, StammlehrerName,
  { Datum, Uhrzeit, Dauer, Stundenart, IstSonderfahrt, Status,
    LehrerNr, LehrerName, Kennzeichen, Marke, Modell, Getriebe, Fahrzeugklasse },
  { Pruefungsart, Pruefungsdatum, Pruefungsuhrzeit, Bestanden, PruefLehrerNr, PruefKennzeichen }
)
```

Mit so einer Karte kann man arbeiten, sie hat aber Schwächen. Die Wiederholungsgruppen sind nicht atomar. Die Daten der Fahrlehrer und Fahrzeuge stehen auf Hunderten von Karten, und wenn sich das Kennzeichen eines Fahrzeugs ändert, muss man jede einzelne davon anfassen (Änderungsanomalie). Einen neuen Fahrlehrer kann man erst eintragen, wenn er seine erste Stunde gegeben hat, denn vorher gibt es keine Karte, auf der er stehen könnte (Einfügeanomalie).

## 1 Erste Normalform (1NF)

> Alle Attribute sind atomar, es gibt keine Wiederholungsgruppen.

Wir ziehen die beiden Wiederholungsgruppen in eigene Relationen heraus. Jede Fahrstunde und jede Prüfung wird so zu einer eigenen Zeile.

Zuerst brauchen wir den Schlüssel einer Karte. Eine Karte gehört zu einer Ausbildung, also liegt (SchuelerNr, Klasse) nahe. Das reicht aber nicht. Wer eine Ausbildung abbricht und dieselbe Klasse später neu beginnt, bekommt eine zweite Karte, und die beiden Karten unterscheiden sich nur im Beginn. Der Schlüssel einer Karte ist deshalb (SchuelerNr, Klasse, Beginn).

Für Fahrstunden und Prüfungen reicht weniger. Ein Schüler kann nicht zwei Fahrstunden gleichzeitig haben und auch nicht zwei Prüfungen gleichzeitig ablegen. Schülernummer, Datum und Uhrzeit bestimmen also schon eindeutig, um welche Stunde oder welchen Versuch es geht. Klasse und Beginn nehmen wir trotzdem in beide Relationen auf, damit klar bleibt, zu welcher Ausbildung eine Zeile gehört. Zum Schlüssel gehören sie aber nicht, sonst wäre er nicht minimal.

```
AUSBILDUNG_1NF ( SchuelerNr, Klasse, Beginn,
                 Vorname, Nachname, Geburtsdatum, Geschlecht, PLZ, Ort, Telefon, Email, AngemeldetAm,
                 Klassenbezeichnung, Mindestalter, Abbruch, StammlehrerNr, StammlehrerName )

FAHRSTUNDE_1NF ( SchuelerNr, Datum, Uhrzeit,
                 Klasse, Beginn, Dauer, Stundenart, IstSonderfahrt, Status,
                 LehrerNr, LehrerName, Kennzeichen, Marke, Modell, Getriebe, Fahrzeugklasse )

PRUEFUNG_1NF   ( SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit,
                 Klasse, Beginn, Pruefungsart, Bestanden, PruefLehrerNr, PruefKennzeichen )
```

| Relation | Schlüssel |
|---|---|
| AUSBILDUNG_1NF | (SchuelerNr, Klasse, Beginn) |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) |
| PRUEFUNG_1NF | (SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit) |

## 2 Zweite Normalform (2NF)

> Die Relation ist in 1NF, und jedes Nichtschlüsselattribut hängt vom ganzen Schlüssel ab (keine partiellen Abhängigkeiten).

Bei AUSBILDUNG_1NF ist das an zwei Stellen verletzt. Name, Adresse und die übrigen persönlichen Daten gehören zum Schüler und hängen nur an der SchuelerNr. Bezeichnung und Mindestalter gehören zur Klasse und hängen nur an der Klasse. Beginn, Abbruch und Stammlehrer brauchen dagegen den ganzen Schlüssel.

| Abhängigkeit | Warum partiell |
|---|---|
| SchuelerNr → Vorname, Nachname, Geburtsdatum, Geschlecht, PLZ, Ort, Telefon, Email, AngemeldetAm | hängt nur vom Schüler ab |
| Klasse → Klassenbezeichnung, Mindestalter | hängt nur von der Klasse ab |

Beide Gruppen bekommen eine eigene Relation:

```
FAHRSCHUELER_2NF ( SchuelerNr, Vorname, Nachname, Geburtsdatum, Geschlecht, PLZ, Ort, Telefon, Email, AngemeldetAm )
AUSBILDUNGSKLASSE ( Klasse, Klassenbezeichnung, Mindestalter )
AUSBILDUNG_2NF   ( SchuelerNr, Klasse, Beginn, Abbruch, StammlehrerNr, StammlehrerName )
```

Bei FAHRSTUNDE_1NF und PRUEFUNG_1NF gibt es nichts abzuspalten. Ihr Schlüssel besteht aus SchuelerNr, Datum und Uhrzeit, und keines ihrer Attribute lässt sich schon aus einem Teil davon ablesen. Allein aus der SchuelerNr folgt zum Beispiel nicht die Klasse, weil ein Schüler mehrere Ausbildungen haben kann.

## 3 Dritte Normalform (3NF)

> Die Relation ist in 2NF, und kein Nichtschlüsselattribut hängt transitiv, also über ein anderes Nichtschlüsselattribut, vom Schlüssel ab.

Gut sieht man das Problem beim Stammlehrer: Aus der Ausbildung ergibt sich die StammlehrerNr, und erst über die Nummer der Name. Der Name gehört also eigentlich zum Fahrlehrer und nicht zur Ausbildung. Dasselbe Muster findet sich in den Fahrstunden bei Fahrlehrer, Fahrzeug und Stundenart:

| Relation | Transitive Abhängigkeit | Auflösung |
|---|---|---|
| AUSBILDUNG_2NF | (SchuelerNr, Klasse, Beginn) → StammlehrerNr → StammlehrerName | eigene Relation FAHRLEHRER |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → LehrerNr → LehrerName | ebenfalls FAHRLEHRER |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → Kennzeichen → Marke, Modell, Getriebe, Fahrzeugklasse | eigene Relation FAHRZEUG |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → Stundenart → IstSonderfahrt | eigene Relation STUNDENART |

PRUEFUNG_1NF ist schon in 3NF. Sie enthält nur die Nummer des Fahrlehrers und das Kennzeichen, aber keine Attribute, die davon abhängen.

FAHRSCHUELER_2NF ist ebenfalls schon in 3NF. Man könnte hier SchuelerNr → PLZ → Ort vermuten. Diese Abhängigkeit gibt es in Deutschland aber nicht: Eine PLZ kann mehrere Orte abdecken, und eine Stadt hat oft viele PLZ. Die PLZ bestimmt den Ort also nicht, und die 3NF verlangt hier nichts. Warum wir trotzdem eine Tabelle ORT anlegen, steht in Abschnitt 4.

Nach der 3NF sieht das Modell so aus. Die Schlüsselattribute stehen jeweils vorne.

```
FAHRSCHUELER_3NF  ( SchuelerNr, Vorname, Nachname, Geburtsdatum, Geschlecht, PLZ, Ort, Telefon, Email, AngemeldetAm )
AUSBILDUNGSKLASSE ( Klasse, Klassenbezeichnung, Mindestalter )
AUSBILDUNG_3NF    ( SchuelerNr, Klasse, Beginn, Abbruch, StammlehrerNr )
FAHRLEHRER        ( LehrerNr, LehrerName )
FAHRZEUG          ( Kennzeichen, Marke, Modell, Getriebe, Fahrzeugklasse )
STUNDENART        ( Stundenart, IstSonderfahrt )
FAHRSTUNDE_3NF    ( SchuelerNr, Datum, Uhrzeit, Klasse, Beginn, Dauer, Stundenart, Status, LehrerNr, Kennzeichen )
PRUEFUNG_3NF      ( SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit, Klasse, Beginn, Pruefungsart, Bestanden,
                    PruefLehrerNr, PruefKennzeichen )
```

## 4 Vom 3NF-Ergebnis zum fertigen Schema

Diese acht Relationen sind normalisiert, aber noch nicht unser Datenbankschema. Vier Dinge ändern wir noch. Keines davon ist eine Folge der Normalisierung, es sind bewusste Designentscheidungen.

### Tabelle ORT

PLZ und Ort könnten einfach als Text in FAHRSCHUELER stehen bleiben. Dann würde aber derselbe Ort bei jedem Schüler neu eingetippt, und früher oder später stehen „Frankfurt am Main" und „Frankfurt a. M." nebeneinander. Mit einer eigenen Tabelle ORT gibt es jeden Ort nur einmal, und Auswertungen nach Wohnort werden zuverlässig. Weil die PLZ den Ort nicht bestimmt, kann sie nicht Schlüssel von ORT sein. ORT bekommt deshalb einen eigenen Schlüssel `ort_id`, eindeutig ist das Paar (plz, ortsname).

### Zwei Regeltabellen

FAHRLEHRER_BERECHTIGUNG und PFLICHTSTUNDEN kommen nicht von der Karte. Sie halten Regeln fest, die bei einer Papierkarte nur der Fahrlehrer im Kopf hat: wer welche Klasse ausbilden darf und wie viele Sonderfahrten Pflicht sind.

### Ergänzte und umbenannte Attribute

Vier Attribute stehen auf keiner Ausbildungskarte, weil sie nicht eine Ausbildung betreffen, sondern den Fahrlehrer oder das Fahrzeug selbst. Wir haben sie ergänzt, weil wir über zwei Jahre wissen müssen, wer und was wann im Einsatz war:

| Tabelle | Ergänzt | Bedeutung |
|---|---|---|
| FAHRLEHRER | eintritt_am, austritt_am | Beschäftigungszeitraum; austritt_am leer heißt: noch aktiv |
| FAHRZEUG | in_betrieb_ab, in_betrieb_bis | Zeitraum, in dem das Fahrzeug genutzt wird |

Außerdem heißen einige Attribute im Schema anders als auf der Karte. LehrerName teilen wir in vorname und nachname auf, aus Datum und Uhrzeit einer Fahrstunde wird ein gemeinsamer Zeitstempel beginn, Dauer heißt dauer_min, Klasse heißt kuerzel, und Klassenbezeichnung heißt bezeichnung. Die übrigen Unterschiede sind nur Schreibweise, etwa Pruefungsart → art oder Beginn → beginn_am.

### Künstliche Schlüssel

Die natürlichen Schlüssel von der Karte, etwa (SchuelerNr, Datum, Uhrzeit) oder (SchuelerNr, Klasse, Beginn), sind als Fremdschlüssel lang und umständlich. Wir ersetzen sie deshalb durch künstliche Ganzzahl-Schlüssel (`… GENERATED ALWAYS AS IDENTITY`). Damit dabei die fachliche Eindeutigkeit nicht verloren geht, sichern wir sie über UNIQUE-Constraints ab:

| Tabelle | Fachlich eindeutig | Anmerkung |
|---|---|---|
| FAHRZEUG | kennzeichen | |
| AUSBILDUNGSKLASSE | kuerzel | |
| ORT | (plz, ortsname) | |
| AUSBILDUNG | (schueler_id, klasse_id, beginn_am) | Nach einem Abbruch kann man dieselbe Klasse neu beginnen. |
| FAHRSTUNDE | kein UNIQUE | Ein Exclusion-Constraint verhindert Überschneidungen je Fahrlehrer und je Fahrzeug. Den natürlichen Schlüssel (Schüler, Zeit) sichert Regel R10 per Trigger ab, weil die schueler_id nicht in FAHRSTUNDE steht. |
| PRUEFUNG | (ausbildung_id, art, datum, uhrzeit) | Den natürlichen Schlüssel (Schüler, Datum, Uhrzeit) sichert zusätzlich Regel R10 per Trigger ab. |

### Fertiges Schema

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

## 5 Was wir bewusst nicht speichern

Einiges ließe sich speichern, wäre dann aber redundant. Den Ausbildungsstand, die Versuchsnummer einer Prüfung und das Ende einer Fahrstunde berechnen wir deshalb bei Bedarf. Warum, steht ausführlich in `01_miniwelt_er_modell.md`, Abschnitt 3. Auch das Alter eines Schülers speichern wir nicht, es ergibt sich aus Geburtsdatum und Stichtag.

Beim Status einer Fahrstunde haben wir uns gegen eine eigene Tabelle entschieden. Die Werte `durchgeführt`, `abgesagt` und `nicht erschienen` stehen als Text direkt in FAHRSTUNDE. Es sind feste Werte ohne weitere Attribute, und ein CHECK-Constraint sorgt dafür, dass nichts anderes hineinkommt. Eine eigene Tabelle wäre für drei feste Werte unnötiger Aufwand.
