# Fahrschule: Normalisierung bis zur 3. Normalform

DABA-Punkt 3
Stand: 15.12.2026, Entwurf

Für die Normalisierung stellen wir uns vor, wie eine kleine Fahrschule ohne Datenbank arbeitet. Für jeden Schüler gibt es eine Ausbildungskarte, auf Papier oder als Excel-Tabelle. Oben stehen die Daten des Schülers, darunter wird jede Fahrstunde, jede Prüfung und jede Zahlung eingetragen. Außerdem stehen auf der Karte die Nachweise des Schülers (Sehtest, Erste Hilfe) und beim begleiteten Fahren die Begleitpersonen. Diese Karte bringen wir Schritt für Schritt in die dritte Normalform und machen danach daraus unser fertiges Schema.

## Überblick

| Schritt | Was wir tun | Ergebnis |
|---|---|---|
| UNF | Die Karte als eine einzige Zeile mit Wiederholungsgruppen | 1 Relation |
| 1NF | Fahrstunden, Prüfungen, Zahlungen, Nachweise, mitgebrachte Fahrerlaubnisse, Begleitpersonen und besuchte Theoriestunden in eigene Relationen auslagern | 8 Relationen |
| 2NF | Schüler- und Klassendaten abspalten, Nachweise und mitgebrachte Fahrerlaubnisse vom Schlüssel der Ausbildung lösen, weil sie nur von einem Teil des Schlüssels abhängen, Theoriestunde von der Anwesenheit trennen | 11 Relationen |
| 3NF | Fahrlehrer, Fahrzeug, Stundenart und Thema abspalten, weil sie transitiv abhängen | 15 Relationen |
| Schema | Tabellen ORT, LEHRBERECHTIGUNG und FAHRERLAUBNISKLASSE, fünf Regeltabellen, ergänzte Attribute, künstliche Schlüssel | 23 Tabellen |

## 0 Unnormalisierte Form (UNF)

Als Relation geschrieben ist jede Karte eine einzige Zeile. Die geschweiften Klammern `{…}` markieren die Wiederholungsgruppen, also die Teile, die auf einer Karte beliebig oft vorkommen.

```
AUSBILDUNGSKARTE (
  SchuelerNr, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber,
  { Nachweisart, Nachweisdatum, AusgestelltVon },
  { MitgebrachteKlasse, ErteiltAm },
  Klasse, Klassenbezeichnung, Mindestalter, Lehrberechtigung, Fahrerlaubnisklasse, Beginn, Abbruch, BegleitetesFahren,
  StammlehrerNr, StammlehrerName,
  { BegleitVorname, BegleitNachname, BegleitGeburtsdatum, BegleitFuehrerscheinSeit },
  { Theoriedatum, Theoriezeit, Thema, Themenbezeichnung, Stoff, ThemaLehrberechtigung, TheorieLehrerNr, TheorieLehrerName },
  { Datum, Uhrzeit, Dauer, Stundenart, IstSonderfahrt, Status, Preis,
    LehrerNr, LehrerName, Kennzeichen, Fahrzeugart, Marke, Modell, Getriebe,
    AnhaengerKennzeichen, AnhaengerMarke, AnhaengerModell },
  { Pruefungsart, Pruefungsdatum, Pruefungsuhrzeit, Bestanden, Preis,
    PruefLehrerNr, PruefKennzeichen, PruefAnhaengerKennzeichen },
  { Zahlungsdatum, Betrag, Zahlart }
)
```

Die Nachweise und die Fahrerlaubnisse, die der Schüler von woanders mitbringt (etwa B bei einer BE-Ausbildung), gehören zum Schüler. Sie stehen deshalb auf jeder Karte dieses Schülers, bei einer zweiten Ausbildung also noch einmal. Die Klasse auf der Karte ist der Ausbildungsweg (etwa A-Aufstieg), die Fahrerlaubnisklasse das, was danach im Führerschein steht (A). Die Begleitpersonen gibt es nur beim begleiteten Fahren ab 17.

