# Bereitet die Musterdaten für Looker Studio auf: drei breite Tabellen (Fakten mit ihren Dimensionen),
# damit das Dashboard ohne Verknüpfungen in Looker auskommt. Eingabe: ../musterdaten_csv/*.csv
from pathlib import Path

import numpy as np
import pandas as pd

EIN = Path("musterdaten_csv")
AUS = Path("bi_csv")
AUS.mkdir(exist_ok=True)
STICHTAG = pd.Timestamp("2026-06-30")

lies = lambda n: pd.read_csv(EIN / f"{n}.csv")
ort, schueler, lehrer, fz, ausb, fs, pr = (lies(n) for n in
    ["ort", "fahrschueler", "fahrlehrer", "fahrzeug", "ausbildung", "fahrstunde", "pruefung"])
klasse = pd.DataFrame({"klasse_id": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
                       "klasse": ["B", "BE", "A2", "A", "AM", "A1", "B197", "B78", "A2-Aufstieg", "A-Aufstieg", "A80"]})
stundenart = pd.DataFrame({"stundenart_id": [1, 2, 3, 4, 5],
                           "stundenart": ["Übungsfahrt", "Überland", "Autobahn", "Dämmerung/Nacht", "Schaltwagen"],
                           "sonderfahrt": ["nein", "ja", "ja", "ja", "nein"]})
WOCHENTAG = ["1 Montag", "2 Dienstag", "3 Mittwoch", "4 Donnerstag", "5 Freitag", "6 Samstag", "7 Sonntag"]

lehrer["fahrlehrer"] = lehrer["fahrlehrer_id"].map("{:02d}".format) + " " + lehrer["vorname"] + " " + lehrer["nachname"]
name = dict(zip(lehrer["fahrlehrer_id"], lehrer["fahrlehrer"]))

for df, spalte in ((schueler, "geburtsdatum"), (ausb, "beginn_am"), (ausb, "abbruch_am"), (pr, "datum")):
    df[spalte] = pd.to_datetime(df[spalte])
fs["beginn"] = pd.to_datetime(fs["beginn"])

def altersgruppe(a: float) -> str:
    return "unter 20" if a < 20 else "20–24" if a < 25 else "25–34" if a < 35 else "35 und älter"

# ---------------------------------------------------------------- Ausbildungen
a = (ausb.merge(klasse, on="klasse_id")
         .merge(schueler[["schueler_id", "geburtsdatum", "ort_id"]], on="schueler_id")
         .merge(ort[["ort_id", "ortsname"]], on="ort_id", how="left"))
a["alter"] = ((a["beginn_am"] - a["geburtsdatum"]).dt.days / 365.25).astype(int)   # ganze Jahre (Sheets mit deutschem Gebietsschema liest 19.5 sonst als Text)
a["altersgruppe"] = a["alter"].apply(altersgruppe)
a["stammfahrlehrer"] = a["stammfahrlehrer_id"].map(name)

pr = pr.sort_values(["datum", "uhrzeit"])
pr["versuch_nr"] = pr.groupby(["ausbildung_id", "art"]).cumcount() + 1
praxis_ok = pr[(pr["art"] == "Praxis") & pr["bestanden"]].groupby("ausbildung_id")["datum"].min()
erster = pr[(pr["art"] == "Praxis") & (pr["versuch_nr"] == 1)].set_index("ausbildung_id")["bestanden"]
versuche = pr[pr["art"] == "Praxis"].groupby("ausbildung_id").size()
theorie_versuche = pr[pr["art"] == "Theorie"].groupby("ausbildung_id").size()

durch = fs[fs["status"] == "durchgeführt"].copy()
durch["einheiten"] = durch["dauer_min"] / 45
durch = durch.merge(praxis_ok.rename("bestanden_am"), left_on="ausbildung_id", right_index=True, how="left")
bis_bestanden = durch[durch["beginn"] < durch["bestanden_am"]].groupby("ausbildung_id")["einheiten"].sum()
gesamt = durch.groupby("ausbildung_id")["einheiten"].sum()

a["praxis_bestanden_am"] = a["ausbildung_id"].map(praxis_ok)
a["status"] = np.select([a["praxis_bestanden_am"].notna(), a["abbruch_am"].notna()],
                        ["abgeschlossen", "abgebrochen"], "läuft noch")
