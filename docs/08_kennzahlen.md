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
| 7 | Kosten je Fahrzeug | feste Kosten je Monat plus Kosten je Einheit | ✅ berechnet mit Annahmen (8.3) |
| 8 | Kosten je Fahrlehrer | vergütete Einheiten mal Kosten je Einheit, dazu Theorieunterricht | ✅ berechnet mit Annahmen (8.3) |
| 9 | Verbrauch an Materialien | App-Zugänge je Ausbildung, Anträge für begleitetes Fahren (BF17) | ✅ berechnet mit Annahmen (8.3) |
| 10 | Umsatz je Zeitraum | Grundbeträge, Fahrstunden und Vorstellungen zur Prüfung, ohne Prüfgebühren | ✅ berechnet |
| 11 | Durchschnittliche Führerscheinkosten | alles, was ein Schüler bis zum Bestehen zahlt, je Klasse und über alle Klassen | ✅ berechnet |
| 12 | Abbruchquote | abgebrochene durch beendete Ausbildungen | ✅ berechnet |
| 13 | Absagequote je Zeitraum | abgesagte durch geplante Fahrstunden | ✅ berechnet |
| 14 | Einheiten bis zur bestandenen Praxisprüfung | Einheiten vor dem Bestehen, je Stammfahrlehrer, nur Pkw (**Leitfrage**) | ✅ ergänzt |
| 15 | Einheiten je Woche und Fahrlehrer | selbst gefahrene Einheiten durch Wochen im Betrieb | ✅ ergänzt |
| 16 | Anteil offener Beträge | noch offen durch berechnet | ✅ ergänzt |
| 17 | Abstand zum Bundesschnitt | eigene Durchfallquote minus KBA-Quote | ✅ ergänzt |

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

### Kennzahl 7: Kosten je Fahrzeug

Gerechnet wird mit den Annahmen aus Abschnitt 8.3: feste Kosten je Monat plus Kosten je Kilometer. Einheiten als Begleitfahrzeug zählen mit.

| Kennzeichen | Art | Monate | Einheiten | Feste Kosten in € | Kosten nach Strecke in € | Gesamt in € | Je Einheit in € |
|---|---|---|---|---|---|---|---|
| SHL-FS 101 | Pkw | 24,0 | 3.194 | 13.910 | 19.963 | 33.873 | 10,61 |
| SHL-FS 205 | Pkw | 24,0 | 2.605 | 13.910 | 16.281 | 30.192 | 11,59 |
| SHL-FS 103 | Pkw | 24,0 | 901 | 13.910 | 5.631 | 19.542 | 21,69 |
| SHL-FS 206 | Pkw | 24,0 | 640 | 13.910 | 4.000 | 17.910 | 27,99 |
| SHL-FS 104 | Pkw | 24,0 | 289 | 13.910 | 1.806 | 15.717 | 54,38 |
| SHL-FS 207 | Pkw | 24,0 | 242 | 13.910 | 1.513 | 15.423 | 63,73 |
| SHL-FS 208 | Pkw | 24,0 | 197 | 13.910 | 1.231 | 15.142 | 76,86 |
| SHL-FS 209 | Pkw | 24,0 | 160 | 13.910 | 1.000 | 14.910 | 93,19 |
| SHL-FS 210 | Pkw | 24,0 | 140 | 13.910 | 875 | 14.785 | 105,61 |
| SHL-FS 119 | Pkw | 20,6 | 150 | 11.929 | 938 | 12.866 | 85,77 |
| SHL-FS 514 | Motorrad | 24,0 | 540 | 3.598 | 2.025 | 5.623 | 10,41 |
| SHL-FS 412 | Motorrad | 24,0 | 450 | 3.598 | 1.688 | 5.285 | 11,74 |
| SHL-FS 515 | Motorrad | 24,0 | 13 | 3.598 | 49 | 3.646 | 280,48 |
| SHL-FS 413 | Motorrad | 24,0 | 8 | 3.598 | 30 | 3.628 | 453,44 |
| SHL-FS 516 | Motorrad | 24,0 | 0 | 3.598 | 0 | 3.598 | – |
| SHL-FS 617 | Leichtkraftrad | 24,0 | 299 | 1.439 | 1.121 | 2.560 | 8,56 |
| SHL-FS 102 | Pkw | 3,2 | 35 | 1.867 | 219 | 2.086 | 59,61 |
| SHL-FS 718 | Kleinkraftrad | 24,0 | 147 | 1.439 | 551 | 1.990 | 13,54 |
| SHL-FS 311 | Anhänger | 24,0 | 181 | 720 | 91 | 810 | 4,48 |
| **gesamt** | – | **431,5** | **10.191** | **160.576** | **59.011** | **219.586** | **21,55** |

