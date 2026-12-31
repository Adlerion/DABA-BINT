# Schritt 6: Daten beschaffen, prüfen und abgleichen

> **Worum es geht:** Die Datenbank aus [Schritt 5](05_physisches_modell.md) braucht Daten. Wir verwenden zwei Quellen: selbst erzeugte Musterdaten für den Betrieb der Fahrschule und die amtliche Prüfstatistik des Kraftfahrt-Bundesamts (KBA) als echte Vergleichsquelle. Beide prüfen wir, bevor sie in die Datenbank kommen.

## 6.1 Zwei Quellen

| Quelle | Was sie liefert | Wie wir sie beschafft haben | Wo sie liegt |
|---|---|---|---|
| Musterdaten | Schüler, Ausbildungen, Fahrstunden, Prüfungen, Zahlungen einer erfundenen Fahrschule über zwei Jahre | Selbst erzeugt mit einem Python-Skript (Faker, Simulation, feste Zufallszahl) | Schema `fahrschule`, Skript und Beschreibung in [musterdaten/](../musterdaten/README.md) |
| KBA-Statistik FE 7 | Durchgeführte und nicht bestandene Fahrerlaubnisprüfungen in Deutschland 2024 und 2025, nach Klasse, Erst- und Wiederholungsprüfung und Bundesland | Selbst erschlossen: Excel-Dateien von kba.de geladen, ausgelesen, geprüft und aufbereitet | Schema `kba`, Skript und Rohdateien in [kba/](../kba/README.md) |

Die Musterdaten sind erfunden. Eine Fahrschule gibt ihre echten Schülerdaten nicht heraus und für ein Uni-Projekt dürften wir sie auch nicht verwenden. Die KBA-Statistik ist dagegen echt und öffentlich (Datenlizenz Deutschland – Namensnennung – Version 2.0). Sie beschreibt nicht unsere Fahrschule, sondern alle Prüfungen in Deutschland. Genau dafür brauchen wir sie: als Maßstab, an dem wir unsere Musterdaten messen.

## 6.2 Musterdaten

Wie die Musterdaten entstehen, welche Muster und welche Fehler absichtlich eingebaut sind und wie sie geladen werden, steht in [musterdaten/README.md](../musterdaten/README.md). Das Skript prüft vor dem Laden alle Regeln R1 bis R21, die Datenbank prüft sie beim Laden noch einmal.

## 6.3 KBA-Prüfstatistik

### Was in den Dateien steht

Das KBA veröffentlicht die Statistik FE 7 einmal im Jahr als Excel-Datei mit neun Tabellenblättern. Wir verwenden zwei davon:

| Blatt | Inhalt | Was wir übernehmen |
|---|---|---|
| FE 7.3 | Deutschland nach Fahrerlaubnisklasse, Erst- und Wiederholungsprüfung, Theorie und Praxis | Erst- und Wiederholungsprüfungen je Klasse und Prüfungsart |
| FE 7.5 | Nach Fahrerlaubnisklasse und Bundesland, Theorie und Praxis | Alle Bundesländer, ohne Unterteilung nach Versuch |

Eine Prüfung ist dabei kein Schüler: Wer zweimal antritt, zählt zweimal. Das KBA führt das begleitete Fahren ab 17 als eigene Klasse (BF17, BEF17) und nicht unter B. Die Tabelle `kba.klasse` ordnet die KBA-Klassen unseren Fahrerlaubnisklassen zu.

### Was beim Einlesen auffiel

Die beiden Jahrgänge sind unterschiedlich aufgebaut. 2025 stehen die Zahlen als Zahl in der Zelle und daneben eine eigene Spalte für Sonderzeichen. 2024 steht alles als Text mit Tausenderpunkt („48.765“) und die Sonderzeichen stehen direkt in der Zelle. Auch die Kopfzeilen stehen an anderen Stellen. Das Skript sucht deshalb nach den Überschriften und nicht nach festen Zeilen- oder Spaltennummern.

Die Sonderzeichen behandeln wir so: `-` (nichts vorhanden) wird 0. `X` heißt, dass es diese Prüfung nicht gibt, zum Beispiel keine Theorieprüfung bei BE. Daraus entsteht keine Zeile. In beiden Dateien kamen 552-mal `X` und 143-mal `-` vor. Unbekannte Werte (`.`) oder unsichere (`/`) gab es nicht.

