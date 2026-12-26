// Explorateur 3D d'après-vente : véhicule -> rubrique -> vue éclatée d'un thème.
// Modèles : STL exportés par OpenSCAD (mm, Z vers le haut) ; le groupe racine les passe en mètres, Y vers le haut.
// Routes : #/  (véhicule)   #/r/<rubrique>   #/t/<thème>[/<pièce>]
// Intégration catalogue : chaque sélection de pièce émet `piece-selectionnee` sur window
// (detail = { theme, id, num, libelle }) ; le démonstrateur n'affiche volontairement aucun produit.
import * as THREE from "three";
import { OrbitControls } from "three/addons/controls/OrbitControls.js";
import { STLLoader } from "three/addons/loaders/STLLoader.js";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { mergeVertices, toCreasedNormals } from "three/addons/utils/BufferGeometryUtils.js";
import { famille, texturer, studio } from "./matieres.js?v=36da64dd7e";

// mode photo (?vignette) : la pièce seule sur fond transparent, déjà éclatée ; utilisé par outils/vignettes.py
const VIGNETTE = location.search === "?vignette";
if (VIGNETTE) document.body.classList.add("vignette");

// Rendu à la demande : une image n'est calculée que si quelque chose bouge (batterie et ventilateur au repos sinon)
let actifJusqua = 0;
const reveille = (ms = 500) => { actifJusqua = Math.max(actifJusqua, performance.now() + ms); };
const CALME = matchMedia("(prefers-reduced-motion: reduce)").matches;      // réglage système « réduire les animations »

const $ = (s) => document.querySelector(s);
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const stage = $("#stage"), labels = $("#labels"), leaders = $("#leaders"), tooltip = $("#tooltip");
// surbrillance 3D : rouge pour la sélection, bleu éclairci pour le survol
// (le bleu marine d'origine, trop sombre, ne se verrait pas en émission)
const ACCENT = new THREE.Color(0x2448c8), ACCENT_SEL = new THREE.Color(0xd22630);
const CREASE = THREE.MathUtils.degToRad(32);

// ================================================================ scène three.js
// sans carte graphique utilisable (poste bridé, bureau à distance) : un rendu muet garde rubriques, recherche, nomenclature et fiches
function renduMuet() {
  document.body.classList.add("sans3d");
  const base = { domElement: document.createElement("canvas"), shadowMap: {}, setAnimationLoop: (f) => { const b = (t) => { f(t); requestAnimationFrame(b); }; requestAnimationFrame(b); } };
  return new Proxy(base, { get: (t, k) => (k in t ? t[k] : () => 0) });
}
const renderer = (() => { try { return new THREE.WebGLRenderer({ antialias: true, alpha: true }); } catch { return renduMuet(); } })();
const SANS3D = document.body.classList.contains("sans3d");
renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
renderer.toneMapping = THREE.AgXToneMapping;
renderer.toneMappingExposure = 1.15;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
stage.prepend(renderer.domElement);

const scene = new THREE.Scene();
if (!SANS3D) scene.environment = new THREE.PMREMGenerator(renderer).fromScene(studio(), 0.02).texture;
const camera = new THREE.PerspectiveCamera(30, 1, 0.01, 50);
const controls = new OrbitControls(camera, renderer.domElement);
controls.enableDamping = true; controls.dampingFactor = 0.07; controls.maxPolarAngle = Math.PI * 0.49;
const key = new THREE.DirectionalLight(0xffffff, 1.6);
key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.radius = 8; key.shadow.bias = -0.0004;
const rim = new THREE.DirectionalLight(0xdfe8ff, 0.0);
const hemi = new THREE.HemisphereLight(0xffffff, 0xdde3ea, 0.6);
scene.add(key, key.target, rim, hemi);
const ground = new THREE.Mesh(new THREE.PlaneGeometry(60, 60), new THREE.ShadowMaterial({ opacity: 0.16 }));
ground.rotation.x = -Math.PI / 2; ground.receiveShadow = true; scene.add(ground);

// Accueil : ombre de toute la scène sur le sol de l'atelier. La voiture est levée et sa tôle translucide : la carte d'ombres de three.js
// n'en montrerait que des morceaux. On dessine donc la silhouette de chaque forme, projetée au sol selon la lumière, avec sa hauteur ;
// le sol la floute d'autant plus que l'objet est haut : nette au pied du pont, douce sous la voiture. Une image par changement, pas par vue.
const LUMIERE = new THREE.Vector3(0.5, 1.6, 0.7);          // direction de la lumière principale, commune aux deux sortes d'ombre
const OMBRE_PX = 1024;
const silhouette = new THREE.WebGLRenderTarget(OMBRE_PX, OMBRE_PX, { generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter });
const projection = { uSol: { value: 0 }, uCentre: { value: new THREE.Vector2() }, uDemi: { value: 1 }, uPente: { value: new THREE.Vector2(LUMIERE.x / LUMIERE.y, LUMIERE.z / LUMIERE.y) } };
const projete = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: projection,
  vertexShader: `uniform float uSol, uDemi; uniform vec2 uCentre, uPente; varying float vH;
    void main() { vec4 p = modelMatrix * vec4(position, 1.0); vH = max(p.y - uSol, 0.0); vec2 q = (p.xz - vH * uPente - uCentre) / uDemi; gl_Position = vec4(q.x, -q.y, vH * 0.2 - 0.99, 1.0); }`,
  fragmentShader: `varying float vH; void main() { gl_FragColor = vec4(min(vH / 4.0, 1.0), 0.0, 0.0, 1.0); }` });
