// capture_vue.mjs VUE PORT DOSSIER : photographie une vue éclatée puis montée (site local sur 8803)
import { spawn } from "node:child_process"; import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
const [mode, PORT] = [process.argv[2], +process.argv[3]], S = process.argv[4], prof = mkdtempSync(S + "/p"), dors = (t) => new Promise((r) => setTimeout(r, t));
const ch = spawn("chrt", ["--idle", "0", "nice", "-n", "19", "taskset", "-c", "6,7", "google-chrome", "--headless=new", "--no-first-run", ...(mode === "sans" ? ["--disable-gpu", "--disable-3d-apis"] : ["--ignore-gpu-blocklist", "--use-angle=vulkan"]), `--remote-debugging-port=${PORT}`, `--user-data-dir=${prof}`, "--window-size=1600,950", "about:blank"], { stdio: "ignore" });
try { let l; for (let i = 0; i < 60 && !l; i++) { await dors(250); l = await fetch(`http://localhost:${PORT}/json/list`).then((r) => r.json()).catch(() => 0); }
  const ws = new WebSocket(l.find((x) => x.type === "page").webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r)); let n = 0; const at = new Map();
  ws.onmessage = (e) => { const d = JSON.parse(e.data); if (d.id) at.get(d.id)(d.result); if (d.method === "Runtime.exceptionThrown") console.log("ERREUR", d.params.exceptionDetails.exception?.description); };
  const c = (method, params = {}) => new Promise((r) => { at.set(++n, r); ws.send(JSON.stringify({ id: n, method, params })); });
  const js = async (e) => (await c("Runtime.evaluate", { expression: e, awaitPromise: true, returnByValue: true })).result?.value;
  const photo = async (f) => writeFileSync(`${S}/${f}.png`, Buffer.from((await c("Page.captureScreenshot")).data, "base64"));
  await c("Runtime.enable"); await c("Page.enable");
  await c("Page.navigate", { url: "http://localhost:8803/#/t/" + mode }); await dors(9000); await js(`document.querySelector("#segEclate").click()`); await dors(3500); await photo(mode); await js(`document.querySelector("#segMonte").click()`); await dors(3500); await photo(mode + "_montee");
  ws.close(); } catch (e) { console.log(String(e)); } ch.kill(); await dors(500); try { rmSync(prof, { recursive: true, force: true }); } catch {} process.exit();