Die Summenzeilen („Zusammen“, „Insgesamt“, die Spalte „Deutschland“ in FE 7.5) speichern wir nicht. Sie lassen sich ausrechnen und wären sonst redundant. Übrig bleiben 1.080 Zeilen: 120 für Deutschland und 960 für die Bundesländer.

### Wie wir die Daten geprüft haben

Bevor das Skript etwas schreibt, rechnet es die Daten gegen sich selbst nach. Bei jeder Prüfung muss die Zahl der Abweichungen 0 sein, sonst bricht es ab.

| Prüfung | Abweichungen |
|---|---|
| Erstprüfungen plus Wiederholungsprüfungen ergeben die Zeile „Zusammen“ (FE 7.3) | 0 |
| Die Summe aller Klassen ergibt die Zeile „Insgesamt“ (FE 7.3) | 0 |
| Die Summe der Bundesländer ergibt die Spalte „Deutschland“ (FE 7.5) | 0 |
| „Deutschland“ in FE 7.5 ist gleich „Zusammen“ in FE 7.3 | 0 |
| Die Vorjahreswerte 2024 in der Datei 2025 sind gleich den Werten in der Datei 2024 | 0 |
| Nirgends sind mehr Prüfungen nicht bestanden als durchgeführt | 0 |

Als Gegenprobe auf einem zweiten Weg haben wir die geladenen Zahlen in der Datenbank aufsummiert und mit der Übersicht auf kba.de verglichen. Dort stehen für 2025 2.042.050 theoretische Prüfungen (davon 828.324 nicht bestanden) und 1.886.133 praktische (davon 577.858 nicht bestanden). Die Summen in `kba.pruefung` treffen alle vier Zahlen genau.

Zusätzlich prüft die Datenbank selbst: Der Primärschlüssel verhindert doppelte Zeilen, ein CHECK verhindert mehr nicht bestandene als durchgeführte Prüfungen und ein zweiter, dass für ein Bundesland eine Unterteilung nach Versuch steht.

## 6.4 Abgleich: Wie realistisch sind unsere Musterdaten?

Die Sicht `kba.v_vergleich` stellt unsere Durchfallquoten neben die für ganz Deutschland, je Jahr, Klasse, Prüfungsart und Versuch. Für 2025 sieht das so aus (Auszug, Durchfallquote in Prozent):

| Klasse | Prüfung | Versuch | Unsere Prüfungen | Unsere Quote | Deutschland | Differenz |
|---|---|---|---|---|---|---|
| B | Theorie | Erstprüfung | 59 | 33,9 | 40,9 | −7,0 |
| B | Theorie | Wiederholungsprüfung | 51 | 66,7 | 58,4 | +8,2 |
| B | Praxis | Erstprüfung | 55 | 45,5 | 39,2 | +6,3 |
| BF17 | Theorie | Erstprüfung | 25 | 32,0 | 28,4 | +3,6 |
| BF17 | Praxis | Erstprüfung | 19 | 42,1 | 23,5 | +18,6 |
| A2 | Praxis | alle | 9 | 0,0 | 7,4 | −7,4 |
| A | Praxis | alle | 11 | 9,1 | 7,9 | +1,2 |
| BE | Praxis | alle | 11 | 9,1 | 12,2 | −3,1 |

**Was wir im ersten Lauf gefunden haben:** Der Abgleich hat zwei Fehler im Musterdaten-Skript aufgedeckt.

1. **Bei Motorrad und Anhänger fielen viel zu viele durch.** In der Praxisprüfung waren es 31,3 % bei A und 40,0 % bei BE. In Deutschland sind es 7,9 % und 12,2 %. Das Skript nahm für alle Klassen dieselbe Bestehensquote an.
2. **Wiederholer fielen nicht häufiger durch als andere.** In der B-Theorie waren es bei uns 35,1 %, laut KBA sind es 58,4 %. Im Skript war jeder Versuch gleich schwer.

