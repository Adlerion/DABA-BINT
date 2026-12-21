# %% [markdown]
# # Zweite Datenquelle: KBA-Statistik der Fahrerlaubnisprüfungen (FE 7)
#
# Das Kraftfahrt-Bundesamt veröffentlicht jedes Jahr, wie viele theoretische und praktische Fahrerlaubnisprüfungen
# abgelegt wurden und wie viele davon nicht bestanden waren. Dieses Skript
#
# 1. lädt die Excel-Dateien für 2024 und 2025 von kba.de (oder nimmt die Kopien aus `rohdaten/`),
# 2. liest die Tabellenblätter FE 7.3 (Deutschland, nach Klasse, Erst- und Wiederholungsprüfung) und
#    FE 7.5 (nach Klasse und Bundesland),
# 3. prüft die Daten (Summen, Vorjahreswerte, Sonderzeichen),
# 4. schreibt eine aufgeräumte CSV-Datei und eine SQL-Datei für das Schema `kba` (siehe `sql/02_kba.sql`).
#
# Quelle: Kraftfahrt-Bundesamt, Flensburg, Statistik FE 7, Datenlizenz Deutschland – Namensnennung – Version 2.0.
# Läuft lokal oder in Google Colab; braucht nur pandas und openpyxl.

# %%
import re
import urllib.request
from pathlib import Path

import openpyxl
import pandas as pd

JAHRE = [2024, 2025]
URL = "https://www.kba.de/SharedDocs/Downloads/DE/Statistik/Kraftfahrer/FE7/fe7_{jahr}.xlsx?__blob=publicationFile"
ORDNER = Path(__file__).resolve().parent if "__file__" in globals() else Path(".")
ROH = ORDNER / "rohdaten"

# %% [markdown]
# ## Teil 1 · Dateien besorgen
#
# Liegt eine Datei schon in `rohdaten/`, nehmen wir sie. Sonst laden wir sie von kba.de. So bleibt jeder Lauf
# nachvollziehbar, auch wenn das KBA die Datei später überarbeitet.

