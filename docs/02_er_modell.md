# Schritt 2: Konzeptioneller Entwurf, das ER-Modell

> **Worum es geht:** Aus der Miniwelt ([Schritt 1](01_vorueberlegungen.md)) werden Entitäten, Beziehungen und Kardinalitäten. Wie daraus Tabellen werden, zeigen Schritt 3 und 4.

## 2.1 ER-Diagramm

Die Zahl an einem Linienende gibt an, mit wie vielen Datensätzen dieser Tabelle ein Datensatz der Gegenseite verbunden ist (1, 0..1, 1..n oder 0..n).

![ER-Diagramm der Fahrschule](er_diagramm.svg)

## 2.2 Kardinalitäten in (min,max)-Notation

Die (min,max)-Notation liest man andersherum als das Diagramm: Bei jeder Entität steht, wie oft sie selbst an der Beziehung teilnimmt.

| Entität A | (min,max) A | Beziehung | (min,max) B | Entität B |
|---|---|---|---|---|
| Ort | (0,n) | Wohnort von | (0,1) | Fahrschüler |
| Fahrschüler | (1,n) | absolviert | (1,1) | Ausbildung |
| Ausbildungsklasse | (0,n) | in Klasse | (1,1) | Ausbildung |
| Ausbildung | (0,1) | hat Stand | (1,1) | Ausbildungsstand |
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
| Fahrzeug (Begleitfahrzeug) | (0,n) | fährt hinterher in | (0,1) | Fahrstunde |
| Stundenart | (0,n) | ist Art von | (1,1) | Fahrstunde |
| Ausbildung | (0,n) | hat Versuch | (1,1) | Prüfung |
| Fahrlehrer | (0,n) | begleitet | (0,1) | Prüfung |
| Fahrzeug | (0,n) | genutzt in | (0,1) | Prüfung |
| Fahrzeug (Anhänger) | (0,n) | gezogen in | (0,1) | Prüfung |
| Fahrzeug (Begleitfahrzeug) | (0,n) | fährt hinterher in | (0,1) | Prüfung |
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
- Den gespeicherten Ausbildungsstand gibt es höchstens einmal je Ausbildung. Eine Ausbildung, die erst in der Zukunft beginnt, hat noch keinen.
- Bei der Theorieprüfung ist kein Fahrlehrer dabei, bei der Praxisprüfung genau einer. Deshalb hat ein Prüfungsversuch keinen oder einen begleitenden Fahrlehrer.
- Ein Fahrlehrer ohne Lehrberechtigung wäre kein Fahrlehrer, er braucht also mindestens eine (A, B oder beide). Für eine Lehrberechtigung kann es dagegen auch gar keinen Fahrlehrer geben.
- Ein Fahrzeug, das für keine Klasse zugelassen ist, bräuchte die Fahrschule nicht, es hat also mindestens eine. Ein Anhänger steht in FAHRZEUG wie jedes andere Fahrzeug, deshalb gibt es zwischen FAHRZEUG und FAHRSTUNDE drei Beziehungen: das gefahrene Fahrzeug (immer genau eins), den Anhänger (keiner oder einer) und das Begleitfahrzeug des Fahrlehrers (keins oder eins). Bei PRUEFUNG ist es genauso.
- Zu einer Ausbildung gibt es null bis viele Zahlungen. Wer noch nichts bezahlt hat, hat eben noch keine.
- Nachweise hängen am Schüler, nicht an der Ausbildung, weil sie für alle seine Ausbildungen gelten. Ein Schüler kann null Nachweise haben (gerade angemeldet, oder nur BE) oder mehrere, etwa einen zweiten Sehtest, wenn der erste abgelaufen ist.
- Begleitpersonen hängen an der Ausbildung, weil sie für genau dieses begleitete Fahren eingetragen werden. Fährt ein Elternteil zwei Geschwister, steht er deshalb zweimal in der Tabelle. Diese kleine Redundanz nehmen wir in Kauf, statt eine weitere n:m-Tabelle anzulegen.

## 2.3 Entwurfsentscheidungen

### Ausbildungsklasse und Fahrerlaubnisklasse

Wir trennen bewusst zwischen Ausbildungsklasse und Fahrerlaubnisklasse. Die Ausbildungsklasse ist der Weg (zum Beispiel A-Aufstieg oder A80), die Fahrerlaubnisklasse das Ergebnis (A). Drei Ausbildungswege führen zu A, drei zu B. Nur so lässt sich sagen, dass ein Aufstieg zu A2 dieselbe Fahrerlaubnis voraussetzt, die eine A2-Ausbildung erteilt. Seit wann ein Schüler eine Fahrerlaubnis hat, speichern wir nur, wenn er sie mitbringt (VORBESITZ). Hat er sie bei uns gemacht, ergibt sich das Datum aus der bestandenen Praxisprüfung (Funktion `fahrerlaubnis_seit`).

### Fahrlehrer und Klasse über die Lehrberechtigung