const ombre = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShaderMaterial({
  uniforms: { tSil: { value: silhouette.texture }, uForce: { value: 0.5 }, uDemi: projection.uDemi },
  vertexShader: `varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
  fragmentShader: `varying vec2 vUv; uniform sampler2D tSil; uniform float uForce, uDemi;
    vec4 nappe(float r) {                                   // moyenne sur un disque de rayon r (mètres)
      float u = r / (2.0 * uDemi), lod = log2(max(u * ${OMBRE_PX}.0 * 0.4, 1.0)); vec4 s = vec4(0.0);
      for (int i = 0; i < 24; i++) { float k = float(i) + 0.5, a = k * 2.39996; s += textureLod(tSil, vUv + u * sqrt(k / 24.0) * vec2(cos(a), sin(a)), lod); }
      return s / 24.0; }
    void main() {
      vec4 large = nappe(0.45); if (large.a < 0.002) discard;
      float h = 4.0 * large.r / large.a;
      float douce = nappe(clamp(h * 0.3, 0.03, 0.42)).a;
      vec4 pres = nappe(0.035); float pied = pres.a * (1.0 - smoothstep(0.05, 0.5, 4.0 * pres.r / max(pres.a, 0.001)));
      vec2 b = abs(vUv - 0.5) * 2.0; float bord = 1.0 - smoothstep(0.8, 1.0, max(b.x, b.y));
      gl_FragColor = vec4(0.0, 0.0, 0.0, uForce * bord * min(smoothstep(0.0, 1.0, douce) * 0.8 + pied * 0.45, 1.0)); }`,
  transparent: true, depthWrite: false }));
ombre.rotation.x = -Math.PI / 2; ombre.visible = false; ombre.renderOrder = -1; scene.add(ombre);
let ombreAFaire = false;
function dessineOmbre() {
  ombreAFaire = false;
  const fond = scene.background, env = scene.environment, auto = renderer.shadowMap.autoUpdate, a = renderer.getClearAlpha();
  scene.background = null; scene.environment = null; scene.overrideMaterial = projete; ombre.visible = false; renderer.shadowMap.autoUpdate = false;
  renderer.setRenderTarget(silhouette); renderer.setClearAlpha(0); renderer.clear(); renderer.render(scene, camOmbre);
  renderer.setRenderTarget(null); renderer.setClearAlpha(a);
  scene.background = fond; scene.environment = env; scene.overrideMaterial = null; ombre.visible = true; renderer.shadowMap.autoUpdate = auto;
}
const camOmbre = new THREE.OrthographicCamera(-60, 60, 60, -60, 0.1, 200); camOmbre.position.set(0, 100, 0); camOmbre.lookAt(0, 0, 0);     // ne sert qu'à ne rien écarter

// ambiance : l'éclairage suit le thème clair / sombre choisi pour tout le site (jamais imposé par la page)
const isDark = () => document.body.classList.contains("dark");
function ambiance(home) {
  reveille();
  if (home !== undefined) document.body.classList.toggle("home", home);
  const dark = isDark();
  scene.environmentIntensity = dark ? 0.75 : 1.0;
  // clair : contre-jour bleuté plus présent et ombre portée plus douce mais lisible, pour un rendu « studio »
  key.intensity = dark ? 2.4 : 1.9; rim.intensity = dark ? 1.3 : 0.7; hemi.intensity = dark ? 0.15 : 0.3;
  const accueil = document.body.classList.contains("home");
  ground.material.opacity = dark ? 0.5 : 0.22; ombre.material.uniforms.uForce.value = dark ? 0.85 : 0.36;
  if (accueil && dark) { scene.environmentIntensity = 1.0; hemi.intensity = 0.35; }        // l'intérieur se lit à travers la tôle
  renderer.toneMappingExposure = dark ? 1.05 : 1.15;
}
document.getElementById("themeBtn").addEventListener("click", () => {
  const dark = !isDark();
  document.body.classList.toggle("dark", dark);
  localStorage.setItem("theme", dark ? "sombre" : "clair");
  ambiance();
  for (const m of xrayMaterials) teinterXray(m);
  reveille();
});

// ================================================================ état
let manifest, site;
const themeById = new Map(), rubriqueOfTheme = new Map();
let root = null, state = null;
let cameraBougee = false;                 // vrai dès que l'utilisateur déplace la vue
let explodeT = 0, tween = null, camTween = null, selected = null, selectedSub = null, hovered = null, showTags = true, loadToken = 0;

const v3 = (a) => new THREE.Vector3(a[0], a[1], a[2]);
const scadDir = (a) => new THREE.Vector3(a[0], a[2], -a[1]).normalize();   // direction OpenSCAD -> three
const ease = (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
const loader = new STLLoader();
const geomCache = new Map();

// Carrosserie « rayons X » : vernis transparent. De face on voit l'intérieur ; les contours s'éclairent (Fresnel) et des
// panneaux de studio, calculés dans la carte graphique, se reflètent sur les galbes. Trois rôles, choisis par « xray » :
//   true : tôle, « vitre » : vitrage plus sombre et plus brillant, « trait » : joints d'ouvrants en lignes fines.
// La teinte suit le thème : bleu marine sur fond clair, bleu très clair sur fond sombre.
const xrayMaterials = new Set();
const xrayColor = (role) => new THREE.Color(role === "vitre" ? (isDark() ? 0x05080f : 0x0b1a3c) : role === "trait" ? (isDark() ? 0xb9caff : 0x012169) : isDark() ? 0x7f9cf5 : 0x1c3f94);
function teinterXray(m) {
  const u = m.uniforms, dark = isDark();
  u.uColor.value = xrayColor(m.userData.role); u.uReflet.value.set(dark ? 0xdfe8ff : 0x86a2e0); u.uSombre.value = dark ? 1 : 0;
}
function makeXray(def) {
  const role = typeof def.xray === "string" ? def.xray : "tole";
  const m = new THREE.ShaderMaterial({
    uniforms: { uColor: { value: xrayColor(role) }, uReflet: { value: new THREE.Color() }, uSombre: { value: 1 },
      uBase: { value: def.base ?? 0.04 }, uRim: { value: def.rim ?? 0.6 }, uPower: { value: def.power ?? 2.2 }, uBrillant: { value: def.brillant ?? 0 } },
    vertexShader: `varying vec3 vN; varying vec3 vV; varying vec3 vW; varying vec3 vR;
      void main() { vec4 mv = modelViewMatrix * vec4(position, 1.0); vN = normalize(normalMatrix * normal); vV = normalize(-mv.xyz);
        vW = normalize(mat3(modelMatrix) * normal); vR = (modelMatrix * vec4(position, 1.0)).xyz - cameraPosition; gl_Position = projectionMatrix * mv; }`,
    fragmentShader: `uniform vec3 uColor, uReflet; uniform float uBase, uRim, uPower, uBrillant, uSombre; varying vec3 vN, vV, vW, vR;
      // panneau lumineux rectangulaire à bords doux, vu dans la direction du reflet
      float panneau(vec2 p, vec2 c, vec2 t, float d) { vec2 q = abs(p - c) - t; return (1.0 - smoothstep(-d, d, q.x)) * (1.0 - smoothstep(-d, d, q.y)); }
      void main() {
        float f = pow(1.0 - abs(dot(normalize(vN), normalize(vV))), uPower);
        vec3 r = reflect(normalize(vR), normalize(vW)); vec2 h = r.xz / (abs(r.y) + 0.35);
        float plafond = r.y > 0.0 ? panneau(h, vec2(0.0, 0.0), vec2(1.7, 0.42), 0.16) : 0.0;                       // boîte à lumière au plafond
        float mur = panneau(vec2(atan(r.x, r.z), r.y), vec2(0.6, 0.27), vec2(1.5, 0.055), 0.05)                       // bandeaux latéraux
                  + panneau(vec2(atan(r.x, r.z), r.y), vec2(-2.2, 0.30), vec2(0.9, 0.08), 0.06);
        float sol = r.y < 0.0 ? smoothstep(-0.62, -0.05, r.y) * (1.0 - smoothstep(-0.05, 0.0, r.y)) : 0.0;          // sol clair qui remonte vers l'horizon
        float e = uBrillant * (0.55 * plafond + 0.8 * mur + 0.22 * sol * sol) * (0.45 + 0.55 * f);
        float a = clamp((uBase + uRim * f) * mix(1.45, 1.0, uSombre) + e, 0.0, 1.0);                      // fond clair : teinte plus présente
        gl_FragColor = vec4(mix(uColor * (0.8 + 0.5 * f * uSombre), uReflet, clamp(e / max(a, 0.001), 0.0, 1.0)), a);
        #include <colorspace_fragment>
      }`,
    transparent: true, depthWrite: false, side: THREE.FrontSide,
  });
  m.userData.baseOpacity = 0.1; m.userData.xray = true; m.userData.role = role;
  teinterXray(m); xrayMaterials.add(m);
  return m;
}
function makeMaterial(def) {
  if (def.xray) return makeXray(def);
  const op = def.opacity ?? 1;
  const m = new THREE.MeshPhysicalMaterial({
    color: new THREE.Color().setRGB(...def.color, THREE.SRGBColorSpace),
    metalness: def.metalness ?? 0, roughness: def.roughness ?? 0.5,
    clearcoat: def.clearcoat ?? 0, clearcoatRoughness: 0.12,
    transparent: true, opacity: op, depthWrite: op >= 1, side: op < 1 ? THREE.DoubleSide : THREE.FrontSide,
  });
  m.userData.baseOpacity = op;
  if (def.lueur) { m.userData.lueur = new THREE.Color(...def.lueur); m.emissive.copy(m.userData.lueur); }   // DEL, écrans : lumière propre
  const fam = famille(def); if (fam) texturer(m, fam);        // grain, stries, nuances : voir matieres.js
  return m;
}
// Modèles compactés (pack.py) : un .glb par thème, un nœud « <pièce>__<n> » par morceau, positions quantifiées
// sur 16 bits que la translation et l'échelle du nœud déquantifient. Repère OpenSCAD (mm, Z vers le haut).
const gltfLoader = new GLTFLoader();
const packCache = new Map();
// barre de progression sous la navigation + pourcentage dans l'indicateur de chargement
const bar = document.getElementById("progress");
function progress(frac) {
  if (frac == null) { bar.classList.remove("on"); bar.style.transform = "scaleX(0)"; return; }
  bar.classList.add("on");
  bar.style.transform = `scaleX(${Math.max(0.03, Math.min(frac, 1))})`;
  const pct = Math.round(Math.min(frac, 0.99) * 100);
  $("#loading span").textContent = pct > 0 ? `Chargement ${pct} %` : "Chargement";
}
async function lireGz(url) {
  const r = await fetch(url); if (!r.ok) throw new Error(`HTTP ${r.status}`);
  const total = +r.headers.get("content-length") || 0; let recu = 0;
  const suivi = new TransformStream({ transform(bloc, c) { recu += bloc.byteLength; if (total) progress(recu / total); c.enqueue(bloc); } });
  return new Response(r.body.pipeThrough(suivi).pipeThrough(new DecompressionStream("gzip"))).arrayBuffer();
}
function loadPacked(theme) {
  if (!packCache.has(theme.id)) packCache.set(theme.id, new Promise((ok, ko) => {
    progress(0);
    const url = theme.glb + (theme.glb_v ? `?v=${theme.glb_v}` : ""), rate = (err) => { progress(null); packCache.delete(theme.id); ko(err); };
    const pret = (gltf) => {
      const byName = new Map();
      gltf.scene.traverse((o) => { if (o.isMesh) byName.set(o.name, o); });
      progress(1); setTimeout(() => progress(null), 350);
      ok(byName);
    };
    if (theme.glb.endsWith(".gz")) {                       // hébergement sans compression des modèles (GitHub Pages) : le navigateur décompresse lui-même
      lireGz(url).then((octets) => gltfLoader.parse(octets, "", pret, rate)).catch(rate);
      return;
    }
    gltfLoader.load(url, pret, (e) => {
      // le serveur envoie la version gzip : on rapporte les octets reçus à la taille réelle du modèle
      const total = theme.glb_octets || (e.lengthComputable ? e.total : 0);
      if (total) progress(e.loaded / total);
    }, rate);
  }));
  // on garde les huit derniers modèles téléchargés, pas toute la visite
  for (const id of packCache.keys()) { if (packCache.size <= 8) break; if (id !== theme.id) packCache.delete(id); }
  return packCache.get(theme.id);
}
function unpackGeometry(mesh) {
  const src = mesh.geometry.attributes.position, n = src.count, s = mesh.scale, t = mesh.position;
  const pos = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) {
    pos[i * 3] = src.getX(i) * s.x + t.x; pos[i * 3 + 1] = src.getY(i) * s.y + t.y; pos[i * 3 + 2] = src.getZ(i) * s.z + t.z;
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute("position", new THREE.BufferAttribute(pos, 3));
  g.setIndex(mesh.geometry.index.clone());
  const out = toCreasedNormals(g, CREASE);
  out.computeBoundingBox();
  return out;
}
function loadGeometry(url) {
  if (!geomCache.has(url)) geomCache.set(url, new Promise((ok, ko) => loader.load(url, (g) => {
    g.deleteAttribute("normal");
    const out = toCreasedNormals(mergeVertices(g, 1e-4), CREASE);
    out.computeBoundingBox();
    ok(out);
  }, undefined, ko)));
  return geomCache.get(url);
}

// coupe = [axe, seuil en mm, écart de la moitié au-dessus, écart de l'autre] : une forme fabriquée d'un bloc (les quatre roues, les deux feux)
// se sépare à l'écran en deux moitiés qui s'écartent chacune de leur côté
function moities(geom, [axe, seuil]) {
  const g = geom.index ? geom.toNonIndexed() : geom, pos = g.attributes.position, k = "xyz".indexOf(axe), tri = [[], []];
  for (let i = 0; i < pos.count; i += 3) tri[(pos.array[i * 3 + k] + pos.array[i * 3 + 3 + k] + pos.array[i * 3 + 6 + k]) / 3 > seuil ? 0 : 1].push(i);
  return tri.map((l) => {
    const o = new THREE.BufferGeometry();
    for (const [nom, a] of Object.entries(g.attributes)) {
      const n = a.itemSize * 3, t = new a.array.constructor(l.length * n);
      l.forEach((i, j) => t.set(a.array.subarray(i * a.itemSize, i * a.itemSize + n), j * n));
      o.setAttribute(nom, new THREE.BufferAttribute(t, a.itemSize, a.normalized));
    }
    o.computeBoundingBox(); return o;
  });
}
// ================================================================ chargement d'une scène
async function openScene(theme, { home = false, selectId = null } = {}) {
  const token = ++loadToken;
  $("#loading").style.opacity = 1;
  clearScene();
  ambiance(home);
  const group = new THREE.Group();
  group.rotation.x = -Math.PI / 2; group.scale.setScalar(0.001);
  const parts = new Map(), meshes = [];
  const packed = theme.glb ? await loadPacked(theme).catch(() => null) : null;
  if (theme.glb && !packed) {                                // réseau coupé ou serveur absent : on le dit et on propose de réessayer
    if (token !== loadToken) return;
    $("#loading").style.opacity = 0; $("#controls").hidden = true;
    $("#detail").innerHTML = `<div class="empty">Le modèle 3D n'a pas pu être chargé. Vérifiez la connexion.</div><div class="chips"><button id="reessayer">Réessayer</button></div>`;
    $("#reessayer").onclick = () => openScene(theme, { home, selectId });
    return;
  }
  await Promise.all(theme.pieces.map(async (p) => {
    const part = { ...p, meshes: [], hs: null };
    parts.set(p.id, part);
    await Promise.all(p.geo.map(async (g, i) => {
      const node = packed?.get(`${p.id}__${g.i ?? i}`);
      const geom = node ? unpackGeometry(node) : await loadGeometry(g.file).catch(() => null);
      if (!geom) return;                                   // pièce pas encore fabriquée : on l'ignore
      const coupe = g.coupe ?? p.coupe;
      (coupe ? moities(geom, coupe) : [geom]).forEach((forme, n) => {
        const mesh = new THREE.Mesh(forme, makeMaterial(manifest.materiaux[g.mat] ?? { color: [0.6, 0.6, 0.6] }));
        const glass = mesh.material.userData.baseOpacity < 0.5;
        mesh.castShadow = !glass; mesh.receiveShadow = !glass;
        if (glass) mesh.renderOrder = 2;
        mesh.userData = { partId: p.id, explode: v3(coupe ? coupe[2 + n] : g.explode ?? p.explode), ownTag: !!g.explode, ctx: !!p.contexte, label: g.label ?? null, variante: !!g.variante };
        mesh.userData.horsCadre = !!p.horsCadre; part.meshes.push(mesh); meshes.push(mesh); group.add(mesh);
      });
    }));
  }));
  if (token !== loadToken) return;
  root = group; scene.add(root);
  state = { theme, home, parts, meshes, hasExplode: meshes.some((m) => m.userData.explode.lengthSq() > 0) };
  buildLegend(); buildHotspots();
  $("#loading").style.opacity = 0;
  if (!interactiveParts().length) {                          // aucun fichier 3D disponible pour ce thème
    $("#detail").innerHTML = `<div class="empty">Cette vue éclatée est en cours de fabrication. Revenez dans quelques minutes.</div>`;
    $("#controls").hidden = true;
    return;
  }
  $("#controls").hidden = home && !state.hasExplode; $("#strip").hidden = true;
  tween = null; eclateVers = 0; setExplode(0);
  $("#controls").classList.toggle("fixe", !state.hasExplode);
  frame(true, theme.camera, [0]);                            // toute vue s'ouvre montée : on reconnaît l'ensemble avant de l'écarter
  if (VIGNETTE) { ground.visible = false; setExplode(1); return; }
  if (selectId) pendingSelect = setTimeout(() => { pendingSelect = null; select(selectId); }, state.hasExplode ? 600 : 0);
  else select(null);
}
function clearScene() {
  if (root) scene.remove(root);
  for (const m of state?.meshes ?? []) { m.geometry.dispose(); m.material.dispose(); xrayMaterials.delete(m.material); }   // libère la mémoire graphique
  root = null; state = null; selected = null; hovered = null;
  labels.querySelectorAll(".hs-dot, .hs-chip").forEach((t) => t.remove());
  leaders.innerHTML = ""; $("#legend").innerHTML = ""; $("#detail").innerHTML = ""; $("#strip").innerHTML = "";
}

