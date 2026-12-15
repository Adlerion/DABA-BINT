# Schritt 3: Normalisierung bis zur 3. Normalform

DABA-Punkt 3
Stand: 15.12.2026, Entwurf

> **Worum es geht:** Wir gehen von einer Ausbildungskarte ohne Datenbank aus und beseitigen Schritt für Schritt Redundanz und Anomalien. Was danach noch bis zum fertigen Schema fehlt, steht in [Schritt 4](04_relationales_modell.md).

Für die Normalisierung stellen wir uns vor, wie eine kleine Fahrschule ohne Datenbank arbeitet. Für jeden Schüler gibt es eine Ausbildungskarte, auf Papier oder als Excel-Tabelle. Oben stehen die Daten des Schülers, darunter wird jede Fahrstunde, jede Prüfung und jede Zahlung eingetragen. Außerdem stehen auf der Karte die Nachweise des Schülers (Sehtest, Erste Hilfe) und beim begleiteten Fahren die Begleitpersonen. Diese Karte bringen wir Schritt für Schritt in die dritte Normalform. In Schritt 4 machen wir daraus unser fertiges Schema.

## Überblick

| Schritt | Was wir tun | Ergebnis |
|---|---|---|
| UNF | Die Karte als eine einzige Zeile mit Wiederholungsgruppen | 1 Relation |
| 1NF | Fahrstunden, Prüfungen, Zahlungen, Nachweise, mitgebrachte Fahrerlaubnisse, Begleitpersonen und besuchte Theoriestunden in eigene Relationen auslagern | 8 Relationen |
| 2NF | Schüler- und Klassendaten abspalten, Nachweise und mitgebrachte Fahrerlaubnisse vom Schlüssel der Ausbildung lösen, weil sie nur von einem Teil des Schlüssels abhängen, Theoriestunde von der Anwesenheit trennen | 11 Relationen |
| 3NF | Fahrlehrer, Fahrzeug, Stundenart und Thema abspalten, weil sie transitiv abhängen | 15 Relationen |
| Schema (Schritt 4) | Tabellen ORT, LEHRBERECHTIGUNG und FAHRERLAUBNISKLASSE, fünf Regeltabellen, gespeicherter Ausbildungsstand, ergänzte Attribute, künstliche Schlüssel | 24 Tabellen |