# %%
def datei(jahr: int) -> Path:
    pfad = ROH / f"fe7_{jahr}.xlsx"
    if not pfad.exists():
        ROH.mkdir(parents=True, exist_ok=True)
        anfrage = urllib.request.Request(URL.format(jahr=jahr), headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(anfrage, timeout=60) as antwort:
            pfad.write_bytes(antwort.read())
        print(f"geladen: {pfad.name} ({pfad.stat().st_size // 1024} KB)")
    return pfad

# %% [markdown]
# ## Teil 2 · Zellen lesen
#
# Die beiden Jahrgänge sind unterschiedlich aufgebaut. 2025 stehen Zahlen als Zahl in der Zelle und daneben eine
# Spalte „ZS“ für Sonderzeichen. 2024 stehen alle Werte als Text mit Tausenderpunkt („48.765“) und Sonderzeichen
# direkt in der Zelle. Die Sonderzeichen bedeuten laut KBA:
#
# | Zeichen | Bedeutung | Was wir daraus machen |
# |---|---|---|
# | `-` | nichts vorhanden | 0 |
# | `X` | gibt es nicht (z. B. keine Theorieprüfung bei BE) | Zeile wird nicht gespeichert |
# | `.` | unbekannt oder geheim | Zeile wird nicht gespeichert, im Bericht gezählt |
# | `/` | nicht sicher genug | wie `.` |

# %%
SONDER = {"-": 0, "X": None, ".": None, "/": None}
zaehler_sonder: dict[str, int] = {}

def zahl(v):
    """Wandelt einen Zellwert in eine ganze Zahl um; Sonderzeichen nach der Tabelle oben."""
    if v is None:
        return None
    if isinstance(v, (int, float)):
        return int(v)
    s = str(v).strip()
    if s in SONDER:
        zaehler_sonder[s] = zaehler_sonder.get(s, 0) + 1
        return SONDER[s]
    if re.fullmatch(r"\d{1,3}(\.\d{3})*|\d+", s):
        return int(s.replace(".", ""))
    raise ValueError(f"unbekannter Zellwert: {v!r}")

def wert(zeile: list, spalte: int, mit_zs: bool):
    """Wert einer Zelle; steht er leer und gibt es eine ZS-Spalte, entscheidet das Zeichen dort."""
    v = zeile[spalte]
    if v is None and mit_zs:
        z = zeile[spalte + 1]
        return zahl(z) if z is not None else None
    return zahl(v)

def zeilen(blatt) -> list[list]:
    return [list(r) for r in blatt.iter_rows(values_only=True) if any(c is not None for c in r)]

def text(v) -> str:
    return str(v).strip() if v is not None else ""

# %% [markdown]
# ## Teil 3 · FE 7.3: Deutschland nach Klasse, Erst- und Wiederholungsprüfung
#
# Das Blatt hat zwei Blöcke („Prüfungen insgesamt“ und „Nicht bestandene Prüfungen“). In jedem Block stehen je
# Klasse drei Zeilen: Erstprüfung, Wiederholungsprüfung und Zusammen, jeweils für das Berichtsjahr und das Vorjahr.

# %%
def fe73(pfad: Path, jahr: int) -> pd.DataFrame:
    z = zeilen(openpyxl.load_workbook(pfad, data_only=True)["FE 7.3"])
    daten, block, spalten, mit_zs, klasse = [], None, None, False, None
    for i, r in enumerate(z):
        kopf = text(r[3]) if len(r) > 3 else ""
        if kopf in ("Prüfungen insgesamt", "Nicht bestandene Prüfungen"):
            block = "pruefungen" if kopf == "Prüfungen insgesamt" else "nicht_bestanden"
            arten = z[i + 1]
            jahre = z[i + 2]
            theo = next(c for c, v in enumerate(arten) if text(v) == "Theoretische Prüfung")
            prak = next(c for c, v in enumerate(arten) if text(v) == "Praktische Prüfung")
            mit_zs = "ZS" in [text(v) for v in jahre]
            spalten = {}
            for art, von, bis in (("Theorie", theo, prak), ("Praxis", prak, len(jahre))):
                for c in range(von, bis):
                    if text(jahre[c]) == str(jahr):
                        spalten[(art, jahr)] = c
                    elif text(jahre[c]) == "Vorjahr":
                        spalten[(art, jahr - 1)] = c
            klasse = None
            continue
        if block is None or spalten is None:
            continue
        b, c2 = text(r[1]), text(r[2])
        if b.startswith("Meldestand") or b.startswith("©"):
            break
        if b == "Fahrerlaubnisklasse":
            continue
        if b and b != "Zusammen":
            klasse = b
        if c2 in ("Erstprüfung", "Wiederholungsprüfung"):
            versuch = c2
        elif "Zusammen" in (b, c2):
            versuch = "Zusammen"
        else:
            continue
        for (art, j), c in spalten.items():
            daten.append(dict(datei=jahr, jahr=j, gebiet="Deutschland", kba_klasse=klasse, art=art,
                              versuch=versuch, groesse=block, wert=wert(r, c, mit_zs)))
    return pd.DataFrame(daten)

# %% [markdown]
# ## Teil 4 · FE 7.5: nach Klasse und Bundesland
#
# Vier Blöcke: theoretische und praktische Prüfungen insgesamt und jeweils die nicht bestandenen. Eine Unterteilung
# nach Erst- und Wiederholungsprüfung gibt es hier nicht. Die letzte Spalte ist die Summe für Deutschland.

# %%
BLOECKE_75 = {
    "Theoretische Prüfungen insgesamt": ("Theorie", "pruefungen"),
    "Nicht bestandene theoretische Prüfungen": ("Theorie", "nicht_bestanden"),
    "Praktische Prüfungen insgesamt": ("Praxis", "pruefungen"),
    "Nicht bestandene praktische Prüfungen": ("Praxis", "nicht_bestanden"),
}

def fe75(pfad: Path, jahr: int) -> pd.DataFrame:
    z = zeilen(openpyxl.load_workbook(pfad, data_only=True)["FE 7.5"])
    daten, block, gebiete, mit_zs = [], None, None, False
    for i, r in enumerate(z):
        titel = next((text(v) for v in r[1:4] if text(v) in BLOECKE_75), None)
        if titel:
            block = BLOECKE_75[titel]
            kopf = next(zz for zz in z[i + 1:i + 3] if any(text(v) == "Baden-Württemberg" for v in zz))
            mit_zs = "ZS" in [text(v) for v in kopf]
            gebiete = {c: text(v) for c, v in enumerate(kopf) if c >= 2 and text(v) not in ("", "ZS")}
            continue
        if block is None:
            continue
        klasse = text(r[1])
        if klasse.startswith("Meldestand") or klasse.startswith("©"):
            break
        if klasse in ("", "Fahrerlaubnisklasse"):
            continue
        for c, gebiet in gebiete.items():
            daten.append(dict(datei=jahr, jahr=jahr, gebiet=gebiet, kba_klasse=klasse, art=block[0],
                              versuch="alle", groesse=block[1], wert=wert(r, c, mit_zs)))
    return pd.DataFrame(daten)

# %%
fe73_roh = pd.concat([fe73(datei(j), j) for j in JAHRE], ignore_index=True)
fe75_roh = pd.concat([fe75(datei(j), j) for j in JAHRE], ignore_index=True)
print(f"FE 7.3: {len(fe73_roh)} Werte · FE 7.5: {len(fe75_roh)} Werte · Sonderzeichen: {zaehler_sonder}")

# %% [markdown]
# ## Teil 5 · Datenqualität prüfen
#
# Bevor wir etwas laden, prüfen wir, ob die Zahlen in sich stimmig sind. Jede Prüfung zählt, wie viele Werte
# nicht passen. Erwartet wird überall 0.

# %%
def breit(df: pd.DataFrame) -> pd.DataFrame:
    """Eine Zeile je Kombination, Spalten pruefungen und nicht_bestanden."""
    schluessel = ["datei", "jahr", "gebiet", "kba_klasse", "art", "versuch"]
    return df.pivot_table(index=schluessel, columns="groesse", values="wert", aggfunc="first").reset_index()

b73, b75 = breit(fe73_roh), breit(fe75_roh)
pruefungen_ergebnis = {}

# 1. Erstprüfung + Wiederholungsprüfung = Zusammen (FE 7.3)
for groesse in ("pruefungen", "nicht_bestanden"):
    t = b73.pivot_table(index=["datei", "jahr", "kba_klasse", "art"], columns="versuch", values=groesse, aggfunc="first")
    t = t.dropna(subset=["Zusammen"])
    pruefungen_ergebnis[f"FE 7.3 Erst + Wiederholung = Zusammen ({groesse})"] = int(
        (t["Erstprüfung"].fillna(0) + t["Wiederholungsprüfung"].fillna(0) != t["Zusammen"]).sum())

# 2. Summe der Klassen = Insgesamt (FE 7.3)
klassen = b73[b73["kba_klasse"] != "Insgesamt"].groupby(["datei", "jahr", "art", "versuch"])[["pruefungen", "nicht_bestanden"]].sum()
gesamt = b73[b73["kba_klasse"] == "Insgesamt"].set_index(["datei", "jahr", "art", "versuch"])[["pruefungen", "nicht_bestanden"]]
pruefungen_ergebnis["FE 7.3 Summe der Klassen = Insgesamt"] = int((klassen.loc[gesamt.index] != gesamt).to_numpy().sum())

# 3. Summe der Bundesländer = Deutschland (FE 7.5)
laender = b75[b75["gebiet"] != "Deutschland"].groupby(["datei", "kba_klasse", "art"])[["pruefungen", "nicht_bestanden"]].sum(min_count=1)
de75 = b75[b75["gebiet"] == "Deutschland"].set_index(["datei", "kba_klasse", "art"])[["pruefungen", "nicht_bestanden"]]
vergleich = laender.join(de75, rsuffix="_de").dropna(subset=["pruefungen_de"])
pruefungen_ergebnis["FE 7.5 Summe der Bundesländer = Deutschland"] = int(
    ((vergleich["pruefungen"] != vergleich["pruefungen_de"]) | (vergleich["nicht_bestanden"] != vergleich["nicht_bestanden_de"])).sum())

# 4. FE 7.5 Deutschland = FE 7.3 Zusammen (zwei Blätter, dieselbe Zahl)
z73 = b73[(b73["versuch"] == "Zusammen") & (b73["jahr"] == b73["datei"])].set_index(["datei", "kba_klasse", "art"])[["pruefungen", "nicht_bestanden"]]
v = de75.join(z73, rsuffix="_73").dropna(subset=["pruefungen", "pruefungen_73"])
pruefungen_ergebnis["FE 7.5 Deutschland = FE 7.3 Zusammen"] = int(
    ((v["pruefungen"] != v["pruefungen_73"]) | (v["nicht_bestanden"] != v["nicht_bestanden_73"])).sum())

# 5. Vorjahr in der Datei 2025 = Berichtsjahr in der Datei 2024 (hat das KBA nachträglich korrigiert?)
vj = b73[(b73["datei"] == 2025) & (b73["jahr"] == 2024)].set_index(["kba_klasse", "art", "versuch"])
bj = b73[(b73["datei"] == 2024) & (b73["jahr"] == 2024)].set_index(["kba_klasse", "art", "versuch"])
v = vj[["pruefungen", "nicht_bestanden"]].join(bj[["pruefungen", "nicht_bestanden"]], rsuffix="_2024").dropna()
pruefungen_ergebnis["Vorjahreswerte 2024 in beiden Dateien gleich"] = int(
    ((v["pruefungen"] != v["pruefungen_2024"]) | (v["nicht_bestanden"] != v["nicht_bestanden_2024"])).sum())

# 6. Nicht bestanden höchstens so viele wie Prüfungen
alle = pd.concat([b73, b75]).dropna(subset=["pruefungen", "nicht_bestanden"])
pruefungen_ergebnis["nicht bestanden <= Prüfungen"] = int((alle["nicht_bestanden"] > alle["pruefungen"]).sum())

for name, n in pruefungen_ergebnis.items():
    print(f"{'OK ' if n == 0 else 'FEHLER'}  {name}: {n}")
assert all(n == 0 for n in pruefungen_ergebnis.values()), "KBA-Daten sind in sich nicht stimmig – nicht laden!"

# %% [markdown]
# ## Teil 6 · Aufräumen und speichern
#
# Wir behalten nur, was sich nicht ausrechnen lässt:
# - aus FE 7.3 für Deutschland die Erst- und Wiederholungsprüfungen des jeweiligen Berichtsjahrs
#   (die Zeilen „Zusammen“ und „Insgesamt“ sind Summen und damit redundant),
# - aus FE 7.5 die Bundesländer (die Spalte „Deutschland“ ist die Summe, die Zeile „Insgesamt“ ebenso).
# Wo es eine Prüfungsart nicht gibt (`X`), entsteht keine Zeile.

# %%
de = b73[(b73["jahr"] == b73["datei"]) & b73["versuch"].isin(["Erstprüfung", "Wiederholungsprüfung"])
         & (b73["kba_klasse"] != "Insgesamt")].assign(quelle="FE 7.3")
land = b75[(b75["gebiet"] != "Deutschland") & (b75["kba_klasse"] != "Insgesamt")].assign(quelle="FE 7.5")
kba = (pd.concat([de, land])
       .dropna(subset=["pruefungen", "nicht_bestanden"])
       .astype({"pruefungen": int, "nicht_bestanden": int})
       [["jahr", "gebiet", "kba_klasse", "art", "versuch", "pruefungen", "nicht_bestanden", "quelle"]]
       .sort_values(["jahr", "quelle", "gebiet", "kba_klasse", "art", "versuch"])
       .reset_index(drop=True))
assert not kba.duplicated(["jahr", "gebiet", "kba_klasse", "art", "versuch"]).any()

kba.to_csv(ORDNER / "kba_pruefung.csv", index=False)

def sql_wert(v):
    return "'" + v.replace("'", "''") + "'" if isinstance(v, str) else str(int(v))

werte = ",\n".join(
    f"({r.jahr},{sql_wert(r.gebiet)},{sql_wert(r.kba_klasse)},{sql_wert(r.art)},{sql_wert(r.versuch)},"
    f"{r.pruefungen},{r.nicht_bestanden},{sql_wert(r.quelle)})" for r in kba.itertuples())
(ORDNER / "kba_daten.sql").write_text(
    "-- KBA-Statistik FE 7 (Fahrerlaubnisprüfungen 2024 und 2025), erzeugt von kba/kba_pruefstatistik.py\n"
    "-- Quelle: Kraftfahrt-Bundesamt, Flensburg; Datenlizenz Deutschland – Namensnennung – Version 2.0\n"
    "-- Vorher sql/02_kba.sql ausführen.\n"
    "BEGIN;\nTRUNCATE kba.pruefung;\n"
    "INSERT INTO kba.pruefung (jahr, gebiet, kba_klasse, art, versuch, pruefungen, nicht_bestanden, quelle) VALUES\n"
    + werte + ";\nCOMMIT;\n", encoding="utf-8")

print(f"{len(kba)} Zeilen: {len(de)} aus FE 7.3 (Deutschland), {len(kba) - len(de)} aus FE 7.5 (Bundesländer)")
print("Klassen:", sorted(kba["kba_klasse"].unique()))

# %% [markdown]
# ## Teil 7 · Erster Blick: Durchfallquoten 2025 in Deutschland
#
# Zum Vergleich mit den Annahmen im Musterdaten-Skript (Bestehensquote Theorie 58 %, Praxis 65 %).

# %%
d = kba[(kba["gebiet"] == "Deutschland") & (kba["jahr"] == 2025)]
quote = (d.groupby(["kba_klasse", "art", "versuch"])[["pruefungen", "nicht_bestanden"]].sum()
         .assign(durchfallquote=lambda t: (100 * t["nicht_bestanden"] / t["pruefungen"]).round(1)))
print(quote.loc[["AM", "A1", "A2", "A", "B", "BF17", "BE"]].to_string())
gesamt_art = d.groupby("art")[["pruefungen", "nicht_bestanden"]].sum()
print((100 * gesamt_art["nicht_bestanden"] / gesamt_art["pruefungen"]).round(1).rename("Durchfallquote alle Klassen 2025"))