Auf der Rückseite der Karte hakt die Fahrschule jede besuchte Theoriestunde ab: wann sie war, welches Thema dran war und wer unterrichtet hat.

Den Anhänger tragen wir wie ein eigenes Fahrzeug mit eigenem Kennzeichen ein, nicht als „Pkw mit Anhänger". Die Anhänger-Felder bleiben leer, außer bei BE. Beim Preis steht, was die Fahrstunde oder der Prüfungsversuch laut Preisliste gekostet hat.

Mit so einer Karte kann man arbeiten, sie hat aber Schwächen. Die Wiederholungsgruppen sind nicht atomar. Die Daten der Fahrlehrer und Fahrzeuge stehen auf Hunderten von Karten, und wenn sich das Kennzeichen eines Fahrzeugs ändert, muss man jede einzelne davon anfassen (Änderungsanomalie). Einen neuen Fahrlehrer kann man erst eintragen, wenn er seine erste Stunde gegeben hat, denn vorher gibt es keine Karte, auf der er stehen könnte (Einfügeanomalie).

## 1 Erste Normalform (1NF)

> Alle Attribute sind atomar, es gibt keine Wiederholungsgruppen.

Wir ziehen die sieben Wiederholungsgruppen in eigene Relationen heraus. Jede Fahrstunde, jede Prüfung, jede Zahlung, jeder Nachweis, jede mitgebrachte Fahrerlaubnis, jede Begleitperson und jede besuchte Theoriestunde wird so zu einer eigenen Zeile.

Zuerst brauchen wir den Schlüssel einer Karte. Eine Karte gehört zu einer Ausbildung, also liegt (SchuelerNr, Klasse) nahe. Das reicht aber nicht. Wer eine Ausbildung abbricht und dieselbe Klasse später neu beginnt, bekommt eine zweite Karte, und die beiden Karten unterscheiden sich nur im Beginn. Der Schlüssel einer Karte ist deshalb (SchuelerNr, Klasse, Beginn).

Für Fahrstunden und Prüfungen reicht weniger. Ein Schüler kann nicht zwei Fahrstunden gleichzeitig haben und auch nicht zwei Prüfungen gleichzeitig ablegen. Schülernummer, Datum und Uhrzeit bestimmen also schon eindeutig, um welche Stunde oder welchen Versuch es geht. Klasse und Beginn nehmen wir trotzdem in beide Relationen auf, damit klar bleibt, zu welcher Ausbildung eine Zeile gehört. Zum Schlüssel gehören sie aber nicht, sonst wäre er nicht minimal.

Eine Zahlung gehört dagegen zur Ausbildung, nicht zu einem Termin. Ihr Schlüssel ist der Schlüssel der Karte plus das Zahlungsdatum. Wir nehmen dabei an, dass für eine Ausbildung an einem Tag höchstens eine Zahlung eingeht.

Bei Nachweisen und Begleitpersonen gehen wir genauso vor: Schlüssel der Karte plus das, was die Zeile innerhalb der Karte unterscheidet. Ein Nachweis ist durch Art und Datum bestimmt (an einem Tag macht niemand zwei Sehtests), eine mitgebrachte Fahrerlaubnis durch ihre Klasse und eine Begleitperson durch Vor- und Nachname. Für die Anwesenheit reichen Datum und Uhrzeit der Theoriestunde, denn es gibt nur einen Schulungsraum und damit nie zwei Theoriestunden gleichzeitig.