a["einheiten_bis_bestanden"] = a["ausbildung_id"].map(bis_bestanden).round().astype("Int64")
a["einheiten_gesamt"] = a["ausbildung_id"].map(gesamt).fillna(0).round().astype(int)
a["praxisversuche"] = a["ausbildung_id"].map(versuche).fillna(0).astype(int)
a["theorieversuche"] = a["ausbildung_id"].map(theorie_versuche).fillna(0).astype(int)
a["bestanden_1_versuch"] = a["ausbildung_id"].map(erster).map({True: 1, False: 0}).astype("Int64")   # leer = noch keine Praxisprüfung
a["dauer_tage"] = (a["praxis_bestanden_am"] - a["beginn_am"]).dt.days.astype("Int64")
a["beginn_monat"] = a["beginn_am"].dt.strftime("%Y-%m")
bi_ausb = a[["ausbildung_id", "klasse", "stammfahrlehrer", "beginn_am", "beginn_monat", "status", "alter", "altersgruppe",
             "ortsname", "einheiten_bis_bestanden", "einheiten_gesamt", "praxisversuche",
             "theorieversuche", "bestanden_1_versuch", "dauer_tage"]].rename(columns={"ortsname": "wohnort"})

# ---------------------------------------------------------------- Fahrstunden
f = (fs.merge(ausb[["ausbildung_id", "klasse_id", "stammfahrlehrer_id"]], on="ausbildung_id")
       .merge(klasse, on="klasse_id").merge(stundenart, on="stundenart_id")
       .merge(fz[["fahrzeug_id", "kennzeichen", "fahrzeugart", "getriebe"]], on="fahrzeug_id")
       .merge(a[["ausbildung_id", "altersgruppe"]], on="ausbildung_id"))
f["datum"] = f["beginn"].dt.date
f["monat"] = f["beginn"].dt.strftime("%Y-%m")
f["wochentag"] = f["beginn"].dt.weekday.map(lambda i: WOCHENTAG[i])
f["uhrzeit_stunde"] = f["beginn"].dt.hour.map("{:02d} Uhr".format)
f["fahrlehrer"] = f["fahrlehrer_id"].map(name)
f["stammfahrlehrer"] = f["stammfahrlehrer_id"].map(name)
f["vertretung"] = np.where(f["fahrlehrer_id"] != f["stammfahrlehrer_id"], "ja", "nein")
f["einheiten"] = np.where(f["status"] == "durchgeführt", f["dauer_min"] // 45, 0)
f["abgesagt"] = (f["status"] == "abgesagt").astype(int)
f["getriebe"] = f["getriebe"].fillna(f["fahrzeugart"])   # Zweiräder haben kein Getriebe-Merkmal
bi_fs = f[["fahrstunde_id", "ausbildung_id", "datum", "monat", "wochentag", "uhrzeit_stunde", "status", "abgesagt",
           "stundenart", "sonderfahrt", "dauer_min", "einheiten", "fahrlehrer", "stammfahrlehrer", "vertretung",
           "kennzeichen", "getriebe", "klasse", "altersgruppe"]]

# ---------------------------------------------------------------- Prüfungen
p = (pr.merge(ausb[["ausbildung_id", "klasse_id", "stammfahrlehrer_id"]], on="ausbildung_id")
       .merge(klasse, on="klasse_id"))
p["monat"] = p["datum"].dt.strftime("%Y-%m")
p["ergebnis"] = np.where(p["bestanden"], "bestanden", "nicht bestanden")
p["bestanden_01"] = p["bestanden"].astype(int)
p["versuch"] = p["versuch_nr"].map(lambda v: f"{v}. Versuch")
p["stammfahrlehrer"] = p["stammfahrlehrer_id"].map(name)
bi_pr = p[["pruefung_id", "ausbildung_id", "art", "datum", "monat", "uhrzeit", "ergebnis", "bestanden_01",
           "versuch_nr", "versuch", "klasse", "stammfahrlehrer"]]

for n, df in (("bi_ausbildungen", bi_ausb), ("bi_fahrstunden", bi_fs), ("bi_pruefungen", bi_pr)):
    df.to_csv(AUS / f"{n}.csv", index=False)
    print(n, len(df))

# Kontrollzahlen (zum Abgleich mit dem Dashboard)
fertig = bi_ausb[bi_ausb["status"] == "abgeschlossen"]
print("Ø Einheiten bis Bestehen:", round(fertig["einheiten_bis_bestanden"].mean(), 1))
print("Bestehensquote 1. Versuch Praxis:", round(bi_ausb["bestanden_1_versuch"].mean(), 3))
print("Absagequote:", round(bi_fs["abgesagt"].mean(), 3))
print(fertig.groupby("stammfahrlehrer")["einheiten_bis_bestanden"].mean().round(1).sort_values(ascending=False).to_string())
