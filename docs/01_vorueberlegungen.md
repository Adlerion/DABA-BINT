# Schritt 1: Fachliche Vorüberlegungen

DABA-Prüfungsleistung, Thema 01 „Fahrschule“
Team: Alexander Adler, Marie Müller, Loris Starkmann
Stand: 15.12.2026. Ein paar Punkte müssen wir im Team noch klären, sie stehen in Abschnitt 1.5.

> **Worum es geht:** Bevor es eine Tabelle gibt, beschreiben wir die Miniwelt: den Ausschnitt der Wirklichkeit, den die Datenbank abbilden soll. Dazu kommt, was sie damit können muss.

## Kurz zusammengefasst

Unser Modell besteht aus vierundzwanzig Tabellen. Achtzehn davon sind Entitäten, fünf lösen n:m-Beziehungen auf und eine speichert den Ausbildungsstand. Die wichtigste Entscheidung betrifft den Ausbildungsstand. Den heutigen Stand speichern wir, Trigger rechnen ihn nach jeder Änderung neu aus. Für jeden anderen Stichtag berechnet die Datenbank ihn aus den Fahrstunden und Prüfungen. Jeder Prüfungsversuch steht in einer eigenen Zeile, die Versuchsnummer ergibt sich aus der Reihenfolge.

Zwanzig Geschäftsregeln (R1 bis R7 und R9 bis R21) prüft die Datenbank selbst und alle zwanzig haben wir getestet.

## 1.1 Miniwelt

Unsere Fahrschule hat einen Standort und wir betrachten einen Zeitraum von zwei Jahren. Ausgebildet wird vor allem für Klasse B, daneben für B197 und B78 (Automatik), BE (Anhänger) sowie für die Zweiradklassen AM, A1, A2 und A, beim Motorrad auch für den Aufstieg und für A80.

### Schüler und Ausbildungen

Wer sich anmeldet, beginnt eine Ausbildung in einer bestimmten Klasse. Das muss nicht der Pkw-Führerschein sein: Viele fangen mit 15 mit dem Roller (AM) oder mit 16 mit dem Leichtkraftrad (A1) an. Dabei muss es auch nicht bleiben: Wer erst den Pkw-Führerschein (B) macht, hängt vielleicht ein Jahr später BE oder A2 an. In unserem Modell sind das dann zwei Ausbildungen desselben Schülers.

Manche Klassen setzen eine Fahrerlaubnis voraus. BE geht nur, wenn man B schon hat. Beim Motorrad gibt es den Stufenführerschein: Wer A1 seit zwei Jahren hat, kann auf A2 aufsteigen und wer A2 seit zwei Jahren hat und mindestens 20 ist, auf A. Bei BE und beim Aufstieg gibt es nur eine praktische Prüfung, keine Theorie. Den unbeschränkten Motorradführerschein A bekommt man außerdem auf zwei weiteren Wegen: als Direkteinstieg ab 24 oder ab 21 mit der Schlüsselzahl 80 (A80). Mit A80 fährt man bis zum 24. Geburtstag nur Maschinen bis 35 kW, danach ohne weitere Prüfung alle. Die vorausgesetzte Fahrerlaubnis kann der Schüler bei uns erworben haben oder von woanders mitbringen.

Jede Ausbildung hat einen Stammfahrlehrer. Fällt er wegen Urlaub oder Krankheit aus, übernimmt ein Kollege einzelne Stunden.

Für den Pkw-Führerschein (B, B197, B78) kann man das begleitete Fahren ab 17 wählen (BF17). Dann darf die Ausbildung schon mit 16½ beginnen, die Theorieprüfung ist frühestens drei Monate und die Praxisprüfung frühestens einen Monat vor dem 17. Geburtstag möglich. Bis zum 18. Geburtstag darf der Schüler nur mit einer eingetragenen Begleitperson fahren. Eine Begleitperson muss mindestens 30 Jahre alt sein und seit mindestens fünf Jahren den Führerschein B haben, meist sind es die Eltern. Ohne BF17 gilt dasselbe Schema mit dem Mindestalter der Klasse: Beginn frühestens sechs Monate, Theorie drei Monate und Praxis einen Monat vorher.

