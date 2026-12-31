# %% [markdown]
# # Musterdaten für die Fahrschule (DABA-Punkt 5)
#
# Dieses Skript erzeugt **alle** Daten für das Schema `fahrschule`: Orte, Fahrlehrer, Fahrzeuge, Schüler,
# Ausbildungen, Fahrstunden, Prüfungen und Zahlungen. Fest eingetragen sind nur die Annahmen (Teil 1) und die
# Referenzdaten, die schon in der Datenbank stehen (Klassen, Lehrberechtigungen, Stundenarten, Pflichtstunden, Preise). Namen, Adressen,
# Telefonnummern usw. erzeugt die Bibliothek **Faker** mit festem Startwert.
#
# Es läuft in **Google Colab** (*Laufzeit → Alle ausführen*) oder in PyCharm.
#
# | Teil | Inhalt |
# |---|---|
# | 1 | Annahmen: Mengen, Quoten, Muster, Auffälligkeiten, Unsauberkeiten, jeweils mit Begründung |
# | 2 | Stammdaten erzeugen: Orte, Fahrlehrer, Lehrberechtigungen, Fahrzeuge (Anhänger eigenständig) |
# | 3 | Kalender (verhindert Überschneidungen, R6 und R10) |
# | 4 | Schüler und Ausbildungen erzeugen |
# | 5 | Fahrstunden, Prüfungen und Zahlungen simulieren |
# | 6 | Unsauberkeiten einbauen |
# | 7 | Export als CSV und Bericht |
# | 8 | Prüfung: alle Regeln R1–R21 und Musternachweis |
# | 9 | Laden nach Supabase (optional) |
#
# ⚠️ **Die Annahmen in Teil 1 hat Claude vorgeschlagen.** Bewertet wird laut Kurs vor allem die Herleitung.
# Prüft deshalb jede Zahl. Was ihr anders seht, ändert ihr und begründet es in eigenen Worten.

# %%
# Nur in Colab nötig (in PyCharm einmal im Terminal: pip install faker==40.69.0)
# Die Version ist festgelegt, weil Faker bei gleichem Seed nur in derselben Version dieselben Namen liefert.
try:
    import faker  # noqa: F401
except ImportError:
    import subprocess, sys
    subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", "faker==40.69.0"])

# %%
import json
import math
from dataclasses import dataclass, field
from dateutil.relativedelta import relativedelta
from datetime import date, datetime, time, timedelta
from pathlib import Path

import numpy as np
import pandas as pd
from faker import Faker

SEED = 2026                      # fester Startwert: gleicher Seed -> exakt gleiche Daten
rng = np.random.default_rng(SEED)
Faker.seed(SEED)
fake = Faker("de_DE")

START = date(2024, 7, 1)         # Beginn des betrachteten Zeitraums (2 Jahre laut Thema)
ENDE = date(2026, 6, 30)         # Datenstand: danach gibt es keine Fahrstunden und Prüfungen
OUT = Path("musterdaten_csv")    # Zielordner der CSV-Dateien

# %% [markdown]
# ## Teil 1 · Annahmen
#
# Jede Zahl muss in der Dokumentation begründet werden. Die Kommentare sind Begründungsvorschläge.

# %%
# ---------------------------------------------------------------- Mengen
ANZAHL_SCHUELER = 250            # Richtwert aus der Themenbeschreibung
ANZAHL_FAHRLEHRER = 12           # Richtwert aus der Themenbeschreibung
KLASSEN_ANTEIL = {               # Pkw dominiert, dabei lernen inzwischen mehr auf Automatik (B197, B78) als auf Schaltwagen (B)
    "B": 0.30, "B197": 0.27, "B78": 0.08, "BE": 0.05,
    "AM": 0.05, "A1": 0.04, "A2": 0.07, "A": 0.03, "A80": 0.03, "A2-Aufstieg": 0.03, "A-Aufstieg": 0.05}
ANTEIL_FOLGEAUSBILDUNG = 0.08    # ein kleiner Teil hängt nach B noch BE oder A2 an
FUHRPARK = {                     # (Fahrzeugart, Getriebe, Klassen, Anzahl) – rund 1 Pkw je 1,3 Fahrlehrer
    "Pkw Schalt":     ("Pkw", "Schaltgetriebe", ["B", "B197", "BE"], 4),   # B197: nur die Schaltwagen-Stunden
    "Pkw Automatik":  ("Pkw", "Automatik", ["B197", "B78"], 6),            # mehr Automatik als Schaltwagen
    "Anhänger":       ("Anhänger", None, ["BE"], 1),                       # eigenes Fahrzeug mit eigenem Kennzeichen
    "Motorrad 35 kW": ("Motorrad", "Schaltgetriebe", ["A2", "A2-Aufstieg"], 2),
    "Motorrad":       ("Motorrad", "Schaltgetriebe", ["A", "A80", "A-Aufstieg"], 3),
    "Leichtkraftrad": ("Leichtkraftrad", "Schaltgetriebe", ["A1"], 1),
    "Kleinkraftrad":  ("Kleinkraftrad", "Automatik", ["AM"], 1),                 # Roller: Automatik (Variomatik)
}
FAHRZEUGMODELLE = {              # Auswahl, aus der die Fahrzeuge gezogen werden (Schwerpunkt BMW, Mercedes, Audi)
    "Pkw Schalt": [
        ("BMW", "118i"), ("BMW", "116d"), ("BMW", "120i"), ("BMW", "218i Gran Coupé"), ("BMW", "318i Touring"),
        ("Mercedes-Benz", "A 180"), ("Mercedes-Benz", "A 160"), ("Mercedes-Benz", "B 180"),
        ("Mercedes-Benz", "C 180"), ("Mercedes-Benz", "CLA 180"),
        ("Audi", "A1 Sportback 30 TFSI"), ("Audi", "A3 Sportback 30 TFSI"), ("Audi", "A3 Limousine 35 TFSI"),
        ("Audi", "A4 Avant 35 TFSI"), ("Audi", "Q2 30 TFSI"),
        ("VW", "Golf"), ("Opel", "Astra"), ("Skoda", "Octavia"), ("Seat", "Leon"), ("Ford", "Focus")],
    "Pkw Automatik": [
        ("BMW", "118i Steptronic"), ("BMW", "220i Active Tourer"), ("BMW", "iX1 eDrive20"), ("BMW", "i4 eDrive35"),
        ("BMW", "320i Steptronic"),
        ("Mercedes-Benz", "A 200 7G-DCT"), ("Mercedes-Benz", "B 200"), ("Mercedes-Benz", "CLA 200"),
        ("Mercedes-Benz", "EQA 250+"), ("Mercedes-Benz", "C 200 9G-Tronic"),
        ("Audi", "A3 Sportback 35 TFSI S tronic"), ("Audi", "A3 Sportback 40 TFSI e"), ("Audi", "Q3 35 TFSI S tronic"),
        ("Audi", "Q4 e-tron 40"), ("Audi", "A4 Avant 35 TFSI S tronic"),
        ("VW", "ID.3"), ("Toyota", "Corolla Hybrid"), ("Renault", "Mégane E-Tech")],
    "Anhänger": [("Böckmann", "TL-AL 2513/75"), ("Humbaur", "HA 132513")],
    "Motorrad 35 kW": [("BMW", "F 900 R (35 kW)"), ("BMW", "G 310 R"), ("BMW", "F 800 GS (35 kW)"),
                       ("Yamaha", "MT-07 (35 kW)"), ("KTM", "390 Duke"), ("Honda", "CB500F")],
    "Motorrad": [("BMW", "R 1250 R"), ("BMW", "R 1300 GS"), ("BMW", "F 900 R"), ("BMW", "S 1000 R"),
                 ("Honda", "CB750 Hornet"), ("Kawasaki", "Z900")],
    "Leichtkraftrad": [("KTM", "125 Duke"), ("Yamaha", "MT-125"), ("Honda", "CB125R")],
    "Kleinkraftrad": [("Piaggio", "Liberty 50"), ("Vespa", "Primavera 50")],
}
ANTEIL_MIT_IBAN = 0.65           # Lastschriftmandat erteilt (sonst Überweisung, bar oder Karte)
ANTEIL_ELTERN_ZAHLEN = 0.6       # bei Schülern unter 21 mit IBAN: Konto gehört den Eltern
ANTEIL_SAEUMIG = 0.06            # zahlt Rechnungen verspätet oder gar nicht (offene Posten)
ANTEIL_BF17 = 0.35               # Anteil der Pkw-Anfänger (B, B197, B78), die mit 16½ für das begleitete Fahren ab 17 starten
ANTEIL_NACHWEISE_VORHER = 0.6    # Sehtest und Erste-Hilfe-Kurs schon vor der Anmeldung erledigt (sonst in den ersten Wochen)
OPTIKER = ["Optik Klarblick", "Brillen-Studio Sehwerk", "Augenoptik am Markt"]
ERSTE_HILFE = ["DRK", "Johanniter-Unfall-Hilfe", "Malteser Hilfsdienst", "ASB"]

# ---------------------------------------------------------------- Ausbildungsverlauf
# Bedarf an 45-Minuten-Einheiten bis zur Prüfungsreife (inkl. Pflichtstunden): Median und Streuung.
# B: Fahrschulen nennen meist 25–45 Fahrstunden, inkl. der 12 Pflicht-Sonderfahrten.
# B197 braucht etwas mehr (10 Pflichtstunden im Schaltwagen), Automatik allein (B78) etwas weniger.
EINHEITEN_BEDARF = {"B": (34, 0.25), "B197": (38, 0.25), "B78": (32, 0.25), "BE": (8, 0.30),
                    "A2": (20, 0.25), "A": (22, 0.25), "A80": (22, 0.25), "A1": (20, 0.25), "AM": (8, 0.30),
                    "A2-Aufstieg": (8, 0.30), "A-Aufstieg": (10, 0.30)}   # Aufstieg: Fahrerfahrung ist schon da
ANTEIL_DOPPELSTUNDE = 0.15       # Übungsfahrten meist als Einzelstunde; Überland/Autobahn meist doppelt
FAHRSTUNDEN_PRO_WOCHE = 1.8      # typisch 1–3 Termine pro Woche
THEORIE_NACH_TAGEN = (28, 70)    # Theorieprüfung nach 4–10 Wochen Unterricht
# Ob jemand besteht, ist keine feste Quote mehr. Die Chance entsteht aus Klasse, Versuch und Übung:
# 1. Ausgangswert ist die Durchfallquote für ganz Deutschland 2025 (KBA FE 7.3, kba/kba_pruefung.csv),
#    jeweils (Erstprüfung, Wiederholungsprüfung). Theorie hängt nur davon ab.
# 2. In der Praxis kommt der Übungsgrad dazu: geleistete Einheiten geteilt durch die Einheiten, die der Schüler braucht.
#    Der Fahrlehrer wirkt nur darüber: Wer Schüler zu früh schickt, hat mehr Durchfaller.
KBA_DURCHFALL = {
    "B":    {"Theorie": (0.409, 0.584), "Praxis": (0.392, 0.454)},
    "BF17": {"Theorie": (0.284, 0.454), "Praxis": (0.235, 0.257)},   # begleitetes Fahren zählt das KBA getrennt von B
    "BE":   {"Praxis": (0.120, 0.140)},
    "A":    {"Theorie": (0.173, 0.312), "Praxis": (0.076, 0.121)},
    "A2":   {"Theorie": (0.292, 0.471), "Praxis": (0.072, 0.102)},
    "A1":   {"Theorie": (0.337, 0.498), "Praxis": (0.166, 0.163)},
    "AM":   {"Theorie": (0.297, 0.483), "Praxis": (0.184, 0.173)},
}
UEBUNG_WIRKUNG = 4.0             # Annahme ohne Quelle: 10 % zu wenig geübt kostet in Klasse B rund 10 Prozentpunkte
UEBERHANG = 1.0                  # Vor der ersten Prüfung kommen etwas mehr Einheiten zusammen als geplant (Pflicht- und Doppelstunden).
                                 # Der Abzug ist so geeicht, dass die Durchfallquoten im Schnitt nahe am KBA-Wert liegen
STREUUNG_ZEITPUNKT = 0.10        # der Fahrlehrer trifft den richtigen Zeitpunkt für die Prüfung nur ungefähr (±10 %)
ZUSATZEINHEITEN_NACH_DURCHFALL = (2, 6)   # Nachschulung zwischen zwei Praxisversuchen
MAX_PRAXISVERSUCHE = 4
ANTEIL_ABBRUCH = 0.06            # Umzug, Geld, Motivation

# ---------------------------------------------------------------- Fahrstunden
ANTEIL_ABGESAGT = 0.05           # Grundquote für Absagen
ABSAGE_WINTER_ZUSCHLAG = 0.04    # Dez–Feb zusätzlich (Wetter, Krankheit)
ANTEIL_NICHT_ERSCHIENEN = 0.03
ANTEIL_VERTRETUNG = 0.08         # Urlaub und Krankheit des Stammfahrlehrers
WOCHENTAG_GEWICHT = [1.0, 1.0, 1.0, 1.0, 1.1, 0.6, 0]   # Mo..So: freitags etwas mehr, samstags halber Betrieb, sonntags zu
STUNDE_GEWICHT = {7: 0.3, 8: 0.4, 9: 0.5, 10: 0.5, 11: 0.5, 12: 0.6, 13: 0.9, 14: 1.3,
                  15: 1.4, 16: 1.4, 17: 1.3, 18: 1.1, 19: 0.8, 20: 0.4, 21: 0.2}   # Schüler fahren meist nachmittags
