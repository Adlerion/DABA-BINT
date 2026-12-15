# Fahrschule: Miniwelt und ER-Modell (Entwurf)

DABA-Prüfungsleistung, Thema 01
Team: Alexander Adler, Marie Müller, Loris Starkmann
Stand: 15.12.2026. Ein paar Punkte müssen wir im Team noch klären, sie stehen in Abschnitt 8.

## Kurz zusammengefasst

Unser Modell besteht aus dreiundzwanzig Tabellen: achtzehn Entitäten und fünf Tabellen, die nur dazu da sind, n:m-Beziehungen aufzulösen. Die wichtigste Entscheidung betrifft den Ausbildungsstand. Wir speichern ihn nicht, wir berechnen ihn aus den Fahrstunden und Prüfungen und zwar für jeden beliebigen Stichtag. Jeder Prüfungsversuch steht in einer eigenen Zeile, die Versuchsnummer ergibt sich aus der Reihenfolge.

Achtzehn Geschäftsregeln (R1 bis R7 und R9 bis R19) prüft die Datenbank selbst und alle achtzehn haben wir getestet.

## 1 Miniwelt

Unsere Fahrschule hat einen Standort und wir betrachten einen Zeitraum von zwei Jahren. Ausgebildet wird vor allem für Klasse B, daneben für B197 und B78 (Automatik), BE (Anhänger) sowie für die Zweiradklassen AM, A1, A2 und A, beim Motorrad auch für den Aufstieg und für A80.

### Schüler und Ausbildungen

Wer sich anmeldet, beginnt eine Ausbildung in einer bestimmten Klasse. Das muss nicht der Pkw-Führerschein sein: Viele fangen mit 15 mit dem Roller (AM) oder mit 16 mit dem Leichtkraftrad (A1) an. Dabei muss es auch nicht bleiben: Wer erst den Pkw-Führerschein (B) macht, hängt vielleicht ein Jahr später BE oder A2 an. In unserem Modell sind das dann zwei Ausbildungen desselben Schülers.

Manche Klassen setzen eine Fahrerlaubnis voraus. BE geht nur, wenn man B schon hat. Beim Motorrad gibt es den Stufenführerschein: Wer A1 seit zwei Jahren hat, kann auf A2 aufsteigen und wer A2 seit zwei Jahren hat und mindestens 20 ist, auf A. Bei BE und beim Aufstieg gibt es nur eine praktische Prüfung, keine Theorie. Den unbeschränkten Motorradführerschein A bekommt man außerdem auf zwei weiteren Wegen: als Direkteinstieg ab 24 oder ab 21 mit der Schlüsselzahl 80 (A80). Mit A80 fährt man bis zum 24. Geburtstag nur Maschinen bis 35 kW, danach ohne weitere Prüfung alle. Die vorausgesetzte Fahrerlaubnis kann der Schüler bei uns erworben haben oder von woanders mitbringen.

Jede Ausbildung hat einen Stammfahrlehrer. Fällt er wegen Urlaub oder Krankheit aus, übernimmt ein Kollege einzelne Stunden.

Für den Pkw-Führerschein (B, B197, B78) kann man das begleitete Fahren ab 17 wählen (BF17). Dann darf die Ausbildung schon mit 16½ beginnen, die Theorieprüfung ist frühestens drei Monate und die Praxisprüfung frühestens einen Monat vor dem 17. Geburtstag möglich. Bis zum 18. Geburtstag darf der Schüler nur mit einer eingetragenen Begleitperson fahren. Eine Begleitperson muss mindestens 30 Jahre alt sein und seit mindestens fünf Jahren den Führerschein B haben, meist sind es die Eltern. Ohne BF17 gilt dasselbe Schema mit dem Mindestalter der Klasse: Beginn frühestens sechs Monate, Theorie drei Monate und Praxis einen Monat vorher.

Erfolgreich abgeschlossen ist eine Ausbildung mit der bestandenen praktischen Prüfung. Manche Schüler brechen vorher ab, auch das muss das Modell abbilden können.

### Fahrlehrer und Fahrzeuge

Ein Fahrlehrer darf nur in den Klassen ausbilden, für die er eine Lehrberechtigung hat. Wir unterscheiden zwei Lehrberechtigungen: A für die Zweiräder (AM, A1, A2, A, A80 und die Aufstiege) und B für den Pkw (B, B197, B78 und BE). Ein Fahrlehrer kann beide haben.

Der Fuhrpark besteht aus Pkw mit Automatik (inzwischen mehr als Schaltwagen, weil viele auf Automatik lernen), Pkw mit Schaltgetriebe, Motorrädern, einem Leichtkraftrad, einem Kleinkraftrad und einem Anhänger. Jedes Kraftfahrzeug hat ein Getriebe: Die Motorräder und das Leichtkraftrad sind geschaltet, der Roller hat eine Automatik. Der Anhänger ist ein eigenes Fahrzeug mit eigenem Kennzeichen, eigener Marke und eigenem Modell. In einer BE-Stunde zieht ein Pkw den Anhänger, beide werden einzeln erfasst. Ein Fahrzeug kann für mehrere Klassen eingesetzt werden: Ein Schaltwagen dient für B, für die Schaltstunden von B197 und als Zugfahrzeug für BE, ein Automatik-Pkw für B78 und B197.

