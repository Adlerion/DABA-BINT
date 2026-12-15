// Baut aus den CSV-Dateien des Musterdaten-Skripts drei SQL-Dateien, die man im SQL-Editor von Supabase
// nacheinander ausführen kann (nach sql/01_schema.sql). Jede Datei läuft in einer eigenen Transaktion.
//
// Aufruf:  node csv_zu_sql.mjs <Ordner mit den CSV-Dateien> [Zielordner]
// Beispiel: node musterdaten/sql/csv_zu_sql.mjs musterdaten_csv musterdaten/sql
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const [csvOrdner, ziel = '.'] = process.argv.slice(2);
if (!csvOrdner) {
  console.error('Aufruf: node csv_zu_sql.mjs <Ordner mit den CSV-Dateien> [Zielordner]');
  process.exit(1);
}

// CSV lesen: Felder in Anführungszeichen dürfen Kommas und verdoppelte Anführungszeichen enthalten
function zeilenLesen(text) {
  const zeilen = [];
  let feld = '', zeile = [], inAnf = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (inAnf) {
      if (c === '"' && text[i + 1] === '"') { feld += '"'; i++; }
      else if (c === '"') inAnf = false;
      else feld += c;
    } else if (c === '"') inAnf = true;
    else if (c === ',') { zeile.push(feld); feld = ''; }
    else if (c === '\n' || c === '\r') {
      if (c === '\r' && text[i + 1] === '\n') i++;
      zeile.push(feld); zeilen.push(zeile); zeile = []; feld = '';
    } else feld += c;
  }
  if (feld !== '' || zeile.length) { zeile.push(feld); zeilen.push(zeile); }
  return zeilen;
}

const wert = (v) => (v === '' ? 'NULL' : "'" + v.replace(/'/g, "''") + "'");

function inserts(tabelle) {
  const [kopf, ...daten] = zeilenLesen(readFileSync(join(csvOrdner, `${tabelle}.csv`), 'utf8').trim());
  const teile = [];
  for (let i = 0; i < daten.length; i += 500) {   // 500 Zeilen je INSERT
    const werte = daten.slice(i, i + 500).map((z) => '(' + z.map(wert).join(',') + ')').join(',\n');
    teile.push(`INSERT INTO fahrschule.${tabelle} (${kopf.join(',')}) OVERRIDING SYSTEM VALUE VALUES\n${werte};`);
  }
  return teile.join('\n');
}

// Tabellen mit eigener ID-Spalte: Zähler danach auf das Maximum setzen, damit neue Zeilen weiterzählen
const ID = { ort: 'ort_id', fahrschueler: 'schueler_id', nachweis: 'nachweis_id', fahrlehrer: 'fahrlehrer_id',
  fahrzeug: 'fahrzeug_id', ausbildung: 'ausbildung_id', begleitperson: 'begleitperson_id', fahrstunde: 'fahrstunde_id',
  pruefung: 'pruefung_id', zahlung: 'zahlung_id', theoriestunde: 'theoriestunde_id' };
const setval = (t) => `SELECT setval(pg_get_serial_sequence('fahrschule.${t}', '${ID[t]}'), (SELECT max(${ID[t]}) FROM fahrschule.${t}));`;

function datei(name, tabellen) {
  const sql = ['BEGIN;', ...tabellen.map(inserts), ...tabellen.filter((t) => ID[t]).map(setval), 'COMMIT;'].join('\n');
  writeFileSync(join(ziel, name), sql);
  console.log(`${name}: ${sql.length} Zeichen`);
}

// Reihenfolge wie beim Laden im Musterdaten-Skript (Fremdschlüssel zuerst); aufgeteilt, damit der SQL-Editor mitkommt
datei('daten_1.sql', ['ort', 'fahrschueler', 'nachweis', 'vorbesitz', 'fahrlehrer', 'fahrzeug', 'fahrzeug_klasse',
  'fahrlehrer_berechtigung', 'theoriestunde', 'ausbildung', 'begleitperson', 'anwesenheit']);
datei('daten_2.sql', ['fahrstunde']);
datei('daten_3.sql', ['pruefung', 'zahlung']);
