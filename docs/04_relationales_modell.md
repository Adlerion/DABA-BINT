# Schritt 4: Logischer Entwurf, das relationale Modell

> **Worum es geht:** Aus dem ER-Modell ([Schritt 2](02_er_modell.md)) und den fünfzehn Relationen der 3NF ([Schritt 3](03_normalisierung.md)) wird das fertige Schema mit allen Tabellen, Schlüsseln und Fremdschlüsseln.

## 4.1 Vom ER-Modell zu Tabellen

Das ER-Modell wird nach festen Regeln in Tabellen übersetzt:

| ER-Modell | wird im relationalen Modell zu | Beispiel |
|---|---|---|
| Entität | eigene Tabelle, das Schlüsselattribut wird Primärschlüssel | FAHRSCHUELER mit schueler_id |
| Attribut | Spalte | vorname, kennzeichen |
| 1:n-Beziehung | Fremdschlüssel auf der n-Seite | *wohnt in* wird zu FAHRSCHUELER.ort_id |
| Mehrere Beziehungen zwischen denselben Entitäten | je Beziehung ein eigener Fremdschlüssel | FAHRSTUNDE.fahrzeug_id, anhaenger_id und begleitfahrzeug_id |
| n:m-Beziehung | eigene Tabelle mit beiden Fremdschlüsseln als gemeinsamem Primärschlüssel, Attribute der Beziehung werden Spalten | *besitzt* wird zu FAHRLEHRER_BERECHTIGUNG mit erteilt_am |
| Schwache Entität mit 1:1-Beziehung | Tabelle, deren Primärschlüssel zugleich Fremdschlüssel ist | AUSBILDUNGSSTAND.ausbildung_id |
| Attribut einer 1:n-Beziehung | Spalte auf der n-Seite | *setzt voraus* mit voraussetzung_monate wird zu AUSBILDUNGSKLASSE.voraussetzung_monate |
| Abgeleitetes Attribut | keine Spalte, wird berechnet (Ausnahme: der Ausbildungsstand) | alter, versuch_nr |

Die fünf n:m-Beziehungen *besitzt*, *zugelassen für*, *fordert*, *bringt mit* und *nimmt teil* werden so zu den Tabellen FAHRLEHRER_BERECHTIGUNG, FAHRZEUG_KLASSE, PFLICHTSTUNDEN, VORBESITZ und ANWESENHEIT.

## 4.2 Vom 3NF-Ergebnis zum fertigen Schema

Die fünfzehn Relationen aus Schritt 3 sind normalisiert, aber noch nicht unser Datenbankschema. Sechs Dinge ändern wir noch. Keines davon ist eine Folge der Normalisierung, es sind bewusste Designentscheidungen.

### Tabelle ORT

PLZ und Ort könnten einfach als Text in FAHRSCHUELER stehen bleiben. Dann würde aber derselbe Ort bei jedem Schüler neu eingetippt und früher oder später stehen „Frankfurt am Main" und „Frankfurt a. M." nebeneinander. Mit einer eigenen Tabelle ORT gibt es jeden Ort nur einmal und Auswertungen nach Wohnort werden zuverlässig. Weil die PLZ den Ort nicht bestimmt, kann sie nicht Schlüssel von ORT sein. ORT bekommt deshalb einen eigenen Schlüssel `ort_id`, eindeutig ist das Paar (plz, ortsname).

### Tabellen LEHRBERECHTIGUNG und FAHRERLAUBNISKLASSE

Die Lehrberechtigung (A für Zweiräder, B für Pkw) steht als Kürzel in AUSBILDUNGSKLASSE. Wir legen dafür eine eigene kleine Tabelle mit Bezeichnung an. So gibt es nur die beiden erlaubten Werte und die Berechtigungen der Fahrlehrer können darauf verweisen.

Dasselbe machen wir mit der Fahrerlaubnisklasse (AM, A1, A2, A, B, BE). Auf sie verweisen gleich drei Stellen: die Ausbildungsklasse (welche Klasse sie erteilt), die Voraussetzung einer Ausbildungsklasse und die mitgebrachten Fahrerlaubnisse in VORBESITZ.