SAMSTAG_STUNDEN = range(8, 14)   # samstags nur vormittags
SAISON_ANMELDUNG = {1: 0.8, 2: 0.9, 3: 1.2, 4: 1.2, 5: 1.1, 6: 1.0,
                    7: 1.4, 8: 1.4, 9: 1.2, 10: 1.0, 11: 0.8, 12: 0.5}   # Frühjahr und nach Schulabschluss/Ferien

# ---------------------------------------------------------------- Muster für BINT (Leitfrage: welcher Fahrlehrer braucht die meisten Stunden und warum?)
# Wer welche Rolle bekommt, wie stark die Effekte sind und wann etwas passiert, wird per Zufall gezogen
# (mit Seed, also reproduzierbar). Fest sind nur die Bereiche, aus denen gezogen wird.

def zufallsdatum(von: date, bis: date) -> date:
    return von + timedelta(days=int(rng.integers(0, (bis - von).days + 1)))

_lehrer_nummern = [int(n) for n in rng.permutation(np.arange(1, ANZAHL_FAHRLEHRER + 1))]
FRUEH_SCHICKER, GRUENDLICHER, ALTERE_BEVORZUGT, NEUER_FAHRLEHRER, AUSTRETENDER_FAHRLEHRER = _lehrer_nummern[:5]

# Wie viel jeder Fahrlehrer üben lässt, bevor er zur Prüfung schickt (1.0 = genau so viel, wie der Schüler braucht).
# Die meisten weichen nur wenig ab (±5 %), zwei deutlich. Wie oft die Schüler bestehen, steht hier nicht:
# Das ergibt sich in bestehenschance() aus der Übung.
FAHRLEHRER_EFFEKT = {nr: {"stunden": float(rng.normal(1.0, 0.05))} for nr in range(1, ANZAHL_FAHRLEHRER + 1)}
FAHRLEHRER_EFFEKT[FRUEH_SCHICKER] = {"stunden": float(rng.uniform(0.75, 0.88))}    # schickt früh zur Prüfung
FAHRLEHRER_EFFEKT[GRUENDLICHER] = {"stunden": float(rng.uniform(1.08, 1.20))}      # sehr gründlich
# ALTERE_BEVORZUGT übernimmt Abend- und Samstagstermine und bekommt deshalb viele berufstätige (ältere) Schüler.
# Er wirkt dadurch "langsam", obwohl es am Alter liegt (Störfaktor für die BINT-Leitfrage).

def alters_faktor(alter: float) -> float:
    """Ältere Fahranfänger brauchen erfahrungsgemäß mehr Stunden."""
    if alter < 20:
        return 1.0
    if alter < 25:
        return 1.1
    if alter < 35:
        return 1.25
    return 1.4

# ---------------------------------------------------------------- Auffälligkeiten (Zeitpunkte zufällig, im Bericht dokumentiert)
NEU_EINTRITT = zufallsdatum(START + timedelta(days=60), START + timedelta(days=330))     # Neueinstellung im 1. Jahr ...
EINARBEITUNG_TAGE = 180                                                                  # ... mit Einarbeitungszeit,
EINARBEITUNG_FAKTOR = float(rng.uniform(1.15, 1.30))                                     # in der Schüler mehr Stunden brauchen
AUSTRITT = zufallsdatum(START + timedelta(days=400), ENDE - timedelta(days=120))         # ein Fahrlehrer verlässt die Fahrschule
FAHRZEUG_UNFALL = ("Pkw Schalt", zufallsdatum(START + timedelta(days=90), ENDE - timedelta(days=90)))   # Pkw fällt aus, wird ersetzt
_winter = int(rng.integers(0, 2))                                                        # Glatteiswoche in einem der beiden Winter
_glatteis = zufallsdatum(date(START.year + _winter, 12, 1), date(START.year + _winter + 1, 2, 20))
SONDER_ABSAGEN = [(_glatteis, _glatteis + timedelta(days=6), float(rng.uniform(0.5, 0.7)))]

# ---------------------------------------------------------------- Unsauberkeiten (Menge zufällig, aber genau protokolliert)
UNSAUBER = {
    "telefon_fehlt": int(rng.integers(8, 16)),           # Telefonnummer leer
    "email_fehlt": int(rng.integers(5, 12)),             # E-Mail leer
    "email_ohne_at": int(rng.integers(2, 6)),            # E-Mail ohne @ (Tippfehler)
    "telefon_international": int(rng.integers(15, 35)),  # +49 statt 0 vorne (uneinheitliches Format)
    "dubletten_schueler": int(rng.integers(2, 6)),       # Schüler meldet sich für die Folgeausbildung neu an
    "ausreisser_alter": int(rng.integers(1, 4)),         # ungewöhnlich alte Schüler (über 65)
}

# %% [markdown]
# ## Teil 2 · Stammdaten erzeugen
#
# Die IDs von Ausbildungsklassen und Stundenarten müssen zu den Referenzdaten in `sql/01_schema.sql` passen.
# Das Ladeskript in Teil 9 prüft das vor dem Laden. Alles andere entsteht hier per Zufall (mit Seed).

# %%
KLASSE_ID = {"B": 1, "BE": 2, "A2": 3, "A": 4, "AM": 5, "A1": 6, "B197": 7, "B78": 8,
             "A2-Aufstieg": 9, "A-Aufstieg": 10, "A80": 11}
MINDESTALTER = {"B": 18, "BE": 18, "A2": 18, "A": 24, "AM": 15, "A1": 16, "B197": 18, "B78": 18,
                "A2-Aufstieg": 18, "A-Aufstieg": 20, "A80": 21}
FAHRERLAUBNISKLASSE_ID = {"AM": 1, "A1": 2, "A2": 3, "A": 4, "B": 5, "BE": 6}
FAHRERLAUBNIS = {"B": "B", "B197": "B", "B78": "B", "BE": "BE", "AM": "AM", "A1": "A1", "A2": "A2",   # was im Führerschein steht
                 "A2-Aufstieg": "A2", "A": "A", "A80": "A", "A-Aufstieg": "A"}
VORAUSSETZUNG = {"BE": ("B", 0), "A2-Aufstieg": ("A1", 24), "A-Aufstieg": ("A2", 24)}   # (Fahrerlaubnis, seit Monaten), R16
THEORIE_NOETIG = set(KLASSE_ID) - {"BE", "A2-Aufstieg", "A-Aufstieg"}                    # sonst nur praktische Prüfung
LEHRBERECHTIGUNG_ID = {"A": 1, "B": 2}
LEHRBERECHTIGUNG = {"B": "B", "BE": "B", "B197": "B", "B78": "B",       # welche Lehrberechtigung die Klasse verlangt
                    "A2": "A", "A": "A", "A1": "A", "AM": "A", "A80": "A", "A2-Aufstieg": "A", "A-Aufstieg": "A"}
MIT_ANHAENGER = {"BE"}
MIT_BEGLEITFAHRZEUG = {k for k, lb in LEHRBERECHTIGUNG.items() if lb == "A"}   # Zweiräder: Fahrlehrer fährt im Pkw hinterher (R20)
BF17_MOEGLICH = {"B", "B197", "B78"}     # begleitetes Fahren ab 17 möglich
NACHWEISART_ID = {"Sehtest": 1, "Erste-Hilfe-Kurs": 2}
SEHTEST_GUELTIG = relativedelta(months=24)
STUNDENART_ID = {"Übungsfahrt": 1, "Überland": 2, "Autobahn": 3, "Dämmerung/Nacht": 4, "Schaltwagen": 5,
                 "Prüfungsfahrt": 6}    # Praxisprüfungen stehen nur in PRUEFUNG, nie in FAHRSTUNDE (R21)
_SONDER = {"Überland": 5, "Autobahn": 4, "Dämmerung/Nacht": 3}
PFLICHT = {   # Pflichtstunden in 45-Minuten-Einheiten, wie in fahrschule.pflichtstunden
    "B": dict(_SONDER), "B78": dict(_SONDER), "B197": dict(_SONDER, Schaltwagen=10),
    "A2": dict(_SONDER), "A": dict(_SONDER), "A1": dict(_SONDER),
    "BE": {"Überland": 3, "Autobahn": 1, "Dämmerung/Nacht": 1},
    "AM": {}, "A80": dict(_SONDER), "A2-Aufstieg": {}, "A-Aufstieg": {},
}
# Preisliste wie in fahrschule.preis: Grundbetrag, Fahrstunde (je 45 min, Übung/Sonderfahrt), Vorstellung zur Prüfung
PREISE = {   #        Grund  Übung  Sonder  Vorst.Theorie  Vorst.Praxis
    "B":    (450, 65, 80, 80, 220), "B197": (450, 65, 80, 80, 250), "B78": (450, 65, 80, 80, 220),
    "BE":   (250, 85, 95, None, 250), "A2":   (400, 75, 90, 80, 230), "A":   (400, 80, 95, 80, 240),
    "A1":   (400, 70, 85, 80, 220), "AM":   (300, 60, 60, 80, 180), "A80": (400, 80, 95, 80, 240),
    "A2-Aufstieg": (250, 75, 90, None, 230), "A-Aufstieg": (250, 80, 95, None, 240),
}
PRUEFGEBUEHR = {"Theorie": 25.08, "Praxis": 130.33}   # TÜV/DEKRA, gleich für alle Klassen
PREISERHOEHUNG = (date(2026, 1, 1), 1.05)             # Preise der Fahrschule ab 2026 um 5 % höher

def preis(klasse: str, leistung: str, tag: date, stundenart: str | None = None) -> float:
    """Gültiger Preis an einem Tag, wie fahrschule.preis_am()."""
    grund, uebung, sonder, vorst_t, vorst_p = PREISE[klasse]
    if leistung.startswith("Prüfgebühr"):
        return PRUEFGEBUEHR[leistung.split()[1]]
    betrag = {"Grundbetrag": grund, "Vorstellung Theorie": vorst_t, "Vorstellung Praxis": vorst_p,
              "Fahrstunde": uebung if stundenart in ("Übungsfahrt", "Schaltwagen") else sonder}[leistung]
    return round(betrag * (PREISERHOEHUNG[1] if tag >= PREISERHOEHUNG[0] else 1.0), 2)
# ungefährer Sonnenuntergang in Deutschland je Monat (Ortszeit, Dezimalstunden) für Nachtfahrten
SONNENUNTERGANG = {1: 16.8, 2: 17.6, 3: 18.4, 4: 20.2, 5: 20.9, 6: 21.5,
                   7: 21.4, 8: 20.7, 9: 19.7, 10: 18.6, 11: 16.9, 12: 16.4}

# --- Orte: Die Fahrschule liegt in Suhl (Thüringen). PLZ und Ortsnamen sind echte Paare (geprüft mit openplzapi.org).
#     Das Gewicht ist eine Annahme: Die meisten Schüler kommen aus der Stadt, aus nahen Orten mehr als aus fernen.
stadt = "Suhl"
ORTE = [   # (PLZ, Ort, Gewicht)
    ("98527", stadt, 6), ("98528", stadt, 6), ("98529", stadt, 6),      # eine Stadt mit mehreren PLZ
    ("98544", "Zella-Mehlis", 3), ("98553", "Schleusingen", 2), ("98547", "Schwarza", 1), ("98530", "Rohr", 1),
    ("98559", "Oberhof", 1), ("98587", "Steinbach-Hallenberg", 1), ("98574", "Schmalkalden", 1),
    ("98646", "Hildburghausen", 1), ("98660", "Themar", 1), ("98693", "Ilmenau", 1),
    # PLZ, die zwei Orte abdecken (deshalb ist in ORT nur das Paar PLZ + Ortsname eindeutig)
    ("98547", "Kühndorf", 0.5), ("98617", "Meiningen", 1), ("98617", "Untermaßfeld", 0.5),
]

# --- Fahrlehrer
FAHRLEHRER = []   # (id, Vorname, Nachname, Eintritt, Austritt, Lehrberechtigungen)
for nr in range(1, ANZAHL_FAHRLEHRER + 1):
    vorname = fake.first_name_female() if rng.random() < 0.3 else fake.first_name_male()
    eintritt = NEU_EINTRITT if nr == NEUER_FAHRLEHRER else zufallsdatum(date(2000, 1, 1), START - timedelta(days=365))
    austritt = AUSTRITT if nr == AUSTRETENDER_FAHRLEHRER else None
    FAHRLEHRER.append((nr, vorname, fake.last_name(), eintritt, austritt, ["B"]))

