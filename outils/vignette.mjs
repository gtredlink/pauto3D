// vignette.mjs ADRESSE FICHIER.png PORT : photographie une vue sur fond transparent, une fois l'image réellement stable (le temps varie de 3 s à plus d'une minute sans carte graphique).
import { spawn } from "node:child_process"; import { mkdtempSync, rmSync, writeFileSync } from "node:fs"; import { tmpdir } from "node:os"; import { join } from "node:path";
const [url, sortie, PORT] = process.argv.slice(2), prof = mkdtempSync(join(tmpdir(), "vignette-")), dors = (ms) => new Promise((r) => setTimeout(r, ms));
const ch = spawn("chrt", ["--idle", "0", "nice", "-n", "19", "taskset", "-c", process.env.COEURS ?? "0,1", "google-chrome", "--headless=new", "--no-first-run", ...(process.env.CHROME_LOGICIEL ? ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] : ["--ignore-gpu-blocklist", "--use-angle=vulkan"]), `--remote-debugging-port=${PORT}`, `--user-data-dir=${prof}`, "--window-size=1200,900", "about:blank"], { stdio: "ignore" });
let code = 1;
try {
  let t; for (let i = 0; i < 120 && !t; i++) { await dors(250); t = await fetch(`http://127.0.0.1:${PORT}/json`).then((r) => r.json()).then((l) => l.find((x) => x.type === "page")).catch(() => null); }
  if (!t) throw new Error("Chrome n'a pas démarré");
  const ws = new WebSocket(t.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r)); let n = 0; const att = new Map(), err = [];
  ws.onmessage = (m) => { const d = JSON.parse(m.data); if (d.id) att.get(d.id)?.(d.result ?? {}); if (d.method === "Runtime.exceptionThrown") err.push(d.params.exceptionDetails.exception?.description ?? d.params.exceptionDetails.text); };
  const cdp = (method, params = {}) => new Promise((r) => { att.set(++n, r); ws.send(JSON.stringify({ id: n, method, params })); });
  const js = async (e) => (await cdp("Runtime.evaluate", { expression: e, returnByValue: true })).result?.value;
  await cdp("Runtime.enable"); await cdp("Page.enable"); await cdp("Emulation.setDeviceMetricsOverride", { width: 1200, height: 900, deviceScaleFactor: 1, mobile: false });
  await cdp("Emulation.setDefaultBackgroundColorOverride", { color: { r: 0, g: 0, b: 0, a: 0 } });
  await cdp("Page.addScriptToEvaluateOnNewDocument", { source: `window.__img=0; for (const f of ["drawElements","drawArrays"]) { const o=WebGL2RenderingContext.prototype[f]; WebGL2RenderingContext.prototype[f]=function(...a){ window.__img++; return o.apply(this,a); }; }` });
  await cdp("Page.navigate", { url });
  const fin = Date.now() + 200000; let stable = false;
  while (Date.now() < fin && !stable) {                     // vue chargée, dessinée, et plus rien ne bouge pendant 1,5 s
    await dors(500); if (!(await js(`document.querySelector("#loading")?.style.opacity==="0" && document.querySelectorAll("#legend li").length>0 && window.__img>0`))) continue;
    const a = await js("__img"); await dors(1500); stable = a === (await js("__img"));
  }
  if (!stable) throw new Error("vue jamais stable " + err.join(" | "));
  writeFileSync(sortie, Buffer.from((await cdp("Page.captureScreenshot", { format: "png" })).data, "base64")); ws.close(); code = 0;
} catch (e) { console.error(String(e)); }
ch.kill(); await dors(400); try { rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); } catch {} process.exit(code);