### Fünf Regeltabellen

FAHRLEHRER_BERECHTIGUNG, FAHRZEUG_KLASSE, PFLICHTSTUNDEN, PREIS und NACHWEISART kommen nicht von der Karte. Sie halten Regeln fest, die bei einer Papierkarte nur der Fahrlehrer im Kopf hat oder die an der Wand hängen: welche Lehrberechtigung ein Fahrlehrer hat, für welche Klassen ein Fahrzeug eingesetzt werden darf, wie viele Pflichtstunden eine Klasse verlangt, was eine Leistung ab welchem Tag kostet und wie lange ein Nachweis gilt (Sehtest 24 Monate, Erste Hilfe unbegrenzt). Ein Fahrzeug kann mehreren Klassen dienen (ein Schaltwagen für B, B197 und als Zugfahrzeug für BE). Deshalb steht keine Klasse mehr in FAHRZEUG, sondern die n:m-Beziehung in FAHRZEUG_KLASSE.

### Gespeicherter Ausbildungsstand

Die Tabelle AUSBILDUNGSSTAND steht nicht auf der Karte und folgt auch nicht aus der Normalisierung. Sie speichert je Ausbildung, was sich eigentlich aus Fahrstunden, Prüfungen, Anwesenheit und Nachweisen ausrechnen lässt. Ihr Primärschlüssel ist zugleich der Fremdschlüssel auf AUSBILDUNG, so gibt es höchstens eine Zeile je Ausbildung. Warum wir diese Redundanz in Kauf nehmen und wie sie aktuell bleibt, steht in Schritt 2, Abschnitt 2.4.

### Ergänzte und umbenannte Attribute

Dreizehn Attribute stehen auf keiner Ausbildungskarte, weil sie nicht eine Ausbildung betreffen, sondern den Fahrlehrer, das Fahrzeug, die Klasse oder die Stundenart selbst. Die ersten vier haben wir ergänzt, weil wir über zwei Jahre wissen müssen, wer und was wann im Einsatz war, die acht Klassenmerkmale für die Regeln R2, R11, R13, R15, R16, R17 und R20 und den Vergütungsfaktor für den Lohn der Fahrlehrer:

| Tabelle | Ergänzt | Bedeutung |
|---|---|---|
| FAHRLEHRER | eintritt_am, austritt_am | Beschäftigungszeitraum; austritt_am leer heißt: noch aktiv |
| FAHRZEUG | in_betrieb_ab, in_betrieb_bis | Zeitraum, in dem das Fahrzeug genutzt wird |
| AUSBILDUNGSKLASSE | mit_anhaenger | Ob Fahrstunden und Praxisprüfung mit Anhänger stattfinden (nur BE) |
| AUSBILDUNGSKLASSE | mit_begleitfahrzeug | Ob der Fahrlehrer in einem eigenen Fahrzeug hinterherfährt (alle Zweiradklassen) |
| AUSBILDUNGSKLASSE | voraussetzung_id, voraussetzung_monate | Welche Fahrerlaubnis man seit wie vielen Monaten schon haben muss (BE: B; Aufstieg: A1 bzw. A2 seit 24 Monaten); dann liegen auch Sehtest und Erste Hilfe schon vor |
| AUSBILDUNGSKLASSE | theorie_noetig | Ob es eine Theorieprüfung gibt (nicht bei BE und beim Aufstieg) |
| AUSBILDUNGSKLASSE | theorie_grundstoff, theorie_zusatzstoff | Wie viele verschiedene Themen Grund- und Zusatzstoff vor der Theorieprüfung besucht sein müssen (12 und 2 bzw. 4) |
| AUSBILDUNGSKLASSE | bf17_moeglich | Ob begleitetes Fahren ab 17 möglich ist (B, B197, B78) |
| STUNDENART | verguetungsfaktor | Wie viel eine Einheit für den Lohn des Fahrlehrers zählt; 1,00 ist eine normale Stunde, die Prüfungsfahrt hat 1,25 (Annahme) |