## 3.0 Unnormalisierte Form (UNF)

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
    AnhaengerKennzeichen, AnhaengerMarke, AnhaengerModell, BegleitKennzeichen },
  { Pruefungsart, Pruefungsdatum, Pruefungsuhrzeit, Bestanden, Preis,
    PruefLehrerNr, PruefKennzeichen, PruefAnhaengerKennzeichen, PruefBegleitKennzeichen },
  { Zahlungsdatum, Betrag, Zahlart }
)
```

Die Nachweise und die Fahrerlaubnisse, die der Schüler von woanders mitbringt (etwa B bei einer BE-Ausbildung), gehören zum Schüler. Sie stehen deshalb auf jeder Karte dieses Schülers, bei einer zweiten Ausbildung also noch einmal. Die Klasse auf der Karte ist der Ausbildungsweg (etwa A-Aufstieg), die Fahrerlaubnisklasse das, was danach im Führerschein steht (A). Die Begleitpersonen gibt es nur beim begleiteten Fahren ab 17.

Auf der Rückseite der Karte hakt die Fahrschule jede besuchte Theoriestunde ab: wann sie war, welches Thema dran war und wer unterrichtet hat.

Den Anhänger tragen wir wie ein eigenes Fahrzeug mit eigenem Kennzeichen ein, nicht als „Pkw mit Anhänger". Die Anhänger-Felder bleiben leer, außer bei BE. Bei den Zweirädern fährt der Fahrlehrer in einem eigenen Fahrzeug hinterher, dessen Kennzeichen steht als BegleitKennzeichen auf der Karte. In allen anderen Klassen bleibt es leer. Beim Preis steht, was die Fahrstunde oder der Prüfungsversuch laut Preisliste gekostet hat.

Mit so einer Karte kann man arbeiten, sie hat aber Schwächen. Die Wiederholungsgruppen sind nicht atomar. Die Daten der Fahrlehrer und Fahrzeuge stehen auf Hunderten von Karten und wenn sich das Kennzeichen eines Fahrzeugs ändert, muss man jede einzelne davon anfassen (Änderungsanomalie). Einen neuen Fahrlehrer kann man erst eintragen, wenn er seine erste Stunde gegeben hat, denn vorher gibt es keine Karte, auf der er stehen könnte (Einfügeanomalie).

## 3.1 Erste Normalform (1NF)

> Alle Attribute sind atomar, es gibt keine Wiederholungsgruppen.

Wir ziehen die sieben Wiederholungsgruppen in eigene Relationen heraus. Jede Fahrstunde, jede Prüfung, jede Zahlung, jeder Nachweis, jede mitgebrachte Fahrerlaubnis, jede Begleitperson und jede besuchte Theoriestunde wird so zu einer eigenen Zeile.

Zuerst brauchen wir den Schlüssel einer Karte. Eine Karte gehört zu einer Ausbildung, also liegt (SchuelerNr, Klasse) nahe. Das reicht aber nicht. Wer eine Ausbildung abbricht und dieselbe Klasse später neu beginnt, bekommt eine zweite Karte und die beiden Karten unterscheiden sich nur im Beginn. Der Schlüssel einer Karte ist deshalb (SchuelerNr, Klasse, Beginn).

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
                 AnhaengerKennzeichen, AnhaengerMarke, AnhaengerModell, BegleitKennzeichen )

PRUEFUNG_1NF   ( SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit,
                 Klasse, Beginn, Pruefungsart, Bestanden, Preis, PruefLehrerNr, PruefKennzeichen,
                 PruefAnhaengerKennzeichen, PruefBegleitKennzeichen )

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

## 3.2 Zweite Normalform (2NF)

> Die Relation ist in 1NF und jedes Nichtschlüsselattribut hängt vom ganzen Schlüssel ab (keine partiellen Abhängigkeiten).

Bei AUSBILDUNG_1NF ist das an zwei Stellen verletzt. Name, Adresse und die übrigen persönlichen Daten gehören zum Schüler und hängen nur an der SchuelerNr. Bezeichnung, Mindestalter, Lehrberechtigung und Fahrerlaubnisklasse gehören zur Klasse und hängen nur an der Klasse. Beginn, Abbruch und Stammlehrer brauchen dagegen den ganzen Schlüssel.

| Abhängigkeit | Warum partiell |
|---|---|
| SchuelerNr → Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber | Hängt nur vom Schüler ab |
| Klasse → Klassenbezeichnung, Mindestalter, Lehrberechtigung, Fahrerlaubnisklasse | Hängt nur von der Klasse ab |

Beide Gruppen bekommen eine eigene Relation:

```
FAHRSCHUELER_2NF ( SchuelerNr, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber )
AUSBILDUNGSKLASSE ( Klasse, Klassenbezeichnung, Mindestalter, Lehrberechtigung, Fahrerlaubnisklasse )
AUSBILDUNG_2NF   ( SchuelerNr, Klasse, Beginn, Abbruch, BegleitetesFahren, StammlehrerNr, StammlehrerName )
```

Bei ZAHLUNG_1NF gibt es nichts abzuspalten: Betrag und Zahlart gehören zu genau einer Zahlung und dafür braucht man den ganzen Schlüssel. Dasselbe gilt für BEGLEITPERSON_1NF, denn eine Begleitperson wird für genau eine Ausbildung eingetragen.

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

Bei FAHRSTUNDE_1NF und PRUEFUNG_1NF gibt es ebenfalls nichts abzuspalten. Ihr Schlüssel besteht aus SchuelerNr, Datum und Uhrzeit und keines ihrer Attribute lässt sich schon aus einem Teil davon ablesen. Allein aus der SchuelerNr folgt zum Beispiel nicht die Klasse, weil ein Schüler mehrere Ausbildungen haben kann.

## 3.3 Dritte Normalform (3NF)

> Die Relation ist in 2NF und kein Nichtschlüsselattribut hängt transitiv, also über ein anderes Nichtschlüsselattribut, vom Schlüssel ab.

Gut sieht man das Problem beim Stammlehrer: Aus der Ausbildung ergibt sich die StammlehrerNr und erst über die Nummer der Name. Der Name gehört also eigentlich zum Fahrlehrer und nicht zur Ausbildung. Dasselbe Muster findet sich in den Fahrstunden bei Fahrlehrer, Fahrzeug und Stundenart:

| Relation | Transitive Abhängigkeit | Auflösung |
|---|---|---|
| AUSBILDUNG_2NF | (SchuelerNr, Klasse, Beginn) → StammlehrerNr → StammlehrerName | Eigene Relation FAHRLEHRER |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → LehrerNr → LehrerName | Ebenfalls FAHRLEHRER |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → Kennzeichen → Fahrzeugart, Marke, Modell, Getriebe | Eigene Relation FAHRZEUG |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → AnhaengerKennzeichen → AnhaengerMarke, AnhaengerModell | Ebenfalls FAHRZEUG, denn ein Anhänger ist ein Fahrzeug |
| FAHRSTUNDE_1NF | (SchuelerNr, Datum, Uhrzeit) → Stundenart → IstSonderfahrt | Eigene Relation STUNDENART |
| THEORIESTUNDE_2NF | (Theoriedatum, Theoriezeit) → Thema → Themenbezeichnung, Stoff, ThemaLehrberechtigung | Eigene Relation THEMA |
| THEORIESTUNDE_2NF | (Theoriedatum, Theoriezeit) → TheorieLehrerNr → TheorieLehrerName | Ebenfalls FAHRLEHRER |

PRUEFUNG_1NF ist schon in 3NF. Sie enthält nur die Nummer des Fahrlehrers und die Kennzeichen, aber keine Attribute, die davon abhängen.

Beim Preis auf der Karte gibt es ebenfalls eine Abhängigkeit über Nichtschlüsselattribute: Er ergibt sich aus Klasse, Stundenart (bzw. Prüfungsart) und dem Datum, nämlich aus dem Preis, der an diesem Tag galt. Genau genommen ist der Preis damit ein abgeleiteter Wert. Wir streichen ihn aus FAHRSTUNDE und PRUEFUNG und halten stattdessen die Preisliste fest (Schritt 4, Abschnitt 4.1).

FAHRSCHUELER_2NF ist ebenfalls schon in 3NF. Man könnte hier SchuelerNr → PLZ → Ort vermuten. Diese Abhängigkeit gibt es in Deutschland aber nicht: Eine PLZ kann mehrere Orte abdecken und eine Stadt hat oft viele PLZ. Die PLZ bestimmt den Ort also nicht und die 3NF verlangt hier nichts. Warum wir trotzdem eine Tabelle ORT anlegen, steht in Schritt 4, Abschnitt 4.1.

## 3.4 Ergebnis

Nach der 3NF sieht das Modell so aus. Die Schlüsselattribute stehen jeweils vorne.

```
FAHRSCHUELER_3NF  ( SchuelerNr, Vorname, Nachname, Geburtsdatum, PLZ, Ort, Telefon, Email, AngemeldetAm, IBAN, Kontoinhaber )
AUSBILDUNGSKLASSE ( Klasse, Klassenbezeichnung, Mindestalter, Lehrberechtigung, Fahrerlaubnisklasse )
AUSBILDUNG_3NF    ( SchuelerNr, Klasse, Beginn, Abbruch, BegleitetesFahren, StammlehrerNr )
FAHRLEHRER        ( LehrerNr, LehrerName )
FAHRZEUG          ( Kennzeichen, Fahrzeugart, Marke, Modell, Getriebe )
STUNDENART        ( Stundenart, IstSonderfahrt )
FAHRSTUNDE_3NF    ( SchuelerNr, Datum, Uhrzeit, Klasse, Beginn, Dauer, Stundenart, Status, LehrerNr, Kennzeichen,
                    AnhaengerKennzeichen, BegleitKennzeichen )