```
AUSBILDUNG_1NF ( SchuelerNr, Klasse, Beginn, BegleitetesFahren,
                 Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber,
                 Klassenbezeichnung, Mindestalter, Lehrberechtigung, Abbruch, StammlehrerNr, StammlehrerName )

FAHRSTUNDE_1NF ( SchuelerNr, Datum, Uhrzeit,
                 Klasse, Beginn, Dauer, Stundenart, IstSonderfahrt, Status, Preis,
                 LehrerNr, LehrerName, Kennzeichen, Fahrzeugart, Marke, Modell, Getriebe,
                 AnhaengerKennzeichen, AnhaengerMarke, AnhaengerModell )

PRUEFUNG_1NF   ( SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit,
                 Klasse, Beginn, Pruefungsart, Bestanden, Preis, PruefLehrerNr, PruefKennzeichen,
                 PruefAnhaengerKennzeichen )

ZAHLUNG_1NF    ( SchuelerNr, Klasse, Beginn, Zahlungsdatum, Betrag, Zahlart )

NACHWEIS_1NF   ( SchuelerNr, Klasse, Beginn, Nachweisart, Nachweisdatum, AusgestelltVon )

VORBESITZ_1NF  ( SchuelerNr, Klasse, Beginn, MitgebrachteKlasse, ErteiltAm )

BEGLEITPERSON_1NF ( SchuelerNr, Klasse, Beginn, BegleitVorname, BegleitNachname,
                    BegleitGeburtsdatum, BegleitFuehrerscheinSeit )

ANWESENHEIT_1NF ( SchuelerNr, Klasse, Beginn, Theoriedatum, Theoriezeit, Thema, Themenbezeichnung, Stoff,
                  ThemaLehrberechtigung, TheorieLehrerNr, TheorieLehrerName )
```

| Relation | Schlüssel |
|---|---|
| AUSBILDUNG_1NF | (SchuelerNr, Klasse, Beginn) |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) |
| PRUEFUNG_1NF | (SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit) |
| ZAHLUNG_1NF | (SchuelerNr, Klasse, Beginn, Zahlungsdatum) |
| NACHWEIS_1NF | (SchuelerNr, Klasse, Beginn, Nachweisart, Nachweisdatum) |
| VORBESITZ_1NF | (SchuelerNr, Klasse, Beginn, MitgebrachteKlasse) |
| BEGLEITPERSON_1NF | (SchuelerNr, Klasse, Beginn, BegleitVorname, BegleitNachname) |
| ANWESENHEIT_1NF | (SchuelerNr, Klasse, Beginn, Theoriedatum, Theoriezeit) |

## 2 Zweite Normalform (2NF)

> Die Relation ist in 1NF, und jedes Nichtschlüsselattribut hängt vom ganzen Schlüssel ab (keine partiellen Abhängigkeiten).

Bei AUSBILDUNG_1NF ist das an zwei Stellen verletzt. Name, Adresse und die übrigen persönlichen Daten gehören zum Schüler und hängen nur an der SchuelerNr. Bezeichnung, Mindestalter, Lehrberechtigung und Fahrerlaubnisklasse gehören zur Klasse und hängen nur an der Klasse. Beginn, Abbruch und Stammlehrer brauchen dagegen den ganzen Schlüssel.

| Abhängigkeit | Warum partiell |
|---|---|
| SchuelerNr → Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber | hängt nur vom Schüler ab |
| Klasse → Klassenbezeichnung, Mindestalter, Lehrberechtigung, Fahrerlaubnisklasse | hängt nur von der Klasse ab |

Beide Gruppen bekommen eine eigene Relation:

```
FAHRSCHUELER_2NF ( SchuelerNr, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber )
AUSBILDUNGSKLASSE ( Klasse, Klassenbezeichnung, Mindestalter, Lehrberechtigung, Fahrerlaubnisklasse )
AUSBILDUNG_2NF   ( SchuelerNr, Klasse, Beginn, Abbruch, BegleitetesFahren, StammlehrerNr, StammlehrerName )
```

Bei ZAHLUNG_1NF gibt es nichts abzuspalten: Betrag und Zahlart gehören zu genau einer Zahlung, und dafür braucht man den ganzen Schlüssel. Dasselbe gilt für BEGLEITPERSON_1NF, denn eine Begleitperson wird für genau eine Ausbildung eingetragen.

Anders bei NACHWEIS_1NF: Wer wann bei welchem Optiker einen Sehtest gemacht hat, hängt nicht von der Ausbildung ab. AusgestelltVon hängt nur an (SchuelerNr, Nachweisart, Nachweisdatum), also an einem Teil des Schlüssels. Klasse und Beginn fallen deshalb aus dem Schlüssel heraus:

```
NACHWEIS_2NF ( SchuelerNr, Nachweisart, Nachweisdatum, AusgestelltVon )
```

Damit steht ein Nachweis nur noch einmal in der Datenbank, auch wenn der Schüler zwei Ausbildungen macht. Bei VORBESITZ_1NF ist es genauso: Wann der Schüler seinen mitgebrachten Führerschein bekommen hat, hängt nur an (SchuelerNr, MitgebrachteKlasse):

```
VORBESITZ_2NF ( SchuelerNr, MitgebrachteKlasse, ErteiltAm )
```

Auch bei ANWESENHEIT_1NF hängt fast alles nur an einem Teil des Schlüssels. Thema, Stoff und Lehrer einer Theoriestunde stehen fest, sobald Theoriedatum und Theoriezeit bekannt sind, egal welcher Schüler dabei war. Wir spalten die Theoriestunde ab, übrig bleibt nur der Vermerk, wer da war:

```
THEORIESTUNDE_2NF ( Theoriedatum, Theoriezeit, Thema, Themenbezeichnung, Stoff, ThemaLehrberechtigung,
                    TheorieLehrerNr, TheorieLehrerName )
ANWESENHEIT_2NF   ( SchuelerNr, Klasse, Beginn, Theoriedatum, Theoriezeit )
```

Bei FAHRSTUNDE_1NF und PRUEFUNG_1NF gibt es ebenfalls nichts abzuspalten. Ihr Schlüssel besteht aus SchuelerNr, Datum und Uhrzeit, und keines ihrer Attribute lässt sich schon aus einem Teil davon ablesen. Allein aus der SchuelerNr folgt zum Beispiel nicht die Klasse, weil ein Schüler mehrere Ausbildungen haben kann.

## 3 Dritte Normalform (3NF)

> Die Relation ist in 2NF, und kein Nichtschlüsselattribut hängt transitiv, also über ein anderes Nichtschlüsselattribut, vom Schlüssel ab.

Gut sieht man das Problem beim Stammlehrer: Aus der Ausbildung ergibt sich die StammlehrerNr, und erst über die Nummer der Name. Der Name gehört also eigentlich zum Fahrlehrer und nicht zur Ausbildung. Dasselbe Muster findet sich in den Fahrstunden bei Fahrlehrer, Fahrzeug und Stundenart:

| Relation | Transitive Abhängigkeit | Auflösung |
|---|---|---|
| AUSBILDUNG_2NF | (SchuelerNr, Klasse, Beginn) → StammlehrerNr → StammlehrerName | eigene Relation FAHRLEHRER |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → LehrerNr → LehrerName | ebenfalls FAHRLEHRER |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → Kennzeichen → Fahrzeugart, Marke, Modell, Getriebe | eigene Relation FAHRZEUG |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → AnhaengerKennzeichen → AnhaengerMarke, AnhaengerModell | ebenfalls FAHRZEUG, denn ein Anhänger ist ein Fahrzeug |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → Stundenart → IstSonderfahrt | eigene Relation STUNDENART |
| THEORIESTUNDE_2NF | (Theoriedatum, Theoriezeit) → Thema → Themenbezeichnung, Stoff, ThemaLehrberechtigung | eigene Relation THEMA |
| THEORIESTUNDE_2NF | (Theoriedatum, Theoriezeit) → TheorieLehrerNr → TheorieLehrerName | ebenfalls FAHRLEHRER |

PRUEFUNG_1NF ist schon in 3NF. Sie enthält nur die Nummer des Fahrlehrers und die Kennzeichen, aber keine Attribute, die davon abhängen.

Beim Preis auf der Karte gibt es ebenfalls eine Abhängigkeit über Nichtschlüsselattribute: Er ergibt sich aus Klasse, Stundenart (bzw. Prüfungsart) und dem Datum, nämlich aus dem Preis, der an diesem Tag galt. Genau genommen ist der Preis damit ein abgeleiteter Wert. Wir streichen ihn aus FAHRSTUNDE und PRUEFUNG und halten stattdessen die Preisliste fest (Abschnitt 4).