# Lehrberechtigungen: alle haben B (Pkw, auch mit Anhänger); A (Zweiräder) bekommen zufällig ausgewählte Fahrlehrer
# (mindestens 4, damit Vertretung möglich ist; der austretende Fahrlehrer zählt nicht mit)
_kandidaten = [nr for nr in range(1, ANZAHL_FAHRLEHRER + 1) if nr != AUSTRETENDER_FAHRLEHRER]
for nr in rng.choice(_kandidaten, size=int(rng.integers(4, 6)), replace=False):
    FAHRLEHRER[int(nr) - 1][5].append("A")

# --- Fahrzeuge (ein Anhänger ist ein eigenes Fahrzeug)
FAHRZEUGE = []    # (id, Kennzeichen, Fahrzeugart, Marke, Modell, Getriebe, Klassen, in Betrieb ab, bis, Typ)
kennzeichen_ort = "SHL"           # Suhl
def neues_fahrzeug(typ: str, ab: date, bis: date | None = None) -> None:
    art, getriebe, klassen, _ = FUHRPARK[typ]
    pool = FAHRZEUGMODELLE[typ]
    marke, modell = pool[int(rng.integers(len(pool)))]
    nr = len(FAHRZEUGE) + 1
    FAHRZEUGE.append((nr, f"{kennzeichen_ort}-FS {100 * (list(FUHRPARK).index(typ) + 1) + nr}",
                      art, marke, modell, getriebe, klassen, ab, bis, typ))

for typ, (_, _, _, anzahl) in FUHRPARK.items():
    for i in range(anzahl):
        neues_fahrzeug(typ, zufallsdatum(START - timedelta(days=4 * 365), START - timedelta(days=30)))
# Unfallwagen: ein Schaltwagen fällt aus, ein neuer kommt eine Woche später
unfall_typ, unfall_tag = FAHRZEUG_UNFALL
_schaltwagen = [f for f in FAHRZEUGE if f[9] == unfall_typ]
unfall_fahrzeug = _schaltwagen[int(rng.integers(len(_schaltwagen)))]
FAHRZEUGE[unfall_fahrzeug[0] - 1] = unfall_fahrzeug[:8] + (unfall_tag, unfall_fahrzeug[9])
neues_fahrzeug(unfall_typ, unfall_tag + timedelta(days=7))

print(f"Stadt: {stadt} · {len(ORTE)} Orte · {len(FAHRLEHRER)} Fahrlehrer · {len(FAHRZEUGE)} Fahrzeuge")
print(f"Rollen: früh schickend = {FRUEH_SCHICKER}, gründlich = {GRUENDLICHER}, viele Ältere = {ALTERE_BEVORZUGT}, "
      f"neu ab {NEU_EINTRITT} = {NEUER_FAHRLEHRER}, Austritt {AUSTRITT} = {AUSTRETENDER_FAHRLEHRER}")
print(f"Unfall {FAHRZEUG_UNFALL[1]}, Glatteis {SONDER_ABSAGEN[0][0]}–{SONDER_ABSAGEN[0][1]}, Unsauberkeiten {UNSAUBER}")

# %% [markdown]
# ## Teil 3 · Kalender
#
# Alle Termine liegen auf einem 45-Minuten-Raster ab 7:00 Uhr. Eine Einzelstunde belegt einen Platz, eine
# Doppelstunde zwei. Der Kalender merkt sich je Fahrlehrer, Fahrzeug und Schüler, welche Plätze belegt sind.
# Ein Anhänger hat einen eigenen Kalender wie jedes Fahrzeug. Bei den Zweirädern fährt der Fahrlehrer in einem Pkw
# hinterher (Begleitfahrzeug), auch dieser Pkw ist dann belegt. So erzeugt das Skript gar nicht erst Daten, die gegen
# R6 oder R10 verstoßen.

# %%
SLOTS = [(datetime.combine(START, time(7, 0)) + timedelta(minutes=45 * k)).time() for k in range(21)]  # 7:00..22:00

class Kalender:
    def __init__(self):
        self.belegt: dict[tuple, set[int]] = {}

    def frei(self, wer: tuple, tag: date, slots: list[int]) -> bool:
        return not (self.belegt.get((wer, tag), set()) & set(slots))

    def belegen(self, wer: tuple, tag: date, slots: list[int]) -> None:
        self.belegt.setdefault((wer, tag), set()).update(slots)

kalender = Kalender()

def aktiv(von: date, bis: date | None, tag: date) -> bool:
    return von <= tag and (bis is None or tag <= bis)

def lehrer_fuer(klasse: str, tag: date) -> list[int]:
    return [l[0] for l in FAHRLEHRER if LEHRBERECHTIGUNG[klasse] in l[5] and aktiv(l[3], l[4], tag)]

def fahrzeuge_fuer(klasse: str, tag: date, stundenart: str | None = None) -> list[int]:
    """Zugelassene Fahrzeuge (keine Anhänger). B197 fährt im Automatik, nur die Schaltwagen-Stunden im Schaltwagen."""
    autos = [f for f in FAHRZEUGE if klasse in f[6] and f[2] != "Anhänger" and aktiv(f[7], f[8], tag)]
    if klasse == "B197":
        autos = [f for f in autos if (f[5] == "Schaltgetriebe") == (stundenart == "Schaltwagen")]
    return [f[0] for f in autos]

def anhaenger_fuer(klasse: str, tag: date) -> list[int | None]:
    if klasse not in MIT_ANHAENGER:
        return [None]
    return [f[0] for f in FAHRZEUGE if klasse in f[6] and f[2] == "Anhänger" and aktiv(f[7], f[8], tag)]

def begleitfahrzeuge_fuer(klasse: str, tag: date) -> list[int | None]:
    """Bei Zweirädern ein Pkw für den Fahrlehrer (R20), sonst keiner. Die Reihenfolge wechselt täglich,
    damit nicht immer derselbe Pkw hinterherfährt."""
    if klasse not in MIT_BEGLEITFAHRZEUG:
        return [None]
    pkws = [f[0] for f in FAHRZEUGE if f[2] == "Pkw" and aktiv(f[7], f[8], tag)]
    i = tag.toordinal() % len(pkws)
    return pkws[i:] + pkws[:i]

def gewichtete_wahl(werte: list, gewichte: list):
    g = np.array(gewichte, dtype=float)
    return werte[int(rng.choice(len(werte), p=g / g.sum()))]

# --- Theorieunterricht: fester Wochenplan im einzigen Schulungsraum, jeweils 18:15–19:45 (Doppelstunde)
#     Mo und Mi Grundstoff (12 Themen reihum), Di Zusatzstoff Zweirad (4 Themen), Do Zusatzstoff Pkw (2 Themen).
#     Der unterrichtende Fahrlehrer ist in dieser Zeit für Fahrstunden blockiert (R18).
GRUNDSTOFF = list(range(1, 13))                              # thema_id wie in fahrschule.thema
ZUSATZSTOFF = {"B": [13, 14], "A": [15, 16, 17, 18]}       # nach Lehrberechtigung: Pkw bzw. Zweirad
THEORIE_PFLICHT = {k: (12, 2 if LEHRBERECHTIGUNG[k] == "B" or k == "AM" else 4) for k in THEORIE_NOETIG}
THEORIE_SLOTS = [15, 16]                                     # Rasterplätze 18:15 und 19:00
THEORIEPLAN = {0: "Grundstoff", 2: "Grundstoff", 1: "A", 3: "B"}   # Wochentag -> Stoff
ANTEIL_THEORIE_VERPASST = 0.15                               # Schüler verpasst eine Stunde (Schule, Arbeit, krank)

theoriestunden = []   # (id, thema_id, fahrlehrer_id, datum)
_zaehler = {"Grundstoff": 0, "A": 0, "B": 0}
_tag = START
while _tag <= ENDE:
    stoff = THEORIEPLAN.get(_tag.weekday())
    if stoff:
        themen = GRUNDSTOFF if stoff == "Grundstoff" else ZUSATZSTOFF[stoff]
        thema = themen[_zaehler[stoff] % len(themen)]
        _zaehler[stoff] += 1
        lehrer = [l[0] for l in FAHRLEHRER if aktiv(l[3], l[4], _tag) and (stoff == "Grundstoff" or stoff in l[5])]
        l = int(rng.choice(lehrer))
        kalender.belegen(("l", l), _tag, THEORIE_SLOTS)
        theoriestunden.append((len(theoriestunden) + 1, thema, l, _tag))
    _tag += timedelta(days=1)
THEORIE_DATUM = {t[0]: t[3] for t in theoriestunden}
print(f"{len(theoriestunden)} Theoriestunden im Plan")

# %% [markdown]
# ## Teil 4 · Schüler und Ausbildungen

# %%
@dataclass
class Ausbildung:
    id: int
    schueler_id: int
    klasse: str
    stammlehrer: int
    beginn: date
    alter: float
    benoetigt: float                # Einheiten, die der Schüler bis zur Prüfungsreife wirklich braucht
    bedarf: float                   # Einheiten, nach denen ihn der Fahrlehrer zur Prüfung schickt
    abbruch_bei: float | None        # Anteil des Bedarfs, nach dem abgebrochen wird (None = kein Abbruch)
    bf17: bool = False               # begleitetes Fahren ab 17
    abbruch_am: date | None = None
    praxis_bestanden_am: date | None = None
    stunden: list = field(default_factory=list)
    pruefungen: list = field(default_factory=list)
    anwesenheit: list = field(default_factory=list)   # theoriestunde_id der besuchten Theoriestunden

schueler: list[dict] = []
ausbildungen: list[Ausbildung] = []
praxis_ursachen: list[dict] = []    # je Praxisprüfung: Übungsgrad und Chance, nur für den Nachweis in Teil 8 (nicht in der Datenbank)

def zufallsdatum_mit_saison(von: date, bis: date) -> date:
    tage = [von + timedelta(days=i) for i in range((bis - von).days + 1)]
    return gewichtete_wahl(tage, [SAISON_ANMELDUNG[t.month] for t in tage])

def neuer_schueler(alter: float, angemeldet: date) -> int:
    sid = len(schueler) + 1
    # Das Geschlecht wird nicht gespeichert, es dient nur dazu, passende Vornamen zu ziehen.
    vorname = fake.first_name_female() if rng.random() < 0.49 else fake.first_name_male()
    nachname = fake.last_name()
    ort_id = int(gewichtete_wahl(list(range(1, len(ORTE) + 1)), [o[2] for o in ORTE]))
    lokal = f"{vorname}.{nachname}".lower()
    for alt_zeichen, neu_zeichen in (("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss"), (" ", ""), ("-", "")):
        lokal = lokal.replace(alt_zeichen, neu_zeichen)
    mail = f"{lokal}{int(rng.integers(1, 99))}@{fake.free_email_domain()}"
    telefon = f"01{int(rng.choice([51, 52, 57, 60, 62, 70, 71, 76]))} {int(rng.integers(1_000_000, 99_999_999))}"
    # Kontoinformationen: Faker erzeugt eine gültig aufgebaute, aber erfundene deutsche IBAN
    iban = fake.iban() if rng.random() < ANTEIL_MIT_IBAN else None
    kontoinhaber = (f"{fake.first_name()} {nachname}"
                    if iban and alter < 21 and rng.random() < ANTEIL_ELTERN_ZAHLEN else None)
    schueler.append(dict(
        schueler_id=sid, vorname=vorname, nachname=nachname,
        geburtsdatum=angemeldet - timedelta(days=int(alter * 365.25)),
        ort_id=ort_id, telefon=telefon, email=mail, angemeldet_am=angemeldet,
        iban=iban, kontoinhaber=kontoinhaber))
    return sid

def neue_ausbildung(sid: int, klasse: str, beginn: date, alter: float, bf17: bool = False) -> Ausbildung:
    kandidaten = [l for l in lehrer_fuer(klasse, beginn)
                  if (FAHRLEHRER[l - 1][4] is None or FAHRLEHRER[l - 1][4] > beginn + timedelta(days=120))]
    # Muster: Fahrlehrer ALTERE_BEVORZUGT bekommt bevorzugt ältere Schüler (Abend- und Samstagstermine)
    gewichte = [(4.0 if alter >= 25 else 0.4) if l == ALTERE_BEVORZUGT else 1.0 for l in kandidaten]
    stamm = int(gewichtete_wahl(kandidaten, gewichte))
    median, streuung = EINHEITEN_BEDARF[klasse]
    effekt = FAHRLEHRER_EFFEKT.get(stamm, {})
    einarbeitung = (EINARBEITUNG_FAKTOR if stamm == NEUER_FAHRLEHRER
                    and beginn < NEU_EINTRITT + timedelta(days=EINARBEITUNG_TAGE) else 1.0)
    mindestens = sum(PFLICHT[klasse].values()) + 2
    benoetigt = max(median * math.exp(rng.normal(0, streuung)) * alters_faktor(alter) * einarbeitung, mindestens)
    bedarf = max(benoetigt * effekt.get("stunden", 1.0) * math.exp(rng.normal(0, STREUUNG_ZEITPUNKT)), mindestens)
    a = Ausbildung(id=len(ausbildungen) + 1, schueler_id=sid, klasse=klasse, stammlehrer=stamm, beginn=beginn,
                   alter=alter, benoetigt=benoetigt, bedarf=bedarf, bf17=bf17,
                   abbruch_bei=float(rng.uniform(0.2, 0.8)) if rng.random() < ANTEIL_ABBRUCH else None)
    ausbildungen.append(a)
    return a