PRUEFUNG_3NF      ( SchuelerNr, Pruefungsdatum, Pruefungsuhrzeit, Klasse, Beginn, Pruefungsart, Bestanden,
                    PruefLehrerNr, PruefKennzeichen, PruefAnhaengerKennzeichen, PruefBegleitKennzeichen )
ZAHLUNG_3NF       ( SchuelerNr, Klasse, Beginn, Zahlungsdatum, Betrag, Zahlart )
NACHWEIS_3NF      ( SchuelerNr, Nachweisart, Nachweisdatum, AusgestelltVon )
VORBESITZ_3NF     ( SchuelerNr, MitgebrachteKlasse, ErteiltAm )
BEGLEITPERSON_3NF ( SchuelerNr, Klasse, Beginn, BegleitVorname, BegleitNachname,
                    BegleitGeburtsdatum, BegleitFuehrerscheinSeit )
THEMA             ( Thema, Themenbezeichnung, Stoff, ThemaLehrberechtigung )
THEORIESTUNDE_3NF ( Theoriedatum, Theoriezeit, Thema, TheorieLehrerNr )
ANWESENHEIT_3NF   ( SchuelerNr, Klasse, Beginn, Theoriedatum, Theoriezeit )
```

## 3.5 Was wir speichern und was wir berechnen

Einiges ließe sich speichern, wäre dann aber redundant. Die Versuchsnummer einer Prüfung (Sicht `v_pruefung_versuch`) und das Ende einer Fahrstunde (Beginn plus Dauer) berechnen wir deshalb bei Bedarf. Auch das Alter eines Schülers speichern wir nicht, es ergibt sich aus Geburtsdatum und Stichtag. Ebenso wenig speichern wir, bis wann ein Sehtest gilt (Datum plus Gültigkeit aus NACHWEISART, Sicht `v_nachweis`), was eine Fahrstunde gekostet hat oder wie viel noch offen ist. Beides berechnet die Sicht `v_kontostand` aus PREIS und ZAHLUNG.

Eine Ausnahme machen wir beim Ausbildungsstand. Ihn speichern wir in der Tabelle AUSBILDUNGSSTAND, obwohl er sich aus Fahrstunden, Prüfungen, Anwesenheit und Nachweisen ausrechnen lässt. Die Redundanz nehmen wir bewusst in Kauf. Damit daraus keine Änderungsanomalie wird, schreibt niemand von Hand in diese Tabelle: Nach jeder Änderung an den Ausgangsdaten rechnen Trigger den Stand neu aus. Die Begründung steht in Schritt 2, Abschnitt 2.4.

Das Geschlecht der Schüler haben wir ganz gestrichen. Es wird für keine Auswertung gebraucht und nach dem Grundsatz der Datensparsamkeit speichern wir nur, was wir brauchen.

Beim Status einer Fahrstunde haben wir uns gegen eine eigene Tabelle entschieden. Die Werte `durchgeführt`, `abgesagt` und `nicht erschienen` stehen als Text direkt in FAHRSTUNDE. Es sind feste Werte ohne weitere Attribute und ein CHECK-Constraint sorgt dafür, dass nichts anderes hineinkommt. Eine eigene Tabelle wäre für drei feste Werte unnötiger Aufwand.

**Weiter:** [Schritt 4: Relationales Modell](04_relationales_modell.md)