FAHRSCHUELER_2NF ist ebenfalls schon in 3NF. Man könnte hier SchuelerNr → PLZ → Ort vermuten. Diese Abhängigkeit gibt es in Deutschland aber nicht: Eine PLZ kann mehrere Orte abdecken, und eine Stadt hat oft viele PLZ. Die PLZ bestimmt den Ort also nicht, und die 3NF verlangt hier nichts. Warum wir trotzdem eine Tabelle ORT anlegen, steht in Abschnitt 4.

Nach der 3NF sieht das Modell so aus. Die Schlüsselattribute stehen jeweils vorne.

```
FAHRSCHUELER_3NF  ( SchuelerNr, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber )
AUSBILDUNGSKLASSE ( Klasse, Klassenbezeichnung, Mindestalter, Lehrberechtigung, Fahrerlaubnisklasse )
AUSBILDUNG_3NF    ( SchuelerNr, Klasse, Beginn, Abbruch, BegleitetesFahren, StammlehrerNr )
FAHRLEHRER        ( LehrerNr, LehrerName )
FAHRZEUG          ( Kennzeichen, Fahrzeugart, Marke, Modell, Getriebe )
STUNDENART        ( Stundenart, IstSonderfahrt )
FAHRSTUNDE_3NF    ( SchuelerNr, Datum, Uhrzeit, Klasse, Beginn, Dauer, Stundenart, Status, LehrerNr, Kennzeichen,
                    AnhaengerKennzeichen )
PRUEFUNG_3NF      ( SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit, Klasse, Beginn, Pruefungsart, Bestanden,
                    PruefLehrerNr, PruefKennzeichen, PruefAnhaengerKennzeichen )
ZAHLUNG_3NF       ( SchuelerNr, Klasse, Beginn, Zahlungsdatum, Betrag, Zahlart )
NACHWEIS_3NF      ( SchuelerNr, Nachweisart, Nachweisdatum, AusgestelltVon )
VORBESITZ_3NF     ( SchuelerNr, MitgebrachteKlasse, ErteiltAm )
BEGLEITPERSON_3NF ( SchuelerNr, Klasse, Beginn, BegleitVorname, BegleitNachname,
                    BegleitGeburtsdatum, BegleitFuehrerscheinSeit )
THEMA             ( Thema, Themenbezeichnung, Stoff, ThemaLehrberechtigung )
THEORIESTUNDE_3NF ( Theoriedatum, Theoriezeit, Thema, TheorieLehrerNr )
ANWESENHEIT_3NF   ( SchuelerNr, Klasse, Beginn, Theoriedatum, Theoriezeit )
```

## 4 Vom 3NF-Ergebnis zum fertigen Schema

Diese fünfzehn Relationen sind normalisiert, aber noch nicht unser Datenbankschema. Fünf Dinge ändern wir noch. Keines davon ist eine Folge der Normalisierung, es sind bewusste Designentscheidungen.

### Tabelle ORT

PLZ und Ort könnten einfach als Text in FAHRSCHUELER stehen bleiben. Dann würde aber derselbe Ort bei jedem Schüler neu eingetippt, und früher oder später stehen „Frankfurt am Main" und „Frankfurt a. M." nebeneinander. Mit einer eigenen Tabelle ORT gibt es jeden Ort nur einmal, und Auswertungen nach Wohnort werden zuverlässig. Weil die PLZ den Ort nicht bestimmt, kann sie nicht Schlüssel von ORT sein. ORT bekommt deshalb einen eigenen Schlüssel `ort_id`, eindeutig ist das Paar (plz, ortsname).

### Tabellen LEHRBERECHTIGUNG und FAHRERLAUBNISKLASSE

Die Lehrberechtigung (A für Zweiräder, B für Pkw) steht als Kürzel in AUSBILDUNGSKLASSE. Wir legen dafür eine eigene kleine Tabelle mit Bezeichnung an. So gibt es nur die beiden erlaubten Werte, und die Berechtigungen der Fahrlehrer können darauf verweisen.