**Einordnung:** Laut DVPI kostet das Fahrzeug 10 bis 15 € je Fahrstunde. Unsere beiden gut genutzten Pkw (101 und 205) liegen in diesem Bereich. Alle anderen Pkw sind viel teurer, weil sie meistens stehen und die festen Kosten trotzdem anfallen. Damit wird aus Abfrage 10 („Der Fuhrpark ist zu groß“) ein Betrag in Euro. Wie ungleich die Pkw genutzt werden, liegt allerdings am Musterdaten-Skript.

### Kennzahl 8: Kosten je Fahrlehrer

Bezahlt wird je Einheit: Fahrstunden, Prüfungsfahrten mit 25 % Zuschlag und Theorieunterricht. Der Umsatz ist derselbe wie in Kennzahl 6, hier aber ohne 19 % Umsatzsteuer, weil die Fahrschule sie abführt.

| Fahrlehrer | Vergütete Einheiten | Theorieeinheiten | Kosten in € | Umsatz ohne Steuer in € | Rest in € |
|---|---|---|---|---|---|
| Weitzel | 1.142,0 | 106 | 38.966 | 75.404 | 36.438 |
| Rogge | 1.113,0 | 90 | 37.561 | 72.699 | 35.138 |
| Hauffer | 1.048,5 | 58 | 34.548 | 66.275 | 31.727 |
| Schinke | 867,5 | 86 | 29.771 | 57.082 | 27.311 |
| Ziegert | 754,0 | 66 | 25.603 | 48.774 | 23.172 |
| Peukert | 700,5 | 106 | 25.181 | 45.163 | 19.982 |
| Juncken | 654,0 | 56 | 22.168 | 41.405 | 19.236 |
| Wagenknecht | 576,0 | 76 | 20.357 | 37.852 | 17.495 |
| Röhricht | 552,0 | 62 | 19.171 | 34.454 | 15.283 |
| Wilmsen | 448,5 | 38 | 15.190 | 28.382 | 13.192 |
| Dobes | 486,0 | 56 | 16.923 | 29.845 | 12.923 |
| Schaaf | 350,5 | 36 | 12.068 | 22.179 | 10.112 |
| **gesamt** | **8.692,5** | **836** | **297.506** | **559.514** | **262.007** |

**Einordnung:** Der Rest ist kein Gewinn. Davon müssen noch Fahrzeuge, Räume, Büro und Verwaltung bezahlt werden. Die Reihenfolge folgt fast genau der Zahl der Einheiten, denn alle Fahrlehrer bekommen denselben Satz. Wer gut unterrichtet, zeigt diese Kennzahl nicht. Wir rechnen je Einheit und nicht mit einem vollen Gehalt, weil unsere Fahrlehrer höchstens 10,8 Einheiten pro Woche fahren (Kennzahl 15).

### Kennzahl 9: Verbrauch an Materialien

Gezählt wird, was je Schüler anfällt: ein App-Zugang je begonnener Ausbildung und ein Antrag je Ausbildung mit begleitetem Fahren (BF17).

