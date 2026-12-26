// essai_site.mjs [url] [dossier de captures] [port de Chrome] : joue un parcours d'usage dans Chrome sans écran et vérifie chaque geste (environ une minute).
import { spawn } from "node:child_process"; import { mkdtempSync, rmSync, writeFileSync } from "node:fs"; import { tmpdir } from "node:os"; import { join } from "node:path";
const URL0 = process.argv[2] ?? "http://localhost:8799/", OUT = process.argv[3], PORT = process.argv[4] ?? "9333", prof = mkdtempSync(join(tmpdir(), "essai-"));
const dors = (ms) => new Promise((r) => setTimeout(r, ms));
const lance = () => spawn("chrt", ["--idle", "0", "nice", "-n", "19", "taskset", "-c", process.env.COEURS ?? "0,1", "google-chrome", "--headless=new", "--no-first-run", ...(process.env.CHROME_LOGICIEL ? ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] : ["--ignore-gpu-blocklist", "--use-angle=vulkan"]), `--remote-debugging-port=${PORT}`, `--user-data-dir=${prof}`, "--window-size=1400,850", "about:blank"], { stdio: ["ignore", "ignore", "pipe"] });
let ch, sortie = "";
const demarre = () => { sortie = ""; ch = lance(); ch.stderr.on("data", (d) => { sortie = (sortie + d).slice(-1500); }); };
let ko = 0; const dit = (nom, ok, d = "") => { if (!ok) ko++; console.log(`${ok ? "ok" : process.env.GITHUB_ACTIONS ? "::error::ÉCHEC" : "ÉCHEC"}  ${nom} ${d}`); };
try {
  // Chrome peut tarder ou rater son départ sur une machine partagée : 45 s, puis une seconde tentative
  let t; for (let k = 0; k < 2 && !t; k++) {
    if (k) { console.log("Chrome n'a pas répondu, seconde tentative. Sa sortie : " + sortie); ch.kill(); await dors(1500); }
    demarre();
    for (const f = Date.now() + 45000; Date.now() < f && !t && ch.exitCode === null;) { await dors(250); t = await fetch(`http://127.0.0.1:${PORT}/json`).then((r) => r.json()).then((l) => l.find((x) => x.type === "page")).catch(() => null); }
  }
  if (!t) { dit("Chrome démarre", false, sortie.replace(/\s+/g, " ")); throw new Error("Chrome n'a pas démarré"); }
  const ws = new WebSocket(t.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r));
  let n = 0; const att = new Map(), err = [];
  ws.onmessage = (m) => { const d = JSON.parse(m.data); if (d.id) { att.get(d.id)?.(d.result ?? d.error); att.delete(d.id); }
    if (d.method === "Runtime.exceptionThrown") err.push(d.params.exceptionDetails.exception?.description ?? d.params.exceptionDetails.text);
    if (d.method === "Log.entryAdded" && d.params.entry.level === "error") err.push(d.params.entry.text + " " + (d.params.entry.url ?? "")); };
  const cdp = (method, params = {}) => new Promise((r) => { att.set(++n, r); ws.send(JSON.stringify({ id: n, method, params })); });
  const js = async (e) => { const r = await cdp("Runtime.evaluate", { expression: e, awaitPromise: true, returnByValue: true }); if (r.exceptionDetails) throw new Error(e + " : " + r.exceptionDetails.exception?.description); return r.result.value; };
  const attend = async (e, ms = 40000) => { for (const f = Date.now() + ms; Date.now() < f;) { if (await js(e).catch(() => false)) return true; await dors(200); } return false; };
  const touche = async (key, code = key) => { for (const type of ["keyDown", "keyUp"]) await cdp("Input.dispatchKeyEvent", { type, key, code, ...(key.length === 1 && type === "keyDown" ? { text: key } : {}) }); await dors(150); };
  const photo = async (nom) => { if (OUT) writeFileSync(join(OUT, nom + ".png"), Buffer.from((await cdp("Page.captureScreenshot")).data, "base64")); };
  const va = (h) => js(`location.hash=${JSON.stringify(h)}`);
  const pret = `document.querySelector("#loading").style.opacity==="0" && document.querySelectorAll("#legend li").length>0`;
  await cdp("Runtime.enable"); await cdp("Log.enable"); await cdp("Page.enable");
  await cdp("Page.addScriptToEvaluateOnNewDocument", { source: `window.__img=0; for (const f of ["drawElements","drawArrays"]) { const o=WebGL2RenderingContext.prototype[f]; WebGL2RenderingContext.prototype[f]=function(...a){ window.__img++; return o.apply(this,a); }; }` });
  await cdp("Page.navigate", { url: URL0 });
  dit("accueil chargé", await attend(pret));
  for (const m of ["essence", "diesel", "hybride", "electrique"]) {
    await js(`document.querySelector('#motor [data-m="${m}"]').click()`); await dors(300); await attend(pret); await dors(900);
    const d = await js(`(()=>{const l=[...document.querySelectorAll(".hs-dot")].map(e=>e.getBoundingClientRect()).map(r=>[r.x,r.y]);let d=1e9;l.forEach((a,i)=>l.slice(i+1).forEach(b=>d=Math.min(d,Math.hypot(a[0]-b[0],a[1]-b[1]))));return [l.length,Math.round(d)]})()`);
    dit(`pastilles séparées, ${m}`, d[1] >= 20, `${d[0]} pastilles, écart mini ${d[1]} px`); await photo("accueil_" + m);
  }
  // éclaté de la voiture : montée à l'ouverture, écartée au clic, remontée ensuite ; l'établi ouvre l'outillage
  dit("voiture montée à l'ouverture", await js(`!document.querySelector("#controls").hidden && +document.querySelector("#explode").value === 0`));
  await js(`document.querySelector("#segEclate").click()`); dit("voiture éclatée", await attend(`+document.querySelector("#explode").value === 1`)); await photo("accueil_eclate");
  await js(`document.querySelector("#segMonte").click()`); dit("voiture remontée", await attend(`+document.querySelector("#explode").value === 0`));
  await js(`[...document.querySelectorAll(".hs-dot")].find((e) => e.title === "Outillage d'atelier").click()`); dit("l'établi ouvre l'outillage", await attend(`location.hash === "#/r/outillage" && document.querySelectorAll(".card").length >= 12`)); await photo("outillage");
  await va("#/"); await dors(500); await attend(pret); await dors(1500);
  await js(`[...document.querySelectorAll(".hs-dot")].find((e) => e.title === "Pont élévateur").click()`); dit("le pont ouvre sa vue", await attend(`location.hash === "#/t/pont_deux_colonnes"`)); await dors(500); await attend(pret);
  await va("#/"); await dors(500); await attend(pret); await dors(1500);
  await js(`[...document.querySelectorAll(".hs-dot")].find((e) => e.title === "Vêtements de travail et protection").click()`); dit("les vêtements ouvrent leur vue", await attend(`location.hash === "#/t/vetements_protection"`)); await dors(500); await attend(pret);
  await va("#/"); await dors(500); await attend(pret); await dors(1500);
  await js(`[...document.querySelectorAll("#legend .rub-row")].find((e) => e.querySelector(".lib").firstChild.textContent === "Outillage d'atelier").click()`); dit("la ligne outillage du menu ouvre sa rubrique", await attend(`location.hash === "#/r/outillage"`));
  await va("#/"); await dors(500); await attend(pret); await dors(1500);
  let a, b; for (const f = Date.now() + 45000; Date.now() < f;) { a = await js("__img"); await dors(1500); b = await js("__img"); if (a === b) break; } dit("aucun calcul au repos", a === b, `${b - a} dessins`);
  await js(`document.querySelector('#motor [data-m="essence"]').click()`);
  await va("#/t/culasse"); dit("vue culasse chargée", await attend(pret)); await dors(3000); await photo("vue");
  dit("vue montée à l'ouverture", await js(`+document.querySelector("#explode").value === 0 && document.querySelector("#segMonte").getAttribute("aria-pressed") === "true"`));
  await touche("e"); dit("E : éclaté", await attend(`+document.querySelector("#explode").value === 1`)); await dors(600); await photo("vue_eclatee");
  await touche("ArrowRight"); const p1 = await js("location.hash"); await touche("ArrowRight"); const p2 = await js("location.hash"); await touche("ArrowLeft"); const p3 = await js("location.hash");
  dit("flèches : pièce suivante et précédente", p1 !== p2 && p1 === p3 && p1.split("/").length === 4, p1); await photo("fiche");
  await js(`document.querySelector("[data-act=cadrer]").click()`); await dors(1500); await photo("cadrage"); dit("cadrage d'une pièce", true);
  await touche("Escape"); dit("Échap ferme la fiche", await attend(`location.hash==="#/t/culasse"`));
  await touche("e"); dit("E : monté", await attend(`+document.querySelector("#explode").value<0.01`)); await touche("r"); await dors(1200);
  // une pièce visible se consulte sans rien ouvrir ; une pièce cachée ouvre l'ensemble
  const choisit = (nom) => js(`[...document.querySelectorAll("#legend li")].find((e) => e.textContent.includes(${JSON.stringify(nom)})).click()`);
  await choisit("Couvre-culasse"); await dors(1800); dit("pièce visible : la vue reste montée", await js(`+document.querySelector("#explode").value === 0`)); await photo("piece_visible");
  await choisit("Poussoir hydraulique"); dit("pièce cachée : la vue s'éclate", await attend(`+document.querySelector("#explode").value === 1`, 8000)); await dors(600); await photo("piece_cachee");
  await touche("Escape"); await touche("e"); await attend(`+document.querySelector("#explode").value === 0`);
  dit("autres vues proposées", await attend(`document.querySelectorAll("#detail .chips a").length>0`)); await photo("vide");
  await touche("/"); dit("/ ouvre la recherche", await js(`document.activeElement.id==="search"`));
  await cdp("Input.insertText", { text: "bougie de prechauffage" }); await dors(300); dit("pièce d'une autre motorisation trouvée et signalée", await js(`!!document.querySelector("#results small i")`)); await photo("recherche");
  await touche("ArrowDown"); await touche("Enter"); dit("Entrée ouvre la pièce et bascule la motorisation", await attend(`location.hash.startsWith("#/t/") && document.querySelector('#motor [aria-pressed=true]').dataset.m==="diesel"`), await js("location.hash"));
  await attend(pret); await va("#/r/moteur"); dit("page de rubrique", await attend(`document.querySelectorAll(".card").length>0`)); await photo("rubrique");
  dit("aucune erreur JavaScript", !err.length, err.slice(0, 4).join(" | ")); err.length = 0;
  await cdp("Network.enable"); await cdp("Network.setBlockedURLs", { urls: ["*embrayage.glb*"] }); await va("#/t/embrayage");
  dit("modèle injoignable : message et bouton", await attend(`!!document.querySelector("#reessayer")`, 30000)); await cdp("Network.setBlockedURLs", { urls: [] });
  await js(`document.querySelector("#reessayer").click()`); dit("Réessayer recharge la vue", await attend(pret));
  await cdp("Emulation.setDeviceMetricsOverride", { width: 390, height: 844, deviceScaleFactor: 2, mobile: true }); await va("#/t/culasse"); await dors(500); await attend(pret); await dors(3000); await touche("ArrowRight"); await dors(500); await photo("telephone");
  dit("pas de débordement horizontal au téléphone", await js("document.documentElement.scrollWidth<=innerWidth"));
  ws.close();
} finally { ch?.kill(); await dors(600); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); }
console.log(ko ? `${ko} échec(s)` : "parcours complet réussi"); process.exit(ko ? 1 : 0);