// ================================================================ éclaté et caméra
function setExplode(t) {
  explodeT = t; ombreAFaire = !!state?.home; reveille();
  const on = t > 0.5;
  const sl = $("#explode"); if (sl && document.activeElement !== sl) sl.value = t;
  $("#segEclate").setAttribute("aria-pressed", on); $("#segMonte").setAttribute("aria-pressed", !on);
  const btn = on ? $("#segEclate") : $("#segMonte"), th = $(".segmented .thumb");
  th.style.width = `${btn.offsetWidth}px`; th.style.transform = `translateX(${btn.offsetLeft - 3}px)`;
  if (state?.sols) ground.position.y = state.sols[0] + (state.sols[1] - state.sols[0]) * t - 0.002;      // le sol reste juste sous les pièces, monté comme éclaté
  if (state) for (const m of state.meshes) {
    m.position.copy(m.userData.explode).multiplyScalar(t);
    if (m.userData.horsCadre) m.visible = t < 0.45;     // l'établi s'efface pendant l'éclaté : il se lirait à travers la carrosserie levée
    if (m.userData.variante) m.visible = t > 0.35;      // variante de conception : absente du véhicule monté, montrée à l'éclaté
  }
}
let eclateVers = 0;      // état demandé, même pendant le mouvement
function animateExplode(to, ms = 1200, delay = 0) {
  eclateVers = to;
  if (CALME) { tween = null; setExplode(to); return; }
  const from = explodeT, start = performance.now() + delay;
  tween = (now) => {
    const k = Math.min(Math.max((now - start) / ms, 0), 1);
    setExplode(from + (to - from) * ease(k));
    if (k >= 1) tween = null;
  };
}
function flyTo(target, position, ms = 900) {
  if (CALME) ms = 1;
  const t0 = controls.target.clone(), p0 = camera.position.clone(), start = performance.now();
  return new Promise((done) => {
    camTween = (now) => {
      const k = ease(Math.min((now - start) / ms, 1));
      controls.target.lerpVectors(t0, target, k); camera.position.lerpVectors(p0, position, k);
      if (k >= 1) { camTween = null; done(); }
    };
  });
}
// Cadrage exact d'une vue éclatée : tout ce qui est visible, monté comme éclaté (une variante masquée une fois montée ne compte pas), tient dans la zone libre de l'écran
// (sous la barre du haut, au-dessus des commandes, à gauche de la nomenclature). Modifie target, renvoie la distance.
function fitView(target, dir, dist, etats) {
  const R = stage.getBoundingClientRect(), W = R.width, H = R.height; if (!W || !H) return dist;
  if (VIGNETTE) return ajuste(target, dir, dist, W, H, 12, W - 12, 12, H - 12, etats);
  const c = $("#controls").getBoundingClientRect(), p = $("#panel").getBoundingClientRect(), t = $("#heroText").getBoundingClientRect();
  const etroit = W <= 960, m = etroit ? 22 : 44;
  const bas = c.height ? c.top : etroit ? p.top : R.bottom;      // fiche ouverte au téléphone : les commandes sont masquées
  const x0 = m, x1 = (etroit ? W : p.left - R.left) - m, y0 = t.bottom - R.top + (etroit ? 14 : 22), y1 = bas - R.top - m * 0.6;
  if (x1 - x0 < 80 || y1 - y0 < 80) return dist;
  return ajuste(target, dir, dist, W, H, x0, x1, y0, y1, etats);
}
function ajuste(target, dir, dist, W, H, x0, x1, y0, y1, etats) {
  const pts = [], v = new THREE.Vector3();
  for (const o of state.meshes) {
    const b = o.geometry.boundingBox, e = o.userData.explode;
    for (const k of (VIGNETTE ? [1] : state.hasExplode ? etats : [0]).filter((k) => k || !o.userData.variante || !state.hasExplode)) for (let i = 0; i < 8; i++)
      pts.push(root.localToWorld(v.set(i & 1 ? b.max.x : b.min.x, i & 2 ? b.max.y : b.min.y, i & 4 ? b.max.z : b.min.z).addScaledVector(e, k)).clone());
  }
  const right = new THREE.Vector3().crossVectors(new THREE.Vector3(0, 1, 0), dir).normalize(), up = new THREE.Vector3().crossVectors(dir, right);
  const f = H / 2 / Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2);          // pixels par unité à distance 1
  for (let n = 0; n < 40; n++) {
    let a0 = Infinity, a1 = -Infinity, b0 = Infinity, b1 = -Infinity;
    for (const q of pts) {
      v.copy(q).sub(target); const z = Math.max(dist - v.dot(dir), dist * 0.05), x = W / 2 + f * v.dot(right) / z, y = H / 2 - f * v.dot(up) / z;
      a0 = Math.min(a0, x); a1 = Math.max(a1, x); b0 = Math.min(b0, y); b1 = Math.max(b1, y);
    }
    target.addScaledVector(right, ((a0 + a1) - (x0 + x1)) / 2 * dist / f).addScaledVector(up, -((b0 + b1) - (y0 + y1)) / 2 * dist / f);
    dist *= Math.max((a1 - a0) / (x1 - x0), (b1 - b0) / (y1 - y0)) ** 0.8;      // amorti : la perspective rend le calcul non linéaire
  }
  return dist;
}
// états à faire tenir à l'écran : monté seul, ou monté et éclaté
const etatsVus = (t = eclateVers) => (t > 0 ? [0, 1] : [0]);
function frame(reset, camDir, etats = etatsVus()) {
  if (!state) return;
  const box = new THREE.Box3(), prev = explodeT;
  const vus = state.home ? state.meshes.filter((m) => !m.userData.horsCadre) : [root];      // l'établi est un décor : il ne recule pas la caméra
  let sol = 0;
  for (const t of !state.hasExplode ? [0] : state.home ? etats : [0, 1]) { setExplode(t); root.updateMatrixWorld(true); vus.forEach((o) => box.expandByObject(o)); if (t === 0) sol = state.home ? box.min.y : Math.min(...state.meshes.filter((m) => m.visible).map((m) => new THREE.Box3().setFromObject(m).min.y)); }
  if (state.home) box.min.y = sol;
  state.sols = [sol, box.min.y];
  setExplode(prev); root.updateMatrixWorld(true);
  const sphere = box.getBoundingSphere(new THREE.Sphere());
  ombre.visible = state.home; ground.visible = !state.home;
  if (state.home) {
    const tout = new THREE.Box3().setFromObject(root), c = tout.getCenter(new THREE.Vector3()), t = tout.getSize(new THREE.Vector3()), demi = Math.max(t.x, t.z) / 2 + 1.2;
    projection.uSol.value = box.min.y; projection.uCentre.value.set(c.x, c.z); projection.uDemi.value = demi;
    ombre.scale.set(2 * demi, 2 * demi, 1); ombre.position.set(c.x, box.min.y - 0.001, c.z); ombreAFaire = true;
  }
  key.position.copy(sphere.center).add(LUMIERE.clone().multiplyScalar(sphere.radius * 2));
  key.target.position.copy(sphere.center);
  rim.position.copy(sphere.center).add(new THREE.Vector3(-1.2, 0.8, -1).multiplyScalar(sphere.radius * 2));
  const sc = key.shadow.camera, r = sphere.radius * 1.3;
  Object.assign(sc, { left: -r, right: r, top: r, bottom: -r, near: 0.01, far: sphere.radius * 6 }); sc.updateProjectionMatrix();
  if (reset) {
    if (!camDir?.isVector3) cameraBougee = false;          // un vecteur : l'angle choisi par l'utilisateur, gardé tel quel
    const dir = camDir?.isVector3 ? camDir.clone() : scadDir(camDir ?? [-0.62, -0.82, 0.5]);
    // cadrage sur le plus petit des deux angles de champ (écran en portrait sur téléphone)
    const vfov = THREE.MathUtils.degToRad(camera.fov), hfov = 2 * Math.atan(Math.tan(vfov / 2) * camera.aspect);
    let dist = sphere.radius / Math.tan(Math.min(vfov, hfov) / 2) * (state.home ? (etats.length > 1 ? 0.88 : 1.0) : 0.95);
    // décale la cible pour laisser la place au panneau (vues éclatées) ou au titre (accueil)
    const target = sphere.center.clone();
    const right = new THREE.Vector3().crossVectors(dir, new THREE.Vector3(0, 1, 0)).normalize();
    if (stage.clientWidth > 960) target.addScaledVector(right, -sphere.radius * (state.home ? 0.16 : 0.22));
    if (state.home) target.y -= sphere.radius * 0.08;
    if (stage.clientWidth <= 960) {                     // écran étroit : la nomenclature occupe le bas, on remonte la scène
      const up = new THREE.Vector3(0, 1, 0).addScaledVector(dir, -dir.y).normalize();
      target.addScaledVector(up, -sphere.radius * 0.55);
    }
    if (!state.home) dist = fitView(target, dir, dist, etats);
    const pos = target.clone().addScaledVector(dir, dist);
    camera.near = dist / 100; camera.far = dist * 10; camera.updateProjectionMatrix();
    if (reset === "fly") return flyTo(target, pos, 800);
    controls.target.copy(target); camera.position.copy(pos); controls.update();
  }
}