B197 und B78 sind eigentlich Schlüsselzahlen im Führerschein, wir führen sie aber als eigene Ausbildungsklassen, weil sich die Ausbildung unterscheidet. Bei B78 lernt und fährt man nur Automatik. Bei B197 lernt man auf Automatik, muss aber mindestens 10 Fahrstunden im Schaltwagen nachweisen und darf danach auch Schaltwagen fahren.

### Fahrstunden

Eine Fahrstunde hat einen festen Termin. Beteiligt sind immer genau eine Ausbildung, ein Fahrlehrer und ein Fahrzeug. Eine Stunde dauert entweder 45 Minuten (Einzelstunde) oder 90 Minuten (Doppelstunde).

Die meisten Stunden sind normale Übungsfahrten. Dazu kommen die Sonderfahrten über Land, auf der Autobahn und bei Dämmerung oder Nacht. Wie viele Sonderfahrten mindestens nötig sind, hängt von der Klasse ab. Bei Klasse B sind es zum Beispiel 5 Überland-, 4 Autobahn- und 3 Nachtfahrten zu je 45 Minuten. Bei B197 kommen 10 Pflichtstunden im Schaltwagen dazu, bei AM gibt es gar keine Sonderfahrten. Ein Roller fährt höchstens 45 km/h und darf nicht auf die Autobahn.

Nicht jede geplante Stunde findet auch statt. Wir halten deshalb fest, wenn eine Stunde abgesagt wird oder der Schüler nicht erscheint.

### Prüfungen

Zu fast jeder Ausbildung gehören eine theoretische und eine praktische Prüfung, nur bei BE und beim Aufstieg ist es allein die praktische. Wer eine Prüfung nicht besteht, kann sie wiederholen. Zur praktischen Prüfung wird nur zugelassen, wer die Theorie schon bestanden hat (sofern es eine gibt) und, bei BE und beim Aufstieg, die vorausgesetzte Fahrerlaubnis lange genug besitzt. In der Praxisprüfung sitzt ein Fahrlehrer der Fahrschule mit im Auto und gefahren wird mit einem Fahrzeug der Fahrschule.

Antreten darf außerdem nur, wer einen Sehtest und einen Erste-Hilfe-Kurs nachweist. Der Erste-Hilfe-Kurs gilt unbegrenzt, die Sehtestbescheinigung darf höchstens zwei Jahre alt sein. Zieht sich die Ausbildung länger hin, braucht der Schüler also einen neuen Sehtest. Beide Nachweise gehören zum Schüler und nicht zur Ausbildung: Wer nach B noch A2 macht oder mit 15 den Roller-Führerschein AM hatte und mit 17 B beginnt, legt den alten Erste-Hilfe-Kurs wieder vor. Der Sehtest von damals ist dann aber meist älter als zwei Jahre und muss neu gemacht werden. Bei BE und beim Aufstieg hat der Schüler schon einen Führerschein, dort prüfen wir die Nachweise nicht.

### Theorieunterricht

Vor der Theorieprüfung steht der Theorieunterricht im Schulungsraum der Fahrschule. Eine Unterrichtseinheit ist eine Doppelstunde (90 Minuten) zu einem Thema, gehalten von einem unserer Fahrlehrer. Es gibt den Grundstoff mit 12 Themen für alle und den Zusatzstoff, der zur Fahrzeugart passt: 2 Themen für den Pkw, 4 für das Motorrad (beim Roller AM reichen 2). Die Themen wiederholen sich laufend, man kann also jederzeit einsteigen. Den Zusatzstoff Pkw oder Motorrad darf nur halten, wer die passende Lehrberechtigung hat.

Wir halten fest, wer an welcher Stunde teilgenommen hat. Zur Theorieprüfung wird nur zugelassen, wer jedes Pflichtthema mindestens einmal besucht hat. Verpasst jemand ein Thema, holt er es beim nächsten Durchlauf nach. Der Raum ist einmal vorhanden, also gibt es nie zwei Theoriestunden gleichzeitig. Wer gerade unterrichtet oder im Unterricht sitzt, kann zur selben Zeit keine Fahrstunde haben. Bei BE und beim Aufstieg gibt es keinen Theorieunterricht, weil es auch keine Theorieprüfung gibt.

### Preise, Gebühren und Zahlungen

Die Fahrschule hat eine Preisliste je Klasse: einen Grundbetrag bei der Anmeldung, einen Preis je Fahrstunde (Sonderfahrten sind teurer als Übungsfahrten) und einen Betrag für die Vorstellung zur Theorie- und zur Praxisprüfung. Dazu kommen die Prüfgebühren von TÜV bzw. DEKRA, die die Fahrschule weiterberechnet. Preise ändern sich, zum 01.01.2026 erhöht die Fahrschule zum Beispiel ihre eigenen Preise. Jeder Preis hat deshalb ein Gültigkeitsdatum.

Abgerechnet wird, was stattgefunden hat: der Grundbetrag, durchgeführte Fahrstunden, versäumte Fahrstunden (Schüler nicht erschienen) und jeder Prüfungsversuch. Abgesagte Stunden kosten nichts. Der Schüler zahlt per Überweisung, bar, mit Karte oder per Lastschrift. Für die Lastschrift hinterlegt er seine Kontoinformationen (IBAN und gegebenenfalls einen abweichenden Kontoinhaber, zum Beispiel die Eltern).

### Was wir bewusst weglassen

Eine echte Fahrschule verwaltet noch einiges mehr. Diese Dinge haben wir absichtlich nicht modelliert:

| Nicht abgebildet | Grund |
|---|---|
| Rechnungsbelege, Mahnungen, Ratenpläne | Preise und Zahlungen bilden wir ab, den offenen Betrag berechnen wir. Belege und Mahnwesen bringen fachlich nichts Neues. |
| Prüforganisation (TÜV/DEKRA, Prüfer) | Liegt außerhalb der Fahrschule. Uns interessiert nur das Ergebnis. |
| Antrag bei der Führerscheinstelle | Ein Verwaltungsvorgang außerhalb der Fahrschule. Die Nachweise, die man dafür braucht (Sehtest, Erste Hilfe), bilden wir ab. |
| Mehrere Standorte | Die Themenbeschreibung sieht einen Standort vor. |
| Arbeitszeiten und Urlaub der Fahrlehrer, Fahrzeugwartung | Sieht man nur indirekt, an Vertretungsstunden und Ausfällen. |
| Geschlecht der Schüler | Wird für keine Auswertung gebraucht. Was wir nicht brauchen, speichern wir nach dem Grundsatz der Datensparsamkeit (DSGVO) auch nicht. |
| Testfahrt bei B197 | Die 15-minütige Testfahrt im Schaltwagen rechnen wir der Vorstellung zur Praxisprüfung zu. |

## 2 Tabellen und Attribute

Alle Primärschlüssel sind künstliche Ganzzahl-IDs. Warum wir die natürlichen Schlüssel ersetzt haben, erklären wir in der Normalisierung (`02_normalisierung.md`, Abschnitt 4).

### Entitäten

| Tabelle | PK | Weitere Attribute | Hinweise |
|---|---|---|---|
| ORT | ort_id | plz, ortsname | Das Paar (plz, ortsname) ist eindeutig, siehe Normalisierung |
| FAHRSCHUELER | schueler_id | vorname, nachname, geburtsdatum, ort_id (FK), telefon, email, angemeldet_am, iban, kontoinhaber | iban nur bei Lastschriftmandat; kontoinhaber leer heißt: der Schüler selbst |
| FAHRLEHRER | fahrlehrer_id | vorname, nachname, eintritt_am, austritt_am | austritt_am leer heißt: noch aktiv |
| LEHRBERECHTIGUNG | lehrberechtigung_id | kuerzel, bezeichnung | A (Zweiräder) oder B (Pkw, auch mit Anhänger) |
| FAHRERLAUBNISKLASSE | fahrerlaubnisklasse_id | kuerzel, bezeichnung | AM, A1, A2, A, B, BE: was am Ende im Führerschein steht |
| AUSBILDUNGSKLASSE | klasse_id | kuerzel, bezeichnung, mindestalter, lehrberechtigung_id (FK), mit_anhaenger, bf17_moeglich, fahrerlaubnisklasse_id (FK), voraussetzung_id (FK), voraussetzung_monate, theorie_noetig, theorie_grundstoff, theorie_zusatzstoff | Der Ausbildungsweg: B, BE, A2, A, AM, A1, B197, B78, A2-Aufstieg, A-Aufstieg, A80; voraussetzung_id verweist auf die Fahrerlaubnisklasse, die man schon haben muss (BE: B, Aufstieg: A1 bzw. A2 seit 24 Monaten); theorie_grundstoff und theorie_zusatzstoff: Pflicht-Doppelstunden |
| FAHRZEUG | fahrzeug_id | kennzeichen, fahrzeugart, marke, modell, getriebe, in_betrieb_ab, in_betrieb_bis | kennzeichen ist eindeutig; fahrzeugart ist Pkw, Motorrad, Leichtkraftrad, Kleinkraftrad oder Anhänger; getriebe bei jedem Kraftfahrzeug, leer nur beim Anhänger |
| STUNDENART | stundenart_id | bezeichnung, ist_sonderfahrt | Siehe unten |
| AUSBILDUNG | ausbildung_id | schueler_id (FK), klasse_id (FK), stammfahrlehrer_id (FK), beginn_am, abbruch_am, begleitetes_fahren | abbruch_am leer heißt: nicht abgebrochen; begleitetes_fahren = BF17 |
| BEGLEITPERSON | begleitperson_id | ausbildung_id (FK), vorname, nachname, geburtsdatum, fuehrerschein_b_seit | Nur bei BF17; mindestens 30 Jahre alt, Führerschein B seit mindestens 5 Jahren |
| THEMA | thema_id | nummer, bezeichnung, stoff, lehrberechtigung_id (FK) | stoff ist Grundstoff oder Zusatzstoff; lehrberechtigung_id nur beim Zusatzstoff (A = Zweirad, B = Pkw) |
| THEORIESTUNDE | theoriestunde_id | thema_id (FK), fahrlehrer_id (FK), beginn, dauer_min | Eine Doppelstunde, dauer_min immer 90 |
| NACHWEISART | nachweisart_id | bezeichnung, gueltig_monate | Sehtest (24 Monate gültig), Erste-Hilfe-Kurs (leer = unbegrenzt) |
| NACHWEIS | nachweis_id | schueler_id (FK), nachweisart_id (FK), datum, ausgestellt_von | ausgestellt_von ist z. B. der Optiker oder die Hilfsorganisation |
| FAHRSTUNDE | fahrstunde_id | ausbildung_id (FK), fahrlehrer_id (FK), fahrzeug_id (FK), anhaenger_id (FK), stundenart_id (FK), beginn, dauer_min, status | beginn mit Datum und Uhrzeit; dauer_min 45 oder 90; status durchgeführt, abgesagt oder nicht erschienen; anhaenger_id verweist auf FAHRZEUG und ist nur bei BE gefüllt |
| PRUEFUNG | pruefung_id | ausbildung_id (FK), art, datum, uhrzeit, bestanden, fahrlehrer_id (FK), fahrzeug_id (FK), anhaenger_id (FK) | art ist Theorie oder Praxis; fahrlehrer_id und fahrzeug_id nur bei Praxis, anhaenger_id nur bei Praxis in BE |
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