vorbesitz: dict[tuple[int, str], date] = {}     # (schueler_id, Fahrerlaubnisklasse) -> erteilt am (woanders erworben)
bestanden_fe: dict[tuple[int, str], date] = {}  # (schueler_id, Fahrerlaubnisklasse) -> bei uns bestanden am

def fahrerlaubnis_seit(sid: int, fe: str) -> date | None:
    tage = [d for d in (vorbesitz.get((sid, fe)), bestanden_fe.get((sid, fe))) if d is not None]
    return min(tage) if tage else None

def frueheste_pruefung(a: Ausbildung, art: str) -> date:
    """R14: Theorie frühestens 3 Monate, Praxis frühestens 1 Monat vor dem Mindestalter (BF17: 17 Jahre).
    R16: Praxis erst, wenn die vorausgesetzte Fahrerlaubnis lange genug besteht."""
    geburt = schueler[a.schueler_id - 1]["geburtsdatum"]
    mindestalter = 17 if a.bf17 else MINDESTALTER[a.klasse]
    tag = geburt + relativedelta(years=mindestalter) - relativedelta(months=3 if art == "Theorie" else 1)
    if art == "Praxis" and a.klasse in VORAUSSETZUNG:
        fe, monate = VORAUSSETZUNG[a.klasse]
        tag = max(tag, fahrerlaubnis_seit(a.schueler_id, fe) + relativedelta(months=monate) + timedelta(days=1))
    return tag

def vorbesitz_anlegen(sid: int, klasse: str, beginn: date) -> None:
    """Wer BE oder einen Aufstieg ohne passende Ausbildung bei uns beginnt, bringt die Fahrerlaubnis mit."""
    fe, monate = VORAUSSETZUNG[klasse]
    if fahrerlaubnis_seit(sid, fe) is not None:
        return
    geburt = schueler[sid - 1]["geburtsdatum"]
    frueh = geburt + relativedelta(years={"B": 18, "A1": 16, "A2": 18}[fe])
    spaet = beginn - relativedelta(months=monate) - timedelta(days=30)
    vorbesitz[(sid, fe)] = zufallsdatum(frueh, spaet) if frueh <= spaet else frueh

def startalter(klasse: str) -> float:
    if klasse == "A-Aufstieg":                       # A2 mit 18, zwei Jahre Besitz: frühestens mit 20
        return float(rng.uniform(20.3, 35))
    if klasse == "A2-Aufstieg":                      # A1 mit 16, zwei Jahre Besitz: frühestens mit 18
        return float(rng.uniform(18.2, 28))
    if klasse == "A":
        return float(rng.uniform(24, 45))
    if rng.random() < 0.7:
        return float(rng.uniform(MINDESTALTER[klasse], MINDESTALTER[klasse] + 2))
    return float(rng.uniform(MINDESTALTER[klasse] + 2, 50))

# %% [markdown]
# ## Teil 5 · Fahrstunden und Prüfungen simulieren
#
# Für jede Ausbildung läuft die Zeit ab dem Beginn vorwärts: Theorieprüfung(en), Fahrstunden bis zum
# Bedarf und zu allen Pflicht-Sonderfahrten, dann Praxisprüfung(en). Alle Regeln aus dem Schema werden
# dabei eingehalten (R2, R3, R8, R9 durch den Ablauf, R4, R5, R6, R10, R11, R20 durch Kalender und Auswahl).

# %%
def naechster_werktag(tag: date) -> date:
    """Nächster Tag, an dem überhaupt gefahren wird (Gewicht > 0)."""
    while WOCHENTAG_GEWICHT[tag.weekday()] == 0:
        tag += timedelta(days=1)
    return tag

def fahrplan(ab: date):
    """Liefert die geplanten Fahrtage ab `ab`, Woche für Woche: Die Zahl der Stunden je Woche ist
    Poisson-verteilt (Mittel FAHRSTUNDEN_PRO_WOCHE), die Wochentage werden nach WOCHENTAG_GEWICHT gezogen.
    So entspricht die Verteilung auf die Wochentage genau den Gewichten."""
    gewichte = np.array(WOCHENTAG_GEWICHT, dtype=float)
    moegliche = int((gewichte > 0).sum())
    montag = ab - timedelta(days=ab.weekday())
    while True:
        n = min(int(rng.poisson(FAHRSTUNDEN_PRO_WOCHE)), moegliche)
        if n:
            for i in sorted(rng.choice(7, size=n, replace=False, p=gewichte / gewichte.sum())):
                tag = montag + timedelta(days=int(i))
                if tag >= ab:
                    yield tag
        montag += timedelta(days=7)

def naechster_fahrtag(plan, nach: date) -> date:
    """Nächster geplanter Fahrtag nach `nach` (Termine, die durch Verschiebungen überholt sind, entfallen)."""
    while True:
        tag = next(plan)
        if tag > nach:
            return tag

def slot_kandidaten(tag: date, nacht: bool, pruefung: bool = False) -> list[int]:
    if pruefung:
        return [k for k, s in enumerate(SLOTS) if 8 <= s.hour < 15]
    if nacht:   # Nachtfahrten: alle Plätze ab Sonnenuntergang, unabhängig von den Tageszeit-Gewichten
        return [k for k, s in enumerate(SLOTS) if s.hour + s.minute / 60 >= SONNENUNTERGANG[tag.month] - 0.25]
    stunden = SAMSTAG_STUNDEN if tag.weekday() == 5 else STUNDE_GEWICHT.keys()
    return [k for k, s in enumerate(SLOTS) if s.hour in stunden]

# Manche Stunden haben zwei Rasterplätze (7:00 und 7:45), andere einen. Damit jede Stunde ihr Gewicht
# genau einmal bekommt, wird das Gewicht durch die Zahl der Plätze dieser Stunde geteilt.
PLAETZE_JE_STUNDE = pd.Series([s.hour for s in SLOTS]).value_counts().to_dict()

def slot_gewicht(k: int) -> float:
    h = SLOTS[k].hour
    return STUNDE_GEWICHT.get(h, 1) / PLAETZE_JE_STUNDE[h]

def termin_suchen(a: Ausbildung, ab: date, laenge: int, nacht=False, pruefung=False, mit_fahrzeug=True,
                  lehrer_pflicht: int | None = None, stundenart: str | None = None):
    """Sucht ab `ab` den ersten Tag mit freiem Fahrlehrer, Fahrzeug, Anhänger (nur BE), Begleitfahrzeug (nur Zweiräder)
    und Schüler. Gibt (tag, slot, lehrer, fahrzeug, anhaenger, begleitfahrzeug) zurück."""
    tag = naechster_werktag(ab)
    for _ in range(30):
        if tag > ENDE:
            return None
        if lehrer_pflicht is not None:
            lehrer = [lehrer_pflicht] if lehrer_pflicht in lehrer_fuer(a.klasse, tag) else []
        elif a.stammlehrer in lehrer_fuer(a.klasse, tag) and rng.random() >= ANTEIL_VERTRETUNG:
            lehrer = [a.stammlehrer]
        else:
            lehrer = [l for l in lehrer_fuer(a.klasse, tag) if l != a.stammlehrer]
        fzs = fahrzeuge_fuer(a.klasse, tag, stundenart) if mit_fahrzeug else [None]
        anhs = anhaenger_fuer(a.klasse, tag) if mit_fahrzeug else [None]
        begls = begleitfahrzeuge_fuer(a.klasse, tag) if mit_fahrzeug else [None]
        ks = slot_kandidaten(tag, nacht, pruefung)
        gewichte = [slot_gewicht(k) + 1e-9 for k in ks]
        for _ in range(12):
            if not ks or not lehrer or not fzs or not anhs or not begls:
                break
            k = gewichtete_wahl(ks, gewichte)
            slots = list(range(k, k + laenge))
            if slots[-1] >= len(SLOTS):
                continue
            if not kalender.frei(("s", a.schueler_id), tag, slots):
                continue
            for l in rng.permutation(lehrer):
                l = int(l)
                if not mit_fahrzeug:
                    return tag, k, None, None, None, None
                if not kalender.frei(("l", l), tag, slots):
                    continue
                for fz in fzs:
                    if not kalender.frei(("f", fz), tag, slots):
                        continue
                    for anh in anhs:
                        if anh is not None and not kalender.frei(("f", anh), tag, slots):
                            continue
                        for bg in begls:
                            if bg is None or kalender.frei(("f", bg), tag, slots):
                                return tag, k, l, fz, anh, bg
        tag = naechster_werktag(tag + timedelta(days=1))
    return None

def absagequote(tag: date) -> float:
    for von, bis, quote in SONDER_ABSAGEN:
        if von <= tag <= bis:
            return quote
    return ANTEIL_ABGESAGT + (ABSAGE_WINTER_ZUSCHLAG if tag.month in (12, 1, 2) else 0.0)

def kba_klasse(a: Ausbildung) -> str:
    """Unter welcher Klasse das KBA die Prüfung zählt: BF17 getrennt, sonst nach der Fahrerlaubnis (B197 -> B, A80 -> A)."""
    return "BF17" if a.bf17 else FAHRERLAUBNIS[a.klasse]

def bestehenschance(a: Ausbildung, art: str, versuch: int, uebungsgrad: float = 1.0) -> float:
    """Chance zu bestehen: KBA-Wert für Klasse und Versuch, in der Praxis verschoben durch den Übungsgrad.
    Gerechnet wird mit dem Logarithmus der Chancen (wie bei einer logistischen Regression), so bleibt der Wert zwischen 0 und 1."""
    durchfall = KBA_DURCHFALL[kba_klasse(a)][art][0 if versuch == 1 else 1]
    logit = math.log((1 - durchfall) / durchfall) + UEBUNG_WIRKUNG * math.log(uebungsgrad)
    return 1 / (1 + math.exp(-logit))