| Quartal | App-Zugänge | davon mit Theorie | Anträge BF17 |
|---|---|---|---|
| 2024 Q3 | 47 | 45 | 6 |
| 2024 Q4 | 28 | 25 | 7 |
| 2025 Q1 | 18 | 18 | 3 |
| 2025 Q2 | 36 | 29 | 7 |
| 2025 Q3 | 38 | 32 | 7 |
| 2025 Q4 | 32 | 28 | 7 |
| 2026 Q1 | 31 | 29 | 8 |
| 2026 Q2 | 24 | 21 | 5 |
| **gesamt** | **254** | **227** | **50** |

**Einordnung:** Die App-Zugänge sind dieselbe Zahl wie die Neuanmeldungen (Kennzahl 2) und zeigen nichts Neues. Neu sind nur die Anträge: Jede fünfte Ausbildung läuft als begleitetes Fahren. 27 Ausbildungen (BE und die Aufstiege) haben keine Theorie. Wer dort keine Lern-App ausgibt, braucht nur 227 Zugänge.

### Kennzahl 10: Umsatz

Es gilt dieselbe Festlegung wie bei Kennzahl 6: Umsatz ist, was wir berechnet haben, ohne Prüfgebühren.

| Quartal | Umsatz in € | Fahrstunden | Grundbetrag | Vorstellung zur Prüfung |
|---|---|---|---|---|
| 2024 Q3 | 55.350,00 | 34.760,00 | 19.950,00 | 640,00 |
| 2024 Q4 | 105.740,00 | 84.910,00 | 11.600,00 | 9.230,00 |
| 2025 Q1 | 85.270,00 | 62.320,00 | 7.600,00 | 15.350,00 |
| 2025 Q2 | 86.120,00 | 61.940,00 | 14.400,00 | 9.780,00 |
| 2025 Q3 | 113.215,00 | 84.925,00 | 15.350,00 | 12.940,00 |
| 2025 Q4 | 127.375,00 | 98.395,00 | 13.350,00 | 15.630,00 |
| 2026 Q1 | 119.663,25 | 89.024,25 | 13.912,50 | 16.726,50 |
| 2026 Q2 | 108.816,75 | 84.047,25 | 10.290,00 | 14.479,50 |
| **gesamt** | **801.550,00** | **600.321,50** | **106.452,50** | **94.776,00** |

**Einordnung:** Drei Viertel des Umsatzes kommen aus Fahrstunden. Das erste Halbjahr 2026 bringt 228.480 €, das sind 33 % mehr als im ersten Halbjahr 2025 (171.390 €). Dahinter stecken vor allem mehr Fahrstunden (1.960 statt 1.560 geplante). Dazu kommen die Preise, die seit dem 01.01.2026 um 5 % höher sind.

### Kennzahl 11: Durchschnittliche Führerscheinkosten

Das ist die Sicht des Schülers: alles, was er bis zur bestandenen Prüfung an die Fahrschule zahlt, mit Prüfgebühren.

| Klasse | Abgeschlossen | Kosten im Schnitt in € | Median in € |
|---|---|---|---|
| B197 | 53 | 4.387,09 | 4.175,74 |
| B | 59 | 4.032,61 | 3.815,41 |
| A80 | 6 | 3.806,47 | 3.677,91 |
| A | 5 | 3.687,28 | 3.565,41 |
| B78 | 14 | 3.628,50 | 3.454,45 |
| A1 | 11 | 3.048,91 | 3.095,41 |
| A2 | 11 | 2.890,68 | 2.901,16 |
| A-Aufstieg | 6 | 2.071,66 | 1.974,33 |
| BE | 12 | 1.783,77 | 1.708,33 |
| A2-Aufstieg | 7 | 1.718,08 | 1.885,33 |
| AM | 10 | 1.603,17 | 1.517,95 |
| **alle Klassen** | **194** | **3.555,38** | **3.522,66** |