Wir trennen bewusst zwischen Ausbildungsklasse und Fahrerlaubnisklasse. Die Ausbildungsklasse ist der Weg (zum Beispiel A-Aufstieg oder A80), die Fahrerlaubnisklasse das Ergebnis (A). Drei Ausbildungswege führen zu A, drei zu B. Nur so lässt sich sagen, dass ein Aufstieg zu A2 dieselbe Fahrerlaubnis voraussetzt, die eine A2-Ausbildung erteilt. Seit wann ein Schüler eine Fahrerlaubnis hat, speichern wir nur, wenn er sie mitbringt (VORBESITZ). Hat er sie bei uns gemacht, ergibt sich das Datum aus der bestandenen Praxisprüfung (Funktion `fahrerlaubnis_seit`).

Fahrlehrer und Ausbildungsklassen sind nur noch indirekt über die Lehrberechtigung verbunden: Jede Klasse verlangt genau eine Lehrberechtigung (Fremdschlüssel in AUSBILDUNGSKLASSE). Ob ein Fahrlehrer eine Klasse ausbilden darf, ergibt sich aus beiden Tabellen zusammen.

### Was bedeuten die Zahlen bei stundenart_id?

Die stundenart_id ist ein künstlicher Schlüssel ohne eigene Bedeutung. Die Datenbank vergibt die Nummern der Reihe nach, in der Reihenfolge, in der die Stundenarten im Schema angelegt werden:

| stundenart_id | bezeichnung | ist_sonderfahrt |
|---|---|---|
| 1 | Übungsfahrt | nein |
| 2 | Überland | ja |
| 3 | Autobahn | ja |
| 4 | Dämmerung/Nacht | ja |
| 5 | Schaltwagen (Pflichtstunden für B197) | nein |

In FAHRSTUNDE steht deshalb zum Beispiel stundenart_id = 3 für eine Autobahnfahrt. Lesbar wird das erst mit einem Join auf STUNDENART. Dasselbe gilt für klasse_id (1 = B, 2 = BE, 3 = A2, 4 = A, 5 = AM, 6 = A1, 7 = B197, 8 = B78, 9 = A2-Aufstieg, 10 = A-Aufstieg, 11 = A80), lehrberechtigung_id (1 = A, 2 = B) und fahrerlaubnisklasse_id (1 = AM, 2 = A1, 3 = A2, 4 = A, 5 = B, 6 = BE).

## 3 Ausbildungsstand: speichern oder ableiten?

Die Aufgabe fragt:

> Der Ausbildungsstand je Schüler muss zu jedem Zeitpunkt ablesbar sein. Speichern oder ableiten –
> und was passiert, wenn ein Schüler die Prüfung wiederholt?

### Wir leiten ab

Eine Spalte wie `ausbildung.status` oder `ausbildung.anzahl_stunden` gibt es bei uns nicht. Will jemand wissen, wie weit ein Schüler ist, rechnet die Datenbank es aus den Fahrstunden und Prüfungen und deren Zeitstempeln aus.

Der wichtigste Grund steckt schon in der Aufgabe: „Zu jedem Zeitpunkt" heißt auch rückwirkend. Ein gespeicherter Status kennt immer nur den aktuellen Stand. Wie weit Schüler 17 am 30.06.2026 war, wüsste man nach der nächsten Änderung nicht mehr. Haben dagegen alle Fahrstunden und Prüfungen einen Zeitstempel, zählt man einfach alles, was vor dem Stichtag lag.

Dazu kommt die Redundanz. Einen gespeicherten Zähler müsste man bei jeder neuen, gelöschten oder abgesagten Fahrstunde anpassen. Vergisst man das ein einziges Mal, widersprechen sich Zähler und Fahrstunden. Genau solche Änderungsanomalien soll die 3NF verhindern.

Außerdem ist die Datenmenge klein. Rund 9.000 Fahrstunden rechnet PostgreSQL ohne Mühe durch. Sollte es trotzdem einmal langsam werden, legen wir eine (materialisierte) View an. An der ereignisbasierten Datenhaltung ändert das nichts.

Gespeichert wird nur, was sich nicht ausrechnen lässt, nämlich `beginn_am` und `abbruch_am`.

Genauso halten wir es beim Geld. Was eine Ausbildung bisher gekostet hat, speichern wir nicht. Die Sicht `v_kontostand` rechnet es aus den Leistungen und dem am Tag der Leistung gültigen Preis aus und zieht die Zahlungen ab. So bleibt auch eine Preiserhöhung richtig berücksichtigt: Eine Fahrstunde aus 2025 kostet weiter den alten Preis. Einen Abbruch sieht man den Fahrstunden nicht an. Wenn ein Schüler wochenlang nicht fährt, ist er vielleicht einfach im Urlaub.

### Was passiert bei einer Wiederholung?