// ================================================================ nomenclature, liste des rubriques, repères
// quantité courte pour la nomenclature : « 4 », « 2 à 4 » -> « 2–4 », « 0 ou 1 (selon modèle) » -> « 0–1 »
const qteCourte = (q) => { const m = /^(\d+)(?:\s*(?:à|ou|-|–)\s*(\d+))?/.exec(q ?? ""); return m ? (m[2] ? `${m[1]}–${m[2]}` : m[1]) : ""; };
const interactiveParts = () => [...state.parts.values()].filter((p) => !p.contexte && p.meshes.length).sort((a, b) => a.num - b.num);
function buildLegend() {
  if (state.home) {
    // menu latéral : rubriques, chacune dépliable sur ses thèmes (accès direct aux vues éclatées)
    $("#panelEyebrow").textContent = "Rubriques";
    const all = rubriquesMotor().flatMap(themesMotor);
    $("#panelCount").textContent = `${all.filter((t) => themeById.has(t.id)).length} vues disponibles sur ${all.length}`;
    const zoneOf = new Map(interactiveParts().filter((p) => !p.vue).map((p) => [p.rubrique, p]));      // le pont et les vêtements mènent droit à leur vue : la ligne du menu garde sa rubrique
    let domaine = null;
    rubriquesMotor().forEach((r, i) => {
      const d = site.domaines?.find((x) => x.rubriques.includes(r.id))?.titre;      // intertitre au premier élément de chaque domaine
      if (d && d !== domaine) { const t = document.createElement("li"); t.className = "domaine"; t.textContent = domaine = d; $("#legend").appendChild(t); }
      const p = zoneOf.get(r.id);                       // zone cliquable sur le véhicule, s'il y en a une
      const li = document.createElement("li");
      li.className = "rub";
      for (const q of interactiveParts()) if (q.rubrique === r.id) q.homeNum = i + 1;                          // même numéro dans le menu et sur la pastille de la zone
      li.innerHTML = `<div class="rub-row"><span class="num">${i + 1}</span><span class="lib">${esc(rTitre(r))}<span class="sub">${esc(rResume(r))}</span></span>` +
        `<button class="chev" aria-label="Voir les thèmes"><svg viewBox="0 0 24 24"><path d="M9 6l6 6-6 6" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg></button></div>` +
        `<ul class="sub-themes">${themesMotor(r).map((t) => `<li><a href="#/t/${esc(t.id)}" class="${themeById.has(t.id) ? "" : "off"}">${esc(t.titre)}</a></li>`).join("")}</ul>`;
      li.querySelector(".rub-row").onclick = (e) => {
        if (e.target.closest(".chev")) { li.classList.toggle("open"); return; }
        p ? openRubrique(p.id) : (location.hash = `#/r/${r.id}`);
      };
      if (p) { li.onmouseenter = () => hover(p.id); li.onmouseleave = () => hover(null); p.li = li; }
      $("#legend").appendChild(li);
    });
    return;
  }
  $("#panelEyebrow").textContent = "Nomenclature";
  const ip = interactiveParts();
  $("#panelCount").textContent = ((n) => `${n} famille${n > 1 ? "s" : ""} de pièces`)(ip.filter((p) => p.vendable).length);
  for (const p of ip) {
    const li = document.createElement("li");
    li.innerHTML = `<span class="num ${p.vendable ? "" : "ctx"}">${esc(p.num)}</span><span class="lib">${esc(p.libelle)}</span>` +
                   (qteCourte(p.qte) ? `<span class="qte">×${esc(qteCourte(p.qte))}</span>` : "");
    li.tabIndex = 0; li.setAttribute("role", "button");
    li.onkeydown = (e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); li.click(); } };
    li.onclick = () => select(selected === p.id ? null : p.id);
    li.onmouseenter = () => hover(p.id); li.onmouseleave = () => hover(null);
    $("#legend").appendChild(li); p.li = li;
  }
}
// Sous-repères : une famille peut montrer plusieurs morceaux distincts (variantes, joint fourni, côté
// gauche / droit, emplacements différents). Les morceaux de même sous-libellé forment un sous-ensemble
// repéré « 5a », « 5b »… ; sans sous-libellé, un sous-ensemble par éclaté distinct, sinon un seul repère.
function subGroups(p) {
  const groups = new Map();
  for (const m of p.meshes) {
    const k = m.userData.label ?? (m.userData.ownTag ? m.userData.explode.toArray().join(",") : "piece");
    if (!groups.has(k)) groups.set(k, { label: m.userData.label, meshes: [] });
    groups.get(k).meshes.push(m);
  }
  const list = [...groups.values()];
  list.forEach((g, i) => {
    g.code = list.length > 1 ? `${p.num}${String.fromCharCode(97 + i)}` : `${p.num}`;
    for (const m of g.meshes) { m.userData.code = g.code; m.userData.subLabel = g.label; }
  });
  return list;
}
// Une seule pastille par famille ; un trait de rappel part de la pastille vers chaque exemplaire
// (sous-ensemble 5a, 5b… ou emplacement), comme sur une planche de catalogue.
function buildHotspots() {
  for (const p of interactiveParts()) {
    p.subs = subGroups(p);
    p.anchors = p.ancre ? [{ meshes: [p.meshes[0]], code: `${p.num}` }] : p.subs;
    const chip = document.createElement("div");
    chip.className = `hs-chip ${p.vendable ? "" : "ctx"}`;
    chip.innerHTML = `<span class="n">${esc(p.homeNum ?? p.num)}</span><span class="t">${esc(p.libelle)}</span>`;
    const act = (e) => { e.stopPropagation(); state.home ? openRubrique(p.id) : select(selected === p.id ? null : p.id); };
    chip.onclick = act; chip.onmouseenter = () => hover(p.id); chip.onmouseleave = () => hover(null);
    labels.append(chip);
    p.hs = { chip, ends: [] };
    for (const g of p.anchors) {
      const dot = document.createElement("div"); dot.className = "hs-dot";
      dot.title = g.label ? `${g.code} · ${g.label}` : p.libelle;
      dot.onclick = (e) => { e.stopPropagation(); state.home ? openRubrique(p.id) : select(p.id, p.anchors.length > 1 ? g.code : null); };
      dot.onmouseenter = () => hover(p.id); dot.onmouseleave = () => hover(null);
      const line = document.createElementNS("http://www.w3.org/2000/svg", "line");
      labels.append(dot); leaders.appendChild(line);
      p.hs.ends.push({ dot, line, code: g.code });
    }
  }
}
const _c = new THREE.Vector3(), _a = new THREE.Vector3(), _b = new THREE.Vector3();
function toScreen(v, w, h) { _a.copy(v).project(camera); return [(_a.x + 1) / 2 * w, (1 - _a.y) / 2 * h, _a.z]; }
// point d'accroche d'un groupe : son centre, ou le sommet le plus proche si ce centre tombe dans le vide
// (petites pièces éloignées réunies sous un même repère, anneau, tuyau courbe…)
function anchorPoint(ms) {
  const c = new THREE.Vector3(), box = new THREE.Box3(), v = new THREE.Vector3();
  for (const m of ms) { c.add(m.geometry.boundingBox.getCenter(v)); box.union(m.geometry.boundingBox); }
  c.divideScalar(ms.length);
  let best = null, d2 = Infinity;
  for (const m of ms) {
    const pos = m.geometry.attributes.position, pas = Math.max(1, Math.floor(pos.count / 6000));
    for (let i = 0; i < pos.count; i += pas) {
      const d = v.fromBufferAttribute(pos, i).distanceToSquared(c);
      if (d < d2) { d2 = d; best = { m, v: v.clone() }; }
    }
  }
  const diag = box.getSize(v).length();
  return best && Math.sqrt(d2) > 0.06 * diag ? best : { m: ms[0], v: c };
}
function anchorWorld(p, group) {
  const ms = group.meshes;
  if (p.ancre) _c.fromArray(p.ancre).add(ms[0].position);
  else {
    group.point ??= anchorPoint(ms);
    _c.copy(group.point.v).add(group.point.m.position);
  }
  return root.localToWorld(_c.clone());
}
// exemplaire le plus gros parmi ceux qui sont visibles
function mainAnchor(p, vis) {
  let best = -1, size = -1;
  p.anchors.forEach((g, i) => {
    g.taille ??= Math.max(...g.meshes.map((m) => m.geometry.boundingBox.getSize(_b).length()));
    if ((vis[i] || best < 0) && (g.taille > size || (vis[i] && !vis[best]))) { best = i; size = g.taille; }
  });
  return best;
}
// accueil : deux pastilles ne se recouvrent jamais, quel que soit l'angle ; elles s'écartent de quelques pixels
function ecarte(w, h) {
  const l = [], D = w <= 640 ? 20 : 25, MAX = 26;
  for (const p of state.parts.values()) if (p.hs?.chip) { const [x, y, z] = toScreen(anchorWorld(p, p.anchors[0]), w, h); l.push({ id: p.id, x, y, x0: x, y0: y, z }); }
  for (let n = 0; n < 24; n++) {
    let bouge = false;
    for (let i = 0; i < l.length; i++) for (let j = i + 1; j < l.length; j++) {
      const a = l[i], b = l[j]; let dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy);
      if (d >= D) continue;
      if (d < 0.5) { dx = 1; dy = 0.4; d = 1.08; }
      const k = (D - d) / 2 / d; a.x -= dx * k; a.y -= dy * k; b.x += dx * k; b.y += dy * k; bouge = true;
    }
    if (!bouge) break;
  }
  for (const a of l) { const dx = a.x - a.x0, dy = a.y - a.y0, d = Math.hypot(dx, dy); if (d > MAX) { a.x = a.x0 + dx * MAX / d; a.y = a.y0 + dy * MAX / d; } }
  return new Map(l.map((a) => [a.id, [[a.x, a.y, a.z]]]));
}
function updateHotspots() {
  if (!state) return;
  const w = stage.clientWidth, h = stage.clientHeight;
  const center = toScreen(controls.target, w, h);
  const decale = state.home ? ecarte(w, h) : null;
  const placed = [];                                   // centres des pastilles déjà posées (évitement des chevauchements)
  for (const p of state.parts.values()) {
    if (!p.hs?.chip) continue;
    const pts = decale?.get(p.id) ?? p.anchors.map((g) => toScreen(anchorWorld(p, g), w, h));
    // un exemplaire dont toutes les pièces sont cachées (variante en position montée) n'a ni point ni trait
    let vis = pts.map(([, , z], i) => showTags && z < 1 && p.anchors[i].meshes.some((m) => m.visible));
    // famille très dispersée (plus de 4 exemplaires ou sous-ensembles) : un seul trait, vers le plus gros ;
    // tous apparaissent au survol ou à la sélection, sinon les traits se croisent et la vue devient illisible
    let base = pts;
    if (!state.home && pts.length > 4) {
      const m = mainAnchor(p, vis);
      base = [pts[m]];
      if (p.id !== selected && p.id !== hovered) vis = vis.map((v, i) => v && i === m);
    }
    // pastille : écartée du centre de la scène, depuis le barycentre des exemplaires
    const cx = base.reduce((s, q) => s + q[0], 0) / base.length, cy = base.reduce((s, q) => s + q[1], 0) / base.length;
    const dx = cx - center[0], dy = cy - center[1], n = Math.hypot(dx, dy) || 1;
    const L = state.home ? 0 : 52 + (base.length > 1 ? 18 : 0);
    const tx = state.home ? pts[0][0] + 14 : cx + dx / n * L; let ty = state.home ? pts[0][1] - 26 : cy + dy / n * L;
    const { chip, ends } = p.hs;
    chip.style.display = vis.some(Boolean) ? "" : "none";
    // pastilles qui se chevauchent : on décale celle-ci verticalement, par pas, jusqu'à trouver une place libre
    if (!state.home && vis.some(Boolean)) {
      let y = ty;
      for (let k = 0; k < 12 && placed.some(([px, py]) => Math.abs(px - tx) < 30 && Math.abs(py - y) < 26); k++) y = ty + (k % 2 ? -1 : 1) * 26 * Math.ceil((k + 1) / 2);
      ty = y; placed.push([tx, ty]);
    }
    chip.style.left = `${tx}px`; chip.style.top = `${ty}px`;
    // la pastille s'ouvre vers l'extérieur : ancrée par la gauche à droite du centre, par la droite à gauche
    chip.style.setProperty("--ax", state.home ? "0px" : dx >= 0 ? "-14px" : "calc(-100% + 14px)");
    ends.forEach(({ dot, line }, i) => {
      const [x, y] = pts[i];
      dot.style.display = vis[i] ? "" : "none";
      line.style.display = vis[i] && !state.home ? "" : "none";
      dot.style.left = `${x}px`; dot.style.top = `${y}px`;
      line.setAttribute("x1", x); line.setAttribute("y1", y); line.setAttribute("x2", tx); line.setAttribute("y2", ty);
    });
  }
}