Erfolgreich abgeschlossen ist eine Ausbildung mit der bestandenen praktischen Prüfung. Manche Schüler brechen vorher ab, auch das muss das Modell abbilden können.

### Fahrlehrer und Fahrzeuge

Ein Fahrlehrer darf nur in den Klassen ausbilden, für die er eine Lehrberechtigung hat. Wir unterscheiden zwei Lehrberechtigungen: A für die Zweiräder (AM, A1, A2, A, A80 und die Aufstiege) und B für den Pkw (B, B197, B78 und BE). Ein Fahrlehrer kann beide haben.

Der Fuhrpark besteht aus Pkw mit Automatik (inzwischen mehr als Schaltwagen, weil viele auf Automatik lernen), Pkw mit Schaltgetriebe, Motorrädern, einem Leichtkraftrad, einem Kleinkraftrad und einem Anhänger. Jedes Kraftfahrzeug hat ein Getriebe: Die Motorräder und das Leichtkraftrad sind geschaltet, der Roller hat eine Automatik. Der Anhänger ist ein eigenes Fahrzeug mit eigenem Kennzeichen, eigener Marke und eigenem Modell. In einer BE-Stunde zieht ein Pkw den Anhänger, beide werden einzeln erfasst. Auch bei den Zweirädern sind immer zwei Fahrzeuge beteiligt: Der Schüler fährt das Motorrad (oder den Roller), der Fahrlehrer fährt in einem Pkw hinterher und gibt über Funk Anweisungen. Dieses Begleitfahrzeug erfassen wir ebenfalls, in der Fahrstunde und in der Praxisprüfung. Es ist in dieser Zeit belegt und kann nicht gleichzeitig für eine Pkw-Stunde eingeplant werden. Ein Fahrzeug kann für mehrere Klassen eingesetzt werden: Ein Schaltwagen dient für B, für die Schaltstunden von B197 und als Zugfahrzeug für BE, ein Automatik-Pkw für B78 und B197.

B197 und B78 sind eigentlich Schlüsselzahlen im Führerschein, wir führen sie aber als eigene Ausbildungsklassen, weil sich die Ausbildung unterscheidet. Bei B78 lernt und fährt man nur Automatik. Bei B197 lernt man auf Automatik, muss aber mindestens 10 Fahrstunden im Schaltwagen nachweisen und darf danach auch Schaltwagen fahren.

### Fahrstunden

Eine Fahrstunde hat einen festen Termin. Beteiligt sind immer genau eine Ausbildung, ein Fahrlehrer und ein Fahrzeug, bei BE dazu der Anhänger und bei den Zweirädern das Begleitfahrzeug. Eine Stunde dauert entweder 45 Minuten (Einzelstunde) oder 90 Minuten (Doppelstunde).

Die meisten Stunden sind normale Übungsfahrten. Dazu kommen die Sonderfahrten über Land, auf der Autobahn und bei Dämmerung oder Nacht. Wie viele Sonderfahrten mindestens nötig sind, hängt von der Klasse ab. Bei Klasse B sind es zum Beispiel 5 Überland-, 4 Autobahn- und 3 Nachtfahrten zu je 45 Minuten. Bei B197 kommen 10 Pflichtstunden im Schaltwagen dazu, bei AM gibt es gar keine Sonderfahrten. Ein Roller fährt höchstens 45 km/h und darf nicht auf die Autobahn.

Nicht jede geplante Stunde findet auch statt. Wir halten deshalb fest, wenn eine Stunde abgesagt wird oder der Schüler nicht erscheint.

### Prüfungen