Jeder Prüfungsversuch bekommt eine eigene Zeile in PRUEFUNG. Überschrieben wird nichts, auch ein nicht bestandener Versuch bleibt also erhalten. Eine Versuchsnummer speichern wir nicht. Sie ergibt sich aus der zeitlichen Reihenfolge:

`ROW_NUMBER() OVER (PARTITION BY ausbildung_id, art ORDER BY datum, uhrzeit)`

Diese Nummer braucht BINT später für die Bestehensquote im ersten Versuch.

Drei Regeln für Wiederholungen sichert die Datenbank über Constraints und Trigger ab:

- Nach einem bestandenen Versuch gibt es keinen weiteren Versuch derselben Art.
- Die Praxisprüfung ist erst möglich, wenn die Theorie bestanden ist.
- Zwischen zwei Versuchen liegen mindestens 14 Tage (Wiederholungsfrist).

Eine vierte Annahme ist keine Datenbankregel, sie gilt nur für unsere Musterdaten: Zwischen zwei Praxisversuchen nimmt der Schüler in der Regel weitere Fahrstunden. Die zählen ganz normal zur Ausbildung. Wer durchfällt, braucht also mehr Stunden bis zur bestandenen Prüfung und das soll man in den Auswertungen später auch sehen.

### Umsetzung in der Datenbank

Die Funktion `fahrschule.ausbildungsstand(stichtag)` in [`sql/01_schema.sql`](../sql/01_schema.sql) berechnet den Stand zu einem Stichtag. Sie zählt alle durchgeführten Fahrstunden und alle Prüfungsversuche davor und gibt je Ausbildung zurück:

| Spalte | Bedeutung |
|---|---|
| einheiten_gesamt | Absolvierte 45-Minuten-Einheiten (eine Doppelstunde zählt doppelt) |
| pflichtstunden_offen | Pflichtstunden (Sonderfahrten, bei B197 auch Schaltwagen), die laut PFLICHTSTUNDEN noch fehlen |
| theorie_bestanden, praxis_bestanden | Ob die jeweilige Prüfung bis zum Stichtag bestanden war |
| praxis_versuche | Zahl der Praxisversuche bis zum Stichtag |
| theoriestunden | Besuchte Theoriestunden bis zum Stichtag |
| theorie_themen_offen | Pflichtthemen im Theorieunterricht, die noch fehlen |
| nachweise_ok | Ob der Schüler am Stichtag einen gültigen Sehtest und einen Erste-Hilfe-Kurs hat (bei Klassen mit Voraussetzung immer ja) |
| phase | Grundausbildung, praktische Ausbildung, abgeschlossen oder abgebrochen |
| naechster_schritt | Was als Nächstes ansteht, in der Reihenfolge der Regeln: Nachweise, Theorieunterricht, Theorieprüfung, Sonderfahrten, Praxisprüfung |

Wie viele und welche Stunden einem Schüler noch fehlen, zeigt die Funktion `fahrschule.ausbildungsfortschritt(stichtag)`. Sie liefert für jede Ausbildung eine Checkliste mit einer Zeile je Anforderung: die beiden Nachweise, Grund- und Zusatzstoff im Theorieunterricht, die Theorieprüfung, die Begleitperson bei BF17, die Übungsfahrten, jede Pflicht-Stundenart und die Praxisprüfung. Jede Zeile hat `soll`, `ist`, `offen` und `erledigt`. In `fehlt` steht, was genau noch fehlt, beim Theorieunterricht etwa „4 Vorfahrt und Verkehrsregelungen, 6 Andere Verkehrsteilnehmer“. Für Übungsfahrten gibt es keine Mindestzahl: Wann ein Schüler reif für die Prüfung ist, entscheidet der Fahrlehrer. Die Nachweise zählen bis zur bestandenen Praxisprüfung; läuft der Sehtest danach ab, bleibt die Ausbildung trotzdem vollständig. Die Sicht `v_offene_anforderungen` zeigt für alle laufenden Ausbildungen nur die Punkte, die heute noch offen sind.

Für den schnellen Überblick gibt es die Funktion `fahrschule.stundenuebersicht(stichtag)` und die Sicht `v_stundenuebersicht`: eine Zeile je Schüler und Ausbildung mit allen abgelegten Fahrstunden (gesamt, Übungsfahrten und jede Sonderfahrt einzeln) und den besuchten Theoriestunden. Wo die Klasse eine Pflicht hat, steht sie daneben, etwa „4 / 5“ für vier von fünf Überlandfahrten oder „11 / 14“ für elf von vierzehn Pflichtthemen.

Auch hier speichern wir nichts zusätzlich. Die Checkliste rechnet alles aus Anwesenheiten, Fahrstunden, Prüfungen und Nachweisen aus und passt deshalb zu jedem Stichtag.

```sql
-- Wie weit waren alle Schüler am 30.06.2026?
SELECT * FROM fahrschule.ausbildungsstand('2026-06-30');

-- Heutiger Stand
SELECT * FROM fahrschule.v_ausbildungsstand_heute;

-- Checkliste einer Ausbildung: Was ist erledigt, was fehlt noch?
SELECT schritt, bereich, anforderung, soll, ist, offen, fehlt
FROM fahrschule.ausbildungsfortschritt('2026-06-30')
WHERE ausbildung_id = 42
ORDER BY schritt;

-- Wie viele Fahrstunden (mit allen Sonderfahrten) und Theoriestunden hat jeder Schüler abgelegt?
SELECT * FROM fahrschule.stundenuebersicht('2026-06-30') ORDER BY schueler;

-- Was fehlt allen laufenden Ausbildungen heute noch?
SELECT * FROM fahrschule.v_offene_anforderungen ORDER BY ausbildung_id, schritt;

-- Versuchsnummer je Prüfung (für die BINT-Kennzahl „Bestehensquote im ersten Versuch")
SELECT * FROM fahrschule.v_pruefung_versuch WHERE versuch_nr = 1;

-- Wer hat noch offene Beträge?
SELECT * FROM fahrschule.v_kontostand WHERE offen > 0 ORDER BY offen DESC;
```

