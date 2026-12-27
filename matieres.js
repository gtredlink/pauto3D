// Matières réalistes calculées dans la carte graphique : aucun fichier image à télécharger, aucune pièce à retoucher.
// La famille de matière se déduit du matériau (métal ou non, brillant ou mat) ; le grain suit la pièce, en millimètres.
import * as THREE from "three";

// famille : [relief (mm), échelle du grain (1/mm), variation de brillance, variation de teinte, stries d'usinage]
const FAMILLES = {
  fonderie: [0.035, 0.9, 0.24, 0.13, 0],
  usine: [0.010, 0.40, 0.20, 0.05, 1],
  poli: [0, 0.3, 0.10, 0.02, 0],                    // portées rectifiées, pistes de disque : lisses
  mat: [0.035, 1.0, 0.16, 0.14, 0],
  // familles choisies par la clé « matiere » du matériau ; leur motif est décrit dans MOTIFS
  tissu: [0.18, 0.30, 0.12, 0.16, 0],
  similicuir: [0.028, 0.65, 0.14, 0.06, 0],
  pneu: [0.05, 0.8, 0.12, 0.12, 0],
  plastique: [0.035, 0.7, 0.12, 0.05, 0],
  moquette: [0.25, 0.35, 0.06, 0.34, 0],
};
// motif de hauteur (0 à 1), en fonction de vMat (mm) et de mP (position dans le grain)
const MOTIFS = {
  // toile croisée : fils de chaîne et de trame alternés tous les 5 mm, sur le plan le plus exposé
  tissu: `(sin(mU.x * 0.63) * sin(mU.y * 0.63) > 0.0 ? abs(sin(mU.x * 0.63)) : abs(sin(mU.y * 0.63))) * 0.8 + mBruit(vMat * 2.0) * 0.2`,
  // grain cuir : cellules irrégulières séparées par de fins plis
  similicuir: `smoothstep(0.02, 0.30, abs(mBruit(mP) - 0.5) + abs(mBruit(mP * 1.7 + 7.3) - 0.5) * 0.6)`,
  // gomme : léger voile et très fines stries de moulage
  pneu: `mBruit(mP) * 0.6 + 0.4 * abs(sin(length(vMat.xz) * 0.8))`,
  // plastique grainé : petites bosses serrées
  plastique: `smoothstep(0.35, 0.75, mBruit(mP))`,
  // moquette : touffes à deux échelles
  moquette: `mBruit(mP) * 0.5 + mBruit(mP * 2.9) * 0.5`,
};
// petit écran ou tactile : pas de relief, seulement les nuances (carte graphique plus modeste)
const LEGER = matchMedia("(max-width: 960px), (pointer: coarse)").matches;
export function famille(def) {
  if ((def.opacity ?? 1) < 0.95 || def.xray) return null;
  if (def.matiere in MOTIFS) return def.matiere;
  const metal = def.metalness ?? 0, r = def.roughness ?? 0.5;
  if (metal >= 0.55) return r >= 0.5 ? "fonderie" : r > 0.25 ? "usine" : "poli";
  return metal < 0.35 && r >= 0.4 ? "mat" : null;
}
const BRUIT = `
varying vec3 vMat;
float mHash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float mBruit(vec3 p) {
  vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(mHash(i), mHash(i + vec3(1,0,0)), f.x), mix(mHash(i + vec3(0,1,0)), mHash(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(mHash(i + vec3(0,0,1)), mHash(i + vec3(1,0,1)), f.x), mix(mHash(i + vec3(0,1,1)), mHash(i + vec3(1,1,1)), f.x), f.y), f.z);
}`;
export function texturer(m, nom) {
  const chaud = nom === "fonderie" && m.color.r > m.color.b * 1.25;
  const [relief, ech, dr, dc, stries] = FAMILLES[nom], n = (x) => x.toFixed(4);
  m.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace("#include <common>", "#include <common>\nvarying vec3 vMat;")
      .replace("#include <begin_vertex>", "#include <begin_vertex>\nvMat = position;");
    s.fragmentShader = s.fragmentShader.replace("#include <common>", "#include <common>\n" + BRUIT)
      .replace("#include <color_fragment>", `#include <color_fragment>
        vec3 mP = vMat * ${n(ech)};
        float mPas = length(fwidth(mP));                                   // taille d'un pixel dans le grain
        float mNet = 1.0 - smoothstep(0.6, 1.6, mPas);                    // le grain s'efface de loin : pas de scintillement
        float mGros = mBruit(vMat * 0.06) * 0.65 + mBruit(vMat * 0.19) * 0.35, mFin;
        ${MOTIFS[nom] ? `vec3 mNn = abs(cross(dFdx(vMat), dFdy(vMat)));
        vec2 mU = mNn.z > mNn.x && mNn.z > mNn.y ? vMat.xy : mNn.y > mNn.x ? vMat.xz : vMat.yz;
        mFin = ${MOTIFS[nom]};` : `mFin = mBruit(${stries ? "mP * vec3(1.0, 1.0, 9.0)" : "mP"});`}
        diffuseColor.rgb *= 1.0 + ${n(dc)} * ((mGros - 0.5) * 1.6 + (mFin - 0.5) * mNet);${chaud ? `
        diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(1.12, 0.98, 0.88), smoothstep(0.48, 0.72, mGros));
        diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(0.92, 0.96, 1.08), 1.0 - smoothstep(0.28, 0.50, mGros));` : ""}`)
      .replace("#include <roughnessmap_fragment>", `#include <roughnessmap_fragment>
        roughnessFactor = clamp(roughnessFactor + ${n(dr)} * ((mGros - 0.5) * 1.4 + (mFin - 0.5) * mNet), 0.06, 1.0);`)
      .replace("#include <normal_fragment_maps>", LEGER || !relief ? "#include <normal_fragment_maps>" : `#include <normal_fragment_maps>
        if (mNet > 0.01) {
          vec3 mX = dFdx(-vViewPosition), mY = dFdy(-vViewPosition), mA = cross(mY, normal), mB = cross(normal, mX);
          float mD = dot(mX, mA), mH = mFin * ${n(relief)} * 0.001 * 6.0 * mNet;
          vec3 mG = sign(mD) * (dFdx(mH) * mA + dFdy(mH) * mB);
          normal = normalize(abs(mD) * normal - mG);
        }`);
  };
  m.customProgramCacheKey = () => "matiere-" + nom + chaud;
}
// Studio photo : grands panneaux lumineux sur fond gris, pour des reflets nets et étirés sur les métaux
export function studio() {
  const s = new THREE.Scene();
  s.add(new THREE.Mesh(new THREE.SphereGeometry(20, 24, 16), new THREE.MeshBasicMaterial({ color: new THREE.Color(0.27, 0.285, 0.31), side: THREE.BackSide })));
  const sol = new THREE.Mesh(new THREE.CircleGeometry(19, 32), new THREE.MeshBasicMaterial({ color: new THREE.Color(0.13, 0.13, 0.135) }));
  sol.rotation.x = -Math.PI / 2; sol.position.y = -4; s.add(sol);
  const panneau = (x, y, z, l, h, i) => {
    const p = new THREE.Mesh(new THREE.PlaneGeometry(l, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(i, i, i), side: THREE.DoubleSide }));
    p.position.set(x, y, z); p.lookAt(0, 0, 0); s.add(p);
  };
  panneau(0, 11, 1, 13, 7, 9); panneau(-11, 4, 5, 4, 10, 8); panneau(11, 5, -3, 3, 11, 7); panneau(3, 3, 13, 9, 3, 4);
  panneau(-6, 0, -12, 2.5, 8, 0.03); panneau(7, 0, 10, 2.5, 8, 0.03);     // panneaux noirs : contraste sur les arrondis
  return s;
}