Zu fast jeder Ausbildung gehören eine theoretische und eine praktische Prüfung, nur bei BE und beim Aufstieg ist es allein die praktische. Wer eine Prüfung nicht besteht, kann sie wiederholen. Zur praktischen Prüfung wird nur zugelassen, wer die Theorie schon bestanden hat (sofern es eine gibt) und, bei BE und beim Aufstieg, die vorausgesetzte Fahrerlaubnis lange genug besitzt. In der Praxisprüfung sitzt ein Fahrlehrer der Fahrschule mit im Auto und gefahren wird mit einem Fahrzeug der Fahrschule. Bei den Zweirädern fahren Fahrlehrer und Prüfer im Begleitfahrzeug hinterher.

Eine Praxisprüfung zählt zur Auslastung. Fahrlehrer, Schüler und Fahrzeuge sind in dieser Zeit belegt und können keine andere Fahrstunde haben. Dafür gibt es die eigene Stundenart „Prüfungsfahrt“. Wir planen dafür 90 Minuten ein, also die Prüfung samt Hin- und Rückfahrt. Der Fahrlehrer bekommt für eine Prüfungsfahrt mehr Lohn als für eine normale Stunde.

Antreten darf außerdem nur, wer einen Sehtest und einen Erste-Hilfe-Kurs nachweist. Der Erste-Hilfe-Kurs gilt unbegrenzt, die Sehtestbescheinigung darf höchstens zwei Jahre alt sein. Zieht sich die Ausbildung länger hin, braucht der Schüler also einen neuen Sehtest. Beide Nachweise gehören zum Schüler und nicht zur Ausbildung: Wer nach B noch A2 macht oder mit 15 den Roller-Führerschein AM hatte und mit 17 B beginnt, legt den alten Erste-Hilfe-Kurs wieder vor. Der Sehtest von damals ist dann aber meist älter als zwei Jahre und muss neu gemacht werden. Bei BE und beim Aufstieg hat der Schüler schon einen Führerschein, dort prüfen wir die Nachweise nicht.

### Theorieunterricht

Vor der Theorieprüfung steht der Theorieunterricht im Schulungsraum der Fahrschule. Eine Unterrichtseinheit ist eine Doppelstunde (90 Minuten) zu einem Thema, gehalten von einem unserer Fahrlehrer. Es gibt den Grundstoff mit 12 Themen für alle und den Zusatzstoff, der zur Fahrzeugart passt: 2 Themen für den Pkw, 4 für das Motorrad (beim Roller AM reichen 2). Die Themen wiederholen sich laufend, man kann also jederzeit einsteigen. Den Zusatzstoff Pkw oder Motorrad darf nur halten, wer die passende Lehrberechtigung hat.

Wir halten fest, wer an welcher Stunde teilgenommen hat. Zur Theorieprüfung wird nur zugelassen, wer jedes Pflichtthema mindestens einmal besucht hat. Verpasst jemand ein Thema, holt er es beim nächsten Durchlauf nach. Der Raum ist einmal vorhanden, also gibt es nie zwei Theoriestunden gleichzeitig. Wer gerade unterrichtet oder im Unterricht sitzt, kann zur selben Zeit keine Fahrstunde haben. Bei BE und beim Aufstieg gibt es keinen Theorieunterricht, weil es auch keine Theorieprüfung gibt.

### Preise, Gebühren und Zahlungen

Die Fahrschule hat eine Preisliste je Klasse: einen Grundbetrag bei der Anmeldung, einen Preis je Fahrstunde (Sonderfahrten sind teurer als Übungsfahrten) und einen Betrag für die Vorstellung zur Theorie- und zur Praxisprüfung. Dazu kommen die Prüfgebühren von TÜV bzw. DEKRA, die die Fahrschule weiterberechnet. Preise ändern sich, zum 01.01.2026 erhöht die Fahrschule zum Beispiel ihre eigenen Preise. Jeder Preis hat deshalb ein Gültigkeitsdatum.