// ================================================================ survol et sélection
function paint() {
  reveille();
  if (!state) return;
  const focus = selected ?? (state.home ? hovered : null);
  for (const p of state.parts.values()) {
    if (p.contexte) continue;
    const isSel = p.id === selected, isHot = p.id === hovered, dim = focus && p.id !== focus;
    for (const m of p.meshes) {
      if (m.material.userData.xray) continue;           // matière radiographique : ni émission ni opacité réglables
      const base = m.material.userData.baseOpacity;
      const subFocus = isSel && selectedSub && p.subs?.length > 1;
      const strong = isSel && (!subFocus || m.userData.code === selectedSub);
      m.material.emissive.copy(isSel ? ACCENT_SEL : ACCENT).multiplyScalar(strong ? 0.45 : isSel ? 0.12 : isHot ? (state.home ? 0.55 : 0.32) : 0);
      if (m.material.userData.lueur && !dim) m.material.emissive.add(m.material.userData.lueur);
      m.material.opacity = dim ? Math.min(base, isHot ? 0.55 : state.home ? 0.35 : 0.14) : base;
      m.material.depthWrite = !dim && base >= 1; m.castShadow = !dim && base >= 1;
    }
    if (p.hs?.chip) {
      const { chip, ends } = p.hs;
      chip.classList.toggle("sel", isSel); chip.classList.toggle("hot", isHot); chip.classList.toggle("dim", !!dim && !isHot);
      for (const { dot, line, code } of ends) {
        dot.classList.toggle("dim", !!dim && !isHot);
        line.classList.toggle("on", isSel && (!selectedSub || code === selectedSub));
        line.classList.toggle("dim", !!dim && !isHot);
      }
    }
    p.li?.classList.toggle("sel", isSel); p.li?.classList.toggle("hot", isHot);
  }
}
const CHEVRON = (d) => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${d}" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
// pièce suivante ou précédente dans l'ordre de la nomenclature, en boucle
function voisine(pas) {
  const l = interactiveParts(); if (!l.length) return;
  const i = l.findIndex((p) => p.id === selected);
  select(l[i < 0 ? (pas > 0 ? 0 : l.length - 1) : (i + pas + l.length) % l.length].id);
}
function hover(id) { hovered = id; paint(); stage.style.cursor = id ? "pointer" : ""; }

