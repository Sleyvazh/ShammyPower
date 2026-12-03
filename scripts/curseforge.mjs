#!/usr/bin/env node
/**
 * Envoi de Shammy Power sur CurseForge (API d'envoi des auteurs : https://wow.curseforge.com/api).
 *
 *   node scripts/curseforge.mjs --tag v0.1.0-beta --zip dist/ShammyPower-0.1.0.zip   (ce que fait l'Action)
 *   node scripts/curseforge.mjs --type beta --zip dist/ShammyPower-0.1.0.zip --dry-run
 *
 * - Version : celle de ShammyPower/ShammyPower.toc ; avec --tag, le tag doit la reprendre (v0.1.0 pour 0.1.0).
 *   Suffixe -beta ou -alpha : fichier Beta ou Alpha ; sinon Release.
 * - Changements : section « ## <version> » de CHANGELOG.md (obligatoire sur CurseForge).
 * - Version du jeu : « ## Interface » du .toc (16001 → 1.60.1), retrouvée dans la liste de CurseForge.
 * - Projet : « ## X-Curse-Project-ID » du .toc, sinon la variable CF_PROJECT_ID.
 * - Jeton : variable d'environnement CF_API_TOKEN (secret GitHub), jamais affiché ni écrit.
 */
import { appendFileSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const ADDON = "ShammyPower";
const TYPES = ["release", "beta", "alpha"];
const API = (process.env.CF_API_URL || "https://wow.curseforge.com").replace(/\/+$/, "");

function fail(msg) {
  console.error(`::error::${msg}`);
  process.exit(1);
}

const argv = process.argv.slice(2);
const opt = { type: "", tag: "", zip: "", dryRun: false, out: "" };
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  if (a === "--dry-run") opt.dryRun = true;
  else if (a === "--type") opt.type = argv[++i] ?? "";
  else if (a === "--tag") opt.tag = argv[++i] ?? "";
  else if (a === "--zip") opt.zip = argv[++i] ?? "";
  else if (a === "--out") opt.out = argv[++i] ?? "";
  else fail(`Argument inconnu : ${a}`);
}

let tagVersion = "";
if (opt.tag) {
  const m = /^v(\d+(?:\.\d+)+)(?:-(beta|alpha))?$/.exec(opt.tag);
  if (!m) fail(`Tag « ${opt.tag} » non reconnu : v0.1.0, v0.1.0-beta ou v0.1.0-alpha.`);
  tagVersion = m[1];
  if (!opt.type) opt.type = m[2] ?? "release";
}
opt.type ||= "release";
if (!TYPES.includes(opt.type)) fail(`Type « ${opt.type} » : ${TYPES.join(", ")}.`);

const toc = readFileSync(path.join(ROOT, ADDON, `${ADDON}.toc`), "utf8");
const tocField = (k) => toc.match(new RegExp(`^## ${k}:\\s*(.+?)\\s*$`, "m"))?.[1] ?? "";
const version = tocField("Version");
if (!version) fail(`Pas de « ## Version » dans ${ADDON}.toc.`);
if (tagVersion && tagVersion !== version) fail(`Le tag ${opt.tag} annonce ${tagVersion}, mais ${ADDON}.toc est en ${version} : rien n'est envoyé.`);
const interfaces = tocField("Interface").split(/[\s,]+/).filter(Boolean).map(Number);
if (!interfaces.length || interfaces.some((n) => !Number.isInteger(n) || n < 10000)) fail(`« ## Interface » illisible dans ${ADDON}.toc.`);
/** 16001 → 1.60.1 */
const gameVersionName = (n) => `${Math.floor(n / 10000)}.${Math.floor(n / 100) % 100}.${n % 100}`;
const wanted = [...new Set(interfaces.map(gameVersionName))];