**Einordnung:** Der Wert über alle Klassen (3.555 €) hängt stark davon ab, wie viele Pkw- und wie viele Zweiradschüler wir haben. Niemand zahlt genau diesen Preis. Als einzelne Zahl im Dashboard taugt er nur mit einem Filter auf die Klasse.

### Kennzahl 12: Abbruchquote

Gerechnet wird mit beendeten Ausbildungen: abgebrochene geteilt durch abgebrochene plus abgeschlossene. Laufende zählen nicht mit, weil ihr Ausgang noch offen ist.

| Beginn der Ausbildung | Begonnen | Abgeschlossen | Abgebrochen | Läuft noch | Abbruchquote in % |
|---|---|---|---|---|---|
| 2024 H2 | 75 | 68 | 7 | 0 | 9,3 |
| 2025 H1 | 54 | 49 | 5 | 0 | 9,3 |
| 2025 H2 | 70 | 63 | 6 | 1 | 8,7 |
| 2026 H1 | 55 | 14 | 2 | 39 | 12,5 |
| **gesamt** | **254** | **194** | **20** | **40** | **9,3** |

**Einordnung:** Rund jede elfte beendete Ausbildung wird abgebrochen, über die Zeit ändert sich daran nichts. Der Wert für das erste Halbjahr 2026 ist noch nicht brauchbar, weil 39 der 55 Ausbildungen laufen. Einen Grund für den Abbruch speichern wir nicht.

### Kennzahl 13: Absagequote

| Quartal | Geplante Fahrstunden | Abgesagt | Absagequote in % | Nicht erschienen in % |
|---|---|---|---|---|
| 2024 Q3 | 454 | 30 | 6,6 | 3,3 |
| 2024 Q4 | 951 | 50 | 5,3 | 3,8 |
| 2025 Q1 | 805 | 91 | 11,3 | 3,6 |
| 2025 Q2 | 755 | 36 | 4,8 | 2,8 |
| 2025 Q3 | 1.012 | 42 | 4,2 | 2,7 |
| 2025 Q4 | 1.203 | 87 | 7,2 | 3,6 |
| 2026 Q1 | 1.021 | 67 | 6,6 | 2,4 |
| 2026 Q2 | 939 | 37 | 3,9 | 3,3 |
| **gesamt** | **7.140** | **440** | **6,2** | **3,2** |

**Einordnung:** Im ersten Quartal 2025 ist die Quote am höchsten. Dort liegen der eingebaute Winterzuschlag und die Glatteiswoche. „Nicht erschienen“ steht getrennt, weil der Schüler dann trotzdem zahlt.

### Kennzahl 14 und 15: Einheiten bis zur bestandenen Prüfung und Einheiten je Woche

Diese beiden haben wir ergänzt. Kennzahl 14 ist unsere Leitfrage und fehlte in der Liste. Sie gilt für Pkw-Ausbildungen und den Stammfahrlehrer. Kennzahl 15 zählt, was der Fahrlehrer selbst gefahren ist (mit Praxisprüfungen), geteilt durch seine Wochen im Betrieb.

| Fahrlehrer | Bestandene Ausbildungen | Einheiten bis zum Bestehen | Gefahrene Einheiten | Einheiten je Woche |
|---|---|---|---|---|
| Wagenknecht | 4 | 49,8 | 566 | 6,4 |
| Peukert | 5 | 49,2 | 692 | 6,6 |
| Röhricht | 10 | 46,4 | 543 | 5,2 |
| Schinke | 8 | 42,9 | 850 | 8,2 |
| Wilmsen | 7 | 42,1 | 444 | 4,3 |
| Hauffer | 20 | 41,8 | 1.031 | 9,9 |
| Weitzel | 14 | 41,8 | 1.124 | 10,8 |
| Schaaf | 7 | 39,1 | 344 | 4,2 |
| Dobes | 8 | 37,9 | 480 | 4,6 |
| Ziegert | 15 | 37,1 | 739 | 7,1 |
| Rogge | 15 | 36,9 | 1.095 | 10,5 |
| Juncken | 13 | 35,0 | 645 | 6,2 |