Abgerechnet wird, was stattgefunden hat: der Grundbetrag, durchgeführte Fahrstunden, versäumte Fahrstunden (Schüler nicht erschienen) und jeder Prüfungsversuch. Abgesagte Stunden kosten nichts. Der Schüler zahlt per Überweisung, bar, mit Karte oder per Lastschrift. Für die Lastschrift hinterlegt er seine Kontoinformationen (IBAN und gegebenenfalls einen abweichenden Kontoinhaber, zum Beispiel die Eltern).

## 1.2 Was wir bewusst weglassen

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

## 1.3 Was die Datenbank leisten muss

Zwei Fragen geben die Richtung vor. Die erste steht in der Aufgabe:

> Der Ausbildungsstand je Schüler muss zu jedem Zeitpunkt ablesbar sein. Speichern oder ableiten –
> und was passiert, wenn ein Schüler die Prüfung wiederholt?

Unsere Antwort steht in Schritt 2, Abschnitt 2.6.

Die zweite kommt aus BINT. Dort wollen wir die Frage beantworten: *„Welcher Fahrlehrer braucht im Schnitt die meisten Stunden bis zur bestandenen Prüfung?"*

Dafür brauchen wir den Stammfahrlehrer in AUSBILDUNG. Ohne ihn wäre unklar, welchem Fahrlehrer wir eine Ausbildung zurechnen, wenn mehrere daran beteiligt waren. Das hat allerdings eine Grenze, die wir in BINT offen ansprechen sollten: Vertretungsstunden rechnen wir trotzdem dem Stammfahrlehrer zu und das verwässert die Zurechnung.

Die Kennzahlen aus dem BINT-Thema lassen sich alle aus dem Modell berechnen:

| Kennzahl | Woraus sie berechnet wird |
|---|---|
| Bestehensquote im ersten Versuch | PRUEFUNG mit der berechneten Versuchsnummer |
| Fahrstunden bis zur Prüfung | FAHRSTUNDE vor dem Datum der bestandenen Praxisprüfung |
| Auslastung je Wochentag und Uhrzeit | Sicht `v_einsatz` (FAHRSTUNDE und Praxisprüfungen aus PRUEFUNG) |
| Umsatz und offene Beträge | Sicht `v_kontostand` (PREIS, FAHRSTUNDE, PRUEFUNG, ZAHLUNG) |

## 1.4 Der Entwurfsweg

Von der Miniwelt bis zur Auswertung gehen wir in festen Schritten vor. Jeder Schritt hat ein eigenes Dokument:

```mermaid
flowchart LR
    A["Miniwelt und\nAnforderungen"] --> B["ER-Modell"] --> C["Normalisierung\n1NF bis 3NF"] --> D["Relationales\nModell"] --> E["PostgreSQL-Schema\nin Supabase"] --> F["Daten: Musterdaten\nund KBA-Statistik"] --> G["Auswertung\n(BINT)"]
```

| Schritt | Dokument |
|---|---|
| 1. Fachliche Vorüberlegungen: Miniwelt, Abgrenzung, Anforderungen | dieses Dokument |
| 2. Konzeptioneller Entwurf: ER-Modell in Chen-Notation und Kardinalitäten | [02_er_modell.md](02_er_modell.md) |
| 3. Normalisierung: von der Ausbildungskarte zur 3NF | [03_normalisierung.md](03_normalisierung.md) |
| 4. Logischer Entwurf: relationales Modell mit Diagramm, alle Tabellen | [04_relationales_modell.md](04_relationales_modell.md) |
| 5. Physischer Entwurf: PostgreSQL, Geschäftsregeln, Ausbildungsstand | [05_physisches_modell.md](05_physisches_modell.md) und [`sql/01_schema.sql`](../sql/01_schema.sql) |
| 6. Daten: Musterdaten und KBA-Prüfstatistik, Datenqualität, Abgleich | [06_daten.md](06_daten.md) |
| 7. Abfragen zu fachlichen Fragen | [07_abfragen.md](07_abfragen.md) |
| 8. Auswertung (BINT) | [bi/](../bi/) |