Außerdem heißen einige Attribute im Schema anders als auf der Karte. LehrerName teilen wir in vorname und nachname auf, aus Datum und Uhrzeit einer Fahrstunde wird ein gemeinsamer Zeitstempel beginn, Dauer heißt dauer_min, Klasse heißt kuerzel und Klassenbezeichnung heißt bezeichnung. Die übrigen Unterschiede sind nur Schreibweise, etwa Pruefungsart → art oder Beginn → beginn_am.

### Künstliche Schlüssel

Die natürlichen Schlüssel von der Karte, etwa (SchuelerNr, Datum, Uhrzeit) oder (SchuelerNr, Klasse, Beginn), sind als Fremdschlüssel lang und umständlich. Wir ersetzen sie deshalb durch künstliche Ganzzahl-Schlüssel (`… GENERATED ALWAYS AS IDENTITY`). Damit dabei die fachliche Eindeutigkeit nicht verloren geht, sichern wir sie über UNIQUE-Constraints ab:

| Tabelle | Fachlich eindeutig | Anmerkung |
|---|---|---|
| FAHRZEUG | kennzeichen | |
| AUSBILDUNGSKLASSE | kuerzel | |
| LEHRBERECHTIGUNG | kuerzel | |
| FAHRERLAUBNISKLASSE | kuerzel | |
| VORBESITZ | (schueler_id, fahrerlaubnisklasse_id) | Natürlicher Schlüssel als Primärschlüssel, wie bei den anderen n:m-Tabellen |
| PREIS | (klasse_id, leistung, stundenart_id, gueltig_ab) | stundenart_id ist nur bei Fahrstunden gefüllt, leere Werte gelten beim Vergleich als gleich (NULLS NOT DISTINCT). |
| ORT | (plz, ortsname) | |
| AUSBILDUNG | (schueler_id, klasse_id, beginn_am) | Nach einem Abbruch kann man dieselbe Klasse neu beginnen. |
| AUSBILDUNGSSTAND | ausbildung_id | Primärschlüssel ist zugleich Fremdschlüssel auf AUSBILDUNG (höchstens eine Zeile je Ausbildung) |
| FAHRSTUNDE | kein UNIQUE | Ein Exclusion-Constraint verhindert Überschneidungen je Fahrlehrer und je Fahrzeug. Den natürlichen Schlüssel (Schüler, Zeit) sichert Regel R10 per Trigger ab, weil die schueler_id nicht in FAHRSTUNDE steht. |
| PRUEFUNG | (ausbildung_id, art, datum, uhrzeit) | Den natürlichen Schlüssel (Schüler, Datum, Uhrzeit) sichert zusätzlich Regel R10 per Trigger ab. |
| NACHWEIS | (schueler_id, nachweisart_id, datum) | |
| THEMA | nummer | |
| THEORIESTUNDE | beginn | Ein Exclusion-Constraint verhindert, dass sich zwei Theoriestunden überschneiden (ein Raum). |
| ANWESENHEIT | (ausbildung_id, theoriestunde_id) | Natürlicher Schlüssel als Primärschlüssel |
| BEGLEITPERSON | kein UNIQUE | Den natürlichen Schlüssel (Ausbildung, Vor- und Nachname) sichern wir nicht ab, weil Namen sich ändern oder falsch geschrieben sein können. |
| ZAHLUNG | kein UNIQUE | Die Annahme „höchstens eine Zahlung je Ausbildung und Tag" lassen wir in der Datenbank offen, weil z. B. eine Barzahlung und eine Lastschrift auf denselben Tag fallen können. |

## 4.3 Das relationale Modell als Diagramm

Im Diagramm ist jede Tabelle ein Kasten mit ihren Spalten, Primär- und Fremdschlüssel sind markiert. Die Zahl an einem Linienende gibt an, mit wie vielen Datensätzen dieser Tabelle ein Datensatz der Gegenseite verbunden ist (1, 0..1, 1..n oder 0..n). Anders als im Chen-Diagramm gibt es keine Rauten mehr: Die n:m-Beziehungen sind eigene Tabellen geworden, die übrigen Beziehungen stecken in den Fremdschlüsseln.

![Relationales Modell der Fahrschule](relationales_modell.svg)

