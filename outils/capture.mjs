// capture.mjs ID DOSSIER [url] [port] : photographie une vue éclatée puis montée dans Chrome sans écran (ID.png, ID_montee.png), animation terminée.
import { spawn } from "node:child_process"; import { mkdtempSync, rmSync, writeFileSync } from "node:fs"; import { tmpdir } from "node:os"; import { join } from "node:path";
const [ID, OUT, URL0 = "http://localhost:8799/", PORT = "9334"] = process.argv.slice(2), prof = mkdtempSync(join(tmpdir(), "capture-"));
const dors = (ms) => new Promise((r) => setTimeout(r, ms));
if (await fetch(`http://127.0.0.1:${PORT}/json`).then(() => true, () => false)) { console.error(`port ${PORT} déjà pris par une autre capture : attendre sa fin ou changer de port`); process.exit(2); }
const ch = spawn("chrt", ["--idle", "0", "nice", "-n", "19", "taskset", "-c", process.env.COEURS ?? "0,1", "google-chrome", "--headless=new", "--no-first-run", "--ignore-gpu-blocklist", "--use-angle=vulkan", `--remote-debugging-port=${PORT}`, `--user-data-dir=${prof}`, "--window-size=1600,1000", "about:blank"], { stdio: "ignore" });
// Deux captures sur le même port se bloquaient : arrêt au bout de 90 s, et Chrome ne survit jamais au script.
process.on("exit", () => ch.kill()); for (const s of ["SIGTERM", "SIGINT"]) process.on(s, () => process.exit(3)); setTimeout(() => { console.error("capture trop longue, abandonnée"); process.exit(4); }, 90000);
let code = 0;
try {
  let t; for (let i = 0; i < 60 && !t; i++) { await dors(250); t = await fetch(`http://127.0.0.1:${PORT}/json`).then((r) => r.json()).then((l) => l.find((x) => x.type === "page")).catch(() => null); }
  const ws = new WebSocket(t.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r)); let n = 0; const att = new Map();
  ws.onmessage = (m) => { const d = JSON.parse(m.data); if (d.id) { att.get(d.id)?.(d.result ?? d.error); att.delete(d.id); } };
  const cdp = (method, params = {}) => new Promise((r) => { att.set(++n, r); ws.send(JSON.stringify({ id: n, method, params })); });
  const js = async (e) => (await cdp("Runtime.evaluate", { expression: e, returnByValue: true })).result?.value;
  const photo = async (nom) => writeFileSync(join(OUT, nom + ".png"), Buffer.from((await cdp("Page.captureScreenshot")).data, "base64"));
  await cdp("Page.navigate", { url: `${URL0}#/t/${ID}` }); let ok = false;
  for (let i = 0; i < 200 && !ok; i++) { await dors(200); ok = await js(`document.querySelector("#loading").style.opacity==="0" && document.querySelectorAll("#legend li").length>0`); }
  if (!ok) throw new Error("vue non chargée"); await dors(4000); await photo(ID);
  await js(`document.querySelector("#segMonte").click()`); await dors(4000); await photo(ID + "_montee"); ws.close();
} catch (e) { console.error(String(e)); code = 1; }
ch.kill(); await dors(500); try { rmSync(prof, { recursive: true, force: true }); } catch {} process.exit(code);
