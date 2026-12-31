# Schritt 8: Kennzahlen für die Auswertung (BINT)

> **Worum es geht:** Bevor wir ein Dashboard bauen, legen wir fest, was wir messen und wie. Eine Kennzahl ist erst brauchbar, wenn klar ist, was gezählt wird, wem es zugerechnet wird und was sie nicht sagt.

Die Abfragen stehen in [`sql/06_kennzahlen.sql`](../sql/06_kennzahlen.sql). Sie lesen nur und ändern nichts. Alle Zahlen gelten für die Musterdaten vom 01.07.2024 bis zum 30.06.2026. Die Daten sind erfunden, viele Muster haben wir selbst vorgegeben.

## 8.1 Überblick

| Nr. | Kennzahl | Definition | Stand |
|---|---|---|---|
| 1 | Durchfallquote Praxis je Zeitraum | nicht bestandene durch alle Praxisprüfungen, je Monat, Quartal, Halbjahr und Jahr | ✅ berechnet |
| 2 | Neuanmeldungen je Zeitraum | begonnene Ausbildungen nach Beginndatum | ✅ berechnet |
| 3 | Durchfallquote Theorie je Zeitraum | nicht bestandene durch alle Theorieprüfungen | ✅ berechnet |
| 4 | Durchfallquote je Fahrlehrer | nicht bestandene durch alle Erstversuche in der Praxis, nur Pkw, je Stammfahrlehrer | ✅ berechnet |
| 5 | Durchlaufzeit | Tage von Ausbildungsbeginn bis zur bestandenen Praxisprüfung | ✅ berechnet |
| 6 | Umsatzanteil je Fahrlehrer | Umsatz aus eigenen Fahrstunden und begleiteten Praxisprüfungen durch den gesamten Umsatz | ✅ berechnet |
| 7 | Kosten je Fahrzeug | feste Kosten je Monat plus Kosten je Einheit | ❌ Kosten fehlen im Modell |
| 8 | Kosten je Fahrlehrer | vergütete Einheiten mal Stundenlohn, dazu Theorieunterricht | ❌ Stundenlohn fehlt im Modell |
| 9 | Anzahl an Materialien | Unterschriftenfelder, Anträge BF17, Fahrschul-Apps | 🟡 nur Anträge BF17 ableitbar |

## 8.2 Die berechneten Kennzahlen

### Kennzahl 1 und 3: Durchfallquote in Praxis und Theorie

Jeder Versuch zählt, so rechnet auch das KBA. Die Quote im ersten Versuch steht daneben, weil sie mehr über die Ausbildung sagt.

| Quartal | Praxisprüfungen | Durchfall in % | davon 1. Versuch in % | Theorieprüfungen | Durchfall in % | davon 1. Versuch in % |
|---|---|---|---|---|---|---|
| 2024 Q3 | 0 | – | – | 8 | 0,0 | 0,0 |
| 2024 Q4 | 22 | 22,7 | 23,8 | 52 | 42,3 | 34,2 |
| 2025 Q1 | 48 | 31,3 | 32,3 | 54 | 44,4 | 34,6 |
| 2025 Q2 | 33 | 30,3 | 21,7 | 29 | 34,5 | 18,8 |
| 2025 Q3 | 38 | 36,8 | 36,7 | 51 | 31,4 | 25,0 |
| 2025 Q4 | 51 | 35,3 | 33,3 | 47 | 53,2 | 44,8 |
| 2026 Q1 | 45 | 33,3 | 28,6 | 69 | 56,5 | 41,9 |
| 2026 Q2 | 42 | 19,0 | 13,9 | 50 | 36,0 | 30,8 |

| Jahr | Praxis: Durchfall in % | Theorie: Durchfall in % |
|---|---|---|
| 2024 (ab Juli) | 22,7 | 36,7 |
| 2025 | 33,5 | 41,4 |
| 2026 (bis Juni) | 26,4 | 47,9 |

**Einordnung:** Nur 2025 ist ein volles Jahr. Je Monat gibt es 3 bis 21 Praxisprüfungen, die Monatsquote springt deshalb zwischen 0 und 50 %. Im Dashboard sollte das Quartal die Voreinstellung sein. Einen Trend geben die Musterdaten nicht her, das Skript kennt keinen zeitlichen Effekt auf das Bestehen.