let changelog = "";
try {
  const text = readFileSync(path.join(ROOT, "CHANGELOG.md"), "utf8").replace(/\r\n/g, "\n");
  const esc = version.replace(/\./g, "\\.");
  const m = new RegExp(`^## v?${esc}(?![\\d.])[^\\n]*\\n([\\s\\S]*?)(?=^## |(?![\\s\\S]))`, "m").exec(text);
  changelog = m?.[1].trim() ?? "";
} catch { /* absent : message ci-dessous */ }
if (!changelog) fail(`Ajoute une section « ## ${version} » dans CHANGELOG.md : CurseForge exige le texte des changements.`);

if (!opt.zip) fail("Zip à préciser : --zip dist/ShammyPower-<version>.zip");
const data = readFileSync(path.resolve(ROOT, opt.zip));
const zipName = `${ADDON}-${version}.zip`;
const metadata = {
  changelog,
  changelogType: "markdown",
  displayName: `${tocField("Title") || ADDON} ${version}`,
  releaseType: opt.type,
  gameVersions: [],
};
if (opt.out) {
  mkdirSync(opt.out, { recursive: true });
  writeFileSync(path.join(opt.out, zipName), data);
  writeFileSync(path.join(opt.out, "metadata.json"), `${JSON.stringify({ ...metadata, gameVersions: wanted }, null, 2)}\n`);
}
console.log(`${ADDON} ${version} (${opt.type}) : ${zipName}, ${data.length} octets ; jeu ${wanted.join(", ")}`);

function summary(lines) {
  if (process.env.GITHUB_STEP_SUMMARY) appendFileSync(process.env.GITHUB_STEP_SUMMARY, `${lines.join("\n")}\n`);
}

if (opt.dryRun) {
  console.log("Essai à blanc : rien n'est envoyé.");
  console.log(`--- Changements ---\n${changelog}`);
  summary([`### ${ADDON} ${version} : essai à blanc`, "", `Zip ${zipName} (${data.length} octets), ${opt.type}, jeu ${wanted.join(", ")}.`]);
  process.exit(0);
}

const token = process.env.CF_API_TOKEN ?? "";
if (!token) fail("Secret CF_API_TOKEN absent (dépôt GitHub > Settings > Secrets and variables > Actions).");
const projectId = tocField("X-Curse-Project-ID") || process.env.CF_PROJECT_ID || "";
if (!/^\d+$/.test(projectId)) fail(`Projet CurseForge inconnu : ajoute « ## X-Curse-Project-ID: <numéro> » à ${ADDON}.toc, ou la variable CF_PROJECT_ID.`);

async function call(url, init = {}) {
  const res = await fetch(url, { ...init, headers: { ...(init.headers ?? {}), "X-Api-Token": token } });
  const body = await res.text();
  if (!res.ok) fail(`CurseForge a répondu ${res.status} à ${new URL(url).pathname} : ${body.slice(0, 500)}`);
  try { return JSON.parse(body); } catch { fail(`Réponse illisible de CurseForge : ${body.slice(0, 200)}`); }
}

const list = await call(`${API}/api/game/versions`);
const ids = [], kept = [];
for (const name of wanted) {
  const found = list.filter((v) => v?.name === name);
  if (found.length > 1) fail(`Plusieurs versions CurseForge s'appellent ${name} (${found.map((v) => v.id).join(", ")}).`);
  if (found.length) { ids.push(found[0].id); kept.push(name); }
  else console.log(`::warning::CurseForge n'a pas la version ${name} : ignorée.`);
}
if (!ids.length) fail(`Aucune des versions ${wanted.join(", ")} n'existe sur CurseForge.`);
metadata.gameVersions = ids;

const form = new FormData();
form.append("metadata", JSON.stringify(metadata));
form.append("file", new Blob([data], { type: "application/zip" }), zipName);
const res = await call(`${API}/api/projects/${projectId}/upload-file`, { method: "POST", body: form });
console.log(`Envoyé : fichier ${res?.id ?? "?"} du projet ${projectId}, en attente de modération sur CurseForge.`);
summary([`### ${ADDON} ${version} envoyé sur CurseForge`, "", `Fichier ${res?.id ?? "?"} (${opt.type}), jeu ${kept.join(", ")} ; en attente de modération.`]);