let pendingSelect = null;   // sélection différée d'un lien direct, annulée dès que l'utilisateur sélectionne lui-même
function select(id, sub = null, touchee = false) {
  if (!state || state.home) return;
  if (pendingSelect) { clearTimeout(pendingSelect); pendingSelect = null; }
  selected = id && state.parts.has(id) ? id : null;
  selectedSub = selected ? sub : null;
  document.body.classList.toggle("fiche", !!selected);           // au téléphone, la fiche prend la place de la nomenclature
  paint();
  const det = $("#detail");
  if (!selected) {
    const souris = matchMedia("(pointer: fine)").matches;
    const soeurs = themesMotor(rubriqueOfTheme.get(state.theme.id) ?? { themes: [] }).filter((t) => t.id !== state.theme.id && themeById.has(t.id));
    det.innerHTML = `<div class="empty">Touchez une pièce, un repère ou une ligne de la nomenclature pour afficher sa fiche.` +
      (souris ? `<div class="touches"><span><kbd>←</kbd><kbd>→</kbd> pièce</span><span><kbd>E</kbd> monté / éclaté</span><span><kbd>R</kbd> recentrer</span><span><kbd>/</kbd> chercher</span></div>` : "") + `</div>` +
      (soeurs.length ? `<div class="assoc-t">Autres vues de la rubrique</div><div class="chips">` + soeurs.map((t) => `<a href="#/t/${esc(t.id)}">${esc(t.titre)}</a>`).join("") + `</div>` : "");
    history.replaceState(null, "", `#/t/${state.theme.id}`);
    return;
  }
  const p = state.parts.get(selected);
  if (!touchee && state.hasExplode && !eclateVers && cachee(p)) bascule(1);      // pièce cachée par l'ensemble monté : on l'ouvre pour la montrer
  history.replaceState(null, "", `#/t/${state.theme.id}/${p.id}`);
  p.li?.scrollIntoView({ block: "nearest", behavior: "smooth" });
  const row = (k, v) => (v ? `<dt>${k}</dt><dd>${esc(v)}</dd>` : "");
  const assoc = (p.associees ?? []).filter((a) => state.parts.has(a));
  det.innerHTML =
    `<div class="fiche-nav"><button data-pas="-1" title="Pièce précédente (←)" aria-label="Pièce précédente">${CHEVRON("M15 6l-6 6 6 6")}</button><button data-pas="1" title="Pièce suivante (→)" aria-label="Pièce suivante">${CHEVRON("M9 6l6 6-6 6")}</button>` +
      `<button data-act="cadrer" title="Cadrer la pièce" aria-label="Cadrer la pièce">${CHEVRON("M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5")}</button><button data-act="lien" title="Copier le lien de cette pièce" aria-label="Copier le lien de cette pièce">${CHEVRON("M10 14a4 4 0 0 0 6 0l3-3a4 4 0 0 0-6-6l-1 1M14 10a4 4 0 0 0-6 0l-3 3a4 4 0 0 0 6 6l1-1")}</button>` +
      `<button data-act="fermer" title="Fermer la fiche (Échap)" aria-label="Fermer la fiche">${CHEVRON("M6 6l12 12M18 6L6 18")}</button></div>` +
    `<div class="kicker ${p.vendable ? "" : "ctx"}">Repère ${esc(p.num)}${p.vendable ? "" : " · contexte"}</div>` +
    (p.canal ? `<div class="canal canal-${esc(p.canal.split(" ")[0].toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""))}">${esc(p.canal)}</div>` : "") +
    `<h3>${esc(p.libelle)}</h3>` +
    `<dl>${row("Caractéristique", p.precision)}${row("Quantité", p.qte)}${row("Position", p.position)}</dl>` +
    (p.subs?.length > 1 ? `<div class="assoc-t">Composition de la vue</div><ul class="compo">` +
      p.subs.map((g) => `<li data-sub="${g.code}" class="${g.code === selectedSub ? "on" : ""}"><span class="n">${g.code}</span>${esc(g.label ?? "Élément")}</li>`).join("") + `</ul>` : "") +
    (p.sous_familles?.length ? `<div class="assoc-t">Sous-familles au catalogue</div><ul class="sousfam">` +
      p.sous_familles.map((f) => `<li>${esc(f)}</li>`).join("") + `</ul>` : "") +
    (p.conseil ? `<div class="conseil"><b>Conseil atelier</b>${esc(p.conseil)}</div>` : "") +
    (assoc.length ? `<div class="assoc-t">À remplacer ou contrôler avec</div><div class="chips">` +
      assoc.map((a) => `<button data-id="${esc(a)}">${state.parts.get(a).num} · ${esc(state.parts.get(a).libelle)}</button>`).join("") + `</div>` : "");
  det.scrollTop = 0;
  det.querySelectorAll("[data-pas]").forEach((b) => (b.onclick = () => voisine(+b.dataset.pas)));
  det.querySelector("[data-act=fermer]").onclick = () => select(null);
  det.querySelector("[data-act=cadrer]").onclick = () => cadrer(p.id);
  det.querySelector("[data-act=lien]").onclick = async (e) => {
    const b = e.currentTarget;
    try { await navigator.clipboard.writeText(location.href); b.classList.add("ok"); b.title = "Lien copié"; setTimeout(() => b.classList.remove("ok"), 1500); } catch { /* presse-papiers refusé : l'adresse reste dans la barre */ }
  };
  det.querySelectorAll(".chips button").forEach((b) => (b.onclick = () => select(b.dataset.id)));
  det.querySelectorAll(".compo li").forEach((li) => (li.onclick = () => select(p.id, selectedSub === li.dataset.sub ? null : li.dataset.sub)));
  window.dispatchEvent(new CustomEvent("piece-selectionnee", { detail: { theme: state.theme.id, id: p.id, num: p.num, libelle: p.libelle } }));
}

// accueil : vol de caméra vers la zone, puis ouverture de la rubrique
async function openRubrique(pid) {
  if (!state?.home) return;
  const p = state.parts.get(pid);
  const target = anchorWorld(p, p.anchors[0]);
  const dir = camera.position.clone().sub(controls.target).normalize();
  const dist = camera.position.distanceTo(controls.target) * 0.45;
  hover(pid);
  await flyTo(target, target.clone().addScaledVector(dir, dist), 750);
  location.hash = p.vue ? `#/t/${p.vue}` : `#/r/${p.rubrique}`;          // le pont mène droit à sa vue
}

const ray = new THREE.Raycaster(), ptr = new THREE.Vector2();
let pickedMesh = null;
function pick(ev) {
  if (!state) return null;
  const r = renderer.domElement.getBoundingClientRect();
  ptr.set(((ev.clientX - r.left) / r.width) * 2 - 1, -((ev.clientY - r.top) / r.height) * 2 + 1);
  ray.setFromCamera(ptr, camera);
  // les volumes de contexte opaques (carrosserie) masquent ce qu'ils couvrent ; le vitrage, non
  const hits = ray.intersectObjects(state.meshes, false);
  for (const h of hits) {
    const m = h.object;
    if (m.userData.ctx) { if (m.material.userData.baseOpacity >= 1) return null; continue; }
    if (selected && m.userData.partId !== selected && m.material.opacity <= 0.5) continue;
    pickedMesh = m;
    return m.userData.partId;
  }
  return null;
}
let downAt = null;
renderer.domElement.addEventListener("pointerdown", (e) => (downAt = [e.clientX, e.clientY]));
renderer.domElement.addEventListener("pointerup", (e) => {
  if (!downAt || Math.hypot(e.clientX - downAt[0], e.clientY - downAt[1]) > 4) return;
  const id = pick(e);
  if (state?.home) { if (id) openRubrique(id); return; }
  const sub = id ? pickedMesh?.userData.code : null;
  select(id === selected && sub === selectedSub ? null : id, state.parts.get(id)?.subs?.length > 1 ? sub : null, true);
});
renderer.domElement.addEventListener("pointermove", (e) => {
  const id = pick(e);
  if (id !== hovered) hover(id);
  if (id && !state.home) {
    const r = stage.getBoundingClientRect(), p = state.parts.get(id);
    const u = pickedMesh?.userData ?? {};
    tooltip.textContent = `${u.code ?? p.num} · ${p.libelle}${u.subLabel ? " — " + u.subLabel : ""}`;
    tooltip.style.left = `${e.clientX - r.left + 14}px`; tooltip.style.top = `${e.clientY - r.top + 14}px`;
    tooltip.style.opacity = 1;
  } else tooltip.style.opacity = 0;
});
renderer.domElement.addEventListener("pointerleave", () => { hover(null); tooltip.style.opacity = 0; });