Am 31.12.2026 haben wir das Skript umgebaut. Die Chance zu bestehen kommt jetzt je Klasse und Versuch aus der KBA-Statistik, danach haben wir die Daten neu geladen (siehe [Schritt 1](01_vorueberlegungen.md), Abschnitt 1.5, Punkt 5). Die Tabelle oben zeigt den neuen Stand: Motorrad und Anhänger liegen nah am Bundesschnitt und Wiederholer fallen in der B-Theorie deutlich häufiger durch.

**Was das für den Vergleich heißt:** Die KBA-Werte stecken jetzt in den Musterdaten. Eine kleine Abweichung zeigt also nur, dass das Skript richtig arbeitet. Sie ist kein Beleg dafür, dass unsere Fahrschule realistisch ist.

Größere Abweichungen entstehen vor allem durch Zufall, weil die Gruppen klein sind. In BF17 fielen 8 von 19 Schülern beim ersten Praxisversuch durch. Jeder einzelne Durchfaller verschiebt diese Quote um 5 Prozentpunkte.

```sql
-- Unsere Durchfallquoten neben denen für Deutschland
SELECT * FROM kba.v_vergleich WHERE jahr = 2025 ORDER BY kba_klasse, art, versuch;

-- Durchfallquoten der Bundesländer, zum Beispiel Klasse B
SELECT * FROM kba.v_bundeslaender WHERE jahr = 2025 AND kba_klasse = 'B' ORDER BY durchfallquote DESC;
```

## 6.5 Datenqualität der Musterdaten

Das Musterdaten-Skript baut absichtlich Fehler ein, wie sie in echten Anmeldedaten vorkommen. Wir haben sie gesucht, ohne in das Protokoll des Skripts zu schauen. Die Prüfregeln und die Bereinigung stehen in [`sql/03_datenqualitaet.sql`](../sql/03_datenqualitaet.sql).

### So gehen wir vor

Die Rohdaten im Schema `fahrschule` ändern wir nicht. Bereinigt wird mit Sichten im eigenen Schema `bereinigt`. Das hat drei Vorteile:

- Vorher und nachher lassen sich jederzeit vergleichen. Beides steht in der Datenbank.
- Neu laden müssen wir nichts. Die Regeln R1 bis R21 gelten weiter für die Rohdaten.
- Das Sternschema für BINT liest die Schüler aus `bereinigt` und nicht aus `fahrschule`.

Bereinigt werden die Schüler, ihre Ausbildungen, Nachweise und mitgebrachten Fahrerlaubnisse. Fahrstunden, Prüfungen und Zahlungen hängen an der Ausbildung. Sie brauchen keine eigene Bereinigung.

### Befunde vorher und nachher

Stand: Musterdaten mit Seed 2026, 253 Schüler, geladen am 31.12.2026.

| # | Prüfung | Regel | vorher | nachher | Behandlung |
|---|---|---|---|---|---|
| 1 | Dubletten | gleicher Vorname, Nachname und Geburtsdatum | 3 | 0 | zusammengeführt, der älteste Datensatz bleibt |
| 2 | Telefon fehlt | Feld leer | 9 | 9 | nicht reparierbar, markiert |
| 3 | Telefon uneinheitlich | nicht im Format `0170 1234567` | 26 | 0 | `+49` durch `0` ersetzt |
| 4 | E-Mail fehlt | Feld leer | 6 | 6 | nicht reparierbar, markiert |
| 5 | E-Mail ohne @ | kein @ in der Adresse | 3 | 0 | @ vor der bekannten Domain eingefügt |
| 6 | E-Mail mit Akzent | é, á usw. vor dem @ | 0 | 0 | durch einfachen Buchstaben ersetzt |
| 7 | Alter auffällig | 65 oder älter bei der Anmeldung | 2 | 2 | möglich, aber selten: bleibt, ist markiert |
| 8 | Vorbesitz doppelt | mitgebrachte Fahrerlaubnis wurde bei uns erworben | 1 | 0 | Zeile entfällt |
| 9 | PLZ passt nicht zum Ort | Bundesland laut PLZ ungleich Bundesland laut Ort | 0 von 16 Orten | 0 | im ersten Lauf 14 von 16, im Skript behoben, siehe unten |

Zu den einzelnen Befunden:

- **Dubletten.** Drei Schüler haben sich für eine Folgeausbildung neu angemeldet: zweimal B und danach A2, einmal B und danach BE. Dabei entstand jeweils ein zweiter Datensatz mit denselben Daten. In den Rohdaten hat nur ein Schüler mehr als eine Ausbildung, bereinigt sind es vier. Ohne Bereinigung sähe es also so aus, als käme fast nie jemand für eine zweite Klasse wieder.
- **E-Mail ohne @.** Der Fehler lässt sich sicher reparieren, weil die Domain bekannt ist. Aus `cosima.karge44gmx.de` wird `cosima.karge44@gmx.de`. Welche Domains es gibt, lesen wir aus den gültigen Adressen ab.
- **E-Mail mit Akzent.** Im aktuellen Lauf kommt der Fehler nicht vor. Im ersten Lauf gab es ihn zweimal, zum Beispiel `rené.plath84@gmail.com`. Absichtlich eingebaut war er nicht: Das Skript ersetzt ä, ö, ü und ß, aber nicht é. Die Regel bleibt deshalb bestehen.
- **Vorbesitz doppelt.** Auch das ist eine Folge der Dubletten. Für BE braucht man B. Der zweite Datensatz hatte B deshalb als mitgebrachte Fahrerlaubnis eingetragen, mit dem Datum der bestandenen Prüfung bei uns. Nach dem Zusammenführen ist diese Zeile überflüssig.
- **Fehlende Werte.** Eine fehlende Telefonnummer oder E-Mail-Adresse erfinden wir nicht. Die Felder bleiben leer und die Spalten `telefon_status` und `email_status` sagen, warum.

### Gefunden und behoben: PLZ und Ort passten nicht zusammen

Im ersten Lauf der Musterdaten hatten alle 16 Orte eine Postleitzahl, die mit 98 beginnt. Diese Leitregion liegt in Thüringen. Die Ortsnamen stammten aber aus ganz Deutschland: Cloppenburg liegt in Niedersachsen, Schwerin in Mecklenburg-Vorpommern und Rottweil in Baden-Württemberg. Bei 14 der 16 Orte stimmte nicht einmal das Bundesland. Betroffen waren 228 der damals 252 Schüler.

Die Ursache lag im Musterdaten-Skript. Es zog die Ortsnamen zufällig und zählte die PLZ von einem zufälligen Startwert aus hoch. Bereinigen ließ sich das in der Datenbank nicht sinnvoll. Wir hätten nicht gewusst, ob die PLZ oder der Ortsname stimmen soll.

Behoben haben wir den Fehler deshalb an der Quelle: Unsere Fahrschule liegt jetzt in Suhl und das Skript verwendet echte Paare aus PLZ und Ort (siehe [Schritt 1](01_vorueberlegungen.md), Abschnitt 1.5, Punkt 6). Alle 16 Paare haben wir mit openplzapi.org geprüft. Seit dem neuen Laden am 31.12.2026 meldet die Prüfregel 0 Abweichungen. Die Regel bleibt bestehen, falls der Fehler wiederkommt.

### Gegenprobe

Beim Bereinigen darf nichts verloren gehen. Die Sicht `bereinigt.v_gegenprobe` zählt deshalb vorher und nachher:

| Was | roh | bereinigt | erwartet |
|---|---|---|---|
| Schüler | 253 | 250 | 3 weniger (Dubletten) |
| Ausbildungen | 254 | 254 | gleich |
| Ausbildungen ohne Schüler | 0 | 0 | 0 |
| Nachweise | 447 | 447 | gleich |
| Schüler mit mehreren Ausbildungen | 1 | 4 | 3 mehr (Dubletten) |

Die Mengen passen außerdem zu den Bereichen, die das Skript in Teil 1 vorgibt (zum Beispiel 8 bis 15 fehlende Telefonnummern oder 2 bis 5 Dubletten).

```sql
SELECT * FROM bereinigt.v_datenqualitaet;   -- Befunde vorher und nachher
SELECT * FROM bereinigt.v_gegenprobe;       -- geht etwas verloren?
SELECT * FROM bereinigt.v_ort_pruefung;     -- PLZ gegen Ort
SELECT * FROM bereinigt.fahrschueler WHERE email_status <> 'unverändert' OR telefon_status <> 'unverändert';
```

**Weiter:** [Schritt 7: Abfragen](07_abfragen.md)