Diese Abfragen können wir für DABA-Punkt 6 („Abfragen, die fachliche Fragen beantworten") direkt wiederverwenden.

## 4 ER-Diagramm

Die Zahl an einem Linienende gibt an, mit wie vielen Datensätzen dieser Tabelle ein Datensatz der Gegenseite verbunden ist (1, 0..1, 1..n oder 0..n).

![ER-Diagramm der Fahrschule](er_diagramm.svg)

## 5 Kardinalitäten in (min,max)-Notation

Die (min,max)-Notation liest man andersherum als das Diagramm: Bei jeder Entität steht, wie oft sie selbst an der Beziehung teilnimmt.

| Entität A | (min,max) A | Beziehung | (min,max) B | Entität B |
|---|---|---|---|---|
| Ort | (0,n) | Wohnort von | (0,1) | Fahrschüler |
| Fahrschüler | (1,n) | absolviert | (1,1) | Ausbildung |
| Ausbildungsklasse | (0,n) | in Klasse | (1,1) | Ausbildung |
| Fahrerlaubnisklasse | (1,n) | erteilt durch | (1,1) | Ausbildungsklasse |
| Fahrerlaubnisklasse | (0,n) | vorausgesetzt für | (0,1) | Ausbildungsklasse |
| Fahrschüler | (0,n) | bringt mit (erteilt_am) | (0,n) | Fahrerlaubnisklasse |
| Thema | (0,n) | wird behandelt in | (1,1) | Theoriestunde |
| Fahrlehrer | (0,n) | unterrichtet | (1,1) | Theoriestunde |
| Lehrberechtigung | (0,n) | Zusatzstoff für | (0,1) | Thema |
| Ausbildung | (0,n) | nimmt teil an (ANWESENHEIT) | (0,n) | Theoriestunde |
| Lehrberechtigung | (1,n) | erforderlich für | (1,1) | Ausbildungsklasse |
| Fahrlehrer | (0,n) | ist Stammfahrlehrer von | (1,1) | Ausbildung |
| Ausbildung | (0,n) | umfasst | (1,1) | Fahrstunde |
| Fahrlehrer | (0,n) | erteilt | (1,1) | Fahrstunde |
| Fahrzeug | (0,n) | wird genutzt in | (1,1) | Fahrstunde |
| Fahrzeug (Anhänger) | (0,n) | wird gezogen in | (0,1) | Fahrstunde |
| Stundenart | (0,n) | ist Art von | (1,1) | Fahrstunde |
| Ausbildung | (0,n) | hat Versuch | (1,1) | Prüfung |
| Fahrlehrer | (0,n) | begleitet | (0,1) | Prüfung |
| Fahrzeug | (0,n) | genutzt in | (0,1) | Prüfung |
| Fahrzeug (Anhänger) | (0,n) | gezogen in | (0,1) | Prüfung |
| Fahrzeug | (1,n) | zugelassen für | (0,n) | Ausbildungsklasse |
| Fahrlehrer | (1,n) | berechtigt für | (0,n) | Lehrberechtigung |
| Ausbildungsklasse | (0,n) | fordert (mindest_einheiten) | (0,n) | Stundenart |
| Ausbildungsklasse | (1,n) | hat Preis | (1,1) | Preis |
| Stundenart | (0,n) | bepreist in | (0,1) | Preis |
| Ausbildung | (0,n) | bezahlt durch | (1,1) | Zahlung |
| Ausbildung | (0,n) | begleitet von | (1,1) | Begleitperson |
| Fahrschüler | (0,n) | legt vor | (1,1) | Nachweis |
| Nachweisart | (0,n) | ist Art von | (1,1) | Nachweis |

Die wichtigsten Kardinalitäten begründen wir so:

- Fahrschüler ist nur, wer mindestens eine Ausbildung macht. Es können auch mehrere sein. Umgekehrt gehört jede Ausbildung zu genau einem Schüler.
- Wer sich gerade erst angemeldet hat, hat noch keine Fahrstunde. Eine Ausbildung kann also null Fahrstunden haben, jede Fahrstunde gehört aber zu genau einer Ausbildung.
- Eine Ausbildung hat null bis viele Prüfungsversuche. Über diese Beziehung bilden wir die Wiederholungen ab.
- Bei der Theorieprüfung ist kein Fahrlehrer dabei, bei der Praxisprüfung genau einer. Deshalb hat ein Prüfungsversuch keinen oder einen begleitenden Fahrlehrer.
- Ein Fahrlehrer ohne Lehrberechtigung wäre kein Fahrlehrer, er braucht also mindestens eine (A, B oder beide). Für eine Lehrberechtigung kann es dagegen auch gar keinen Fahrlehrer geben.
- Ein Fahrzeug, das für keine Klasse zugelassen ist, bräuchte die Fahrschule nicht, es hat also mindestens eine. Ein Anhänger steht in FAHRZEUG wie jedes andere Fahrzeug, deshalb gibt es zwischen FAHRZEUG und FAHRSTUNDE zwei Beziehungen: das gefahrene Fahrzeug (immer genau eins) und den Anhänger (keiner oder einer).
- Zu einer Ausbildung gibt es null bis viele Zahlungen. Wer noch nichts bezahlt hat, hat eben noch keine.
- Nachweise hängen am Schüler, nicht an der Ausbildung, weil sie für alle seine Ausbildungen gelten. Ein Schüler kann null Nachweise haben (gerade angemeldet, oder nur BE) oder mehrere, etwa einen zweiten Sehtest, wenn der erste abgelaufen ist.
- Begleitpersonen hängen an der Ausbildung, weil sie für genau dieses begleitete Fahren eingetragen werden. Fährt ein Elternteil zwei Geschwister, steht er deshalb zweimal in der Tabelle. Diese kleine Redundanz nehmen wir in Kauf, statt eine weitere n:m-Tabelle anzulegen.

## 6 Geschäftsregeln, die das ER-Modell nicht abbildet

Manche Regeln lassen sich im ER-Diagramm nicht ausdrücken. Achtzehn davon prüft die Datenbank selbst (siehe [`sql/01_schema.sql`](../sql/01_schema.sql)). Falsche Daten lehnt sie schon beim Einfügen ab, auch bei den Musterdaten.

| Nr. | Regel | Umsetzung |
|---|---|---|
| R1 | Eine Theorieprüfung hat keinen Fahrlehrer, kein Fahrzeug und keinen Anhänger, eine Praxisprüfung hat Fahrlehrer und Fahrzeug. | CHECK auf PRUEFUNG |
| R2 | Eine Theorieprüfung gibt es nur in Klassen, die sie verlangen (nicht bei BE und beim Aufstieg); die Praxisprüfung erst nach bestandener Theorie, falls es eine gibt. | Trigger `pruefung_pruefen` |
| R3 | Nach einem bestandenen Versuch keine weitere Prüfung derselben Art | partieller Unique-Index `pruefung_einmal_bestanden` und Trigger `pruefung_pruefen` |
| R4 | Der Fahrlehrer hat die Lehrberechtigung, die die Klasse der Ausbildung verlangt (Fahrstunde und Praxisprüfung). | Funktion `einsatz_pruefen`, aufgerufen von den Triggern `fahrstunde_pruefen` und `pruefung_pruefen` |
| R5 | Das Fahrzeug ist für die Klasse zugelassen (FAHRZEUG_KLASSE) und kein Anhänger. Schaltwagen-Stunden finden im Schaltwagen statt. In Klasse AM gibt es keine Sonderfahrten. | Funktion `einsatz_pruefen` |
| R6 | Ein Fahrlehrer, Fahrzeug oder Anhänger hat keine zwei Fahrstunden zur selben Zeit (abgesagte zählen nicht). | Exclusion-Constraint mit `tsrange` (Erweiterung `btree_gist`) |
| R7 | dauer_min ist 45 oder 90, status stammt aus einer festen Liste. | CHECK auf FAHRSTUNDE |
| R9 | Wiederholungsfrist: frühestens 14 Tage nach einem nicht bestandenen Versuch | Trigger `pruefung_pruefen` |
| R10 | Ein Schüler hat keine zwei Fahrstunden und keine zwei Prüfungen zur selben Zeit, auch nicht über verschiedene Ausbildungen (abgesagte Stunden zählen nicht). | Trigger `fahrstunde_pruefen` und `pruefung_pruefen` |
| R11 | In Klassen mit Anhänger (BE) gehört zu jeder Fahrstunde und Praxisprüfung genau ein Anhänger, der für die Klasse zugelassen ist, in allen anderen Klassen keiner. | Funktion `einsatz_pruefen` |
| R12 | Eine Lastschrift ist nur möglich, wenn beim Schüler eine IBAN hinterlegt ist. | Trigger `zahlung_pruefen` |
| R13 | Zur Prüfung tritt nur an, wer vor dem Prüfungstag einen Erste-Hilfe-Kurs gemacht hat und dessen Sehtest am Prüfungstag höchstens zwei Jahre alt ist. Bei Klassen mit Voraussetzung (BE, Aufstieg) entfällt das. | Funktion `nachweise_gueltig`, Trigger `pruefung_pruefen` |
| R14 | Mindestalter: Ausbildungsbeginn frühestens 6 Monate, Theorieprüfung 3 Monate, Praxisprüfung 1 Monat vor dem Mindestalter der Klasse (bei BF17: 17 Jahre). | Trigger `ausbildung_pruefen` und `pruefung_pruefen` |
| R15 | Begleitetes Fahren nur in B, B197 und B78; eine Begleitperson ist mindestens 30 Jahre alt und hat seit mindestens 5 Jahren den Führerschein B; vor der Praxisprüfung ist mindestens eine eingetragen. | Trigger `ausbildung_pruefen`, `begleitperson_pruefen` und `pruefung_pruefen` |
| R16 | Zur Praxisprüfung in BE oder beim Aufstieg hat der Schüler die vorausgesetzte Fahrerlaubnis (B, A1 bzw. A2) schon lange genug, beim Aufstieg seit mindestens 24 Monaten. Mitgebracht (VORBESITZ) oder bei uns bestanden. | Funktion `fahrerlaubnis_seit`, Trigger `pruefung_pruefen` |
| R17 | Zur Theorieprüfung nur, wer vorher alle Pflichtthemen besucht hat: die 12 Themen des Grundstoffs und die nötige Zahl passender Zusatzstoff-Themen (Pkw 2, Motorrad 4, Roller 2). | Funktion `themen_besucht`, Trigger `pruefung_pruefen` |
| R18 | Es gibt nur einen Schulungsraum, also nie zwei Theoriestunden gleichzeitig. Zusatzstoff hält nur ein Fahrlehrer mit der passenden Lehrberechtigung und wer unterrichtet, hat zur selben Zeit keine Fahrstunde. | Exclusion-Constraint, Trigger `theoriestunde_pruefen` und `fahrstunde_pruefen` |
| R19 | Anwesenheit nur in Ausbildungen mit Theorie, nur zwischen Beginn und Abbruch, beim Zusatzstoff nur das passende Thema und nicht während einer eigenen Fahrstunde. | Trigger `anwesenheit_pruefen` und `fahrstunde_pruefen` |

Alle achtzehn Regeln haben wir getestet. Für jede haben wir absichtlich einen falschen Datensatz eingefügt und die Datenbank hat ihn jedes Mal abgelehnt. Getestet haben wir lokal mit PGlite, R2, R5 und R6 zusätzlich in Supabase. Die Testdaten haben wir danach wieder gelöscht. Die überarbeitete Fassung (Lehrberechtigung, Fahrzeug je Klasse, Anhänger, Preise und Kontostand, Nachweise, begleitetes Fahren, R11 bis R15) haben wir lokal getestet und am 15.12.2026 mit den neuen Musterdaten in Supabase angelegt. Die Fahrerlaubnisklassen, den Aufstieg, A80, den Theorieunterricht und R16 bis R19 haben wir danach ergänzt, lokal getestet und ebenfalls am 15.12.2026 in Supabase eingespielt.

R8 funktioniert anders: Fahrstunden darf es nur zwischen `beginn_am` und dem Abbruch bzw. der bestandenen Praxisprüfung geben. Das prüft die Datenbank nicht beim Einfügen. Stattdessen lassen wir eine Prüfabfrage laufen, nachdem die Musterdaten geladen sind. Diese Abfrage steht noch aus.

## 7 Vorbereitung für BINT

In BINT wollen wir die Frage beantworten: *„Welcher Fahrlehrer braucht im Schnitt die meisten Stunden bis zur bestandenen Prüfung?"*

Dafür brauchen wir den Stammfahrlehrer in AUSBILDUNG. Ohne ihn wäre unklar, welchem Fahrlehrer wir eine Ausbildung zurechnen, wenn mehrere daran beteiligt waren. Das hat allerdings eine Grenze, die wir in BINT offen ansprechen sollten: Vertretungsstunden rechnen wir trotzdem dem Stammfahrlehrer zu und das verwässert die Zurechnung.

Die Kennzahlen aus dem BINT-Thema lassen sich alle aus dem Modell berechnen:

| Kennzahl | Woraus sie berechnet wird |
|---|---|
| Bestehensquote im ersten Versuch | PRUEFUNG mit der berechneten Versuchsnummer |
| Fahrstunden bis zur Prüfung | FAHRSTUNDE vor dem Datum der bestandenen Praxisprüfung |
| Auslastung je Wochentag und Uhrzeit | FAHRSTUNDE.beginn, dauer_min und status |
| Umsatz und offene Beträge | Sicht `v_kontostand` (PREIS, FAHRSTUNDE, PRUEFUNG, ZAHLUNG) |

## 8 Offene Punkte fürs Team

1. Zählen Prüfungen zur Auslastung? Eine Praxisprüfung belegt ja auch einen Fahrlehrer und ein Fahrzeug. Bisher zählen wir sie nicht als Fahrstunde.
2. Wie gehen wir mit dem Richtwert von 400 Prüfungen um? Bei rund 250 Schülern mit Theorie, Praxis und Wiederholungen kommen wir eher auf 400 bis 550 Versuche. Abweichen dürfen wir, wir müssen es nur begründen.
3. Die Klasse AM ordnen wir der Lehrberechtigung A (Zweiräder) zu. Das sollten wir noch einmal nachprüfen.
4. Die Regeln für A80 (ab 21, bis 24 nur Maschinen bis 35 kW, danach ohne Prüfung alle) stammen aus Ratgeberseiten. Vor der Abgabe sollten wir sie mit der Fahrerlaubnis-Verordnung (Anlage 9, Schlüsselzahlen) abgleichen. Die Beschränkung bis 24 bilden wir nicht ab, weil sie nur das Fahren nach der Prüfung betrifft.
5. Themen und Umfang des Theorieunterrichts (12 Doppelstunden Grundstoff, Zusatzstoff Pkw 2, Motorrad 4, Roller 2) hat Claude an die Fahrschüler-Ausbildungsordnung angelehnt. Die Themennamen sind gekürzt und die Zahlen nicht im Wortlaut geprüft; vor der Abgabe mit der Verordnung abgleichen.

Schon entschieden sind die Klassen: B, B197, B78, BE, A2, A, A1 und AM. In den Musterdaten macht B trotzdem den Großteil aus, etwa 60 % der Ausbildungen. Ebenfalls entschieden ist der Wohnort. Er bekommt eine eigene Tabelle ORT mit eigenem Schlüssel, eindeutig ist das Paar (plz, ortsname). Die Begründung steht in `02_normalisierung.md`.