### Kennzahl 2: Neuanmeldungen

Gezählt werden Ausbildungen und nicht Personen. Wer nach B noch A2 macht, zählt zweimal.

| Quartal | Q3 2024 | Q4 2024 | Q1 2025 | Q2 2025 | Q3 2025 | Q4 2025 | Q1 2026 | Q2 2026 |
|---|---|---|---|---|---|---|---|---|
| Neuanmeldungen | 47 | 28 | 18 | 36 | 38 | 32 | 31 | 24 |

**Einordnung:** Ein Jahresvergleich geht nur zwischen gleichen Halbjahren: 75 neue Ausbildungen im zweiten Halbjahr 2024 und 70 im zweiten Halbjahr 2025, 54 im ersten Halbjahr 2025 und 55 im ersten Halbjahr 2026. Die Anmeldungen sind also stabil. Das letzte Quartal ist zu niedrig, weil die Simulation nach dem 13.05.2026 niemanden mehr aufnimmt.

### Kennzahl 4: Durchfallquote je Fahrlehrer

Wir nehmen nur Pkw-Ausbildungen (B, B197, B78). In der Zweiradpraxis fallen viel weniger Schüler durch. Ein Fahrlehrer mit vielen Zweiradschülern sähe sonst besser aus, als er ist.

| Stammfahrlehrer | Erstversuche | Durchgefallen | Durchfall in % |
|---|---|---|---|
| Ziegert | 16 | 10 | 62,5 |
| Wagenknecht | 5 | 3 | 60,0 |
| Schaaf | 7 | 4 | 57,1 |
| Schinke | 10 | 5 | 50,0 |
| Röhricht | 10 | 5 | 50,0 |
| Hauffer | 21 | 7 | 33,3 |
| Weitzel | 15 | 5 | 33,3 |
| Juncken | 13 | 3 | 23,1 |
| Dobes | 9 | 2 | 22,2 |
| Peukert | 5 | 1 | 20,0 |
| Rogge | 16 | 3 | 18,8 |
| Wilmsen | 7 | 1 | 14,3 |

**Einordnung:** Das ist die Gegenseite von Abfrage 4 in [Schritt 7](07_abfragen.md). Ziegert schickt seine Schüler früh zur Prüfung, dieses Muster ist im Skript eingebaut. Bei fünf bis sieben Prüfungen verschiebt ein einziger Schüler die Quote um 14 bis 20 Prozentpunkte. Die Zahl der Prüfungen gehört im Dashboard deshalb immer neben die Quote.

### Kennzahl 5: Durchlaufzeit

| Gruppe | Abgeschlossen | Tage im Schnitt | Median | kürzeste | längste |
|---|---|---|---|---|---|
| Pkw ohne BF17 | 90 | 178 | 167 | 80 | 369 |
| Pkw mit BF17 | 36 | 163 | 152 | 97 | 294 |
| Zweirad | 43 | 124 | 120 | 42 | 233 |
| Zweirad Aufstieg | 13 | 78 | 70 | 32 | 134 |
| Anhänger | 12 | 57 | 53 | 35 | 85 |
| **gesamt** | **194** | **149** | **142** | **32** | **369** |

**Einordnung:** Ein Pkw-Führerschein dauert im Median rund fünfeinhalb Monate. Die Gesamtzahl allein sagt wenig, weil sie kurze Aufstiege und lange Pkw-Ausbildungen mischt. Außerdem fehlen die 40 Ausbildungen, die noch laufen. Darunter sind die langsamen Fälle, der echte Wert liegt also eher höher.

### Kennzahl 6: Umsatzanteil je Fahrlehrer

Hier zählt nicht der Stammfahrlehrer, sondern wer die Stunde wirklich gefahren hat. Umsatz ist, was wir berechnet haben, auch wenn es noch nicht bezahlt ist. Prüfgebühren gehören nicht dazu, die Fahrschule reicht sie an TÜV und DEKRA weiter.

