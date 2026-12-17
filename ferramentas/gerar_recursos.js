// Gera os avatares e os ícones das ajudas a partir de bancos livres.
// Uso: cd ferramentas && npm install && npm run recursos
const fs = require("fs");
const path = require("path");
const { createAvatar } = require("@dicebear/core");
const { openPeeps } = require("@dicebear/collection");
const gameIcons = require("@iconify-json/game-icons/icons.json");

const raiz = path.join(__dirname, "..");

// Avatares: Open Peeps (Pablo Stanley, CC0 1.0). Sementes escolhidas pelo Kaike na folha de opções.
const SEMENTES = [0, 3, 5, 6, 7, 16, 17, 19, 23, 27, 29, 34];
const FUNDOS = ["FFD23F", "B4380F", "4B1A7A", "00705F"];
fs.mkdirSync(path.join(raiz, "avatares"), { recursive: true });
SEMENTES.forEach((s, i) => {
  const svg = createAvatar(openPeeps, { seed: "peep" + s, size: 240, backgroundColor: [FUNDOS[i % 4]] }).toString();
  fs.writeFileSync(path.join(raiz, "avatares", `avatar_${String(i + 1).padStart(2, "0")}.svg`), svg);
});

// Ícones de Cartas, Placas e Universitários: Game-icons.net (Lorc, Delapouite e colaboradores, CC BY 3.0). Brancos, para botões tinta.
const ICONES = { cartas: "card-random", placas: "vote", universitarios: "graduate-cap" };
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
console.log("12 avatares e 4 ícones gerados.");