**Einordnung:** Die Leitfrage ist in [Schritt 7](07_abfragen.md), Abfrage 3 ausführlich besprochen. Kennzahl 15 zeigt eine **Schwäche unserer Musterdaten**: Selbst Weitzel fährt nur 10,8 Einheiten pro Woche, das sind rund acht Stunden. Für zwölf Fahrlehrer gibt es viel zu wenige Schüler. Mit einem vollen Gehalt je Fahrlehrer käme bei Kennzahl 8 deshalb ein hoher Verlust heraus, der nur an den Musterdaten liegt.

### Kennzahl 16: Anteil offener Beträge

| Ausbildung | Berechnet in € | Noch offen in € | Offen in % |
|---|---|---|---|
| abgeschlossen | 689.743,19 | 35.852,49 | 5,2 |
| läuft noch | 96.230,04 | 25.202,21 | 26,2 |
| abgebrochen | 60.967,64 | 7.884,81 | 12,9 |
| **gesamt** | **846.940,87** | **68.939,51** | **8,1** |

**Einordnung:** Bei laufenden Ausbildungen ist ein offener Betrag normal, weil wir monatlich abrechnen. Wichtig sind die beiden anderen Zeilen: Diese Schüler kommen nicht mehr in die Fahrschule.

### Kennzahl 17: Abstand zum Bundesschnitt

Unsere Durchfallquote minus die Quote des KBA, in Prozentpunkten. Zahlen und Abfrage stehen in [Schritt 7](07_abfragen.md), Abfrage 5. Diese Kennzahl bringt unsere zweite Datenquelle ins Dashboard. Weil das Skript die KBA-Werte als Vorgabe nutzt, prüft sie bei uns vor allem das Skript.

## 8.3 Annahmen für die Kennzahlen 7 bis 9

Zu Kosten und Materialien steht nichts in der Datenbank. Claude hat Werte aus veröffentlichten Quellen herausgesucht, am 31.12.2026 haben wir sie als Annahmen übernommen. Sie stehen nur in den Abfragen, die Datenbank ist unverändert. Wer einen Wert ändern will, ändert ihn dort in der Zeile `VALUES` am Anfang der Abfrage.

### Kosten je Fahrlehrer

| Annahme | Wert | Quelle |
|---|---|---|
| Bruttolohn je Einheit (45 Minuten) | 21,60 € | MOVING 2025 [1], Seite 2: Durchschnitt für Deutschland, Stand Januar 2025 |
| Aufschlag des Arbeitgebers | 44,55 % | DVPI 2024 [2], Seite 14: Aus 20,00 € Lohn werden 28,91 € Kosten, mit Sozialabgaben und Rücklage für Urlaub |
| **Kosten je Einheit** | **31,22 €** | 21,60 € × 1,4455 |
| Zuschlag Prüfungsfahrt | 25 % | unsere eigene Annahme, schon beschlossen |
| Theorieunterricht | 2 Einheiten je Doppelstunde zum selben Satz | Annahme ohne Quelle |

**Vorsicht bei Thüringen:** Laut DVPI liegen die Löhne in den neuen Bundesländern deutlich unter dem Durchschnitt. Einen belegten Wert je Fahrstunde für Thüringen haben wir nicht gefunden. 21,60 € ist für Suhl also eher zu hoch.

### Kosten je Fahrzeug