addEventListener("keydown", (e) => {
  if (e.ctrlKey || e.metaKey || e.altKey || e.target.closest?.("input")) return;
  if (e.key === "/") { e.preventDefault(); $("#search").focus(); $("#search").select(); return; }
  if (!state || $("#view3d").hidden) return;
  if (e.key === "Escape") select(null);
  else if (!state.home && (e.key === "ArrowRight" || e.key === "ArrowLeft")) { e.preventDefault(); voisine(e.key === "ArrowRight" ? 1 : -1); }
  else if (e.key === "e" || e.key === "E") bascule(eclateVers > 0.5 ? 0 : 1);
  else if (e.key === "r" || e.key === "R") frame("fly", state.theme.camera);
});
renderer.domElement.addEventListener("dblclick", (e) => {
  const id = pick(e);
  if (id && !state.home) cadrer(id);
});
function cadrer(id) {
  const p = state.parts.get(id), box = new THREE.Box3();
  for (const m of p.meshes) if (m.visible) box.expandByObject(m);
  if (box.isEmpty()) return;
  const sph = box.getBoundingSphere(new THREE.Sphere());
  const dir = camera.position.clone().sub(controls.target).normalize();
  const dist = Math.max(sph.radius / Math.tan(THREE.MathUtils.degToRad(camera.fov / 2)) * 1.6, camera.near * 20);
  // la pièce se place au milieu de la zone libre, pas sous la nomenclature
  const cible = sph.center.clone(), h = 2 * dist * Math.tan(THREE.MathUtils.degToRad(camera.fov / 2)), W = stage.clientWidth, H = stage.clientHeight;
  if (W > 960) cible.addScaledVector(new THREE.Vector3().crossVectors(new THREE.Vector3(0, 1, 0), dir).normalize(), 185 / H * h);
  else cible.addScaledVector(new THREE.Vector3(0, 1, 0).addScaledVector(dir, -dir.y).normalize(), -0.21 * h);
  flyTo(cible, cible.clone().addScaledVector(dir, dist), 700);
}
// monté ou éclaté : la caméra se rapproche ou s'éloigne avec les pièces ; l'angle choisi par l'utilisateur est gardé
const angle = () => (cameraBougee ? camera.position.clone().sub(controls.target).normalize() : state.theme.camera);
function bascule(to) {
  if (!state?.hasExplode) return;
  if (to) dejaEclate();
  animateExplode(to); frame("fly", angle(), etatsVus());
}
$("#explode").addEventListener("input", (e) => {
  const v = +e.target.value, avant = eclateVers; tween = null; eclateVers = v; setExplode(v);
  if (v && !avant) { dejaEclate(); frame("fly", angle(), [0, 1]); }      // premier écart : la caméra recule assez pour l'éclaté complet
});
$("#explode").addEventListener("change", (e) => { if (+e.target.value < 0.02) bascule(0); });
// le bouton « Éclaté » attire l'œil tant que le visiteur ne s'en est jamais servi
function dejaEclate() { $("#controls").classList.remove("invite"); try { localStorage.setItem("eclate_vu", "1"); } catch { /* stockage refusé */ } }
try { $("#controls").classList.toggle("invite", !localStorage.getItem("eclate_vu")); } catch { /* stockage refusé */ }
// Une pièce est-elle cachée par l'ensemble monté ? Petite image en deux couleurs : la pièce en blanc, seule puis derrière tout ce qui est opaque.
const essaiVue = new THREE.WebGLRenderTarget(400, 240), blanc = new THREE.MeshBasicMaterial({ color: 0xffffff, side: THREE.DoubleSide }), noir = new THREE.MeshBasicMaterial({ color: 0x000000, side: THREE.DoubleSide });
function cachee(p) {
  const avant = state.meshes.map((m) => [m, m.material, m.visible]), fond = renderer.getClearColor(new THREE.Color()), alpha = renderer.getClearAlpha(), px = new Uint8Array(400 * 240 * 4);
  const compte = (seule) => {
    for (const [m, mat, vis] of avant) {
      const sienne = m.userData.partId === p.id;
      m.material = sienne ? blanc : noir; m.visible = vis && (sienne || (!seule && !mat.userData.xray && mat.userData.baseOpacity >= 0.6));
    }
    renderer.setRenderTarget(essaiVue); renderer.clear(); renderer.render(root, camera);
    renderer.readRenderTargetPixels(essaiVue, 0, 0, 400, 240, px);
    let n = 0; for (let i = 0; i < px.length; i += 4) if (px[i] > 127) n++; return n;
  };
  renderer.setClearColor(0x000000, 0);
  try { const seule = compte(true); return !seule || compte(false) / seule < 0.2; }
  finally { for (const [m, mat, vis] of avant) { m.material = mat; m.visible = vis; } renderer.setRenderTarget(null); renderer.setClearColor(fond, alpha); reveille(); }
}
$("#segMonte").onclick = () => bascule(0);
$("#segEclate").onclick = () => bascule(1);
$("#recenter").onclick = () => frame("fly", state?.theme.camera);
$("#tagsBtn").onclick = (e) => { showTags = !showTags; reveille(); e.currentTarget.setAttribute("aria-pressed", showTags); };
new ResizeObserver(() => {
  const w = stage.clientWidth, h = stage.clientHeight;
  if (!w || !h) return;
  renderer.setSize(w, h); camera.aspect = w / h; camera.updateProjectionMatrix();
  setExplode(explodeT);
  // fenêtre redimensionnée ou téléphone tourné : on recadre, sauf si la vue a déjà été déplacée ou une pièce choisie
  if (state && !cameraBougee && !selected && !camTween) frame(true, state.theme.camera);
}).observe(stage);
controls.addEventListener("start", () => { cameraBougee = true; });
renderer.setAnimationLoop((now) => {
  if (!state || $("#view3d").hidden) return;
  const anime = tween || camTween;
  tween?.(now); camTween?.(now);
  if (controls.update() || anime || now < actifJusqua) { if (ombreAFaire && state.home) dessineOmbre(); renderer.render(scene, camera); updateHotspots(); }
});
document.addEventListener("visibilitychange", () => reveille());

// ================================================================ pages
// ================================================================ filtre de motorisation (essence / diesel / électrique)
// Choix mémorisé ; il décide du véhicule de l'accueil, des rubriques et vues proposées, et de la recherche.
let motor = localStorage.getItem("motorisation") || "essence";
const motorDef = () => site.motorisations.find((m) => m.id === motor) ?? site.motorisations[0];
const forMotor = (x) => !x.motorisations || x.motorisations.includes(motor);
// Une même vue change selon la motorisation : « motorisations » sur une pièce ou une forme la réserve à celles citées (pas de pédale
// d'embrayage sur un électrique), « selon » remplace des champs pour l'une d'elles (libellé, texte, variante). Les repères sont renumérotés.
const varie = (x) => x.motorisations || x.selon;
const aVariantes = (th) => th.pieces.some((p) => varie(p) || p.geo.some(varie));
const pieceDe = (tid, pid) => themeById.get(tid)?.pieces.find((p) => p.id === pid);
function pourMoteur(th) {
  if (!th || !aVariantes(th)) return th;
  const pieces = th.pieces.filter(forMotor).map((p) => ({ ...p, ...p.selon?.[motor],
    geo: p.geo.map((g, i) => ({ ...g, ...g.selon?.[motor], i })).filter(forMotor) })).filter((p) => p.geo.length).sort((a, b) => !!a.contexte - !!b.contexte || a.num - b.num);
  return { ...th, moteur: motor, pieces: pieces.map((p, i) => ({ ...p, num: i + 1 })) };
}
const rubriquesMotor = () => site.rubriques.filter(forMotor);
const themesMotor = (r) => r.themes.filter(forMotor);
// titre et résumé d'une rubrique propres à la motorisation choisie, s'il y en a
const rTitre = (r) => r.titres?.[motor] ?? r.titre;
const rResume = (r) => r.resumes?.[motor] ?? r.resume;
function buildMotorSwitch() {
  const box = $("#motor");
  // une motorisation n'est proposée que si son véhicule d'accueil est fabriqué
  const dispo = site.motorisations.filter((m) => themeById.has(m.vehicule));
  if (!dispo.some((m) => m.id === motor)) motor = dispo[0]?.id ?? "essence";
  box.innerHTML = dispo.map((m) => `<button data-m="${esc(m.id)}" aria-pressed="${m.id === motor}">${esc(m.titre)}</button>`).join("");
  box.querySelectorAll("button").forEach((b) => (b.onclick = () => setMotor(b.dataset.m)));
}
function setMotor(m) {
  if (m === motor) return;
  motor = m; localStorage.setItem("motorisation", m);
  $("#motor").querySelectorAll("button").forEach((b) => b.setAttribute("aria-pressed", b.dataset.m === m));
  buildIndex();
  const [, kind, a, pid] = location.hash.split("/");
  // une vue éclatée hors motorisation renvoie à sa rubrique, une rubrique hors motorisation à l'accueil
  if (kind === "t" && !forMotor(site.rubriques.flatMap((r) => r.themes).find((t) => t.id === a) ?? {})) location.hash = `#/r/${rubriqueOfTheme.get(a)?.id}`;
  else if ((kind === "t" || kind === "r") && !forMotor(kind === "r" ? site.rubriques.find((r) => r.id === a) ?? {} : rubriqueOfTheme.get(a) ?? {})) location.hash = "#/";
  else {
    if (kind === "t" && !forMotor(pieceDe(a, pid) ?? {})) history.replaceState(null, "", `#/t/${a}`);      // la pièce ouverte n'existe pas dans cette motorisation
    clearSceneIfHome(); route();
  }
}
// lien direct vers une vue ou une rubrique d'une autre motorisation : on bascule le filtre sur elle plutôt que d'afficher un filtre faux
function alignMotor(...xs) {
  const x = xs.find((o) => o?.motorisations && !o.motorisations.includes(motor));
  if (!x) return;
  motor = x.motorisations[0]; localStorage.setItem("motorisation", motor);
  $("#motor").querySelectorAll("button").forEach((b) => b.setAttribute("aria-pressed", b.dataset.m === motor));
  buildIndex();
}
function clearSceneIfHome() { if (state?.home) { clearScene(); loadToken++; } }

function crumbs(items) {
  $("#crumbs").innerHTML = items.map(([label, href], i) =>
    (i ? `<span class="sep">/</span>` : "") + (href ? `<a href="${esc(href)}">${esc(label)}</a>` : `<span class="cur">${esc(label)}</span>`)).join("");
}
function heroText(eyebrow, title, lead) { $("#heroText").classList.toggle("vue", !lead); $("#eyebrow").textContent = eyebrow; $("#title").textContent = title; $("#lead").textContent = lead; }
const pageTitle = (t) => (document.title = t ? `${t} — Pièces auto 3D` : "Pièces auto 3D — explorateur");
function show3d(on) { $("#view3d").hidden = !on; $("#viewRubrique").hidden = on; }