Fahrlehrer und Ausbildungsklassen sind nur noch indirekt über die Lehrberechtigung verbunden: Jede Klasse verlangt genau eine Lehrberechtigung (Fremdschlüssel in AUSBILDUNGSKLASSE). Ob ein Fahrlehrer eine Klasse ausbilden darf, ergibt sich aus beiden Tabellen zusammen.

## 2.4 Ausbildungsstand: speichern oder ableiten?

Die Aufgabe fragt:

> Der Ausbildungsstand je Schüler muss zu jedem Zeitpunkt ablesbar sein. Speichern oder ableiten –
> und was passiert, wenn ein Schüler die Prüfung wiederholt?

### Wir speichern den heutigen Stand und berechnen jeden anderen

Den aktuellen Ausbildungsstand speichern wir in einer eigenen Tabelle AUSBILDUNGSSTAND, eine Zeile je Ausbildung. Dort steht zum Beispiel, wie viele Einheiten der Schüler gefahren ist, wie viele Pflichtstunden und Pflichtthemen noch fehlen, ob Theorie und Praxis bestanden sind, in welcher Phase er ist und was als Nächstes ansteht. Wer wissen will, wie weit ein Schüler gerade ist, liest einfach diese Zeile.

Ein gespeicherter Stand kennt aber immer nur einen Zeitpunkt. „Zu jedem Zeitpunkt" heißt auch rückwirkend: Wie weit Schüler 17 am 30.06.2026 war, wüsste man nach der nächsten Änderung nicht mehr. Deshalb bleiben die Fahrstunden, Prüfungen und Anwesenheiten mit ihren Zeitstempeln die eigentliche Quelle. Für jeden anderen Stichtag rechnet die Datenbank den Stand daraus aus, indem sie alles zählt, was vor dem Stichtag lag.

Der gespeicherte Stand ist damit redundant. Einen gespeicherten Zähler müsste man bei jeder neuen, gelöschten oder abgesagten Fahrstunde anpassen. Vergisst man das ein einziges Mal, widersprechen sich Zähler und Fahrstunden. Genau solche Änderungsanomalien soll die 3NF verhindern. Wir lösen das so: Niemand schreibt von Hand in AUSBILDUNGSSTAND. Nach jeder Änderung an Ausbildungen, Fahrstunden, Prüfungen, Anwesenheit oder Nachweisen rechnen Trigger den Stand neu aus. Bei unseren rund 7.000 Fahrstunden dauert das weniger als 30 Millisekunden.

Eine Grenze hat der gespeicherte Stand trotzdem: Manches ändert sich allein durch die Zeit, etwa wenn ein Sehtest abläuft. Deshalb steht in jeder Zeile, wann sie berechnet wurde (`aktualisiert_am`). Ein Aufruf von `ausbildungsstand_aktualisieren()` bringt den Stand auch ohne Änderung auf heute, zum Beispiel einmal pro Nacht.

Beginn und Abbruch einer Ausbildung (`beginn_am`, `abbruch_am`) lassen sich nicht ausrechnen und stehen deshalb ohnehin in AUSBILDUNG. Einen Abbruch sieht man den Fahrstunden nicht an. Wenn ein Schüler wochenlang nicht fährt, ist er vielleicht einfach im Urlaub.

Beim Geld bleiben wir beim Ausrechnen. Was eine Ausbildung bisher gekostet hat, speichern wir nicht. Die Sicht `v_kontostand` rechnet es aus den Leistungen und dem am Tag der Leistung gültigen Preis aus und zieht die Zahlungen ab. So bleibt auch eine Preiserhöhung richtig berücksichtigt: Eine Fahrstunde aus 2025 kostet weiter den alten Preis.

### Was passiert bei einer Wiederholung?

Jeder Prüfungsversuch bekommt eine eigene Zeile in PRUEFUNG. Überschrieben wird nichts, auch ein nicht bestandener Versuch bleibt also erhalten. Eine Versuchsnummer speichern wir nicht. Sie ergibt sich aus der zeitlichen Reihenfolge:

`ROW_NUMBER() OVER (PARTITION BY ausbildung_id, art ORDER BY datum, uhrzeit)`

Diese Nummer braucht BINT später für die Bestehensquote im ersten Versuch.

Drei Regeln für Wiederholungen sichert die Datenbank über Constraints und Trigger ab:

- Nach einem bestandenen Versuch gibt es keinen weiteren Versuch derselben Art.
- Die Praxisprüfung ist erst möglich, wenn die Theorie bestanden ist.
- Zwischen zwei Versuchen liegen mindestens 14 Tage (Wiederholungsfrist).

Eine vierte Annahme ist keine Datenbankregel, sie gilt nur für unsere Musterdaten: Zwischen zwei Praxisversuchen nimmt der Schüler in der Regel weitere Fahrstunden. Die zählen ganz normal zur Ausbildung. Wer durchfällt, braucht also mehr Stunden bis zur bestandenen Prüfung und das soll man in den Auswertungen später auch sehen.

Wie die Datenbank den Stand berechnet und speichert, steht in Schritt 5, Abschnitt 5.2.

**Weiter:** [Schritt 3: Normalisierung](03_normalisierung.md)
