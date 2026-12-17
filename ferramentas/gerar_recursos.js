// Gera os avatares e os ícones das ajudas a partir de bancos livres.
// Uso: cd ferramentas && npm install && npm run recursos
const fs = require("fs");
const path = require("path");
const { createAvatar } = require("@dicebear/core");
const gameIcons = require("@iconify-json/game-icons/icons.json");

const raiz = path.join(__dirname, "..");

// Avatares: Open Peeps (Pablo Stanley, CC0 1.0). 96 = 48 cabelos x 2 variações
// (tom de pele, rosto, roupa e acessório), sem máscara e sem rostos de raiva ou monstro.
const { openPeeps } = require("@dicebear/collection");
const CABELOS = openPeeps.schema.properties.head.items.enum;
const ROSTOS = ["smile", "smileBig", "calm", "cheeky", "cute", "driven", "explaining", "lovingGrin1",
  "smileLOL", "smileTeethGap", "awe", "serious", "eatingHappy", "solemn", "suspicious", "concerned"];
const PELES = ["ffdbb4", "edb98a", "d08b5b", "ae5d29", "694d3d"];
const ROUPAS = openPeeps.schema.properties.clothingColor.default;
const OCULOS = ["glasses", "glasses2", "glasses3", "glasses4", "glasses5", "sunglasses", "sunglasses2"];
const BARBAS = ["full", "full2", "goatee1", "moustache1", "moustache3", "chin"];
const CURTOS = /^(short|noHair|shaved|flatTop|pomp|mohawk)/;
const FUNDOS = ["FFD23F", "B4380F", "4B1A7A", "00705F"];
fs.mkdirSync(path.join(raiz, "avatares"), { recursive: true });
for (const f of fs.readdirSync(path.join(raiz, "avatares"))) {
  if (/^avatar_\d+\.svg$/.test(f)) fs.unlinkSync(path.join(raiz, "avatares", f));
}
let n = 0;
for (let v = 0; v < 2; v++) {
  CABELOS.forEach((cabelo, h) => {
    const i = v * CABELOS.length + h;
    const opcoes = {
      seed: "tudo-ou-metade-" + i, size: 240,
      head: [cabelo], face: [ROSTOS[(h * 3 + v * 7) % ROSTOS.length]],
      skinColor: [PELES[(h + v * 2) % PELES.length]], clothingColor: [ROUPAS[(h + v * 3) % ROUPAS.length]],
      backgroundColor: [FUNDOS[i % FUNDOS.length]],
      accessories: [OCULOS[i % OCULOS.length]], accessoriesProbability: i % 4 === 1 ? 100 : 0,
      facialHair: [BARBAS[i % BARBAS.length]], facialHairProbability: v === 1 && CURTOS.test(cabelo) ? 100 : 0,
      maskProbability: 0,
    };
    n++;
    fs.writeFileSync(path.join(raiz, "avatares", `avatar_${String(n).padStart(2, "0")}.svg`),
      createAvatar(openPeeps, opcoes).toString());
  });
}

// Ícones de Cartas e Universitários: Game-icons.net (Lorc, Delapouite e colaboradores, CC BY 3.0). Brancos, para botões tinta.
const ICONES = { cartas: "card-random", universitarios: "graduate-cap",
  naipe_copas: "hearts", naipe_espadas: "spades", naipe_paus: "clubs", naipe_ouros: "diamonds" };
fs.mkdirSync(path.join(raiz, "icones"), { recursive: true });
for (const [nome, id] of Object.entries(ICONES)) {
  const i = gameIcons.icons[id];
  const w = i.width || gameIcons.width || 512, h = i.height || gameIcons.height || 512;
  const corpo = i.body.replace(/currentColor|#000/g, "#FFFFFF");
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}" width="64" height="64">${corpo}</svg>\n`;
  fs.writeFileSync(path.join(raiz, "icones", `${nome}.svg`), svg);
}
// Pular: desenho nosso (duas setas chapadas).
fs.writeFileSync(path.join(raiz, "icones", "pular.svg"),
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="64" height="64" fill="#FFFFFF">' +
  '<path d="M3 4h4l7 8-7 8H3l7-8z"/><path d="M11 4h4l7 8-7 8h-4l7-8z"/></svg>\n');
// Placas: desenho nosso (plateia levantando três placas).
fs.writeFileSync(path.join(raiz, "icones", "placas.svg"),
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="64" height="64" fill="#FFFFFF" fill-rule="evenodd"><g transform="rotate(-14 4.5 14)"><path d="M.6 7.4h7.2v5.6H.6zM2.2 9.6h4v1.2h-4z"/><rect x="3.4" y="13" width="1.6" height="6"/></g><g transform="rotate(14 19.5 14)"><path d="M16.2 7.4h7.2v5.6h-7.2zM17.8 9.6h4v1.2h-4z"/><rect x="19" y="13" width="1.6" height="6"/></g><path d="M7.4 .8h9.2v8.4H7.4zM9 5.3l1.5-1.5 1.4 1.4 3-3 1.5 1.5-4.5 4.5z"/><rect x="11.1" y="9.2" width="1.8" height="8.6"/><path d="M1.6 23.4v-2.1c0-1.5 1.5-2.5 3-2.5s3 1 3 2.5v2.1zM8.8 23.4v-2.6c0-1.7 1.5-2.8 3.2-2.8s3.2 1.1 3.2 2.8v2.6zM16.4 23.4v-2.1c0-1.5 1.5-2.5 3-2.5s3 1 3 2.5v2.1z"/></svg>\n');
console.log(n + " avatares e 4 ícones gerados.");