| Fahrlehrer | Umsatz in € | Anteil am gesamten Umsatz in % | Anteil unter den Fahrlehrern in % |
|---|---|---|---|
| Weitzel | 89.730,25 | 11,2 | 13,5 |
| Rogge | 86.512,00 | 10,8 | 13,0 |
| Hauffer | 78.866,75 | 9,8 | 11,8 |
| Schinke | 67.927,25 | 8,5 | 10,2 |
| Ziegert | 58.041,50 | 7,2 | 8,7 |
| Peukert | 53.744,00 | 6,7 | 8,1 |
| Juncken | 49.271,50 | 6,1 | 7,4 |
| Wagenknecht | 45.044,00 | 5,6 | 6,8 |
| Röhricht | 41.000,50 | 5,1 | 6,2 |
| Dobes | 35.516,00 | 4,4 | 5,3 |
| Wilmsen | 33.774,50 | 4,2 | 5,1 |
| Schaaf | 26.393,25 | 3,3 | 4,0 |
| keinem Fahrlehrer zugeordnet | 135.728,50 | 16,9 | – |
| **gesamt** | **801.550,00** | **100** | **100** |

**Einordnung:** Ein hoher Anteil heißt vor allem, dass jemand viel fährt. Über die Qualität sagt er nichts. Wagenknecht kam erst am 17.10.2024 dazu und Schaaf ging am 26.01.2026, ihre Anteile sind deshalb nicht direkt vergleichbar. Grundbetrag und Vorstellung zur Theorieprüfung lassen sich keinem Fahrlehrer zuordnen.

## 8.3 Was für die Kennzahlen 7 bis 9 fehlt

Zu Kosten und Materialien steht nichts in der Datenbank. Erfundene Werte tragen wir nicht stillschweigend ein. Wir brauchen eine Quelle oder eine Annahme, die das Team begründen kann.

| Kennzahl | Schon vorhanden | Fehlt |
|---|---|---|
| 7 · Kosten je Fahrzeug | Einheiten und Monate im Betrieb je Fahrzeug (Abfrage 10 in Schritt 7) | feste Kosten je Monat (Leasing oder Abschreibung, Versicherung, Steuer) und Kosten je Einheit (Kraftstoff oder Strom, Verschleiß), je Fahrzeugart |
| 8 · Kosten je Fahrlehrer | vergütete Einheiten mit 25 % Zuschlag für Prüfungsfahrten (Sicht `v_einsatz`), gehaltene Theoriestunden | Lohn je Einheit und Aufschlag für Sozialabgaben |
| 9 · Materialien | 50 Ausbildungen mit begleitetem Fahren, also 50 Anträge BF17 | Bestand und Verbrauch: Zahl der Unterschriftenfelder und der App-Zugänge |

Bei Kennzahl 9 ist noch offen, was genau gezählt werden soll: der Bestand der Fahrschule oder der Verbrauch je Schüler.

Mit den Kosten ließe sich auch sagen, was von einem Fahrlehrer übrig bleibt: Umsatz (Kennzahl 6) minus Kosten (Kennzahl 8).

## 8.4 Wie wir gerechnet und geprüft haben

Alle Abfragen liefen auf einer lokalen Kopie mit denselben Musterdaten wie in Supabase. Danach haben wir die Zahlen mit einem JavaScript-Programm nachgerechnet, das nur die Rohzeilen liest:

| Kennzahl | Was nachgerechnet wurde | Ergebnis |
|---|---|---|
| 1 und 3 | Prüfungen und Durchfallquote, alle Quartale | gleich |
| 2 | Neuanmeldungen, alle Quartale | gleich |
| 4 | Erstversuche und Durchgefallene, alle 12 Fahrlehrer | gleich |
| 5 | Schnitt und Median für alle Ausbildungen und für beide Pkw-Gruppen | gleich |
| 6 | Umsatz und Anteil, alle 12 Fahrlehrer | gleich |

Für den Umsatz gibt es noch eine dritte Probe: Alle Forderungen aus `v_kontostand` minus die Prüfgebühren ergeben ebenfalls 801.550,00 €.

**Weiter:** [Aufbereitung für die Dashboards](../bi/)