function pageHome() {
  show3d(true);
  crumbs([]);
  heroText("Après-vente automobile", "Explorez le véhicule.", "Touchez une zone pour découvrir chaque pièce.");
  pageTitle(null);
  const v = motorDef().vehicule;
  if (state?.theme.id !== v) openScene(themeById.get(v) ?? themeById.get("vehicule"), { home: true });
}
function pageRubrique(rid) {
  const r = site.rubriques.find((x) => x.id === rid);
  if (!r) return (location.hash = "#/");
  alignMotor(r);
  ambiance(false);
  show3d(false); clearScene(); loadToken++;
  crumbs([["Véhicule", "#/"], [rTitre(r), null]]);
  $("#rubTitle").textContent = rTitre(r); pageTitle(rTitre(r));
  $("#rubResume").textContent = r.resume;
  $("#rubResume").textContent = forMotor(r) ? rResume(r) : `${r.resume} — non concerné en motorisation ${motorDef().titre.toLowerCase()}`;
  $("#cards").innerHTML = (forMotor(r) ? themesMotor(r) : r.themes).map((t, i) => {
    const th = pourMoteur(themeById.get(t.id));
    const pieces = th ? th.pieces.filter((p) => !p.contexte && p.vendable) : [];
    const preview = pieces.slice(0, 6).map((p) => esc(p.libelle)).join(" · ") + (pieces.length > 6 ? " …" : "");
    return `<a class="card ${th ? "" : "off"}" href="#/t/${esc(t.id)}">
      <div class="thumb">${th ? `<img src="thumbs/${esc(t.id)}.webp" alt="">` : "Vue éclatée en préparation"}</div>
      <div class="body"><h3>${esc(t.titre)}</h3>
        <div class="meta">${th ? `${pieces.length} famille${pieces.length > 1 ? "s" : ""} de pièces` : "Bientôt disponible"}</div>
        <div class="preview">${preview}</div>
        ${th ? `<div class="open">Explorer la vue</div>` : ""}</div></a>`;
  }).join("");
  // pas de style ni de gestionnaire inline (politique de sécurité du contenu stricte)
  $("#cards").querySelectorAll(".card").forEach((c, i) => (c.style.animationDelay = `${i * 60}ms`));
  $("#cards").querySelectorAll(".thumb img").forEach((img) => img.addEventListener("error", () => img.remove()));
  $("#viewRubrique").scrollTop = 0;
}
// vues séparées en deux : les anciens liens mènent à la première des deux
const ANCIENNES = { pont_elevateur: "pont_deux_colonnes", carrosserie_ouvrants: "carrosserie_capot", eclairage: "eclairage_avant" };
function pageTheme(tid, pid) {
  if (ANCIENNES[tid]) return location.replace(`#/t/${ANCIENNES[tid]}`);
  const r = rubriqueOfTheme.get(tid);
  // vue annoncée mais pas encore faite : sa rubrique, où elle porte « Bientôt disponible » ; adresse inconnue : l'accueil
  if (!themeById.has(tid) || !r) return location.replace(`#/${r && !themeById.has(tid) ? `r/${r.id}` : ""}`);
  alignMotor(r, r.themes.find((x) => x.id === tid), pieceDe(tid, pid));
  const th = pourMoteur(themeById.get(tid));
  show3d(true);
  crumbs([["Véhicule", "#/"], [rTitre(r), `#/r/${r.id}`], [r.themes.find((x) => x.id === tid)?.titre ?? th.titre, null]]);
  const titre = r.themes.find((x) => x.id === tid)?.titre ?? th.titre;     // titre de la structure du site, sinon du manifeste
  heroText(rTitre(r), titre, ""); pageTitle(titre);
  if (state?.theme.id === tid && state.theme.moteur === th.moteur) { if (pid !== selected) select(pid ?? null); }
  else openScene(th, { selectId: pid });
}
// liste des vues prêtes relue au plus une fois par minute : une vue publiée pendant la visite apparaît sans recharger
let manifestAt = Date.now();
async function refreshManifest() {
  if (Date.now() - manifestAt < 60000) return;
  manifestAt = Date.now();
  try {
    const m = await (await fetch("themes.json", { cache: "no-store" })).json();
    manifest = m; themeById.clear();
    for (const t of m.themes) if (t.pret !== false) themeById.set(t.id, t);
    buildIndex();
  } catch { /* hors ligne : on garde la liste connue */ }
}
addEventListener("hashchange", () => { refreshManifest(); });
function route() {
  const [, kind, a, b] = location.hash.split("/");
  if (kind === "r") pageRubrique(a);
  else if (kind === "t") pageTheme(a, b);
  else pageHome();
}

// ================================================================ recherche de pièce
let index = [];
const norm = (s) => s.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
function buildIndex() {
  index = [];
  for (const t of themeById.values()) {                     // thèmes prêts ; ceux des autres motorisations viennent après, signalés
    const r = rubriqueOfTheme.get(t.id);
    if (!r) continue;
    const def = r.themes.find((x) => x.id === t.id) ?? {};
    const autre = forMotor(r) && forMotor(def) ? null : site.motorisations.filter((m) => (def.motorisations ?? r.motorisations ?? []).includes(m.id)).map((m) => m.titre).join(", ");
    for (const q of t.pieces) if (!q.contexte) {
      const p = { ...q, ...q.selon?.[motor] };
      index.push({ t, r, p, autre: autre ?? (forMotor(q) ? null : site.motorisations.filter((m) => q.motorisations.includes(m.id)).map((m) => m.titre).join(", ")), hay: norm(`${p.libelle} ${p.precision ?? ""} ${t.titre} ${def.mots ?? ""} ${r.titre} ${(p.sous_familles ?? []).join(" ")}`) });
    }
  }
}
const results = $("#results");
// mots courants de l'atelier, traduits vers les libellés du site
const ATELIER = { fap: "filtre a particules", clim: "climatisation", valise: "diagnostic", adblue: "uree", torx: "six lobes", phillips: "cruciforme", pozidriv: "pz", cata: "catalyseur", spi: "joint spi", amorto: "amortisseur", alterno: "alternateur" };
$("#search").addEventListener("input", (e) => {
  const brut = norm(e.target.value).trim(), q = ATELIER[brut] ?? brut.split(/\s+/).map((w) => ATELIER[w] ?? w).join(" ");
  if (q.length < 2) { results.hidden = true; return; }
  const words = q.split(/\s+/);
  // classement : libellé qui commence par la recherche, puis libellé qui contient tous les mots, puis le reste ; à égalité, la motorisation choisie d'abord
  const mot = (s, w) => new RegExp(`(^|[^a-z0-9])${w.replace(/[^a-z0-9]/g, "\\$&")}`).test(s);
  const rank = (x) => { const l = norm(x.p.libelle), s = norm((x.p.sous_familles ?? []).join(" ")); return l.startsWith(q) ? 0 : words.every((w) => mot(l, w)) ? 1 : words.every((w) => l.includes(w)) ? 2 : words.every((w) => mot(norm(x.t.titre), w)) ? 3 : words.every((w) => mot(`${l} ${s}`, w)) ? 4 : 5; };
  // les rubriques et les vues d'abord : « freinage » mène au freinage avant de mener à une plaquette
  const lieux = [...rubriquesMotor().map((r) => ({ h: `#/r/${r.id}`, n: rTitre(r), d: "Rubrique" })), ...rubriquesMotor().flatMap((r) => themesMotor(r).filter((t) => themeById.has(t.id)).map((t) => ({ h: `#/t/${t.id}`, n: t.titre, mots: t.mots, d: `Vue éclatée · ${rTitre(r)}` })))]
    .filter((x) => words.every((w) => mot(norm(`${x.n} ${x.mots ?? ""}`), w))).slice(0, 5);
  const hits = index.filter((x) => words.every((w) => x.hay.includes(w)))
                    .sort((a, b) => rank(a) - rank(b) || !!a.autre - !!b.autre || a.p.libelle.localeCompare(b.p.libelle, "fr")).slice(0, 30);
  results.innerHTML = hits.length || lieux.length ? lieux.map((x) => `<li data-href="${esc(x.h)}"><b>${esc(x.n)}</b><small>${esc(x.d)}</small></li>`).join("") + hits.map((x) =>
    `<li data-href="#/t/${esc(x.t.id)}/${esc(x.p.id)}"><b>${esc(x.p.libelle)}</b><small>${x.autre ? `<i>${esc(x.autre)}</i> · ` : ""}${esc(x.r.titre)} › ${esc(x.t.titre)}${x.p.precision ? " · " + esc(x.p.precision) : ""}</small></li>`).join("")
    : `<li><small>Aucun résultat.</small></li>`;
  results.hidden = false;
  results.querySelectorAll("li[data-href]").forEach((li) => (li.onclick = () => { location.hash = li.dataset.href; results.hidden = true; e.target.value = ""; e.target.blur(); }));
});
$("#search").addEventListener("keydown", (e) => {
  if (e.key === "ArrowDown" || e.key === "ArrowUp") {
    const l = [...results.querySelectorAll("li[data-href]")]; if (!l.length || results.hidden) return;
    e.preventDefault();
    const i = l.findIndex((x) => x.classList.contains("vise")), n = i < 0 ? (e.key === "ArrowDown" ? 0 : l.length - 1) : (i + (e.key === "ArrowDown" ? 1 : -1) + l.length) % l.length;
    l[i]?.classList.remove("vise"); l[n].classList.add("vise"); l[n].scrollIntoView({ block: "nearest" });
  }
  if (e.key === "Enter") (results.querySelector("li.vise") ?? results.querySelector("li[data-href]"))?.click();
  if (e.key === "Escape") { results.hidden = true; e.target.blur(); }
});
document.addEventListener("click", (e) => { if (!e.target.closest(".search")) results.hidden = true; });

// ================================================================ démarrage
[manifest, site] = await Promise.all([fetch("themes.json", { cache: "no-cache" }).then((r) => r.json()), fetch("site.json", { cache: "no-cache" }).then((r) => r.json())]);
for (const t of manifest.themes) if (t.pret !== false) themeById.set(t.id, t);
for (const r of site.rubriques) for (const t of r.themes) rubriqueOfTheme.set(t.id, r);
buildMotorSwitch();
buildIndex();
if ($("#search").value) $("#search").dispatchEvent(new Event("input"));   // saisie faite pendant le chargement
addEventListener("hashchange", route);
route();