Dasselbe machen wir mit der Fahrerlaubnisklasse (AM, A1, A2, A, B, BE). Auf sie verweisen gleich drei Stellen: die Ausbildungsklasse (welche Klasse sie erteilt), die Voraussetzung einer Ausbildungsklasse und die mitgebrachten Fahrerlaubnisse in VORBESITZ.

### Fünf Regeltabellen

FAHRLEHRER_BERECHTIGUNG, FAHRZEUG_KLASSE, PFLICHTSTUNDEN, PREIS und NACHWEISART kommen nicht von der Karte. Sie halten Regeln fest, die bei einer Papierkarte nur der Fahrlehrer im Kopf hat oder die an der Wand hängen: welche Lehrberechtigung ein Fahrlehrer hat, für welche Klassen ein Fahrzeug eingesetzt werden darf, wie viele Pflichtstunden eine Klasse verlangt, was eine Leistung ab welchem Tag kostet und wie lange ein Nachweis gilt (Sehtest 24 Monate, Erste Hilfe unbegrenzt). Ein Fahrzeug kann mehreren Klassen dienen (ein Schaltwagen für B, B197 und als Zugfahrzeug für BE). Deshalb steht keine Klasse mehr in FAHRZEUG, sondern die n:m-Beziehung in FAHRZEUG_KLASSE.

### Ergänzte und umbenannte Attribute

Elf Attribute stehen auf keiner Ausbildungskarte, weil sie nicht eine Ausbildung betreffen, sondern den Fahrlehrer, das Fahrzeug oder die Klasse selbst. Die ersten vier haben wir ergänzt, weil wir über zwei Jahre wissen müssen, wer und was wann im Einsatz war, die sieben Klassenmerkmale für die Regeln R2, R11, R13, R15, R16 und R17:

| Tabelle | Ergänzt | Bedeutung |
|---|---|---|
| FAHRLEHRER | eintritt_am, austritt_am | Beschäftigungszeitraum; austritt_am leer heißt: noch aktiv |
| FAHRZEUG | in_betrieb_ab, in_betrieb_bis | Zeitraum, in dem das Fahrzeug genutzt wird |
| AUSBILDUNGSKLASSE | mit_anhaenger | ob Fahrstunden und Praxisprüfung mit Anhänger stattfinden (nur BE) |
| AUSBILDUNGSKLASSE | voraussetzung_id, voraussetzung_monate | welche Fahrerlaubnis man seit wie vielen Monaten schon haben muss (BE: B; Aufstieg: A1 bzw. A2 seit 24 Monaten); dann liegen auch Sehtest und Erste Hilfe schon vor |
| AUSBILDUNGSKLASSE | theorie_noetig | ob es eine Theorieprüfung gibt (nicht bei BE und beim Aufstieg) |
| AUSBILDUNGSKLASSE | theorie_grundstoff, theorie_zusatzstoff | wie viele verschiedene Themen Grund- und Zusatzstoff vor der Theorieprüfung besucht sein müssen (12 und 2 bzw. 4) |
| AUSBILDUNGSKLASSE | bf17_moeglich | ob begleitetes Fahren ab 17 möglich ist (B, B197, B78) |

Außerdem heißen einige Attribute im Schema anders als auf der Karte. LehrerName teilen wir in vorname und nachname auf, aus Datum und Uhrzeit einer Fahrstunde wird ein gemeinsamer Zeitstempel beginn, Dauer heißt dauer_min, Klasse heißt kuerzel, und Klassenbezeichnung heißt bezeichnung. Die übrigen Unterschiede sind nur Schreibweise, etwa Pruefungsart → art oder Beginn → beginn_am.

### Künstliche Schlüssel

Die natürlichen Schlüssel von der Karte, etwa (SchuelerNr, Datum, Uhrzeit) oder (SchuelerNr, Klasse, Beginn), sind als Fremdschlüssel lang und umständlich. Wir ersetzen sie deshalb durch künstliche Ganzzahl-Schlüssel (`… GENERATED ALWAYS AS IDENTITY`). Damit dabei die fachliche Eindeutigkeit nicht verloren geht, sichern wir sie über UNIQUE-Constraints ab:

| Tabelle | Fachlich eindeutig | Anmerkung |
|---|---|---|
| FAHRZEUG | kennzeichen | |
| AUSBILDUNGSKLASSE | kuerzel | |
| LEHRBERECHTIGUNG | kuerzel | |
| FAHRERLAUBNISKLASSE | kuerzel | |
| VORBESITZ | (schueler_id, fahrerlaubnisklasse_id) | natürlicher Schlüssel als Primärschlüssel, wie bei den anderen n:m-Tabellen |
| PREIS | (klasse_id, leistung, stundenart_id, gueltig_ab) | stundenart_id ist nur bei Fahrstunden gefüllt, leere Werte gelten beim Vergleich als gleich (NULLS NOT DISTINCT). |
| ORT | (plz, ortsname) | |
| AUSBILDUNG | (schueler_id, klasse_id, beginn_am) | Nach einem Abbruch kann man dieselbe Klasse neu beginnen. |
| FAHRSTUNDE | kein UNIQUE | Ein Exclusion-Constraint verhindert Überschneidungen je Fahrlehrer und je Fahrzeug. Den natürlichen Schlüssel (Schüler, Zeit) sichert Regel R10 per Trigger ab, weil die schueler_id nicht in FAHRSTUNDE steht. |
| PRUEFUNG | (ausbildung_id, art, datum, uhrzeit) | Den natürlichen Schlüssel (Schüler, Datum, Uhrzeit) sichert zusätzlich Regel R10 per Trigger ab. |
| NACHWEIS | (schueler_id, nachweisart_id, datum) | |
| THEMA | nummer | |
| THEORIESTUNDE | beginn | Ein Exclusion-Constraint verhindert, dass sich zwei Theoriestunden überschneiden (ein Raum). |
| ANWESENHEIT | (ausbildung_id, theoriestunde_id) | natürlicher Schlüssel als Primärschlüssel |
| BEGLEITPERSON | kein UNIQUE | Den natürlichen Schlüssel (Ausbildung, Vor- und Nachname) sichern wir nicht ab, weil Namen sich ändern oder falsch geschrieben sein können. |
| ZAHLUNG | kein UNIQUE | Die Annahme „höchstens eine Zahlung je Ausbildung und Tag" lassen wir in der Datenbank offen, weil z. B. eine Barzahlung und eine Lastschrift auf denselben Tag fallen können. |

### Fertiges Schema