## 4.4 Tabellen und Attribute

Fast alle Primärschlüssel sind künstliche Ganzzahl-IDs (siehe Abschnitt 4.2). Nur die n:m-Tabellen und AUSBILDUNGSSTAND verwenden die Fremdschlüssel selbst als Primärschlüssel.

### Entitäten

| Tabelle | PK | Weitere Attribute | Hinweise |
|---|---|---|---|
| ORT | ort_id | plz, ortsname | Das Paar (plz, ortsname) ist eindeutig, siehe Abschnitt 4.2 |
| FAHRSCHUELER | schueler_id | vorname, nachname, geburtsdatum, ort_id (FK), telefon, email, angemeldet_am, iban, kontoinhaber | iban nur bei Lastschriftmandat; kontoinhaber leer heißt: der Schüler selbst |
| FAHRLEHRER | fahrlehrer_id | vorname, nachname, eintritt_am, austritt_am | austritt_am leer heißt: noch aktiv |
| LEHRBERECHTIGUNG | lehrberechtigung_id | kuerzel, bezeichnung | A (Zweiräder) oder B (Pkw, auch mit Anhänger) |
| FAHRERLAUBNISKLASSE | fahrerlaubnisklasse_id | kuerzel, bezeichnung | AM, A1, A2, A, B, BE: was am Ende im Führerschein steht |
| AUSBILDUNGSKLASSE | klasse_id | kuerzel, bezeichnung, mindestalter, lehrberechtigung_id (FK), mit_anhaenger, mit_begleitfahrzeug, bf17_moeglich, fahrerlaubnisklasse_id (FK), voraussetzung_id (FK), voraussetzung_monate, theorie_noetig, theorie_grundstoff, theorie_zusatzstoff | Der Ausbildungsweg: B, BE, A2, A, AM, A1, B197, B78, A2-Aufstieg, A-Aufstieg, A80; voraussetzung_id verweist auf die Fahrerlaubnisklasse, die man schon haben muss (BE: B, Aufstieg: A1 bzw. A2 seit 24 Monaten); mit_begleitfahrzeug bei allen Zweiradklassen; theorie_grundstoff und theorie_zusatzstoff: Pflicht-Doppelstunden |
| FAHRZEUG | fahrzeug_id | kennzeichen, fahrzeugart, marke, modell, getriebe, in_betrieb_ab, in_betrieb_bis | kennzeichen ist eindeutig; fahrzeugart ist Pkw, Motorrad, Leichtkraftrad, Kleinkraftrad oder Anhänger; getriebe bei jedem Kraftfahrzeug, leer nur beim Anhänger |
| STUNDENART | stundenart_id | bezeichnung, ist_sonderfahrt, verguetungsfaktor | Siehe unten |
| AUSBILDUNG | ausbildung_id | schueler_id (FK), klasse_id (FK), stammfahrlehrer_id (FK), beginn_am, abbruch_am, begleitetes_fahren | abbruch_am leer heißt: nicht abgebrochen; begleitetes_fahren = BF17 |
| AUSBILDUNGSSTAND | ausbildung_id (zugleich FK) | einheiten_gesamt, pflichtstunden_offen, theorie_bestanden, praxis_bestanden, praxis_versuche, theoriestunden, theorie_themen_offen, nachweise_ok, phase, naechster_schritt, aktualisiert_am | Abgeleitet und von Triggern gepflegt; phase ist Grundausbildung, praktische Ausbildung, abgeschlossen oder abgebrochen |
| BEGLEITPERSON | begleitperson_id | ausbildung_id (FK), vorname, nachname, geburtsdatum, fuehrerschein_b_seit | Nur bei BF17; mindestens 30 Jahre alt, Führerschein B seit mindestens 5 Jahren |
| THEMA | thema_id | nummer, bezeichnung, stoff, lehrberechtigung_id (FK) | stoff ist Grundstoff oder Zusatzstoff; lehrberechtigung_id nur beim Zusatzstoff (A = Zweirad, B = Pkw) |
| THEORIESTUNDE | theoriestunde_id | thema_id (FK), fahrlehrer_id (FK), beginn, dauer_min | Eine Doppelstunde, dauer_min immer 90 |
| NACHWEISART | nachweisart_id | bezeichnung, gueltig_monate | Sehtest (24 Monate gültig), Erste-Hilfe-Kurs (leer = unbegrenzt) |
| NACHWEIS | nachweis_id | schueler_id (FK), nachweisart_id (FK), datum, ausgestellt_von | ausgestellt_von ist z. B. der Optiker oder die Hilfsorganisation |
| FAHRSTUNDE | fahrstunde_id | ausbildung_id (FK), fahrlehrer_id (FK), fahrzeug_id (FK), anhaenger_id (FK), begleitfahrzeug_id (FK), stundenart_id (FK), beginn, dauer_min, status | beginn mit Datum und Uhrzeit; dauer_min 45 oder 90; status durchgeführt, abgesagt oder nicht erschienen; anhaenger_id und begleitfahrzeug_id verweisen auf FAHRZEUG, anhaenger_id ist nur bei BE gefüllt, begleitfahrzeug_id nur bei Zweirädern |
| PRUEFUNG | pruefung_id | ausbildung_id (FK), art, datum, uhrzeit, bestanden, fahrlehrer_id (FK), fahrzeug_id (FK), anhaenger_id (FK), begleitfahrzeug_id (FK) | art ist Theorie oder Praxis; fahrlehrer_id und fahrzeug_id nur bei Praxis, anhaenger_id nur bei Praxis in BE, begleitfahrzeug_id nur bei Praxis auf dem Zweirad |
| PREIS | preis_id | klasse_id (FK), leistung, stundenart_id (FK), betrag, gueltig_ab | leistung ist Grundbetrag, Fahrstunde, Vorstellung Theorie/Praxis oder Prüfgebühr Theorie/Praxis; stundenart_id nur bei Fahrstunde |
| ZAHLUNG | zahlung_id | ausbildung_id (FK), datum, betrag, zahlart | zahlart ist Überweisung, Lastschrift, bar oder EC-Karte |

