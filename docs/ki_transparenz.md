# Transparenz im Umgang mit KI

Pflichtteil in DABA und BINT. Die Gliederung folgt den 7 Punkten aus dem Moodle-Kurs.

> **Wichtig:** Die Abschnitte 1–3 sind ein **Protokoll**, das Claude während der Arbeit mitgeschrieben hat.
> Die Abschnitte 4–7 müssen **wir selbst** schreiben. Sie fragen nach unserem eigenen Urteil, das kann die
> KI nicht für uns liefern. Alles mit ✍️ ist noch auszufüllen.

---

## 1 · Werkzeuge: welche KI wofür

| Werkzeug | Wofür | Zeitraum |
|---|---|---|
| Claude Code (Anthropic, Modell Claude Opus) in der Claude-Desktop-App und in PyCharm | Aufgabenstellungen im Moodle gelesen und zusammengefasst; Miniwelt, ER-Modell, Normalisierung und SQL-Skript entworfen; Skript in Supabase ausgeführt und getestet | ab 14.12.2026 |
| PGlite (PostgreSQL im Arbeitsspeicher, keine KI) | lokaler Test des SQL-Skripts, bevor es nach Supabase ging | 14.12.2026 |
| ✍️ weitere Werkzeuge (z. B. ChatGPT, Copilot, Colab-KI) | | |

## 2 · Die wichtigsten Prompts und was dabei herauskam

| # | Prompt (sinngemäß, von uns) | Ergebnis |
|---|---|---|
| 1 | „Ich muss DABA und BINT in den Uni-Projekten machen, schau dir alles Nötige im Chrome-Tab an" | Zusammenfassung beider Aufgabenstellungen, Themenwahl (Fahrschule in beiden Fächern), Abgabe-Anforderungen, Vorgaben zu Musterdaten und KI |
| 2 | „Ja, loslegen" (Miniwelt und ER-Modell) | `docs/01_miniwelt_er_modell.md`: Miniwelt, 10 Tabellen, Kardinalitäten, Entscheidung „Ausbildungsstand ableiten statt speichern", Geschäftsregeln |
| 3 | „Übertrage alle deine Arbeit in Supabase und in das GitHub-Repo" | `docs/02_normalisierung.md`, `sql/01_schema.sql`, ORT-Tabelle ergänzt, Skript lokal getestet und in Supabase angelegt |
| 4 | „Schau dir die Arbeit bis jetzt nochmal an, damit ich alles klar und übersichtlich durchgehen kann" | README als Übersicht, Regeltabelle mit Teststand, veraltete SQL-Skizze ersetzt, dieses Protokoll |
| ✍️ | | |

## 3 · Wo die KI falsch lag, und die Korrektur

| # | Fehler | Wie bemerkt | Korrektur |
|---|---|---|---|
| 1 | Im ersten Entwurf stand, ein partieller Unique-Index `UNIQUE (ausbildung_id, art) WHERE bestanden` verhindere jede weitere Prüfung nach dem Bestehen. Er verhindert aber nur einen **zweiten bestandenen** Versuch. Ein nicht bestandener Versuch danach wäre durchgegangen. | Claude beim Nachlesen der eigenen Regel | Zusätzlicher Trigger `pruefung_pruefen` (R3, Teil 2), getestet |
| 2 | In der Funktion `ausbildungsstand` lieferte `SUM()` über `bigint` den Typ `numeric`. Die Funktion verspricht aber `bigint`, deshalb wäre sie beim Anlegen mit einem Fehler abgebrochen. | Claude vor dem ersten Test | Explizite Umwandlung `::bigint` |
| 3 | Der Supabase-Zugang der KI zeigte auf ein **anderes, privates Projekt** (keine Uni-Datenbank). Hätte die KI dort das Skript ausgeführt, wären die Tabellen am falschen Ort gelandet. | Claude anhand der Tabellenliste | Stattdessen nur die PyCharm-Verbindung zur Uni-Datenbank benutzt; in `CLAUDE.md` festgehalten |
| 4 | Die erste SQL-Skizze für den Ausbildungsstand in `01_miniwelt_er_modell.md` war ungetestet und doppelte sich später mit der echten Funktion. | Claude bei der Durchsicht | Skizze durch Verweis auf die getestete Funktion ersetzt |
| ✍️ | **Fehler, die wir selbst gefunden haben** (z. B. beim Prüfen der Pflicht-Sonderfahrten, der Kardinalitäten oder der Musterdaten) | | |

Hinweis: Fehler 1–4 hat die KI selbst gefunden. Für die Abgabe zählen vor allem Fehler, die **wir** entdeckt
haben. Deshalb die Zeile ✍️.

---

## 4 · Eigenanteil: was wir bewusst ohne KI gemacht haben, und warum ✍️

-
-

## 5 · Gegenprobe ✍️

Eine zentrale Zahl auf einem zweiten Weg nachrechnen oder eine zentrale Aussage an der Quelle prüfen.

Vorschläge:
- **Pflicht-Sonderfahrten** (B, A2, A: 5/4/3 · BE: 3/1/1) in der Fahrschüler-Ausbildungsordnung nachschlagen
  und mit `fahrschule.pflichtstunden` vergleichen.
- Nach dem Laden der Musterdaten: die Bestehensquote im ersten Versuch für **einen** Fahrlehrer einmal per Hand
  bzw. in Excel nachzählen und mit dem SQL-Ergebnis vergleichen.

Unser Ergebnis:
-

## 6 · Verstehen ✍️

Jede Zeile Code und jedes Ergebnis in einem Satz erklären können. Vor der Abgabe gehen wir
`sql/01_schema.sql` gemeinsam durch, besonders diese Stellen:
- [ ] Exclusion-Constraint mit `tsrange` und `btree_gist` (R6)
- [ ] Trigger-Funktionen `fahrstunde_pruefen` und `pruefung_pruefen`
- [ ] Funktion `ausbildungsstand` (CTEs, `BOOL_OR`, `FILTER`, `GREATEST`)
- [ ] Sicht `v_pruefung_versuch` (`ROW_NUMBER() OVER (PARTITION BY …)`)

## 7 · Ausblick: wie KI diese Tätigkeit verändert, und welche Fähigkeiten wir ausbauen ✍️

-