def simuliere(a: Ausbildung) -> None:
    # --- Theorie: Versuche bis bestanden (R3), mindestens 14 Tage Abstand nach Durchfall (R9)
    # --- Theorieunterricht: Pflichtthemen besuchen (R17), nicht zugleich mit einer Fahrstunde (Kalender, R19)
    theorie_fertig, komplett = a.beginn, True
    if a.klasse in THEORIE_NOETIG:
        _, n_zusatz = THEORIE_PFLICHT[a.klasse]
        zusatz_pool = set(ZUSATZSTOFF[LEHRBERECHTIGUNG[a.klasse]])
        offen_grund, zusatz = set(GRUNDSTOFF), set()
        for tid, thema, _, ttag in theoriestunden:
            if not offen_grund and len(zusatz) >= n_zusatz:
                break
            noetig = thema in offen_grund or (thema in zusatz_pool and thema not in zusatz and len(zusatz) < n_zusatz)
            if ttag < a.beginn or not noetig or rng.random() < ANTEIL_THEORIE_VERPASST \
                    or not kalender.frei(("s", a.schueler_id), ttag, THEORIE_SLOTS):
                continue
            kalender.belegen(("s", a.schueler_id), ttag, THEORIE_SLOTS)
            a.anwesenheit.append(tid)
            offen_grund.discard(thema)
            if thema in zusatz_pool:
                zusatz.add(thema)
            theorie_fertig = ttag
        komplett = not offen_grund and len(zusatz) >= n_zusatz

    theorie_am = None if a.klasse in THEORIE_NOETIG else a.beginn        # BE und Aufstieg: nur praktische Prüfung
    tag = max(a.beginn + timedelta(days=int(rng.integers(*THEORIE_NACH_TAGEN))), frueheste_pruefung(a, "Theorie"),
              theorie_fertig + timedelta(days=1))
    while theorie_am is None and komplett:
        t = termin_suchen(a, tag, 1, pruefung=True, mit_fahrzeug=False)
        if t is None:
            break
        tag, k = t[0], t[1]
        kalender.belegen(("s", a.schueler_id), tag, [k])
        bestanden = bool(rng.random() < bestehenschance(a, "Theorie", len(a.pruefungen) + 1))
        a.pruefungen.append(dict(art="Theorie", datum=tag, uhrzeit=SLOTS[k], bestanden=bestanden,
                                 fahrlehrer_id=None, fahrzeug_id=None, anhaenger_id=None,
                                 begleitfahrzeug_id=None))
        if bestanden:
            theorie_am = tag
        tag += timedelta(days=int(rng.integers(14, 35)))

    # --- Fahrstunden und Praxis
    offen = dict(PFLICHT[a.klasse])
    geleistet = 0.0
    versuche = 0
    plan = fahrplan(a.beginn + timedelta(days=int(rng.integers(5, 15))))
    tag = next(plan)
    letzte_praxis = None
    while True:
        if a.abbruch_bei is not None and geleistet >= a.abbruch_bei * a.bedarf:
            zuletzt = max([a.beginn] + [s["beginn"].date() for s in a.stunden] + [p["datum"] for p in a.pruefungen]
                          + [THEORIE_DATUM[t] for t in a.anwesenheit])
            ende = zuletzt + timedelta(days=int(rng.integers(7, 30)))
            a.abbruch_am = ende if ende <= ENDE else None
            return
        bereit = geleistet >= a.bedarf and not any(v > 0 for v in offen.values())
        if bereit and theorie_am is not None:
            # Praxisprüfung: nach bestandener Theorie (R2), 14 Tage nach letztem Fehlversuch (R9)
            ab = max(tag + timedelta(days=int(rng.integers(3, 10))), theorie_am + timedelta(days=1),
                     frueheste_pruefung(a, "Praxis"))
            if letzte_praxis:
                ab = max(ab, letzte_praxis + timedelta(days=14))
            t = termin_suchen(a, ab, 2, pruefung=True)
            if t is None:
                return
            ptag, k, l, fz, anh, bg = t
            for wer in (("s", a.schueler_id), ("l", l), ("f", fz), ("f", anh), ("f", bg)):
                kalender.belegen(wer, ptag, [k, k + 1])
            uebungsgrad = geleistet / (a.benoetigt + (UEBERHANG if versuche == 0 else 0))
            chance = bestehenschance(a, "Praxis", versuche + 1, uebungsgrad)
            bestanden = bool(rng.random() < chance)
            praxis_ursachen.append(dict(klasse=kba_klasse(a), versuch=min(versuche + 1, 2), stammlehrer=a.stammlehrer,
                                        uebungsgrad=uebungsgrad, chance=chance, bestanden=bestanden))
            a.pruefungen.append(dict(art="Praxis", datum=ptag, uhrzeit=SLOTS[k], bestanden=bestanden,
                                     fahrlehrer_id=l, fahrzeug_id=fz, anhaenger_id=anh,
                                     begleitfahrzeug_id=bg))
            versuche += 1
            if bestanden:
                a.praxis_bestanden_am = ptag
                bestanden_fe.setdefault((a.schueler_id, FAHRERLAUBNIS[a.klasse]), ptag)
                return
            if versuche >= MAX_PRAXISVERSUCHE:
                a.abbruch_bei = 0.0
                continue
            letzte_praxis = ptag
            a.bedarf = geleistet + int(rng.integers(*ZUSATZEINHEITEN_NACH_DURCHFALL))
            # Nachschulung im üblichen Umfang gleicht nur den Rückstand aus, sie steckt schon in der KBA-Wiederholerquote
            a.benoetigt += (ZUSATZEINHEITEN_NACH_DURCHFALL[0] + ZUSATZEINHEITEN_NACH_DURCHFALL[1] - 1) / 2
            plan = fahrplan(ptag + timedelta(days=1))
            tag = next(plan)
            continue
        if bereit and theorie_am is None:
            return                                   # wartet auf die Theorie, die im Zeitraum nicht mehr klappt
        # nächste Fahrstunde: Sonderfahrten vor allem in der zweiten Hälfte der Ausbildung
        rest_sonder = [art for art, v in offen.items() if v > 0]
        if rest_sonder and (geleistet >= a.bedarf - sum(offen.values()) or
                            (geleistet >= 0.5 * a.bedarf and rng.random() < 0.4)):
            art = str(rng.choice(rest_sonder))
        else:
            art = "Übungsfahrt"
        dauer = 90 if rng.random() < (0.7 if art in ("Überland", "Autobahn") else ANTEIL_DOPPELSTUNDE) else 45
        t = termin_suchen(a, tag, dauer // 45, nacht=(art == "Dämmerung/Nacht"), stundenart=art)
        if t is None:
            return                                   # Zeitraum zu Ende: Ausbildung läuft noch
        stag, k, l, fz, anh, bg = t
        r = rng.random()
        status = ("abgesagt" if r < absagequote(stag)
                  else "nicht erschienen" if r < absagequote(stag) + ANTEIL_NICHT_ERSCHIENEN
                  else "durchgeführt")
        slots = list(range(k, k + dauer // 45))
        if status != "abgesagt":                     # abgesagte Stunden blockieren niemanden (wie R6/R10)
            for wer in (("s", a.schueler_id), ("l", l), ("f", fz), ("f", anh), ("f", bg)):
                kalender.belegen(wer, stag, slots)
        a.stunden.append(dict(fahrlehrer_id=l, fahrzeug_id=fz, anhaenger_id=anh, begleitfahrzeug_id=bg,
                              stundenart_id=STUNDENART_ID[art],
                              beginn=datetime.combine(stag, SLOTS[k]), dauer_min=dauer, status=status))
        if status == "durchgeführt":
            geleistet += dauer / 45
            if art in offen:
                offen[art] = max(0.0, offen[art] - dauer / 45)
        tag = naechster_fahrtag(plan, stag)

# --- Erstausbildungen
for _ in range(ANZAHL_SCHUELER):
    klasse = gewichtete_wahl(list(KLASSEN_ANTEIL), list(KLASSEN_ANTEIL.values()))
    beginn = zufallsdatum_mit_saison(START, ENDE - timedelta(days=45))
    bf17 = klasse in BF17_MOEGLICH and rng.random() < ANTEIL_BF17
    alter = float(rng.uniform(16.55, 17.3)) if bf17 else startalter(klasse)   # BF17: Beginn ab 16½ (R14)
    sid = neuer_schueler(alter, beginn)
    if klasse in VORAUSSETZUNG:
        vorbesitz_anlegen(sid, klasse, beginn)
    simuliere(neue_ausbildung(sid, klasse, beginn, alter, bf17))

# --- Folgeausbildungen (BE oder A2 nach bestandener Klasse B)
for a in [a for a in list(ausbildungen) if a.klasse == "B" and a.praxis_bestanden_am]:
    if rng.random() < ANTEIL_FOLGEAUSBILDUNG:
        beginn = a.praxis_bestanden_am + timedelta(days=int(rng.integers(30, 240)))
        if beginn <= ENDE - timedelta(days=45):
            klasse = str(rng.choice(["BE", "A2"]))
            geburt = schueler[a.schueler_id - 1]["geburtsdatum"]      # nach BF17: BE und A2 erst ab 18 (R14)
            beginn = max(beginn, geburt + relativedelta(years=MINDESTALTER[klasse], months=-6))
        if beginn <= ENDE - timedelta(days=45):
            alter = a.alter + (beginn - a.beginn).days / 365.25
            simuliere(neue_ausbildung(a.schueler_id, klasse, beginn, alter))

print(f"{len(schueler)} Schüler, {len(ausbildungen)} Ausbildungen, "
      f"{sum(len(a.stunden) for a in ausbildungen)} Fahrstunden, "
      f"{sum(len(a.pruefungen) for a in ausbildungen)} Prüfungen")

# %% [markdown]
# ### Zahlungen
#
# Die Fahrschule rechnet monatlich ab: Alles, was in einem Monat angefallen ist (Grundbetrag zu Beginn,
# durchgeführte und nicht wahrgenommene Fahrstunden, Vorstellung und Prüfgebühr je Prüfungsversuch), wird
# im Folgemonat bezahlt. Wer ein Lastschriftmandat (IBAN) hat, zahlt meist per Lastschrift. Säumige Zahler
# zahlen nur einen Teil oder gar nicht, so entstehen offene Posten. Was eine Ausbildung kostet, steht nicht
# in der Datenbank, die Sicht `v_kontostand` rechnet es aus den Preisen nach.

# %%
zahlungen: list[dict] = []
SAEUMIG = {s["schueler_id"] for s in schueler if rng.random() < ANTEIL_SAEUMIG}

def forderungen(a: Ausbildung) -> list[tuple[date, float]]:
    posten = [(a.beginn, preis(a.klasse, "Grundbetrag", a.beginn))]
    art_name = {v: k for k, v in STUNDENART_ID.items()}
    for s in a.stunden:
        if s["status"] != "abgesagt":
            tag = s["beginn"].date()
            posten.append((tag, preis(a.klasse, "Fahrstunde", tag, art_name[s["stundenart_id"]]) * s["dauer_min"] / 45))
    for p in a.pruefungen:
        posten.append((p["datum"], preis(a.klasse, f"Vorstellung {p['art']}", p["datum"])
                       + preis(a.klasse, f"Prüfgebühr {p['art']}", p["datum"])))
    return posten

for a in ausbildungen:
    mit_iban = schueler[a.schueler_id - 1]["iban"] is not None
    je_monat: dict[tuple[int, int], float] = {}
    for tag, betrag in forderungen(a):
        je_monat[(tag.year, tag.month)] = je_monat.get((tag.year, tag.month), 0.0) + betrag
    for (jahr, monat), betrag in sorted(je_monat.items()):
        faellig = date(jahr + monat // 12, monat % 12 + 1, 1)          # erster Tag des Folgemonats
        zahltag = faellig + timedelta(days=int(rng.integers(2, 20)))
        if a.schueler_id in SAEUMIG:
            if rng.random() < 0.5:
                continue                                                  # Rechnung bleibt offen
            betrag *= float(rng.choice([0.5, 0.7]))                       # nur ein Teil bezahlt
            zahltag += timedelta(days=int(rng.integers(20, 60)))
        if zahltag > ENDE:
            continue                                                      # Datenstand: noch nicht bezahlt
        if mit_iban and rng.random() < 0.9:
            zahlart = "Lastschrift"
        else:
            zahlart = str(gewichtete_wahl(["Überweisung", "bar", "EC-Karte"], [0.7, 0.15, 0.15]))
        zahlungen.append(dict(ausbildung_id=a.id, datum=zahltag, betrag=round(betrag, 2), zahlart=zahlart))

print(f"{len(zahlungen)} Zahlungen, Summe {sum(z['betrag'] for z in zahlungen):,.2f} €, "
      f"{len(SAEUMIG)} säumige Zahler")

# %% [markdown]
# ## Teil 6 · Unsauberkeiten einbauen
#
# Die Mengen kommen aus `UNSAUBER` in Teil 1. Alles, was hier verändert wird, steht im Bericht (Teil 7),
# damit wir in BINT nachweisen können, dass die Aufbereitung alles gefunden hat.

# %%
bericht: dict = {"seed": SEED, "zeitraum": [str(START), str(ENDE)], "unsauberkeiten": {}}

# Jede Unsauberkeit trifft andere Schüler (disjunkte Auswahl). So stimmen die Mengen im Bericht genau.
_reihenfolge = iter(rng.permutation(len(schueler)))

def zufaellige_schueler(n: int) -> list[dict]:
    return [schueler[int(next(_reihenfolge))] for _ in range(n)]

for s in zufaellige_schueler(UNSAUBER["telefon_fehlt"]):
    s["telefon"] = None
for s in zufaellige_schueler(UNSAUBER["email_fehlt"]):
    s["email"] = None
for s in zufaellige_schueler(UNSAUBER["email_ohne_at"]):
    s["email"] = s["email"].replace("@", "")
for s in zufaellige_schueler(UNSAUBER["telefon_international"]):
    s["telefon"] = "+49 " + s["telefon"][1:]
_bf17_schueler = {a.schueler_id for a in ausbildungen if a.bf17}
_ausreisser = []
while len(_ausreisser) < UNSAUBER["ausreisser_alter"]:            # nicht bei BF17 (wäre widersprüchlich)
    s = schueler[int(next(_reihenfolge))]
    if s["schueler_id"] not in _bf17_schueler:
        _ausreisser.append(s)
for s in _ausreisser:
    s["geburtsdatum"] = s["angemeldet_am"] - timedelta(days=int(rng.uniform(66, 78) * 365.25))

# Dubletten: Bei Folgeausbildungen meldet sich der Schüler neu an und bekommt einen zweiten Datensatz
folge = [a for a in ausbildungen if any(b.schueler_id == a.schueler_id and b.id < a.id for b in ausbildungen)]
dubletten = []
for a in folge[:UNSAUBER["dubletten_schueler"]]:
    alt = schueler[a.schueler_id - 1]
    neu = dict(alt, schueler_id=len(schueler) + 1, angemeldet_am=a.beginn)
    schueler.append(neu)
    a.schueler_id = neu["schueler_id"]
    dubletten.append((alt["schueler_id"], neu["schueler_id"]))
    if a.klasse in VORAUSSETZUNG:          # der neue Datensatz bringt den Führerschein vom alten mit (R16)
        fe = VORAUSSETZUNG[a.klasse][0]
        vorbesitz[(neu["schueler_id"], fe)] = fahrerlaubnis_seit(alt["schueler_id"], fe)

bericht["unsauberkeiten"] = dict(UNSAUBER, dubletten_paare=dubletten)

# %% [markdown]
# ### Nachweise und Begleitpersonen
#
# Zur Prüfung braucht man einen höchstens 2 Jahre alten Sehtest und einen Erste-Hilfe-Kurs (unbegrenzt
# gültig, R13). Wer eine Erweiterung (BE) macht, hat beides schon für den ersten Führerschein vorgelegt. Die meisten
# erledigen die Nachweise kurz vor oder nach der Anmeldung. Liegen die Prüfungen mehr als 2 Jahre nach dem Sehtest,
# braucht der Schüler einen neuen. Wer noch keine Prüfung hatte, hat manchmal noch nicht alles eingereicht.
#
# Beim begleiteten Fahren (BF17) trägt jede Ausbildung ein oder zwei Begleitpersonen ein, meist die Eltern:
# mindestens 30 Jahre alt und seit mindestens 5 Jahren im Besitz der Klasse B (R15).

# %%
nachweise: list[dict] = []
begleitpersonen: list[dict] = []

for s in schueler:
    eigene = [a for a in ausbildungen if a.schueler_id == s["schueler_id"] and a.klasse not in VORAUSSETZUNG]
    if not eigene:
        continue                                                     # nur Erweiterung: Nachweise liegen schon vor
    beginn0 = min(a.beginn for a in eigene)
    pruef_tage = sorted(p["datum"] for a in eigene for p in a.pruefungen)
    vorher = rng.random() < ANTEIL_NACHWEISE_VORHER
    def termin(spaetestens: date) -> date:
        frueh = beginn0 - timedelta(days=120) if vorher else beginn0
        spaet = min(spaetestens, beginn0 if vorher else beginn0 + timedelta(days=30), ENDE)
        return zufallsdatum(frueh, spaet) if frueh <= spaet else spaetestens
    # Erste Hilfe: einmal, vor der ersten Prüfung
    if pruef_tage or rng.random() < 0.85:
        tag = termin(pruef_tage[0] - timedelta(days=1) if pruef_tage else ENDE)
        nachweise.append(dict(schueler_id=s["schueler_id"], nachweisart_id=NACHWEISART_ID["Erste-Hilfe-Kurs"],
                              datum=tag, ausgestellt_von=str(rng.choice(ERSTE_HILFE))))
    # Sehtest: muss am Tag jeder Prüfung jünger als 2 Jahre sein, sonst ein neuer
    sehtest = None
    if not pruef_tage and rng.random() < 0.85:
        sehtest = termin(ENDE)
        nachweise.append(dict(schueler_id=s["schueler_id"], nachweisart_id=NACHWEISART_ID["Sehtest"],
                              datum=sehtest, ausgestellt_von=str(rng.choice(OPTIKER))))
    for tag in pruef_tage:
        if sehtest is not None and sehtest < tag and sehtest + SEHTEST_GUELTIG >= tag:
            continue
        sehtest = (termin(tag - timedelta(days=1)) if sehtest is None
                   else tag - timedelta(days=int(rng.integers(7, 40))))         # erneuter Sehtest kurz vorher
        nachweise.append(dict(schueler_id=s["schueler_id"], nachweisart_id=NACHWEISART_ID["Sehtest"],
                              datum=sehtest, ausgestellt_von=str(rng.choice(OPTIKER))))

for a in ausbildungen:
    if not a.bf17:
        continue
    nachname = schueler[a.schueler_id - 1]["nachname"]
    for i in range(1 if rng.random() < 0.4 else 2):                  # ein oder zwei Elternteile
        alter_bp = float(rng.uniform(38, 56))
        geburt = a.beginn - timedelta(days=int(alter_bp * 365.25))
        begleitpersonen.append(dict(
            ausbildung_id=a.id,
            vorname=fake.first_name_female() if i == 0 else fake.first_name_male(),
            nachname=nachname, geburtsdatum=geburt,
            fuehrerschein_b_seit=geburt + timedelta(days=int(rng.uniform(18, 25) * 365.25))))

print(f"{len(nachweise)} Nachweise, {sum(a.bf17 for a in ausbildungen)} Ausbildungen mit BF17, "
      f"{len(begleitpersonen)} Begleitpersonen")
bericht["auffaelligkeiten"] = {
    "neuer_fahrlehrer": {"nr": NEUER_FAHRLEHRER, "eintritt": NEU_EINTRITT, "einarbeitung_tage": EINARBEITUNG_TAGE,
                         "faktor": EINARBEITUNG_FAKTOR},
    "austretender_fahrlehrer": {"nr": AUSTRETENDER_FAHRLEHRER, "austritt": AUSTRITT},
    "fahrzeug_unfall": {"fahrzeug_id": unfall_fahrzeug[0], "kennzeichen": unfall_fahrzeug[1], "ausser_betrieb_ab": unfall_tag},
    "saeumige_zahler": sorted(SAEUMIG),
    "bf17_ausbildungen": sum(a.bf17 for a in ausbildungen),
    "sonder_absagen": SONDER_ABSAGEN,
    "fahrlehrer_effekte": {nr: {k: round(v, 3) for k, v in e.items()} for nr, e in FAHRLEHRER_EFFEKT.items()},
    "frueh_schickender_fahrlehrer": FRUEH_SCHICKER,
    "gruendlicher_fahrlehrer": GRUENDLICHER,
    "aeltere_schueler_bei_fahrlehrer": ALTERE_BEVORZUGT,
}

# %% [markdown]
# ## Teil 7 · Export als CSV
#
# Eine Datei je Tabelle, mit IDs, in der Reihenfolge, in der sie geladen werden müssen.
# Prüfungen sind zeitlich sortiert, weil die Trigger R2, R3 und R9 auf frühere Versuche schauen.

# %%
OUT.mkdir(exist_ok=True)

tab = {}
tab["ort"] = pd.DataFrame([dict(ort_id=i + 1, plz=o[0], ortsname=o[1]) for i, o in enumerate(ORTE)])
tab["fahrschueler"] = pd.DataFrame(schueler)
nachweise.sort(key=lambda n: (n["datum"], n["schueler_id"]))
tab["nachweis"] = pd.DataFrame([dict(nachweis_id=i + 1, **n) for i, n in enumerate(nachweise)])
tab["vorbesitz"] = pd.DataFrame([dict(schueler_id=sid, fahrerlaubnisklasse_id=FAHRERLAUBNISKLASSE_ID[fe], erteilt_am=d)
                                 for (sid, fe), d in sorted(vorbesitz.items())])
tab["fahrlehrer"] = pd.DataFrame([dict(fahrlehrer_id=l[0], vorname=l[1], nachname=l[2], eintritt_am=l[3],
                                       austritt_am=l[4]) for l in FAHRLEHRER])
tab["fahrzeug"] = pd.DataFrame([dict(fahrzeug_id=f[0], kennzeichen=f[1], fahrzeugart=f[2], marke=f[3], modell=f[4],
                                     getriebe=f[5], in_betrieb_ab=f[7], in_betrieb_bis=f[8])
                                for f in FAHRZEUGE])
tab["fahrzeug_klasse"] = pd.DataFrame([dict(fahrzeug_id=f[0], klasse_id=KLASSE_ID[k]) for f in FAHRZEUGE for k in f[6]])
tab["fahrlehrer_berechtigung"] = pd.DataFrame([dict(fahrlehrer_id=l[0], lehrberechtigung_id=LEHRBERECHTIGUNG_ID[b],
                                                    erteilt_am=l[3]) for l in FAHRLEHRER for b in l[5]])
tab["ausbildung"] = pd.DataFrame([dict(ausbildung_id=a.id, schueler_id=a.schueler_id, klasse_id=KLASSE_ID[a.klasse],
                                       stammfahrlehrer_id=a.stammlehrer, beginn_am=a.beginn, abbruch_am=a.abbruch_am,
                                       begleitetes_fahren=a.bf17)
                                  for a in ausbildungen])
tab["begleitperson"] = pd.DataFrame([dict(begleitperson_id=i + 1, **b) for i, b in enumerate(begleitpersonen)])
tab["theoriestunde"] = pd.DataFrame([dict(theoriestunde_id=t[0], thema_id=t[1], fahrlehrer_id=t[2],
                                          beginn=datetime.combine(t[3], SLOTS[THEORIE_SLOTS[0]]), dauer_min=90)
                                     for t in theoriestunden])
tab["anwesenheit"] = pd.DataFrame([dict(ausbildung_id=a.id, theoriestunde_id=t) for a in ausbildungen
                                   for t in sorted(a.anwesenheit)])
stunden = [dict(ausbildung_id=a.id, **s) for a in ausbildungen for s in a.stunden]
stunden.sort(key=lambda s: s["beginn"])
tab["fahrstunde"] = pd.DataFrame([dict(fahrstunde_id=i + 1, **s) for i, s in enumerate(stunden)])
pruef = [dict(ausbildung_id=a.id, **p) for a in ausbildungen for p in a.pruefungen]
pruef.sort(key=lambda p: (p["datum"], p["uhrzeit"]))
tab["pruefung"] = pd.DataFrame([dict(pruefung_id=i + 1, **p) for i, p in enumerate(pruef)])
zahlungen.sort(key=lambda z: (z["datum"], z["ausbildung_id"]))
tab["zahlung"] = pd.DataFrame([dict(zahlung_id=i + 1, **z) for i, z in enumerate(zahlungen)])

for spalte in ("fahrlehrer_id", "fahrzeug_id", "anhaenger_id", "begleitfahrzeug_id"):    # leere IDs bleiben leer statt 0.0
    tab["pruefung"][spalte] = tab["pruefung"][spalte].astype("Int64")
for spalte in ("anhaenger_id", "begleitfahrzeug_id"):
    tab["fahrstunde"][spalte] = tab["fahrstunde"][spalte].astype("Int64")
tab["fahrzeug"]["getriebe"] = tab["fahrzeug"]["getriebe"].astype("object")

LADEREIHENFOLGE = ["ort", "fahrschueler", "nachweis", "vorbesitz", "fahrlehrer", "fahrzeug", "fahrzeug_klasse",
                   "fahrlehrer_berechtigung", "theoriestunde", "ausbildung", "begleitperson", "anwesenheit",
                   "fahrstunde", "pruefung", "zahlung"]
for name in LADEREIHENFOLGE:
    tab[name].to_csv(OUT / f"{name}.csv", index=False)

bericht["zeilen"] = {name: int(len(tab[name])) for name in LADEREIHENFOLGE}
(OUT / "bericht.json").write_text(json.dumps(bericht, indent=2, ensure_ascii=False, default=str), encoding="utf-8")
print(json.dumps(bericht["zeilen"], indent=2))

# %% [markdown]
# ### Daten herunterladen
#
# In Colab lädt diese Zelle alle CSV-Dateien und den Bericht als **ZIP** herunter. Außerhalb von Colab
# (z. B. PyCharm) liegen die Dateien einfach im Ordner `musterdaten_csv`.

# %%
import shutil

shutil.make_archive("musterdaten_csv", "zip", OUT)
try:
    from google.colab import files
    files.download("musterdaten_csv.zip")
except ImportError:
    print(f"Nicht in Colab: CSV-Dateien liegen in {OUT.resolve()}, als ZIP in {Path('musterdaten_csv.zip').resolve()}")

# %% [markdown]
# ## Teil 8 · Prüfung: Regeln und Muster
#
# Erst prüfen wir, dass die Daten alle Regeln einhalten (sonst lehnt die Datenbank sie beim Laden ab).
# Dann zeigen wir die eingebauten Muster in Zahlen, als Nachweis für die Dokumentation.

# %%
fs = tab["fahrstunde"].merge(tab["ausbildung"], on="ausbildung_id")
fs["ende"] = fs["beginn"] + pd.to_timedelta(fs["dauer_min"], unit="m")
pr = tab["pruefung"].merge(tab["ausbildung"], on="ausbildung_id")
pr["zeit"] = pd.to_datetime(pr["datum"].astype(str) + " " + pr["uhrzeit"].astype(str))
zugelassen = set(zip(tab["fahrzeug_klasse"]["fahrzeug_id"], tab["fahrzeug_klasse"]["klasse_id"]))
fz_art = dict(zip(tab["fahrzeug"]["fahrzeug_id"], tab["fahrzeug"]["fahrzeugart"]))
fz_getriebe = dict(zip(tab["fahrzeug"]["fahrzeug_id"], tab["fahrzeug"]["getriebe"]))
lb_der_klasse = {KLASSE_ID[k]: LEHRBERECHTIGUNG_ID[b] for k, b in LEHRBERECHTIGUNG.items()}
berechtigt = set(zip(tab["fahrlehrer_berechtigung"]["fahrlehrer_id"], tab["fahrlehrer_berechtigung"]["lehrberechtigung_id"]))
mit_anhaenger_ids = {KLASSE_ID[k] for k in MIT_ANHAENGER}
mit_begleit_ids = {KLASSE_ID[k] for k in MIT_BEGLEITFAHRZEUG}

def einsatz_verstoesse(df: pd.DataFrame) -> tuple[int, int, int, int]:
    """Zählt Verstöße gegen R4, R5, R11 und R20 in Fahrstunden oder Praxisprüfungen (R5 bei Fahrstunden mit Stundenart)."""
    r4 = sum((l, lb_der_klasse[k]) not in berechtigt for l, k in zip(df["fahrlehrer_id"], df["klasse_id"]))
    r5 = sum((fz, k) not in zugelassen or fz_art[fz] == "Anhänger" for fz, k in zip(df["fahrzeug_id"], df["klasse_id"]))
    if "stundenart_id" in df:
        r5 += int(((df["stundenart_id"] == STUNDENART_ID["Schaltwagen"])
                   & (df["fahrzeug_id"].map(fz_getriebe) != "Schaltgetriebe")).sum())
        r5 += int(((df["klasse_id"] == KLASSE_ID["AM"])                     # AM: keine Sonderfahrten
                   & (df["stundenart_id"] != STUNDENART_ID["Übungsfahrt"])).sum())
    r11 = sum((pd.isna(anh) or fz_art[anh] != "Anhänger" or (anh, k) not in zugelassen) if k in mit_anhaenger_ids
              else pd.notna(anh) for anh, k in zip(df["anhaenger_id"], df["klasse_id"]))
    r20 = sum((pd.isna(bg) or fz_art[bg] not in ("Pkw", "Motorrad") or bg == fz) if k in mit_begleit_ids
              else pd.notna(bg) for bg, fz, k in zip(df["begleitfahrzeug_id"], df["fahrzeug_id"], df["klasse_id"]))
    return int(r4), int(r5), int(r11), int(r20)

def ueberschneidungen(df: pd.DataFrame, nach: str) -> int:
    d = df[df["status"] != "abgesagt"].sort_values([nach, "beginn"])
    bisher_spaetestes_ende = d.groupby(nach)["ende"].transform(lambda e: e.shift().cummax())
    return int((d["beginn"] < bisher_spaetestes_ende).sum())

praxis_ok = pr[pr["art"] == "Praxis"]
theorie_ok = pr[(pr["art"] == "Theorie") & pr["bestanden"]].groupby("ausbildung_id")["zeit"].min()
nach_bestehen = pr.sort_values("zeit").groupby(["ausbildung_id", "art"])["bestanden"].apply(
    lambda b: int(b.cumsum().shift(fill_value=0).gt(0).sum()))
naechster = pr.sort_values("zeit").groupby(["ausbildung_id", "art"])["datum"].shift(-1)
r9 = pr.sort_values("zeit").assign(naechster=naechster)
r9 = r9[(~r9["bestanden"]) & r9["naechster"].notna()]
ende_r8 = tab["ausbildung"].set_index("ausbildung_id")["abbruch_am"].combine_first(
    praxis_ok[praxis_ok["bestanden"]].set_index("ausbildung_id")["datum"])
fs_r4, fs_r5, fs_r11, fs_r20 = einsatz_verstoesse(fs)
pr_r4, pr_r5, pr_r11, pr_r20 = einsatz_verstoesse(praxis_ok)
# R6 je Fahrzeug: gefahrenes Fahrzeug und Begleitfahrzeug zusammen, ein Pkw ist nie gleichzeitig beides
fz_einsatz = pd.concat([fs.assign(fz=fs["fahrzeug_id"]),
                        fs[fs["begleitfahrzeug_id"].notna()].assign(fz=fs["begleitfahrzeug_id"])])
iban_je_ausbildung = tab["ausbildung"].merge(tab["fahrschueler"], on="schueler_id").set_index("ausbildung_id")["iban"]

# R13: für jede Prüfung (außer Erweiterungen) ein Erste-Hilfe-Kurs davor und ein Sehtest, der höchstens 2 Jahre alt ist
_nw = tab["nachweis"]
_klasse_name = {v: k for k, v in KLASSE_ID.items()}
def nachweise_ok(sid: int, tag: date) -> bool:
    eigene = _nw[(_nw["schueler_id"] == sid) & (_nw["datum"] < tag)]
    eh = (eigene["nachweisart_id"] == NACHWEISART_ID["Erste-Hilfe-Kurs"]).any()
    st = any(d + SEHTEST_GUELTIG >= tag for d in eigene.loc[eigene["nachweisart_id"] == NACHWEISART_ID["Sehtest"], "datum"])
    return bool(eh and st)
r13 = sum(not nachweise_ok(p["schueler_id"], p["datum"]) for _, p in pr.iterrows()
          if _klasse_name[p["klasse_id"]] not in VORAUSSETZUNG)
# R17–R19: Theorieunterricht
_ts = tab["theoriestunde"].set_index("theoriestunde_id")
_thema_lb = {t: ("B" if t in ZUSATZSTOFF["B"] else "A" if t in ZUSATZSTOFF["A"] else None) for t in range(1, 19)}
_anw = tab["anwesenheit"].join(_ts, on="theoriestunde_id").merge(tab["ausbildung"], on="ausbildung_id")
_anw["klasse"] = _anw["klasse_id"].map(_klasse_name)
_anw["tag"] = _anw["beginn"].dt.date
r17 = 0
for _, p in pr[pr["art"] == "Theorie"].iterrows():
    k = _klasse_name[p["klasse_id"]]
    vorher = _anw[(_anw["ausbildung_id"] == p["ausbildung_id"]) & (_anw["tag"] < p["datum"])]
    grund = vorher.loc[vorher["thema_id"].isin(GRUNDSTOFF), "thema_id"].nunique()
    zusatz = vorher.loc[~vorher["thema_id"].isin(GRUNDSTOFF), "thema_id"].nunique()
    r17 += grund < THEORIE_PFLICHT[k][0] or zusatz < THEORIE_PFLICHT[k][1]
_ts_ende = _ts["beginn"] + pd.to_timedelta(_ts["dauer_min"], unit="m")
_b, _e = np.sort(_ts["beginn"].values), np.sort(_ts_ende.values)
r18 = (int((_b[1:] < _e[:-1]).sum())                                                           # ein Raum
       + sum(_thema_lb[t] is not None and (l, LEHRBERECHTIGUNG_ID[_thema_lb[t]]) not in berechtigt
             for t, l in zip(_ts["thema_id"], _ts["fahrlehrer_id"]))
       + sum(((fs["fahrlehrer_id"] == l) & (fs["status"] != "abgesagt") & (fs["beginn"] < e) & (fs["ende"] > b)).any()
             for l, b, e in zip(_ts["fahrlehrer_id"], _ts["beginn"], _ts_ende)))
r19 = (int((~_anw["klasse"].isin(THEORIE_NOETIG)).sum())
       + int((_anw["tag"] < _anw["beginn_am"]).sum())
       + int(sum(pd.notna(ab) and t > ab for t, ab in zip(_anw["tag"], _anw["abbruch_am"])))
       + int(sum(_thema_lb[t] is not None and _thema_lb[t] != LEHRBERECHTIGUNG[k]
                 for t, k in zip(_anw["thema_id"], _anw["klasse"])))
       + sum(((fs["schueler_id"] == s_) & (fs["status"] != "abgesagt") & (fs["beginn"] < b + pd.Timedelta(minutes=90))
              & (fs["ende"] > b)).any() for s_, b in zip(_anw["schueler_id"], _anw["beginn"])))

# R16: Praxis bei Klassen mit Voraussetzung erst, wenn die Fahrerlaubnis lange genug besteht
_vb = {(v["schueler_id"], v["fahrerlaubnisklasse_id"]): v["erteilt_am"] for _, v in tab["vorbesitz"].iterrows()}
_fe_id = {k: FAHRERLAUBNISKLASSE_ID[v] for k, v in FAHRERLAUBNIS.items()}
_bestanden = {}
for _, p in pr[(pr["art"] == "Praxis") & pr["bestanden"]].sort_values("datum").iterrows():
    _bestanden.setdefault((p["schueler_id"], _fe_id[_klasse_name[p["klasse_id"]]]), p["datum"])
def _seit(sid: int, fe_id: int):
    tage = [d for d in (_vb.get((sid, fe_id)), _bestanden.get((sid, fe_id))) if d is not None]
    return min(tage) if tage else None
r16 = 0
for _, p in pr[pr["art"] == "Praxis"].iterrows():
    k = _klasse_name[p["klasse_id"]]
    if k in VORAUSSETZUNG:
        fe, monate = VORAUSSETZUNG[k]
        seit = _seit(p["schueler_id"], FAHRERLAUBNISKLASSE_ID[fe])
        r16 += seit is None or seit + relativedelta(months=monate) > p["datum"]
# R14: Beginn höchstens 6 Monate, Theorie 3 Monate, Praxis 1 Monat vor dem Mindestalter
_geb = dict(zip(tab["fahrschueler"]["schueler_id"], tab["fahrschueler"]["geburtsdatum"]))
def mindestalter_am(row) -> date:
    jahre = 17 if row["begleitetes_fahren"] else MINDESTALTER[_klasse_name[row["klasse_id"]]]
    return _geb[row["schueler_id"]] + relativedelta(years=jahre)
r14 = (sum(row["beginn_am"] < mindestalter_am(row) - relativedelta(months=6) for _, row in tab["ausbildung"].iterrows())
       + sum(p["datum"] < mindestalter_am(p) - relativedelta(months=3 if p["art"] == "Theorie" else 1)
             for _, p in pr.iterrows()))
# R15: BF17 nur in erlaubten Klassen, Begleitpersonen gültig, bei Praxis mindestens eine eingetragen
_bp = tab["begleitperson"].merge(tab["ausbildung"], on="ausbildung_id")
r15 = (int((tab["ausbildung"]["begleitetes_fahren"]
            & ~tab["ausbildung"]["klasse_id"].map(_klasse_name).isin(BF17_MOEGLICH)).sum())
       + int((~_bp["begleitetes_fahren"]).sum())
       + sum(b["geburtsdatum"] > b["beginn_am"] - relativedelta(years=30)
             or b["fuehrerschein_b_seit"] > b["beginn_am"] - relativedelta(years=5) for _, b in _bp.iterrows())
       + int((pr["begleitetes_fahren"] & (pr["art"] == "Praxis")
              & ~pr["ausbildung_id"].isin(tab["begleitperson"]["ausbildung_id"])).sum()))

# R21: Während einer Praxisprüfung (90 Minuten) haben Fahrlehrer, Schüler und Fahrzeuge keinen anderen Termin
def belegte_paare(df: pd.DataFrame) -> pd.DataFrame:
    """Eine Zeile je belegter Person oder belegtem Fahrzeug."""
    rollen = {"fahrlehrer_id": "l", "schueler_id": "s", "fahrzeug_id": "f", "anhaenger_id": "f", "begleitfahrzeug_id": "f"}
    teile = [df[["nr", "von", "bis"]].assign(wer=[f"{r}{int(x)}" if pd.notna(x) else None for x in df[sp]])
             for sp, r in rollen.items() if sp in df]
    return pd.concat(teile).dropna(subset=["wer"])
_90min = pd.Timedelta(minutes=90)
_px = belegte_paare(praxis_ok.assign(nr=praxis_ok["pruefung_id"], von=praxis_ok["zeit"], bis=praxis_ok["zeit"] + _90min))
_fx = belegte_paare(fs[fs["status"] != "abgesagt"].assign(nr=lambda d: -d["fahrstunde_id"], von=lambda d: d["beginn"],
                                                         bis=lambda d: d["ende"]))
_tx = belegte_paare(tab["theoriestunde"].assign(nr=0, von=lambda d: d["beginn"], bis=lambda d: d["beginn"] + _90min))
_paar = _px.merge(pd.concat([_px, _fx, _tx]), on="wer", suffixes=("", "_2"))
r21 = int(((_paar["nr"] != _paar["nr_2"]) & (_paar["von"] < _paar["bis_2"]) & (_paar["bis"] > _paar["von_2"])).sum()
          + (fs["stundenart_id"] == STUNDENART_ID["Prüfungsfahrt"]).sum())

regeln = {
    "R1 Theorie ohne / Praxis mit Lehrer und Fahrzeug": int(
        ((pr["art"] == "Theorie") & (pr["fahrlehrer_id"].notna() | pr["fahrzeug_id"].notna())).sum()
        + ((pr["art"] == "Praxis") & (pr["fahrlehrer_id"].isna() | pr["fahrzeug_id"].isna())).sum()),
    "R2 Theorie nur, wo nötig; Praxis erst nach bestandener Theorie": int(sum(
        1 for _, p in praxis_ok.iterrows()
        if _klasse_name[p["klasse_id"]] in THEORIE_NOETIG
        and (p["ausbildung_id"] not in theorie_ok or not theorie_ok[p["ausbildung_id"]].date() < p["datum"]))
        + sum(1 for _, p in pr.iterrows() if p["art"] == "Theorie" and _klasse_name[p["klasse_id"]] not in THEORIE_NOETIG)),
    "R16 vorausgesetzte Fahrerlaubnis lange genug vorhanden": r16,
    "R17 Theorieprüfung erst nach dem Pflichtunterricht": int(r17),
    "R18 Theoriestunden: ein Raum, Lehrer berechtigt, keine Fahrstunde zugleich": int(r18),
    "R19 Anwesenheit passt zur Ausbildung, keine Fahrstunde zugleich": int(r19),
    "R3 kein Versuch nach Bestehen": int(nach_bestehen.sum()),
    "R4 Fahrlehrer hat die Lehrberechtigung (Fahrstunden, Praxisprüfungen)": fs_r4 + pr_r4,
    "R5 Fahrzeug für die Klasse zugelassen (Fahrstunden, Praxisprüfungen)": fs_r5 + pr_r5,
    "R6 Überschneidung je Fahrlehrer": ueberschneidungen(fs, "fahrlehrer_id"),
    "R6 Überschneidung je Fahrzeug (auch als Begleitfahrzeug)": ueberschneidungen(fz_einsatz, "fz"),
    "R6 Überschneidung je Anhänger": ueberschneidungen(fs[fs["anhaenger_id"].notna()], "anhaenger_id"),
    "R7 Dauer und Status gültig": int((~fs["dauer_min"].isin([45, 90])).sum()
                                      + (~fs["status"].isin(["durchgeführt", "abgesagt", "nicht erschienen"])).sum()),
    "R8 Fahrstunden nur zwischen Beginn und Abbruch/Bestehen": int(
        (fs["beginn"].dt.date < fs["beginn_am"]).sum()
        + sum(1 for _, s in fs.iterrows()
              if pd.notna(ende_r8.get(s["ausbildung_id"])) and s["beginn"].date() > ende_r8[s["ausbildung_id"]])),
    "R9 14 Tage nach Fehlversuch": int(((r9["naechster"] - r9["datum"]).apply(lambda d: d.days) < 14).sum()),
    "R10 Überschneidung je Schüler (Fahrstunden)": ueberschneidungen(fs, "schueler_id"),
    "R10 zwei Prüfungen gleichzeitig je Schüler": int(pr.duplicated(["schueler_id", "zeit"]).sum()),
    "R11 Anhänger genau bei BE (Fahrstunden, Praxisprüfungen)": fs_r11 + pr_r11,
    "R20 Begleitfahrzeug genau bei Zweirädern (Fahrstunden, Praxisprüfungen)": fs_r20 + pr_r20,
    "R21 während einer Praxisprüfung kein anderer Termin für Fahrlehrer, Schüler und Fahrzeuge": r21,
    "R13 Sehtest (max. 2 Jahre) und Erste Hilfe vor jeder Prüfung": r13,
    "R14 Ausbildung und Prüfungen nicht zu früh für das Mindestalter": r14,
    "R15 begleitetes Fahren: Klasse, Begleitperson (30 J., 5 J. Führerschein), vor Praxis eingetragen": r15,
    "R12 Lastschrift nur mit IBAN": int(((tab["zahlung"]["zahlart"] == "Lastschrift")
                                         & tab["zahlung"]["ausbildung_id"].map(iban_je_ausbildung).isna()).sum()),
}
for regel, verstoesse in regeln.items():
    print(f"{'OK ' if verstoesse == 0 else 'FEHLER'}  {regel}: {verstoesse}")
assert all(v == 0 for v in regeln.values()), "Mindestens eine Regel ist verletzt – Daten nicht laden!"

# %%
# Musternachweis: Diese Tabellen zeigen, ob die Annahmen aus Teil 1 in den Daten ankommen.
durch = fs[fs["status"] == "durchgeführt"]
print("\nFahrstunden je Wochentag:\n", durch["beginn"].dt.day_name().value_counts())
print("\nFahrstunden je Uhrzeit:\n", durch["beginn"].dt.hour.value_counts().sort_index())
print("\nAnmeldungen je Monat:\n", pd.to_datetime(tab["fahrschueler"]["angemeldet_am"]).dt.month.value_counts().sort_index())

bestanden = pr[(pr["art"] == "Praxis") & pr["bestanden"]][["ausbildung_id", "datum"]]
einheiten = durch.merge(bestanden, on="ausbildung_id")
einheiten = einheiten[einheiten["beginn"].dt.date < einheiten["datum"]]
je_ausbildung = einheiten.groupby(["ausbildung_id", "stammfahrlehrer_id"])["dauer_min"].sum().div(45).reset_index()
erster = pr[pr["art"] == "Praxis"].sort_values("zeit").groupby("ausbildung_id").first()
print("\nJe Stammfahrlehrer: Einheiten bis zur bestandenen Prüfung (Mittel) und Bestehensquote im 1. Versuch")
print(pd.DataFrame({
    "einheiten_mittel": je_ausbildung.groupby("stammfahrlehrer_id")["dauer_min"].mean().round(1),
    "quote_1_versuch": erster.groupby("stammfahrlehrer_id")["bestanden"].mean().round(2),
    "ausbildungen": je_ausbildung.groupby("stammfahrlehrer_id").size(),
}))

# %%
# Nachweis der Ursachen: Durchfallquote je Klasse neben dem KBA-Wert und Bestehen nach Übungsgrad.
# "erwartet" ist der Mittelwert der berechneten Chancen, "beobachtet" das ausgewürfelte Ergebnis.
# Bei wenigen Prüfungen weicht "beobachtet" allein durch Zufall stark ab.
ursachen = pd.DataFrame(praxis_ursachen)
print("\nPraxis: Durchfallquote je Klasse und Versuch (1 = Erstprüfung, 2 = Wiederholung)")
_je = ursachen.groupby(["klasse", "versuch"]).agg(pruefungen=("chance", "size"), beobachtet=("bestanden", lambda b: 1 - b.mean()),
                                                  erwartet=("chance", lambda c: 1 - c.mean()))
_je["kba"] = [KBA_DURCHFALL[k]["Praxis"][v - 1] for k, v in _je.index]
print(_je.round(3).to_string())
print("\nPraxis: Anteil bestanden nach Übungsgrad (geleistete durch benötigte Einheiten)")
print(ursachen.groupby(pd.cut(ursachen["uebungsgrad"], [0, 0.85, 0.95, 1.05, 1.15, 9]), observed=False)
      .agg(pruefungen=("chance", "size"), bestanden=("bestanden", "mean"), chance=("chance", "mean")).round(2).to_string())

# %%
# Nachweis der Auffälligkeiten
print(f"\nAbsagequote je Monat (Winter höher, Glatteiswoche ab {SONDER_ABSAGEN[0][0]}):")
print(fs.assign(monat=fs["beginn"].dt.to_period("M")).groupby("monat")["status"]
        .apply(lambda s: round((s == "abgesagt").mean(), 3)).to_string())
ausb = tab["ausbildung"].merge(tab["fahrschueler"][["schueler_id", "geburtsdatum"]], on="schueler_id")
ausb["alter"] = (pd.to_datetime(ausb["beginn_am"]) - pd.to_datetime(ausb["geburtsdatum"])).dt.days / 365.25
print("\nAnteil Schüler ab 25 Jahren je Stammfahrlehrer (Fahrlehrer", ALTERE_BEVORZUGT, "soll auffallen):")
print(ausb.groupby("stammfahrlehrer_id")["alter"].apply(lambda a: round((a >= 25).mean(), 2)).to_string())
neu = je_ausbildung[je_ausbildung["stammfahrlehrer_id"] == NEUER_FAHRLEHRER].merge(
    tab["ausbildung"][["ausbildung_id", "beginn_am"]], on="ausbildung_id")
neu["phase"] = np.where(pd.to_datetime(neu["beginn_am"]) < pd.Timestamp(NEU_EINTRITT + timedelta(days=EINARBEITUNG_TAGE)),
                        "Einarbeitung", "danach")
print(f"\nNeuer Fahrlehrer {NEUER_FAHRLEHRER}: Einheiten bis Bestehen je Phase:")
print(neu.groupby("phase")["dauer_min"].agg(["mean", "count"]).round(1).to_string())
weg = fs[(fs["stammfahrlehrer_id"] == AUSTRETENDER_FAHRLEHRER) & (fs["beginn"].dt.date > AUSTRITT)]
print(f"\nFahrstunden von Schülern des ausgetretenen Fahrlehrers {AUSTRETENDER_FAHRLEHRER} nach dem Austritt: "
      f"{len(weg)}, davon mit Vertretung: {int((weg['fahrlehrer_id'] != AUSTRETENDER_FAHRLEHRER).sum())}")

# %% [markdown]
# ## Teil 9 · Direkt nach Supabase laden
#
# Mit `LADEN = True` schreibt das Skript die Daten am Ende direkt in die Supabase-Datenbank.
#
# **Mehrfach ausführen ist kein Problem.** Jeder Lauf ersetzt die Musterdaten komplett:
# 1. Alle Tabellen mit Musterdaten werden geleert (Klassen, Fahrerlaubnisklassen, Lehrberechtigungen, Themen, Nachweisarten, Stundenarten, Pflichtstunden und Preise bleiben).
# 2. Alle CSV-Dateien werden neu geladen, die Datenbank prüft dabei jede Zeile gegen R1–R21.
# 3. Die ID-Zähler werden hinter die geladenen IDs gesetzt.
#
# Alles läuft in **einer Transaktion**: Geht unterwegs etwas schief (falsches Passwort, Verbindung weg,
# eine Regel verletzt), wird alles zurückgerollt und die bisherigen Daten bleiben unverändert. Mit gleichem
# Seed entstehen exakt dieselben Daten, nach einem zweiten Lauf sieht die Datenbank also genauso aus wie vorher.
#
# ⚠️ Daten, die ihr **von Hand** in diese Tabellen eintragt, sind nach dem nächsten Lauf weg.
#
# **Passwort:** In Colab links auf das Schlüssel-Symbol („Secrets") klicken, einen Eintrag
# `SUPABASE_PASSWORT` anlegen und den Notebook-Zugriff erlauben. Sonst fragt das Skript bei jedem Lauf danach.
# Das Passwort steht nie im Code.

# %%
LADEN = True
DB_HOST = "aws-0-eu-west-2.pooler.supabase.com"   # Supabase -> Connect -> Session pooler
DB_PORT = 5432
DB_USER = "postgres.qwvcnqkiyzcuxhmxakez"

def supabase_passwort() -> str:
    try:
        from google.colab import userdata
        wert = userdata.get("SUPABASE_PASSWORT")
        if wert:
            return wert
    except Exception:
        pass                                          # nicht in Colab oder kein Secret hinterlegt
    import getpass
    return getpass.getpass("Supabase-Passwort: ")

if LADEN:
    try:
        import psycopg2
    except ImportError:
        import subprocess, sys
        subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", "psycopg2-binary"])
        import psycopg2

    conn = psycopg2.connect(host=DB_HOST, port=DB_PORT, dbname="postgres", user=DB_USER,
                            password=supabase_passwort(), sslmode="require", connect_timeout=15)
    try:
        with conn:                                    # eine Transaktion: COMMIT am Ende, ROLLBACK bei Fehler
            with conn.cursor() as cur:
                cur.execute("SET LOCAL lock_timeout = '15s'")   # nicht ewig warten, falls jemand die Tabellen sperrt
                cur.execute("SELECT kuerzel, klasse_id FROM fahrschule.ausbildungsklasse")
                assert dict(cur.fetchall()) == KLASSE_ID, "Klassen-IDs in der DB passen nicht zu KLASSE_ID"
                cur.execute("SELECT bezeichnung, stundenart_id FROM fahrschule.stundenart")
                assert dict(cur.fetchall()) == STUNDENART_ID, "Stundenart-IDs in der DB passen nicht zu STUNDENART_ID"
                cur.execute("SELECT kuerzel, lehrberechtigung_id FROM fahrschule.lehrberechtigung")
                assert dict(cur.fetchall()) == LEHRBERECHTIGUNG_ID, "Lehrberechtigungs-IDs passen nicht"
                cur.execute("SELECT bezeichnung, nachweisart_id FROM fahrschule.nachweisart")
                assert dict(cur.fetchall()) == NACHWEISART_ID, "Nachweisart-IDs passen nicht"
                cur.execute("SELECT kuerzel, fahrerlaubnisklasse_id FROM fahrschule.fahrerlaubnisklasse")
                assert dict(cur.fetchall()) == FAHRERLAUBNISKLASSE_ID, "Fahrerlaubnisklassen-IDs passen nicht"
                cur.execute("SELECT thema_id, nummer FROM fahrschule.thema")
                assert dict(cur.fetchall()) == {i: i for i in range(1, 19)}, "Themen-IDs passen nicht"

                cur.execute("TRUNCATE fahrschule.ausbildungsstand, "                # gespeicherter Stand hängt an ausbildung
                            + ", ".join(f"fahrschule.{t}" for t in LADEREIHENFOLGE) + " RESTART IDENTITY")
                for name in LADEREIHENFOLGE:
                    spalten = ", ".join(tab[name].columns)
                    with open(OUT / f"{name}.csv", encoding="utf-8") as f:
                        cur.copy_expert(f"COPY fahrschule.{name} ({spalten}) FROM STDIN WITH (FORMAT csv, HEADER true)", f)
                    id_spalte = tab[name].columns[0]
                    if name not in ("fahrlehrer_berechtigung", "fahrzeug_klasse", "vorbesitz", "anwesenheit"):   # ohne eigene ID-Spalte
                        cur.execute(f"SELECT setval(pg_get_serial_sequence('fahrschule.{name}', '{id_spalte}'), "
                                    f"(SELECT max({id_spalte}) FROM fahrschule.{name}))")
                    print(f"geladen: {name} ({len(tab[name])} Zeilen)")
                cur.execute("SELECT count(*) FROM fahrschule.ausbildungsstand")   # von den Triggern nachgezogen
                print(f"Ausbildungsstand gespeichert: {cur.fetchone()[0]} Zeilen")
        print("Fertig: Musterdaten in Supabase ersetzt.")
    finally:
        conn.close()                                  # Verbindung immer schließen (der Pooler hat nur 15 Plätze)