| Fahrzeugart | Fest je Monat | Je Kilometer | Quelle |
|---|---|---|---|
| Pkw | 580 € | 0,25 € | aus der ADAC-Tabelle [3] berechnet, siehe unten |
| Motorrad | 150 € | 0,15 € | **Schätzung ohne Quelle** |
| Leichtkraftrad, Kleinkraftrad | 60 € | 0,15 € | **Schätzung ohne Quelle** |
| Anhänger | 30 € | 0,02 € | **Schätzung ohne Quelle** |

- **Kilometer:** 25 km je Einheit. Das ist der Durchschnitt für Pkw-Fahrstunden laut MOVING 2018 [4], Seite 44. Für Zweiräder und Prüfungsfahrten übernehmen wir den Wert ohne eigene Quelle.
- **Pkw:** Der ADAC nennt die Kosten je Kilometer bei 10.000, 15.000, 20.000 und 30.000 km im Jahr. Daraus lässt sich ausrechnen, welcher Teil fest ist und welcher von der Strecke abhängt. Wir haben vier Modelle genommen, die unseren Fahrzeugen ähnlich sind: Audi A3 Sportback, Audi A5 Limousine, Mercedes A 180 und Audi Q4 e-tron. Der Schnitt liegt bei 584 € im Monat und 0,248 € je Kilometer, gerundet 580 € und 0,25 €.
- **Grenze:** Der ADAC rechnet mit privaten Autos über fünf Jahre. Höherer Verschleiß, Doppelpedale (1.000 bis 2.000 € laut DVPI) und teurere Versicherung einer Fahrschule fehlen.

### Umsatzsteuer

Wir nehmen an, dass unsere Preisliste 19 % Umsatzsteuer enthält.

### Materialien

Wir zählen den Verbrauch je Schüler und nicht den Bestand der Fahrschule. Dass jede Ausbildung genau einen App-Zugang bekommt, ist unsere Annahme. Die Anträge für begleitetes Fahren folgen aus dem Feld `begleitetes_fahren`. Unterschriftenfelder zählen wir nicht, weil ihr Bestand nirgends steht.

### Quellen