Wie wir die KI eingesetzt haben, steht in [ki_transparenz.md](ki_transparenz.md).

## 1.5 Offene Punkte fürs Team

1. **Entschieden am 31.12.2026:** Praxisprüfungen zählen zur Auslastung, weil sie Fahrlehrer und Fahrzeug belegen. Dafür gibt es die Stundenart „Prüfungsfahrt“ mit einem Zuschlag beim Lohn des Fahrlehrers (siehe Schritt 2, Abschnitt 2.5). Als Annahmen festgelegt haben wir einen Zuschlag von 25 % und eine Dauer von 90 Minuten.
2. **Entschieden am 31.12.2026:** Wir liegen mit 620 Prüfungen bewusst über dem Richtwert von 400. Das ist realistisch: Fast jede Ausbildung braucht zwei Prüfungen, Theorie und Praxis, und viele fallen durch. Bei uns fallen 40 % der Theorieprüfungen und 33 % der Praxisprüfungen durch, in ganz Deutschland waren es 2025 41 % und 31 % (KBA). Im Schnitt kommen so 1,6 Theorie- und 1,5 Praxisversuche auf jede Ausbildung, die schon bei der jeweiligen Prüfung war. Das ergibt 331 Theorie- und 289 Praxisprüfungen. Der Theorieunterricht zählt hier nicht mit, die 418 Theoriestunden stehen in einer eigenen Tabelle.
3. **Entschieden am 31.12.2026:** Die Klasse AM gehört zur Lehrberechtigung A (Zweiräder). So ist es im Schema schon umgesetzt.
4. Die Regeln für A80 (ab 21, bis 24 nur Maschinen bis 35 kW, danach ohne Prüfung alle) stammen aus Ratgeberseiten. Vor der Abgabe sollten wir sie mit der Fahrerlaubnis-Verordnung (Anlage 9, Schlüsselzahlen) abgleichen. Die Beschränkung bis 24 bilden wir nicht ab, weil sie nur das Fahren nach der Prüfung betrifft.
5. **Entschieden am 31.12.2026:** Themen und Umfang des Theorieunterrichts bleiben so (12 Doppelstunden Grundstoff, Zusatzstoff Pkw 2, Motorrad 4, Roller 2). Claude hat sie an die Fahrschüler-Ausbildungsordnung angelehnt und die Themennamen gekürzt. Mit dem Wortlaut der Verordnung sind die Zahlen noch nicht abgeglichen.
6. Die Bestehensquoten im Musterdaten-Skript sind für alle Klassen und Versuche gleich. Laut KBA-Statistik fallen bei Motorrad und Anhänger viel weniger durch und bei Wiederholungsprüfungen mehr (siehe Schritt 6, Abschnitt 6.4). Sollen wir die Quoten je Klasse und Versuch aus der KBA-Statistik übernehmen? Dann ändern sich alle Musterdaten.
7. In welchem Bundesland liegt unsere Fahrschule? Die Musterdaten nennen Cloppenburg (Niedersachsen), die Postleitzahlen passen aber nicht dazu. Bei der Prüfung der Datenqualität haben wir gefunden: Alle PLZ liegen in Thüringen, die Ortsnamen in ganz Deutschland (siehe Schritt 6, Abschnitt 6.5). Für den Vergleich mit einem Bundesland in `kba.v_bundeslaender` müssen wir uns festlegen. Beheben lässt sich der PLZ-Fehler nur im Musterdaten-Skript mit neuem Laden.

Schon entschieden sind die Klassen: B, B197, B78, BE, A2, A, A1 und AM. In den Musterdaten macht B trotzdem den Großteil aus, etwa 60 % der Ausbildungen. Ebenfalls entschieden ist der Wohnort. Er bekommt eine eigene Tabelle ORT mit eigenem Schlüssel, eindeutig ist das Paar (plz, ortsname). Die Begründung steht in `04_relationales_modell.md`, Abschnitt 4.2.

**Weiter:** [Schritt 2: ER-Modell](02_er_modell.md)