### Beziehungstabellen

| Tabelle | Verbindet | PK (zugleich FK) | Eigenes Attribut |
|---|---|---|---|
| FAHRLEHRER_BERECHTIGUNG | Fahrlehrer und Lehrberechtigung | fahrlehrer_id, lehrberechtigung_id | erteilt_am |
| FAHRZEUG_KLASSE | Fahrzeug und Ausbildungsklasse | fahrzeug_id, klasse_id | – |
| ANWESENHEIT | Ausbildung und Theoriestunde | ausbildung_id, theoriestunde_id | – |
| VORBESITZ | Fahrschüler und Fahrerlaubnisklasse | schueler_id, fahrerlaubnisklasse_id | erteilt_am (mitgebrachte, woanders erworbene Fahrerlaubnis) |
| PFLICHTSTUNDEN | Ausbildungsklasse und Stundenart | klasse_id, stundenart_id | mindest_einheiten (in 45-Minuten-Einheiten) |

Im Modell gibt es sechs n:m-Beziehungen und alle sechs sind über eigene Tabellen aufgelöst. Für fünf davon reicht eine schlanke Beziehungstabelle: Fahrlehrer und Lehrberechtigung (FAHRLEHRER_BERECHTIGUNG), Fahrzeug und Klasse (FAHRZEUG_KLASSE), Klasse und Stundenart (PFLICHTSTUNDEN), Schüler und mitgebrachte Fahrerlaubnis (VORBESITZ) sowie Ausbildung und Theoriestunde (ANWESENHEIT). Die sechste, zwischen Fahrschüler und Ausbildungsklasse, lösen wir über die Entität AUSBILDUNG auf. Eine Ausbildung hat eigene Attribute und eine Zeitachse und ist damit mehr als eine reine Verbindung.

### Was bedeuten die Zahlen bei stundenart_id?

Die stundenart_id ist ein künstlicher Schlüssel ohne eigene Bedeutung. Die Datenbank vergibt die Nummern der Reihe nach, in der Reihenfolge, in der die Stundenarten im Schema angelegt werden:

| stundenart_id | bezeichnung | ist_sonderfahrt | verguetungsfaktor |
|---|---|---|---|
| 1 | Übungsfahrt | nein | 1,00 |
| 2 | Überland | ja | 1,00 |
| 3 | Autobahn | ja | 1,00 |
| 4 | Dämmerung/Nacht | ja | 1,00 |
| 5 | Schaltwagen (Pflichtstunden für B197) | nein | 1,00 |
| 6 | Prüfungsfahrt (Praxisprüfung) | nein | 1,25 |

Die Nummer 6 kommt in FAHRSTUNDE nie vor. Praxisprüfungen stehen in PRUEFUNG, die Sicht `v_einsatz` ordnet ihnen die Stundenart zu.

In FAHRSTUNDE steht deshalb zum Beispiel stundenart_id = 3 für eine Autobahnfahrt. Lesbar wird das erst mit einem Join auf STUNDENART. Dasselbe gilt für klasse_id (1 = B, 2 = BE, 3 = A2, 4 = A, 5 = AM, 6 = A1, 7 = B197, 8 = B78, 9 = A2-Aufstieg, 10 = A-Aufstieg, 11 = A80), lehrberechtigung_id (1 = A, 2 = B) und fahrerlaubnisklasse_id (1 = AM, 2 = A1, 3 = A2, 4 = A, 5 = B, 6 = BE).

## 4.5 Fertiges Schema

```
ORT                 ( ort_id, plz, ortsname )
FAHRSCHUELER        ( schueler_id, vorname, nachname, geburtsdatum, ort_id→ORT, telefon, email, angemeldet_am,
                      iban, kontoinhaber )
LEHRBERECHTIGUNG    ( lehrberechtigung_id, kuerzel, bezeichnung )
FAHRERLAUBNISKLASSE ( fahrerlaubnisklasse_id, kuerzel, bezeichnung )
AUSBILDUNGSKLASSE   ( klasse_id, kuerzel, bezeichnung, mindestalter, lehrberechtigung_id→LEHRBERECHTIGUNG, mit_anhaenger,
                      mit_begleitfahrzeug, bf17_moeglich, fahrerlaubnisklasse_id→FAHRERLAUBNISKLASSE,
                      voraussetzung_id→FAHRERLAUBNISKLASSE, voraussetzung_monate, theorie_noetig, theorie_grundstoff,
                      theorie_zusatzstoff )
FAHRLEHRER          ( fahrlehrer_id, vorname, nachname, eintritt_am, austritt_am )
FAHRZEUG            ( fahrzeug_id, kennzeichen, fahrzeugart, marke, modell, getriebe, in_betrieb_ab, in_betrieb_bis )
STUNDENART          ( stundenart_id, bezeichnung, ist_sonderfahrt, verguetungsfaktor )
AUSBILDUNG          ( ausbildung_id, schueler_id→FAHRSCHUELER, klasse_id→AUSBILDUNGSKLASSE,
                      stammfahrlehrer_id→FAHRLEHRER, beginn_am, abbruch_am, begleitetes_fahren )
AUSBILDUNGSSTAND    ( ausbildung_id→AUSBILDUNG, einheiten_gesamt, pflichtstunden_offen, theorie_bestanden,
                      praxis_bestanden, praxis_versuche, theoriestunden, theorie_themen_offen, nachweise_ok, phase,
                      naechster_schritt, aktualisiert_am )
FAHRSTUNDE          ( fahrstunde_id, ausbildung_id→AUSBILDUNG, fahrlehrer_id→FAHRLEHRER, fahrzeug_id→FAHRZEUG,
                      anhaenger_id→FAHRZEUG, begleitfahrzeug_id→FAHRZEUG, stundenart_id→STUNDENART, beginn, dauer_min, status )
PRUEFUNG            ( pruefung_id, ausbildung_id→AUSBILDUNG, art, datum, uhrzeit, bestanden,
                      fahrlehrer_id→FAHRLEHRER, fahrzeug_id→FAHRZEUG, anhaenger_id→FAHRZEUG, begleitfahrzeug_id→FAHRZEUG )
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

**Weiter:** [Schritt 5: Physisches Modell](05_physisches_modell.md)