1. MOVING: [Analyse der Einflussfaktoren auf Führerscheinkosten](https://www.moving-roadsafety.com/wp-content/uploads/2025/09/Final_MOVING-Analyse-der-Einflussfaktoren_BMV-Auftaktsitzung-21.07.2025.pdf), 18.07.2025
2. DVPI: [Führerscheinkosten: Ist er wirklich zu teuer?](https://dvpi.de/assets/pdf/2024_fuehrerscheinkosten.pdf), 2024
3. ADAC: [E-Fahrzeuge, Plug-in-Hybride und Verbrenner Kostenvergleich](https://assets.adac.de/Autodatenbank/Autokosten/E-AutosVergleich_35.pdf), Stand Oktober 2026
4. MOVING: [Branchenreport Fahrschule 2018](https://www.moving-roadsafety.com/wp-content/uploads/2021/03/Moving-Branchenreport-2018-einseitig_WEB.pdf)

## 8.4 Welche Kennzahlen ins Dashboard gehören (Vorschlag)

Siebzehn Kennzahlen sind für ein Dashboard zu viele. Gut ist eine Kennzahl für uns, wenn sie bei der Leitfrage hilft, wenn genug Daten dahinterstehen und wenn die Fahrschule danach etwas anders machen kann. Der Vorschlag kommt von Claude, das Team entscheidet.

| Rang | Kennzahl | Warum |
|---|---|---|
| **Kern** | 14 · Einheiten bis zum Bestehen | beantwortet die Leitfrage direkt |
| **Kern** | 4 · Durchfallquote je Fahrlehrer | zeigt neben Kennzahl 14, ob wenige Stunden gut sind oder nur zu früh geprüft wurde |
| **Kern** | 1 und 3 mit 17 · Durchfallquoten mit Bundesschnitt | ordnet unsere Zahlen ein und nutzt die zweite Datenquelle |
| **Kern** | 5 · Durchlaufzeit | für Schüler und Planung wichtig, leicht zu verstehen |
| **Kern** | 10 · Umsatz | zeigt, wie es dem Betrieb geht |
| **Kern** | 13 · Absagequote | die Fahrschule kann direkt handeln, zum Beispiel mit einer Stornoregel |
| Ergänzung | 2 · Neuanmeldungen | erklärt den Umsatz der nächsten Monate |
| Ergänzung | 11 · Führerscheinkosten | gut für die Beratung, aber nur je Klasse |
| Ergänzung | 12 · Abbruchquote | wichtig, aber nur 20 Fälle und kein Grund gespeichert |
| Ergänzung | 15 · Einheiten je Woche | nötig, um Umsatz und Kosten je Fahrlehrer fair zu vergleichen |
| Ergänzung | 16 · Offene Beträge | die Fahrschule kann direkt mahnen |
| Schwach | 6 · Umsatzanteil je Fahrlehrer | zeigt fast nur, wer viel fährt; der Rest nach Kosten (8) sagt mehr |
| Ergänzung | 7 und 8 · Kosten | zeigen, was ein schlecht genutztes Fahrzeug kostet und was ein Fahrlehrer einbringt; beruhen aber auf Annahmen (8.3) |
| Schwach | 9 · Materialien | folgt direkt aus den Neuanmeldungen, hilft bei der Leitfrage nicht |

**Die Geschichte dahinter:** Ziegert braucht wenige Einheiten bis zum Bestehen (37,1) und wirkt damit gut. Die Durchfallquote von 62,5 % zeigt die andere Seite. Rogge braucht mit 36,9 fast gleich wenige Einheiten, dort fallen aber nur 18,8 % durch. Erst beide Kennzahlen zusammen beantworten die Leitfrage. Hinter beiden Fahrlehrern stehen je 16 Erstversuche, also eher viele für unsere Daten.

## 8.5 Wie wir gerechnet und geprüft haben

Alle Abfragen liefen auf einer lokalen Kopie mit denselben Musterdaten wie in Supabase. Danach haben wir die Zahlen mit einem JavaScript-Programm nachgerechnet, das nur die Rohzeilen liest:

| Kennzahl | Was nachgerechnet wurde | Ergebnis |
|---|---|---|
| 1 und 3 | Prüfungen und Durchfallquote, alle Quartale | gleich |
| 2 | Neuanmeldungen, alle Quartale | gleich |
| 4 | Erstversuche und Durchgefallene, alle 12 Fahrlehrer | gleich |
| 5 | Schnitt und Median für alle Ausbildungen und für beide Pkw-Gruppen | gleich |
| 6 | Umsatz und Anteil, alle 12 Fahrlehrer | gleich |
| 7 | Einheiten, Kosten und Kosten je Einheit, alle 19 Fahrzeuge und Summe | gleich |
| 8 | Einheiten, Kosten, Umsatz und Rest, alle 12 Fahrlehrer und Summe | gleich |
| 9 | App-Zugänge, Ausbildungen mit Theorie und Anträge BF17, alle Quartale und gesamt | gleich |
| 10 | Umsatz, alle Quartale und gesamt | gleich |
| 11 | Schnitt und Median, alle Klassen | gleich (auf 1 Cent) |
| 12 | Ausbildungen und Quote, alle Halbjahre | gleich |
| 13 | Fahrstunden und Quoten, alle Quartale | gleich |
| 14 und 17 | schon in Schritt 7 nachgerechnet (Abfragen 3 und 5) | gleich |
| 15 | Einheiten gesamt und je Woche, alle 12 Fahrlehrer | gleich |
| 16 | berechnete und offene Beträge, alle Gruppen | gleich |

Für den Umsatz gibt es noch eine dritte Probe: Alle Forderungen aus `v_kontostand` minus die Prüfgebühren ergeben ebenfalls 801.550,00 €.

**Weiter:** [Aufbereitung für die Dashboards](../bi/)