```
ORT                 ( ort_id, plz, ortsname )
FAHRSCHUELER        ( schueler_id, vorname, nachname, geburtsdatum, ort_id→ORT, telefon, email, angemeldet_am,
                      iban, kontoinhaber )
LEHRBERECHTIGUNG    ( lehrberechtigung_id, kuerzel, bezeichnung )
FAHRERLAUBNISKLASSE ( fahrerlaubnisklasse_id, kuerzel, bezeichnung )
AUSBILDUNGSKLASSE   ( klasse_id, kuerzel, bezeichnung, mindestalter, lehrberechtigung_id→LEHRBERECHTIGUNG, mit_anhaenger,
                      bf17_moeglich, fahrerlaubnisklasse_id→FAHRERLAUBNISKLASSE, voraussetzung_id→FAHRERLAUBNISKLASSE,
                      voraussetzung_monate, theorie_noetig, theorie_grundstoff, theorie_zusatzstoff )
FAHRLEHRER          ( fahrlehrer_id, vorname, nachname, eintritt_am, austritt_am )
FAHRZEUG            ( fahrzeug_id, kennzeichen, fahrzeugart, marke, modell, getriebe, in_betrieb_ab, in_betrieb_bis )
STUNDENART          ( stundenart_id, bezeichnung, ist_sonderfahrt )
AUSBILDUNG          ( ausbildung_id, schueler_id→FAHRSCHUELER, klasse_id→AUSBILDUNGSKLASSE,
                      stammfahrlehrer_id→FAHRLEHRER, beginn_am, abbruch_am, begleitetes_fahren )
FAHRSTUNDE          ( fahrstunde_id, ausbildung_id→AUSBILDUNG, fahrlehrer_id→FAHRLEHRER, fahrzeug_id→FAHRZEUG,
                      anhaenger_id→FAHRZEUG, stundenart_id→STUNDENART, beginn, dauer_min, status )
PRUEFUNG            ( pruefung_id, ausbildung_id→AUSBILDUNG, art, datum, uhrzeit, bestanden,
                      fahrlehrer_id→FAHRLEHRER, fahrzeug_id→FAHRZEUG, anhaenger_id→FAHRZEUG )
ZAHLUNG             ( zahlung_id, ausbildung_id→AUSBILDUNG, datum, betrag, zahlart )
NACHWEISART         ( nachweisart_id, bezeichnung, gueltig_monate )
NACHWEIS            ( nachweis_id, schueler_id→FAHRSCHUELER, nachweisart_id→NACHWEISART, datum, ausgestellt_von )
VORBESITZ           ( schueler_id→FAHRSCHUELER, fahrerlaubnisklasse_id→FAHRERLAUBNISKLASSE, erteilt_am )
BEGLEITPERSON       ( begleitperson_id, ausbildung_id→AUSBILDUNG, vorname, nachname, geburtsdatum, fuehrerschein_b_seit )
THEMA               ( thema_id, nummer, bezeichnung, stoff, lehrberechtigung_id→LEHRBERECHTIGUNG )
THEORIESTUNDE       ( theoriestunde_id, thema_id→THEMA, fahrlehrer_id→FAHRLEHRER, beginn, dauer_min )
ANWESENHEIT         ( ausbildung_id→AUSBILDUNG, theoriestunde_id→THEORIESTUNDE )
FAHRLEHRER_BERECHTIGUNG ( fahrlehrer_id→FAHRLEHRER, lehrberechtigung_id→LEHRBERECHTIGUNG, erteilt_am )
FAHRZEUG_KLASSE     ( fahrzeug_id→FAHRZEUG, klasse_id→AUSBILDUNGSKLASSE )
PFLICHTSTUNDEN      ( klasse_id→AUSBILDUNGSKLASSE, stundenart_id→STUNDENART, mindest_einheiten )
PREIS               ( preis_id, klasse_id→AUSBILDUNGSKLASSE, leistung, stundenart_id→STUNDENART, betrag, gueltig_ab )
```

## 5 Was wir bewusst nicht speichern

Einiges ließe sich speichern, wäre dann aber redundant. Den Ausbildungsstand, die Versuchsnummer einer Prüfung und das Ende einer Fahrstunde berechnen wir deshalb bei Bedarf. Warum, steht ausführlich in `01_miniwelt_er_modell.md`, Abschnitt 3. Auch das Alter eines Schülers speichern wir nicht, es ergibt sich aus Geburtsdatum und Stichtag. Ebenso wenig speichern wir, bis wann ein Sehtest gilt (Datum plus Gültigkeit aus NACHWEISART, Sicht `v_nachweis`), was eine Fahrstunde gekostet hat oder wie viel noch offen ist. Beides berechnet die Sicht `v_kontostand` aus PREIS und ZAHLUNG.

Das Geschlecht der Schüler haben wir ganz gestrichen. Es wird für keine Auswertung gebraucht, und nach dem Grundsatz der Datensparsamkeit speichern wir nur, was wir brauchen.

Beim Status einer Fahrstunde haben wir uns gegen eine eigene Tabelle entschieden. Die Werte `durchgeführt`, `abgesagt` und `nicht erschienen` stehen als Text direkt in FAHRSTUNDE. Es sind feste Werte ohne weitere Attribute, und ein CHECK-Constraint sorgt dafür, dass nichts anderes hineinkommt. Eine eigene Tabelle wäre für drei feste Werte unnötiger Aufwand.
