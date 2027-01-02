-- Misterart OS : créé par LeMisterart et IA Claude
-- Porte des étoiles : programme d'origine d'Augur ShicKla, modifié par LeMisterart et IA Claude
-- Installation de Misterart OS
local component = require("component")
local computer = require("computer")
local filesystem = require("filesystem")
local shell = require("shell")

local ICI = debug.getinfo(1, "S").source:gsub("^[=@]", "")
local function stop(t) io.stderr:write(t.."\n") end

if component.gpu.maxResolution() < 160 then
  return stop("Il faut une carte graphique et un écran de niveau 3.")
end
if computer.totalMemory() < 1048576 then
  return stop("Il faut plus de mémoire : 2 barrettes de niveau 3.5.")
end
local disque = component.proxy(computer.getBootAddress())
local dejaLa = 0                          -- les fichiers remplacés libèrent leur place
for _, c in ipairs({"/usr/lib/misterart_lib.lua", "/usr/lib/misterart_graines.lua", "/usr/lib/misterart_reservoir.lua", "/usr/lib/misterart_ecrans.lua", "/usr/lib/misterart_reglages.lua", "/usr/lib/misterart_icones.lua", "/usr/lib/misterart_logo.lua", "/usr/lib/misterart_veille.lua", "/usr/lib/misterart_veille_dessins.lua", "/usr/lib/misterart_securite.lua", "/usr/lib/misterart_blague.lua", "/usr/lib/misterart_reseau.lua", "/usr/lib/misterart_maj.lua", "/usr/lib/misterart_e2pz.lua", "/usr/lib/misterart_e2pz_dessins.lua", "/usr/lib/misterart_base.lua", "/usr/lib/misterart_apps.lua", "/usr/bin/misterart.lua", "/usr/misterart/eclairage.lua", "/usr/misterart/arc.lua", "/usr/misterart/reacteur.lua", "/usr/misterart/labo.lua", "/usr/misterart/compresseur.lua", "/usr/misterart/central.lua", "/usr/misterart/e2pz_app.lua", "/usr/misterart/reservoir_app.lua", "/ags/SG_Dialer_SGC.lua"}) do dejaLa = dejaLa + (filesystem.size and filesystem.size(c) or 0) end
local besoin = math.max(0, 614196 - dejaLa) + 30*1024
if disque.spaceTotal() - disque.spaceUsed() < besoin then
  return stop("Pas assez de place sur le disque dur (il manque de la place : "..math.ceil(besoin/1024).." Ko à libérer, ou un disque de niveau supérieur).")
end

local source = io.open(ICI, "r")
if not source then                       -- OpenOS ne donne pas toujours le chemin complet
  ICI = "/home/installation.lua"
  source = io.open(ICI, "r")
end
if not source then return stop("Placez le fichier dans /home sous le nom installation.lua") end

local AUTO = (...) == "auto"             -- lancé par « Mise à jour du système »
print("Installation de Misterart OS v1.1...")
for _, d in ipairs({"/usr/bin", "/usr/lib", "/usr/misterart", "/ags", "/etc"}) do filesystem.makeDirectory(d) end

local dans, sortie, nombre = false, nil, 0
for ligne in source:lines() do
  ligne = ligne:gsub("\r$", "")
  local chemin = ligne:match("^%-%-@@FICHIER (%S+)$")
  if chemin then
    dans = true
    if sortie then sortie:close() end
    sortie = io.open(chemin, "w")
    if not sortie then source:close() return stop("Écriture impossible : "..chemin) end
    nombre = nombre + 1
    print("  "..chemin)
    os.sleep(0)
  elseif ligne == "--@@FIN" then
    if sortie then sortie:close() sortie = nil end
    dans = false
  elseif dans and sortie then
    if not sortie:write(ligne, "\n") then source:close() return stop("Le disque est plein.") end
  end
end
source:close()
if nombre ~= 27 or dans then
  return stop("Fichier d'installation incomplet : retéléchargez-le.")
end

-- la commande « sgc » continue de fonctionner
local s = io.open("/bin/sgc.lua", "w")
if s then
  s:write('local shell = require("shell")\nshell.setWorkingDirectory("/ags")\nshell.execute("/ags/SG_Dialer_SGC.lua")\n')
  s:close()
end

-- démarrage automatique (les anciens lancements automatiques sont retirés)
local garde = {}
local f = io.open("/home/.shrc", "r")
if f then
  for ligne in f:read("*a"):gmatch("[^\n]+") do
    local ancien = ligne:match("misterart") or ligne:match("sgc") or ligne:match("ecran") or ligne:match("project_red")
      or ligne:match("lampes_arc") or ligne:match("reacteur") or ligne:match("labo")
    if not ancien then garde[#garde+1] = ligne end
  end
  f:close()
end
garde[#garde+1] = "misterart boot"
f = io.open("/home/.shrc", "w")
if f then f:write(table.concat(garde, "\n").."\n") f:close()
else stop("Démarrage automatique non réglé (/home/.shrc).") end

-- dessins des portes des étoiles (dépôt officiel d'AGS)
local function valide(chemin)
  local g = io.open(chemin, "r")
  if not g then return false end
  local debut = g:read(64) or ""
  g:close()
  return debut:find("GlyphImages", 1, true) ~= nil
end
local SOURCE = "https://raw.githubusercontent.com/ShicKla/AuspexGateSystems/release/ags/"
for _, nom in ipairs({"glyphsMW.ff", "glyphsPG.ff", "glyphsUN.ff"}) do
  local chemin = "/ags/"..nom
  if not valide(chemin) then
    if not component.isAvailable("internet") then
      stop("Pas de carte Internet : les dessins de la porte des étoiles manquent.")
      break
    end
    print("Téléchargement de "..nom.."...")
    shell.execute("wget -fq "..SOURCE..nom.." "..chemin)
    if not valide(chemin) then stop("Échec pour "..nom.." : relancez l'installation plus tard.") end
  end
end

print("")
pcall(filesystem.remove, ICI)            -- le fichier d'installation ne sert plus
print("Misterart OS v1.1 est installé !")
if AUTO then
  local m = io.open("/etc/misterart_maj", "r")
  if m then
    local t = m:read("*a") m:close()
    m = io.open("/etc/misterart_maj", "w")
    if m then m:write((t:gsub("false", "true"))) m:close() end
  end
  computer.shutdown(true)
end
io.write("Appuyez sur Entrée pour redémarrer. ")
io.read()
computer.shutdown(true)

--[==[
--@@FICHIER /usr/lib/misterart_lib.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Outils de dessin communs de Misterart OS (écran 160 x 50, pixels 160 x 100)
local component = require("component")
local unicode = require("unicode")
local gpu = component.gpu
local W, H = 160, 50
local L = {W=W, H=H, buttons={}}

local C, F, B = {}, {}, {}
local oC, oF, oB = {}, {}, {}
local function cell(x, y, ch, fg, bg)
  if x < 0 or x >= W or y < 0 or y >= H then return end
  local i = y*W + x
  C[i], F[i], B[i] = ch, fg, bg
end
L.cell = cell
function L.invalidate() oC, oF, oB = {}, {}, {} end
function L.liberer() C, F, B, oC, oF, oB = {}, {}, {}, {}, {}, {} L.buttons = {} end   -- rend la mémoire
function L.fill(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do cell(xx, yy, " ", 0xFFFFFF, color) end end
end
function L.text(x, y, s, fg, bg)
  if y < 0 or y >= H then return end
  for i=1,unicode.len(s) do
    local xx = x+i-1
    if xx >= 0 and xx < W then cell(xx, y, unicode.sub(s,i,i), fg or 0xFFFFFF, bg or B[y*W+xx] or 0) end
  end
end
function L.ctext(x, w, y, s, fg, bg) L.text(x + math.floor((w-unicode.len(s))/2), y, s, fg, bg) end
function L.spaced(s)
  local t = {}
  for i=1,unicode.len(s) do t[#t+1] = unicode.sub(s,i,i) end
  return table.concat(t, " ")
end
local function pix(x, y, color)
  x, y = math.floor(x), math.floor(y)
  if x < 0 or x >= W or y < 0 or y >= H*2 then return end
  local i = (y//2)*W + x
  local top, bottom
  if C[i] == "▀" then top, bottom = F[i], B[i] else top, bottom = B[i] or 0, B[i] or 0 end
  if y % 2 == 0 then top = color else bottom = color end
  if top == bottom then C[i], F[i], B[i] = " ", 0xFFFFFF, top
  else C[i], F[i], B[i] = "▀", top, bottom end
end
L.pix = pix
function L.rect(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do pix(xx, yy, color) end end
end
function L.disc(cx, cy, r, color)
  for y=-r,r do
    local w = math.floor(math.sqrt(r*r - y*y + r*0.8))
    L.rect(cx-w, cy+y, 2*w+1, 1, color)
  end
end
function L.mix(a, b, t)
  local r = 0
  for _,s in ipairs({16, 8, 0}) do
    local x, y = (a >> s) & 255, (b >> s) & 255
    r = r | (math.floor(x + (y-x)*t + 0.5) << s)
  end
  return r
end
function L.button(x, y, w, h, label, bg, fg, action)
  L.fill(x, y, w, h, bg)
  L.ctext(x, w, y + h//2, label, fg or 0xFFFFFF, bg)
  if action then L.buttons[#L.buttons+1] = {x=x, y=y, w=w, h=h, action=action} end
end
function L.zone(x, y, w, h, action) L.buttons[#L.buttons+1] = {x=x, y=y, w=w, h=h, action=action} end
function L.clear() L.buttons = {} end
function L.click(x, y)
  x, y = x-1, y-1
  for i=#L.buttons,1,-1 do
    local b = L.buttons[i]
    if x >= b.x and x < b.x+b.w and y >= b.y and y < b.y+b.h then b.action() return true end
  end
end

-- met de côté / remet l'écran en mémoire (quand une application réduite travaille en silence)
function L.sauver()
  local t = {C, F, B, oC, oF, oB, L.buttons}
  C, F, B, oC, oF, oB, L.buttons = {}, {}, {}, {}, {}, {}, {}
  return t
end
function L.restaurer(t) C, F, B, oC, oF, oB, L.buttons = t[1], t[2], t[3], t[4], t[5], t[6], t[7] end

local vu = nil
function L.flush()
  local V = package.loaded.misterart_securite
  if V then
    if V.cachee then return end                        -- application réduite : rien à l'écran
    if V.reprise ~= vu then vu = V.reprise oC, oF, oB = {}, {}, {} end
  end
  for y=0,H-1 do
    local x = 0
    while x < W do
      local i = y*W + x
      if C[i] ~= oC[i] or F[i] ~= oF[i] or B[i] ~= oB[i] then
        local fg, bg, run, n = F[i], B[i], {}, 0
        while x+n < W do
          local j = i+n
          if B[j] ~= bg or (F[j] ~= fg and C[j] ~= " ") then break end
          if C[j] == oC[j] and F[j] == oF[j] and B[j] == oB[j] then break end
          run[#run+1] = C[j]
          oC[j], oF[j], oB[j] = C[j], F[j], B[j]
          n = n+1
        end
        gpu.setForeground(fg) gpu.setBackground(bg)
        gpu.set(x+1, y+1, table.concat(run))
        x = x+n
      else
        x = x+1
      end
    end
  end
end

-- la liste des claviers est lente à demander : on la garde 30 secondes
local claviersGardes = {}
local function claviers(ecran)
  local c, t = claviersGardes[ecran], require("computer").uptime()
  if not c or t - c.t > 30 then
    local ok, liste = pcall(require("component").invoke, ecran, "getKeyboards")
    if not ok or not liste then return nil end
    c = {t=t, liste=liste}
    claviersGardes[ecran] = c
  end
  return c.liste
end

-- attend un évènement de CET écran et de CE clavier
function L.pull(timeout)
  local e = {require("event").pull(timeout)}
  if (e[1] == "touch" or e[1] == "drag" or e[1] == "drop") and e[2] ~= gpu.getScreen() then return {} end
  if e[1] == "key_down" then
    local list = claviers(gpu.getScreen())
    if list and #list > 0 then
      local mine = false
      for _,k in ipairs(list) do if k == e[2] then mine = true end end
      if not mine then return {} end
    end
  end
  return e
end
return L
--@@FIN
--@@FICHIER /usr/lib/misterart_graines.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Noms des graines en français et images (textures de Pam's HarvestCraft)
local G = {}
local NOMS = {
  ["agave"]="Agave",
  ["allium"]="Allium",
  ["amaranth"]="Amarante",
  ["arrowroot"]="Marante",
  ["artichoke"]="Artichaut",
  ["asparagus"]="Asperge",
  ["bamboo shoot"]="Pousse de bambou",
  ["barley"]="Orge",
  ["bean"]="Haricot",
  ["beet"]="Betterave",
  ["beetroot"]="Betterave rouge",
  ["bellpepper"]="Poivron",
  ["blackberry"]="Mûres",
  ["blue orchid"]="Orchidée bleue",
  ["blueberry"]="Myrtilles",
  ["broccoli"]="Brocoli",
  ["brown mushroom"]="Champignon brun",
  ["brussel sprout"]="Chou de Bruxelles",
  ["cabbage"]="Chou",
  ["cactus"]="Cactus",
  ["cactus fruit"]="Fruit du cactus",
  ["candleberry"]="Baies d'arbre à suif",
  ["cantaloupe"]="Melon",
  ["carrot"]="Carotte",
  ["cassava"]="Manioc",
  ["cauliflower"]="Chou-fleur",
  ["celery"]="Céleri",
  ["chickpea"]="Pois chiche",
  ["chili pepper"]="Piment",
  ["coffee"]="Grains de café",
  ["corn"]="Maïs",
  ["cotton"]="Coton",
  ["cranberry"]="Canneberges",
  ["cucumber"]="Concombre",
  ["curry leaf"]="Curry",
  ["curryleaf"]="Curry",
  ["daisy"]="Marguerite",
  ["dandelion"]="Pissenlit",
  ["eggplant"]="Aubergine",
  ["elderberry"]="Baies de sureau",
  ["flax"]="Lin",
  ["garlic"]="Ail",
  ["giga pickle"]="Cornichon géant",
  ["gigapickle"]="Cornichon géant",
  ["ginger"]="Gingembre",
  ["grape"]="Raisin",
  ["green grape"]="Raisin blanc",
  ["greengrape"]="Raisin blanc",
  ["huckleberry"]="Airelles",
  ["jicama"]="Jicama",
  ["juniper berry"]="Baies de genièvre",
  ["juniperberry"]="Baies de genièvre",
  ["jute"]="Jute",
  ["kale"]="Chou frisé",
  ["kenaf"]="Kénaf",
  ["kiwi"]="Kiwi",
  ["kohlrabi"]="Chou-rave",
  ["leek"]="Poireau",
  ["lentil"]="Lentilles",
  ["lettuce"]="Laitue",
  ["melon"]="Pastèque",
  ["millet"]="Millet",
  ["mulberry"]="Mûres de mûrier",
  ["mustard"]="Graines de moutarde",
  ["nether"]="Verrue du Nether",
  ["nether wart"]="Verrue du Nether",
  ["oats"]="Avoine",
  ["okra"]="Gombo",
  ["onion"]="Oignon",
  ["orange tulip"]="Tulipe orange",
  ["parsnip"]="Panais",
  ["peanut"]="Cacahuète",
  ["peas"]="Petits pois",
  ["pineapple"]="Ananas",
  ["pink tulip"]="Tulipe rose",
  ["poppy"]="Coquelicot",
  ["potato"]="Pomme de terre",
  ["pumpkin"]="Citrouille",
  ["quinoa"]="Quinoa",
  ["radish"]="Radis",
  ["raspberry"]="Framboises",
  ["red mushroom"]="Champignon rouge",
  ["red tulip"]="Tulipe rouge",
  ["rhubarb"]="Rhubarbe",
  ["rice"]="Riz",
  ["rutabaga"]="Rutabaga",
  ["rye"]="Seigle",
  ["scallion"]="Oignon vert",
  ["seaweed"]="Algue",
  ["sesame seeds"]="Graines de sésame",
  ["sisal"]="Sisal",
  ["soybean"]="Soja",
  ["spice leaf"]="Herbe aromatique",
  ["spiceleaf"]="Herbe aromatique",
  ["spinach"]="Épinard",
  ["strawberry"]="Fraise",
  ["sugarcane"]="Canne à sucre",
  ["sweet potato"]="Patate douce",
  ["taro"]="Taro",
  ["tea"]="Feuille de thé",
  ["tomatillo"]="Tomatille",
  ["tomato"]="Tomate",
  ["turnip"]="Navet",
  ["water chestnut"]="Châtaigne d'eau",
  ["weed"]="Mauvaise herbe",
  ["wheat"]="Blé",
  ["white mushroom"]="Champignon de Paris",
  ["white tulip"]="Tulipe blanche",
  ["winter squash"]="Courge musquée",
  ["zucchini"]="Courgette",
}
G.images = {
  ["Agave"]={c={0x2D2D2D,0x336D40,0x334940,0x339240,0x66B680,0x99DB80,0xCCDBBF,0x339280,0x99DBBF},p={"...........aaaa",".........aababa",".......aacdcca.","......abcbcbca.",".....abbdccca..","....abbdbbba...","...abdeddba....","...adbdebba....","..aefeeeda.....",".adeeefdda.....",".aefgfeeba.....","aggffegfa......","adeggffea......",".aheiggfa......","..aaheega......","....aaaa......."}},
  ["Amarante"]={c={0x990040,0x660040,0x992440,0x334900,0x004900,0x336D00,0x002400,0x660000,0x0F0F0F},p={".........aab....","........bbbb....","......bcabbb....",".....bbbbab.....","....aabbbcca.bbb","...bbbbaabbabbbb","...bdeaccbbbbbbb","...ffabbbcbbbbb.","..dfccaababbbb..",".dfbbbbcbbbbbb..","efgbegbaagbbb...","eg.edgbbfebb....","..edgbbfehb.....",".edgiefgg.......","egg.efg.........","gi..ii.........."}},
  ["Marante"]={c={0x996D40,0x999280,0xCCB680},p={"........aa.",".......abaa","......aacaa",".....abaaaa","....aacaaa.","...abaaaa..","..aacaaa...",".abaaaa....",".acaaa.....","abaaa......",".aa........"}},
  ["Artichaut"]={c={0x669240,0x336D40,0xA5A5A5,0xCCB6BF},p={".....a.....","...ababa...","..bbaaabb..","..aababaa..",".abbaaabbb.",".aaababaaa.",".baaaaaaab.",".bbaaaaabb.","bbbbbabbbbb","aaabbbbbaab",".bbbaaabbb.","....cdc...."}},
  ["Asperge"]={c={0x669240,0x66B640,0x336D40,0x666D40},p={"aaa...........","aaabc.........","cacdac........",".accca........",".cacbac.......","..caaacc......","....ccccc.....",".....ccccc....","......ccccc...",".......ccccc..","........ccccc.",".........ccccc","..........cccc","...........ccc"}},
  ["Pousse de bambou"]={c={0x664900,0xCC9240,0x996D00,0x662400,0x332400,0x666D00,0x334900,0x999240,0x99B640,0x669200,0x336D00},p={"....a....","...aba...","..abacd..","..dabad..",".addcada.",".abdddbd.",".ecadbce.","fgadbcagf","ffgccagfg","ghfeaegfg","giffgghjg","gjffghjfg",".gkgijfg.","..gkjkg.."}},
  ["Orge"]={c={0x999240,0x666D40,0xCCDBBF,0xCCB680,0x99B680,0x669240,0x99B640,0x664900,0xCCDB80},p={"......a.b.a....","......acda.....","......acae.a...","......acd.deaf.",".....gedadcda..",".....gdaecef.e.",".....cadceeccec",".....ceafadfab.","....hhaeaefe.aa","..aahhhbbaefa..","aaidchh........",".aecea.........",".egca..........","..g.a.........."}},
  ["Haricot"]={c={0x666D40,0x664940,0x334900,0xCC9240,0x996D40,0x2D2D2D,0x332400,0x999240},p={"........ab....",".......cdef...","......gghaf...",".....ahhebf...",".....beabf....","......bbf.....",".ba...........","behg..........","bahgc......ab.","fbehda....cdef",".fbaeb...gghaf","..fff...ahhebf","........beabf.",".........bbf.."}},
  ["Betterave"]={c={0x336D40,0x99B640,0x006D00,0x339240,0x669240,0x99DB40,0x66B640,0x669200,0x004900,0x334900,0x332400,0x339200,0x336D00,0x666D00,0x002400,0x664940,0x992480,0x990040,0x662440,0x330040,0x660040,0xCC4980,0x990080,0x992440,0x332440,0xCC2480,0x994980},p={".....a.....","aaa.aba.cad","cefcfghcgfc","ihgaghajhdk",".aajhlcaaj.","...ajajm...","....mlj....","....chi....","...jnjmo...","...pqrst...","..uqvwqxy..","..urzzrxy..","...Asrss...","....tsy....",".....s....."}},
  ["Poivron"]={c={0x336D40,0x666D00,0x99B640,0x336D00,0x669240,0x66B640,0xCCDB40,0x334900},p={".....a......","....bcd.....","...aed......","...aeeaea...","..aaefeeee..",".aeegceecea.","deeccceefeaa","aceccffeefea","aceecffeefea","hefecffeeeaa",".afefffeeee.",".aeeefeaeaa.","..deaeeaaaa.","..aaaaaaaaa.","...aaaaaaa..","....aaaa...."}},
  ["Mûres"]={c={0x99B640,0x669200,0x2D2D2D,0x1E1E1E,0x662440,0x994980,0x332440,0x666D00,0x664980,0x0F0F0F,0x664940},p={"........abb...","....cddabb....","....efgdbahhh.",".hhdgegddhhb..",".babdcgidhaabb","..hbddeggdddh.","..ggdjccdffgd.","hdkfgjjddgggd.","hdgggjgfkcgd..","..decjgecd....","..hgddjgd.....","..abah........","...bh.........",".............."}},
  ["Myrtilles"]={c={0x99B640,0x669200,0x002440,0x1E1E1E,0x334980,0x336DBF,0x334940,0x666D00,0x004940,0x0F0F0F,0x3392BF},p={"........abb...","....ccdabb....","....efgcbahhh.",".hhdgegdchhb..",".babccifchaabb","..hbcceggdcdh.","..cicjcccffcc.","hcefgjdccggcc.","hcgggdikecec..","..cecjgecc....","..hcccdgc.....","..abah........","...bh.........",".............."}},
  ["Brocoli"]={c={0x669240,0x99B640,0xCCDBBF,0x99DB80,0xE1E1E1},p={"...ababaa...",".aabaaabaa..",".aaaabaaba..","abaababaaaa.","babaababaaba","aa.ccaaaabab","....cacaaaba","...acccacab.","..caccacc...","..cdccdc....","...ceccc....","...eece.....",".....ce....."}},
  ["Chou de Bruxelles"]={c={0x339200,0x669200,0x99DB80,0x99DB00,0x99B640,0x66B600,0x66B640,0xCCFF40,0xFFFFBF,0x99DB40,0xCCDB40,0xCCDB80,0xCCFFBF,0xCCDBBF,0xFFB680},p={"...a...","..bcbb.",".deffga","afhdeib","bjjklja",".jcmjl.","..nnmn.","...oo.."}},
  ["Chou"]={c={0x66B640,0xB4B4B4,0x99B680,0x669240,0x666D40,0x99DB80,0x99B640,0xCCDBBF,0xF0F0F0,0xE1E1E1},p={"....abc.......","...bcdecafg...",".ghddchdcddc..",".cecijdbhjfdcg",".dafccdcbchcdc",".dbhghhchhdhaf","cdcdjhhhchjdga","ccddchhbcfhcd.",".ccfdccceccdd.","..cdhdcdjcdhd.","...dhcdjabjf..","......cfccd..."}},
  ["Fruit du cactus"]={c={0xCC2400,0xCC2440,0xCCDB80,0xCC4940},p={"...aaa...","..abbba..","..acbba..",".abbbdba.",".abbbcda.",".abbbbba.",".abcbbba.","..abbba..","..abbca..","...aaa..."}},
  ["Baies d'arbre à suif"]={c={0x99B640,0x669200,0x004940,0x1E1E1E,0x006D40,0x33B680,0x666D00,0x339240,0x0F0F0F,0x2D2D2D,0x339280,0x336D40,0x002400},p={"........abb...","....cddabb....","....efcdbaggg.",".ggdcecddggb..",".babdcchdgaabb","..gbddeccdddg.","..ccdiccjfkcd.","gdlfcimddcccj.","gdcccdcflced..","..jecicecd....","..gcddmcd.....","..abag........","...bg.........",".............."}},
  ["Melon"]={c={0x99B640,0x666D40,0xCC9240,0xCCDB80,0x664940,0xCCB6BF,0xCCB680,0xCC9280},p={"........ab.",".......cde.","......fgcae",".....hhgcae","....hchhgae","...ffhgccae","..ggggccae.","baacgccaae.",".bbaaaaee..","...eeee...."}},
  ["Manioc"]={c={0x3C3C3C,0x2D2D2D,0x664940,0x996D40},p={"......ab......",".....acca.....","....cddcab....","...adccaccaab.","..acdccddcacca",".cddaadcccddcb","accaacdcadccab","ca.cddaacdcab.","..accacddab...","..ca.acca.....",".....ca......."}},
  ["Chou-fleur"]={c={0xCCDBBF,0xE1E1E1,0xCCDB80,0x336D40,0x66B640},p={".....abcc.dd..","....bcacabed..","..abcabacddad.","..bcacacbddddd",".bcabbcaaddedd",".acaacabcbdeed","dcaccacacadee.","dacabddcbddedd","ddcaadedaadddd","eddddddeddeed.",".ededdddeede..","..deeedddd....",".....dedd....."}},
  ["Céleri"]={c={0x669240,0x334940,0x66B640,0x99DB40,0x99DB80,0xF0F0F0,0xCCDBBF},p={"............a.","...........ba.",".........abca.","........dbca..","......eeaabba.","....eeecaddcca","..effeceee....",".gffdcee......",".fedee........","ggff..........","..g..........."}},
  ["Pois chiche"]={c={0xCCB680,0x999240,0xCC9280,0x996D40},p={"........ab....",".......bccd...","......accbd...","..ab..bcbcd...",".bccd..bbd....","accbd......ab.","bcbcd.....bccd",".bbd.....accbd",".....ab..bcbcd","....bccd..bbd.","...accbd......","...bcbcd......","....bbd......."}},
  ["Piment"]={c={0x669240,0x666D40,0x992440,0x662400,0xCC2440,0x992400},p={"............aa","...........b..",".........caa..","........cccb..",".......deccd..","......fcccfd..",".....decccd...","....fccecd....","...dccccd.....","..cccccd......",".dccccd.......","ccccfd........","dccfd.........","dddd.........."}},
  ["Grains de café"]={c={0x332400,0x330000,0x662400,0x696969},p={"...ab.........","..acdb........",".bccab.....ab.","acccbb....acdb","bcabb....bccab",".bbb....acccbb","........bcabb.",".....ab..bbb..","....acdb......","...bccab......","..acccbb......","..bcabb.......","...bbb........"}},
  ["Maïs"]={c={0x664940,0x3C3C3C,0x332400,0x996D40,0x999240,0x664900,0xCC9280,0x996D00,0xCC9200,0xFFB600,0xFFDB40,0xFFDB00,0xFFDB80,0x994900},p={".......ab......","......ab...bc..",".....dbb..bbc..","....dab.bbac...","....eacbaabb...","....deaadfdb...","....dgedhdab...","...ihddhidea.cb","..ijjkiihfeaab.",".jljmjjihfgeba.","iljmjjihfcbda..","iiljjinfba.....","hiijhn.........",".fnf..........."}},
  ["Coton"]={c={0xF0F0F0,0xB4B4B4,0x664900,0x332400},p={".......aaaaa.","......aaabaaa","......aaaaaaa","......aaaaaaa","......abaaaba","......caadaac",".aaaaa.cadac.","aaabaaa..d...","aaaaaaa..d...","aaaaaaa..d...","abaaaba......","caadaac......",".cadac.......","...d........."}},
  ["Canneberges"]={c={0x99B640,0x669200,0x332400,0x662400,0xCC2440,0xCC6D40,0x992440,0x666D00,0x662440,0xCC4940,0x330000,0xCC6D80},p={"........abb...","....cdcabb....","....efgdbahhh.",".hhcgeicdhhb..",".babddejdhaabb","..hbddgjgcdkh.","..ggdkdddljgd.","hdelgkkddgeid.","hdgggkgledgi..","..dgdkggdd....","..hiddkgg.....","..abah........","...bh.........",".............."}},
  ["Concombre"]={c={0x3C3C3C,0x336D00,0x666D40,0x669240,0x669200,0x336D40,0x66B600,0x334940,0x66B640,0x99B640,0x334900},p={"..........aaaa.","........aabbbba",".......acdecbba","......acdddfdca","....aafddbdgdca","...ahcdddiddcba",".aacedddjedckba","afdgiddggdhbba.","adgiddidbbffa..","acddiddbbaaa...","acddibcha......","addfcfha.......",".aaaaaa........"}},
  ["Curry"]={c={0xFFDBBF,0xCC9280,0xCC6D40},p={".....a....","....ab....","ba..ab.aa.",".ca.b.acba","..babac..b","..caba....","..caaaaa..","...babc...","...ba.....","...bc.....","...b......","...c......"}},
  ["Aubergine"]={c={0x336D00,0x669240,0x662480,0x6649BF,0x9949BF},p={".....a...","....aaa..","...ababa.","...bcbcb.","...cdddc.","..cddddc.",".cdedddc.","cdedddddc","cdedddddc","cdedddddc","cdedddddc","cdedddddc",".cdedddc.","..ccccc.."}},
  ["Baies de sureau"]={c={0x669200,0x669240,0x662440,0x336D00,0xCC6D80,0x994980,0x1E1E1E,0x0F0F0F},p={"........aa....","........aab...","......ccdbdb..",".....ceccbdd.b","..cc.cccfdddbb",".ceccgcfghddd.",".cccfghhgccab.",".gcfgghhcecgab","gghgccghccgcbb","gggcecggggcg.b",".ggccgcgghgg..","....gc..gggg..",".........gg..."}},
  ["Lin"]={c={0x6692BF,0x004980,0xCCDBBF,0xCCB680,0x669200,0x334900,0x004900,0x669240,0x336D00,0x1E1E1E},p={"......ab.",".....acdb","....ebdca",".abeffba.","acdbfgh..","bdcaghi..",".baghi...","..ghiab..",".fghacdb.","ifghbdca.","ighiiba..","fghigf...","jghigfg..",".gghg...."}},
  ["Ail"]={c={0xF0F0F0,0xC3C3C3,0xA5A5A5,0xFFFFFF},p={".aa........",".aab.......","..ccc......","..ccccddd..","..ddbddddd.",".dddcddcbad",".aaacaaacba","aaacbaaacba","aabcbaaacbc",".abcbbaacbc",".abbcbcccc.","...ccccc..."}},
  ["Cornichon géant"]={c={0x669240,0x666D40,0x99B680,0x66B640,0x66B680},p={".aaa..........","bcccaa........","bcccaa........","bccccca.......","bddccccaa.....","bddccccaa.....",".bbdccccca....","...bddcddeaa..","...bddcddeaa..","....bbdccccca.","......bddcccca","......bddcccca",".......bbdcccb",".........bbbb."}},
  ["Gingembre"]={c={0x664940,0x666D40,0x996D40,0x999240,0xCCB680,0xFFDBBF,0xCC9280,0x3C3C3C,0xFFDB80,0x999280,0xCCDB80},p={".........abcbdca",".....accacefeegh","....aceiabfffeaa",".....aefaheffea.","......aeaadffgh.",".....abejacfeea.","aca.aeiffdeicca.","ciaacefffeec....","cicdaaeffea.....","adefbaaiigh.....",".aifjaaeedh.....",".aefkjeeaa......","..ageefea.......","...aadfea.......",".....aca........"}},
  ["Raisin"]={c={0x332400,0x002400,0x336D00,0x004900,0x339200,0x660040,0x330000,0x664900,0xFFDBBF,0x994940,0x992440,0x660000,0xCC6D40},p={".......a......",".bbbb.aaabbbb.",".bcddaaaabccdb",".bdeffghcceddb","..bggijgbddbb.",".ggikllgfgb...","ggfkjfffjgg...","gjglfjimfg....",".gjgjfjlfg....",".gfikmfgg.....","gmgmjlggg.....","gfljlggg......",".ggggg........",".glfg.........","..gg.........."}},
  ["Raisin blanc"]={c={0x332400,0x002400,0x336D00,0x004900,0x339200,0x666D00,0x669240,0x664900,0xFFFFBF,0xCCDB40,0x99B640,0x66B640,0x999240},p={".......a......",".bbbb.aaabbbb.",".bcddaaaabccdb",".bdeffghcceddb","..bggijgbddbb.",".agikllgfgb...","agfkjfmmjga...","ajglfjimma....",".ajgjfjlma....",".amikmfga.....","amgmjlgga.....","amljlgaa......",".aggaa........",".alma.........","..aa.........."}},
  ["Airelles"]={c={0x669200,0x669240,0x332440,0x336D00,0x992480,0x662440,0x0F0F0F,0x000000},p={"........aa....","........aab...","......ccdbdb..",".....ceccbdd.b","..cc.cccfdddbb",".ceccgcfghddd.",".cccfghhgccab.",".gcfgghhcecgab","gghgccghccgcbb","gggcecggggcg.b",".ggccgcgghgg..","....gc..gggg..",".........gg..."}},
  ["Jicama"]={c={0xCCB640,0x999240,0xCC9240},p={".....aa.....","....aaaa....","..abaaaaba..",".aaabaabaaa.","abaaaaaaabac","aabaaabbbaac","caabbaaaaacc",".ccaaaaaacc.","...cccccc..."}},
  ["Baies de genièvre"]={c={0x669200,0x669240,0x336D80,0x336D00,0xCCDBFF,0x6692BF,0x334940,0x1E1E1E},p={"........aa....","........aab...","......ccdbdb..",".....ceccbdd.b","..cc.cccfdddbb",".ceccgcfghddd.",".cccfghhgccab.",".gcfgghhcecgab","gghgccghccgcbb","gggcecggggcg.b",".ggccgcgghgg..","....gc..gggg..",".........gg..."}},
  ["Jute"]={c={0x99B680,0x669240,0x666D40},p={"....aab..","...abbca.","..abbcaa.","..bbcaa..",".abcaaac.",".bcaaacba",".bcaacba.","abcaacb..","acaaacb..","bcaacbc..","ccaacbc..","..cac...."}},
  ["Chou frisé"]={c={0x339240,0x336D40,0x669240},p={".ab.......","accba.....","..bcab....",".babcba...","..acbcaa..","...bccb...","...aabca..","..aacacaab","..bbbcabb.",".bccabcaaa",".baacacaab","..baaacab.","....bbcb..","......bc..",".......bc."}},
  ["Kénaf"]={c={0x339200,0x334900,0x336D00,0xC3C3C3,0xCCB680,0xE1E1E1,0x992440,0x002400},p={"...a......a..","...ba....ac..","...decb..cb..","..fggdcbcb..b",".aeggebbdebbc","bcadeabfggdc.",".bcababeggecb","...bcbhbdecb.","..bbbbbcbbb.."}},
  ["Kiwi"]={c={0x999240,0x99DB40,0x000000,0xCCFFBF},p={"..aaaaa..",".abbbbba.","abcbcbcba","abbdddbba","abcdddcba","abbdddbba","abcbcbcba",".abbbbba.","..aaaaa.."}},
  ["Chou-rave"]={c={0x99B680,0x99B640,0x669240,0x66B640,0xCCDBBF,0x666D40},p={".abaacb........","..abaacb.......","...abacb....aaa","....abca...aabc","aab..aad...abac","abca..ae..abaca","abaca..e..bcca.",".abbb..e..ccb..","..aae..e.e.....",".....eaece.....","....aeaeaec....","...caeaeaecf...","...caaaeaacf...","...faaaeaacf...","....ffacacf....","......fff......"}},
  ["Poireau"]={c={0x99B640,0x336D00,0x99DB40,0x669200,0x339200,0x66B600,0x99DB00,0x99B600,0x787878,0x334900,0xCCDB40,0xE1E1E1,0xCCDB80,0xF0F0F0,0xCCDBBF,0x5A5A5A,0x99B680,0xCCB680},p={".........ab...","........cde...","........fbaagb",".......dbhfdeb","......iacfj...",".....ikkcj....","....ilmcb.....","...inoop......","..inlop.......",".inoop........","iolop.........","iqrp..........",".ip..........."}},
  ["Lentilles"]={c={0x666D00,0x99B640,0x669200,0x999240,0x334900,0x669240,0x336D00,0x002400,0x99B680},p={".....aa.....","....abca....","...abbdba...","..abbbbdea..",".abdbbbdfgh.","abdibbbdcagh","adbbbdcgaech","hbafcabdacgh",".hcbccfacah.","..hhccgchh..","....hhhh...."}},
  ["Laitue"]={c={0x336D00,0x669200,0x669240,0x66B600,0xCCDB80,0x66B640,0x339200,0x99B600,0xCCDBBF,0x99DB00,0x99B640,0xF0F0F0,0xCCDB40,0x99DB40,0x99DB80,0xCCFFBF,0x999240,0xE1E1E1,0xCC9240,0xFFFFFF,0xCCB680},p={"......aa.....","...aaabcaa...","..adccbcbba..",".adccefgcbba.",".abhcedbgbbca","ahbbhijdkihca","ahdcdijdkljha","ahcefemniejha","afekieninnhha",".ckeeopekeja.","..cklepeeeja.","...qerilirq..","....stttts...",".....uuuu...."}},
  ["Millet"]={c={0xCCB680,0xFFDBBF,0xCCDBBF,0xCCB6BF,0x999240,0x996D40,0x332400,0x3C3C3C,0x664940,0x669240,0x99B640,0x669200,0x666D00},p={".a.","bcd","cba","bde","dfg","fgh","ghg",".i.",".j.",".k.",".e.",".l.",".m."}},
  ["Mûres de mûrier"]={c={0x66B600,0x669200,0x336D00,0x662400,0xCC9280,0xCC2440,0x330000,0xCC4940},p={".aba........","...ba.aaa...","...abccaaa..",".ddccaacc...","defgcaaagcc.","dfgdgddcggcc",".gdgdfdgggcc",".ddgddggg...","defggggg....","dfgdggggg...",".gdgggdgg...","..gddggg....","..dhdg......","..ddgg......","...gg......."}},
  ["Graines de moutarde"]={c={0xCC9200,0x999200,0xCCB640,0xFFB640,0x996D00,0xCCB600},p={"...ab........","..acde.......",".bccae.......","accfbe....ab.","bfabe....acde",".bbe....bccae",".......accfbe",".......bfabe.","...ab...bbe..","..acde.......",".bccae.......","accfbe.......","bfabe........",".bbe........."}},
  ["Avoine"]={c={0xFFDBBF,0xCCDB80,0xCCDBBF,0x999240,0xCCB680},p={"..........abca..",".......ddddaabab",".....ddeeba....a","....dcaccacabac.","...deacba.....ab","..deacaababa...a",".deab......cab..",".debaca......ac.",".de.............","de..............","d...............","d...............","d...............","d..............."}},
  ["Gombo"]={c={0x004900,0x66B600,0x339200,0x336D00,0x99DB80},p={".aaaabbbca.....","adeedabbbbcca..","aeaeeabbbbbccca","aeeaeacccccaaa.","adeedaccccaaa..",".aaaaaaaaaa...."}},
  ["Oignon"]={c={0x666D40,0xCC9240,0xFFDB80,0xFFDBBF},p={".......a.a..","........a.a.",".........a.a",".........a.a","...bbbbbba.a","..bccccccba.",".bcddddddcb.","bcdddddddcb.","bcdddddddcb.","bcdddddddcb.","bcddddddccb.","bccddddccb..",".bccccccb...","..bbbbbb...."}},
  ["Panais"]={c={0x336D40,0x339240,0xC3C3C3,0xB4B4B4,0xCCDBBF,0xE1E1E1,0xF0F0F0,0x99B680},p={"...a.......","..ba.......",".baacdd....","aaacefcd...","..cefdfc...","..dfdeged..","..decfefc..","...deccded.","....dcdefc.",".....decfc.","......ddcdd",".......hdcd",".........hh"}},
  ["Cacahuète"]={c={0x996D40,0xCC9240,0xCCB680,0xFFDBBF,0x664900,0x996D00,0x664940,0x332400},p={"........abbb.",".......bcddae","......acbcafa","......bbbgaeg",".....babbfeea","..babcbabeeh.",".bbcccbbeee..","abcdbbabhe...","abcbbffe.....","abbfbafe.....","aabafeeh.....","affefee......",".efeee......."}},
  ["Petits pois"]={c={0x336D00,0x669200,0x669240,0x334900,0x666D00},p={"............aa","...........a..",".........baa..","........bccd..",".......accca..","......ecccca..",".....acccca...","....bcccca....","...acccca.....","..bcccca......",".acccca.......","bcccca........","accca.........",".daa.........."}},
  ["Ananas"]={c={0x99B640,0x669240,0x336D40,0x336D00,0x996D00,0xCC9240,0xCCB640,0x999200,0x996D40},p={"...a.......",".a.b.......","..b.c......","ab.cd......","..cddefg...","...dffhfg..","...fehfhfg.","...effhfhfg","...eieefefe","....effefee","....eeefefe",".....eeeeee","......eeee."}},
  ["Quinoa"]={c={0x996D00,0x332400,0x666D00,0x664900,0x99B640,0x330000,0x1E1E1E,0x999240,0x662400,0x0F0F0F,0x666D40,0x334900,0x336D00,0x002400,0x004900},p={".a......b...","cad.e..bfg..","adaehhijgj..","dcdkhibijf..","cdchkbibfjc.","dcdkkibbjcll","mdmkkbbffblb",".m.kkbfbjlbb",".m.mkfbfnbbb",".m..mofmobbb",".m..o.o.l.b.",".o..l.m.o.o.","....o.m.n.n.","....m.m.m.m."}},
  ["Radis"]={c={0x666D00,0x669200,0x662440,0x336D00,0x992440},p={"......aba.","..ccccdaba",".ceeeecdaa",".ceeecc.d.",".ceeccc...",".ccccc....","c.........",".cc......."}},
  ["Framboises"]={c={0x99B640,0x669200,0x662440,0x992440,0xCC4940,0xCC6D80,0x994940,0x666D00,0x1E1E1E,0xCC4980,0x2D2D2D,0xCC9280},p={"........abb...","....cccabb....","...defgcbahhh.",".hhceedcchhb..",".babcddfchaabb","..hbccefgccch.","..fdciddcffdc.","hcjfgikccegdc.","hcgggcfljced..","..cedigedc....","..hdcckdd.....","..abahc.......","...bh.........",".............."}},
  ["Rhubarbe"]={c={0x669240,0x662440,0x994940,0x66B640,0xCC9280,0xCC6D80,0xD2D2D2,0xCCB6BF},p={"............a.","...........ba.",".........cbda.","........ebfa..","......eeccbba.","....eeefceedda","..eggefeee....",".hggefee......",".geeee........","hhgg..........","..h..........."}},
  ["Riz"]={c={0x666D40,0x999240,0xCCDB80,0xCCB680},p={".........aaaaa","......aaab....",".....abbb.....","....abcd......","...abcdc......","..adcd.d......","..acdc.c......",".abddc........",".abdcd........",".adc.c........","cacd.d........","dc.c.cd.......","dc.d..c.......","cd.c..dc......",".c.dc..d......",".dc.dc........"}},
  ["Rutabaga"]={c={0x669240,0x339240,0x336D40,0x666D40,0x996D80,0xCC92BF,0x994980,0x662480,0xE1E1E1,0xCC6D80,0xCCB6BF,0x992480,0xF0F0F0,0xFFFFFF,0x996DBF,0xD2D2D2},p={"........aaa....",".......baca....",".......bcb.....",".......bc..aad.",".......cbbaada.",".......caacca..","..efgghcccbba..","..ijkglhcaaaaba",".miijeglaccccb.",".nnkgejll......",".mkmfggol......","mmnkpkkg.......","mmimki.........","m.............."}},
  ["Seigle"]={c={0x999240,0x996D40,0xFFDB80,0xCCB680,0xCC9240,0xFFDBBF,0xCCDB80,0xCCB640,0x664900},p={"......a.b.a....","......acda.....","......acad.b...","......acd.ddab.",".....eddadfda..",".....edaefeb.e.",".....cadfeefceg",".....chabadbab.","....iiadadbd.aa","..baiiibbbdba..","bbddcii........",".becea.........",".eecb..........","..e.b.........."}},
  ["Oignon vert"]={c={0x66B600,0x669200,0x99B640,0x334900,0x99B600,0x99DB40,0x336D00,0x787878,0xCCDB40,0xF0F0F0,0xCCDB80,0xCCDBBF,0xE1E1E1,0x5A5A5A,0x99B680,0xCCB680},p={"...........a.","..........abc",".........abca","........abcad",".......bcead.","......bcfad..",".....bcfag...","....bcfag....","....cfag.....","..hiifg......",".hjkfg.......","hlmln........","hopn.........",".hn.........."}},
  ["Algue"]={c={0x336D40,0x669240,0x66B680,0x334940,0x339240},p={"......a.......",".....aba......",".....aba......","aa..abca...aa.","aba.acbcd.aba.","acbaacecedbca.","acceaeaecaaca.",".aceaacacedced",".dcacdcecedecd",".deaedeeedaeed","daaeaeeaaaeed.","dededcecdaea..","daaadcdcdecd..",".daadededaed..","..ddadadaed...","....dddddd...."}},
  ["Graines de sésame"]={c={0xCCDBBF,0xF0F0F0,0xE1E1E1,0xB4B4B4},p={".aa.........",".aba..aa.aa.",".cba.acaaaad","..aa.abcaaad",".....abcadd.","..aa.abca...",".aba..aa..a.","abbaaa...aba","abcaaad.abca",".aaaaad.aca.","...acad.aa..","...aaad.....","....dd......"}},
  ["Sisal"]={c={0x334900,0x666D40,0x669240,0x99B640,0x99DB80,0xCCDB80,0x999240},p={"...........aaaa",".........aababa",".......aaacaaa.","......abababaa.",".....abbcaaaa..","....abbcbbba...","...abcdccba....","...acbcdbba....","..adedddca.....",".acdddecca.....",".adefeddba.....","affeedfea......","agdffeeda......",".addeffea......","..aadddfa......","....aaaa......."}},
  ["Soja"]={c={0x669240,0x666D40,0x99B680,0x66B640,0x336D40},p={".........aba","........acde","........acde","......aaddae",".....acdcae.","....accdae..","...acddae...","...addde....",".aaccde.....","accdde......","eddde.......",".eee........"}},
  ["Herbe aromatique"]={c={0x336D40,0x2D2D2D,0x334940,0x339240,0x669240,0x66B640},p={"............ab",".....ccac..ac.","...cddabdacdb.","..cdeacabbbc..","..cfabbdb.cba.",".cdabfeacbb.c.",".cabfdacbacbb.","cdceccbbecbc..","cdacb.cecbdb..","cac..cfbceab..","cc..baeaebb...","c...ceabbc....","...cccb......."}},
  ["Épinard"]={c={0x336D00,0x669200,0x669240,0x66B640,0x339200,0x66B600,0x99B640},p={"...aa...","..abca..",".acbcba.",".abdecba","acbfbeba","addbddca","acdbdbfa",".afcbdca",".adbdfga","..acbda.","...ada..","....a...","....a..."}},
  ["Fraise"]={c={0x669200,0x669240,0x336D40,0x66B640,0x334900,0x004900,0x339200,0x006D00,0x336D00,0x990000,0xCC0000,0x002400,0x660000,0x992400,0xFF4940,0x1E1E1E,0xCC2400},p={"....a..bc.da.","....efgh.cie.",".....edfadf..","...jkjjjllif.","..jjkkjkmfgie",".jkkkkkkjjhl.",".nkkokkjjjfha",".nkojjmmmmpl.","jjoqkkjmmm...","jojkmjmjmm...","jjkjjmjmm....","jkmjmm.m.....",".jmmmm......."}},
  ["Patate douce"]={c={0x662400,0x994900,0x994940,0x996D40,0x332400,0x664900},p={"...............","..........aaaa.","......aaaabbcde","....aafbbbcdde.","...abbbcabbcbe.","..abbbddbbbbfe.","..abbddcbbbaae.",".afbadbbbbaaae.",".abcdabbaaaae..",".afbbbaaaaee...",".abbbaaaae.....","..eeeeeee......","..............."}},
  ["Taro"]={c={0x3C3C3C,0x664940,0x996D40,0x2D2D2D,0x994940,0xCC9240,0x332400},p={"...abaaa..","..abbcbbd.",".abcebebad",".bebcebabd",".abfbaadag","abfbebadgg","acbeaadagg","abbabdagg.","aeabaggg..",".addgg...."}},
  ["Feuille de thé"]={c={0x336D00,0x669200,0x99B640,0x666D00},p={"...a....","...aa...","..abba..",".acbdba.","abbcdcba","acbbdbca","abcbdcba","abbdbbba","abbdcbba",".acdbca.","..abba..","...aa..."}},
  ["Tomatille"]={c={0x66B640,0x99B680,0x669200,0x696969,0xCCDB00,0xCCDB80,0x666D40,0x999280},p={"...aaa......","....bccb....","..bbbdcbbb..",".bbbdeedbbb.","bbbdefffdbbb","bbdeefffegbb","bbgeeeeeegbh","hbgeeeeeegbh","hhgbbbeebghh",".hghhhbbhgh.","...hhhhhgh.."}},
  ["Tomate"]={c={0x662400,0xCC2440,0xCC4940,0x992400,0x992440,0xCC9280,0xCC6D80,0x996D00,0x999200,0x669200,0x666D00,0x336D00,0x339200,0xCC6D40,0x66B600,0x332400},p={"....abcd....","..aeccfgb...",".abhddiide..",".edejjkaded.","aedklmjecnbd","adbkkdooeccd","dbchdedhdebd","adedcneadedd","pdddcgbaadda",".aaadcdaada.","..aaaddaaa..","...paaaap...","....paap....","............"}},
  ["Navet"]={c={0x336D40,0x66B640,0x006D00,0x339240,0x669240,0x99DB40,0x669200,0x004900,0x334900,0x332400,0x339200,0xA5A5A5,0x336D00,0x99B680,0xCCB680,0xB4B4B4,0xCCDBBF,0xE1E1E1,0xF0F0F0,0xC3C3C3,0x999280,0x969696},p={".....a.....","aaa.aba.cad","cefcfbgcbfc","hgbabgaigdj",".aaigkcaai.",".llmiaimln.","opqrimdqrql","pqsrtlrrqtu","pqsrrrrqppv",".pqsrqqtpn.","..ltrqppu..","...pqtpn...","....upv....",".....u....."}},
  ["Châtaigne d'eau"]={c={0x664940,0x996D40,0x2D2D2D,0xCC9280},p={"....aa.....","...babac...","..bbbbbac..",".bbbbdbbac.",".bbdbbdbba.","abddbdbbdac","abbdbddbbac","cbbbbbdbbcc",".abbbbbbac.",".ccababaac.","...ccccc..."}},
  ["Champignon de Paris"]={c={0xC3C3C3,0xCCDBBF,0xD2D2D2,0xB4B4B4,0xE1E1E1,0x99B680,0x696969,0x787878,0xA5A5A5,0xCCB6BF},p={"..abccc..",".daabbec.","ddddaabbc","ddfffffab","dffghhffa",".dihcjda.","...ijc...","..hiicj.."}},
  ["Courge musquée"]={c={0x999240,0x99B640,0xCCB680},p={"....aa...","...abba..","..abbbba.","..abbbba.","..abbbba.",".abcbbba.","abcbbbbba","abcbbbbba","abcbbbbba","abcbbbbba","abcbbbbba",".abcbbba.","..aaaaa.."}},
  ["Courgette"]={c={0x3C3C3C,0x999200,0x666D40,0x336D40,0x334900,0x99B600,0x336D00,0x66B640,0x669240,0x334940,0x66B600,0x669200,0x99B640},p={"............aabc","..........aadefb",".........aghiija",".......aaiihiica","......agihiiiiia","....aaikkiiiiaa.","...acilmiiiia...",".aaciiiiiica....",".acikiiiiia.....",".acidiiiaa......",".aggclia........",".agggga.........","..aaaa.........."}},
}
-- nom français de la plante, à partir du nom de la graine (ou tel quel s'il est inconnu)
function G.nom(s)
  if type(s) ~= "string" then return s end
  local b = s:gsub(" Seeds$", ""):gsub(" Seed$", ""):gsub(" Spores$", ""):gsub(" Spore$", "")
  return NOMS[b:lower()] or s
end
return G
--@@FIN
--@@FICHIER /usr/lib/misterart_reservoir.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Réservoir d'eau AgriCraft : lecture par la Carte de débogueur et commande de la pompe Mekanism.
local component = require("component")
local computer = require("computer")
local serialization = require("serialization")

local CHEMIN = "/etc/reservoir.cfg"
local PAR_BLOC = 16000                -- capacité d'un bloc de réservoir (mB)
local M = {auto=true, marche=false, pompe=false}

local function charger()
  local c = {blocs={}, bas=10, haut=100}
  local f = io.open(CHEMIN, "r")
  if f then
    local ok, t = pcall(serialization.unserialize, f:read("*a"))
    f:close()
    if ok and type(t) == "table" then
      for k,v in pairs(t) do if type(v) == type(c[k]) then c[k] = v end end
    end
  end
  return c
end
M.cfg = charger()
function M.enregistrer()
  local f = io.open(CHEMIN, "w")
  if not f then return false end
  f:write(serialization.serialize(M.cfg)) f:close()
  return true
end

function M.carte() return component.isAvailable("debug") end
function M.configure() return #M.cfg.blocs > 0 end

local function monde() return component.debug.getWorld() end
-- contenu d'un bloc, ou nil si ce n'est pas un bloc de réservoir
local function eauDe(w, x, y, z)
  local ok, n = pcall(w.getTileNBT, x, y, z)
  if not ok or type(n) ~= "table" or type(n.value) ~= "table" then return nil end
  local v = n.value.agri_fluid_amount
  if v == nil then return nil end
  return tonumber(type(v) == "table" and v.value or v) or 0
end

-- recherche : autour du joueur, puis de bloc en bloc sur tout le réservoir
function M.chercher(joueur, suivi)
  if not M.carte() then return false, "Carte de débogueur absente." end
  local d, w = component.debug, monde()
  if not joueur or joueur == "" then joueur = d.getPlayers()[1] end
  local ok, x0, y0, z0 = pcall(function() return d.getPlayer(joueur).getPosition() end)
  if not ok or not x0 then return false, "Joueur introuvable." end
  x0, y0, z0 = math.floor(x0), math.floor(y0), math.floor(z0)
  local depart, essais = nil, 0
  for _,dy in ipairs({2, 1, 3, 0, 4, -1, 5, -2}) do
    for dx=-3,3 do
      for dz=-3,3 do
        essais = essais + 1
        if essais % 5 == 0 then suivi("Recherche du réservoir…", essais, 392) end
        if eauDe(w, x0+dx, y0+dy, z0+dz) then depart = {x0+dx, y0+dy, z0+dz} break end
      end
      if depart then break end
    end
    if depart then break end
  end
  if not depart then return false, "Aucun réservoir près de toi. Approche-toi et recommence." end
  local blocs, vus, file = {depart}, {[table.concat(depart, ",")]=true}, {depart}
  local i = 1
  while file[i] and #blocs < 600 do
    local p = file[i]
    i = i + 1
    for _,v in ipairs({{1,0,0}, {-1,0,0}, {0,1,0}, {0,-1,0}, {0,0,1}, {0,0,-1}}) do
      local q = {p[1]+v[1], p[2]+v[2], p[3]+v[3]}
      local cle = table.concat(q, ",")
      if not vus[cle] then
        vus[cle] = true
        essais = essais + 1
        if essais % 5 == 0 then suivi("Mesure du réservoir… "..#blocs.." blocs", nil, nil) end
        if eauDe(w, q[1], q[2], q[3]) then blocs[#blocs+1] = q file[#file+1] = q end
      end
    end
  end
  M.cfg.blocs = blocs
  M.enregistrer()
  M.etat, M.cycle = nil, nil
  return true, #blocs
end

-- lecture en arrière-plan, quelques blocs à la fois (la carte est lente)
function M.avancer(n)
  if not M.carte() or not M.configure() then M.etat = nil return end
  local w = monde()
  local c = M.cycle or {i=0, total=0, vus=0, etages={}}
  M.cycle = c
  for _=1,n do
    c.i = c.i + 1
    local p = M.cfg.blocs[c.i]
    if not p then break end
    local q = eauDe(w, p[1], p[2], p[3])
    if q then c.total, c.vus, c.etages[p[2]] = c.total + q, c.vus + 1, true end
  end
  if c.i >= #M.cfg.blocs then
    local etages = 0
    for _ in pairs(c.etages) do etages = etages + 1 end
    if c.vus > 0 then
      local max = c.vus*PAR_BLOC
      M.etat = {mb=c.total, max=max, blocs=c.vus, etages=etages, pct=math.max(0, math.min(100, 100*c.total/max)), t=computer.uptime()}
    else M.etat = nil end
    M.cycle = nil
  end
end

---------------------------------------------------------------- la pompe
local envoye, face
local function sortie(on)
  if not component.isAvailable("redstone") then return end
  local f = require("misterart_reglages").lire().faces.pompe or 3
  if face and face ~= f then pcall(component.redstone.setOutput, face, 0) envoye = nil end
  face = f
  if envoye ~= on then
    if pcall(component.redstone.setOutput, f, on and 15 or 0) then envoye = on end
  end
end
function M.regler()
  if not M.configure() then return end
  local e = M.etat
  if not e then M.pompe = false                      -- sans mesure, on coupe
  elseif M.auto then
    if e.pct < M.cfg.bas then M.pompe = true
    elseif e.pct >= M.cfg.haut - 0.5 then M.pompe = false end
  else M.pompe = M.marche end
  sortie(M.pompe)
end
function M.manuel(on) M.auto, M.marche = false, on M.regler() end
function M.automatique() M.auto = not M.auto M.marche = M.pompe M.regler() end
function M.seuil(cle, d)
  local v = M.cfg[cle] + d
  if cle == "bas" then v = math.max(5, math.min(M.cfg.haut - 5, v)) else v = math.max(M.cfg.bas + 5, math.min(100, v)) end
  M.cfg[cle] = v
  M.enregistrer()
  M.regler()
end
function M.couper() M.pompe = false envoye = nil sortie(false) envoye = nil end

return M
--@@FIN
--@@FICHIER /usr/lib/misterart_ecrans.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Les écrans en plus : chacun affiche ce qu'on a choisi dans Paramètres → Écrans.
local component = require("component")
local computer = require("computer")
local unicode = require("unicode")
local S = require("misterart_reglages")

local M = {}
M.CHOIX = {{"", "Non utilisé"}, {"reservoir", "Réservoir eau"}, {"labo", "Laboratoire (graine analysée)"},
  {"lumieres", "Lumières (allumées / éteintes)"}, {"heure", "Heure"}, {"rien", "Rien (écran noir)"}}

-- l'écran principal est celui sur lequel travaille la carte graphique
function M.autres()
  local principal, t = component.gpu.getScreen(), {}
  for a in component.list("screen") do if a ~= principal then t[#t+1] = a end end
  table.sort(t)
  return t
end

local signatures, jusqua = {}, {}

---------------------------------------------------------------- dessin
local gpu, W, H
local function fond(c) gpu.setBackground(c) end
local function bloc(x, y, w, h, c) fond(c) gpu.fill(x, y, w, h, " ") end
local function txt(x, y, s, fg, bg) gpu.setForeground(fg) gpu.setBackground(bg or 0x000000) gpu.set(x, y, s) end
local function centre(y, s, fg, bg) txt(math.max(1, (W - unicode.len(s))//2 + 1), y, unicode.sub(s, 1, W), fg, bg) end
local POLICE = {["0"]="111101101101111", ["1"]="010110010010111", ["2"]="111001111100111", ["3"]="111001111001111",
  ["4"]="101101111001001", ["5"]="111100111001111", ["6"]="111100111101111", ["7"]="111001010010010",
  ["8"]="111101111101111", ["9"]="111101111001111", ["%"]="101001010100101", [":"]="000010000010000", ["-"]="000000111000000"}
-- gros chiffres, centrés sur la ligne ; « fonds » donne la couleur derrière chaque ligne
local function gros(y, s, fg, fonds)
  local x = (W - (#s*8 - 2))//2 + 1
  for i=1,#s do
    local g = POLICE[s:sub(i,i)]
    if g then
      for l=0,4 do
        for c=0,2 do
          if g:sub(l*3+c+1, l*3+c+1) == "1" then bloc(x + (i-1)*8 + c*2, y+l, 2, 1, fg) end
        end
      end
    end
  end
end
local function titre(s)
  bloc(1, 1, W, 3, 0x0F2440)
  centre(2, s, 0x99FFFF, 0x0F2440)
end

local VUES = {}
VUES.reservoir = function()
  local R = require("misterart_reservoir")
  local e = R.etat
  local pct = e and math.floor(e.pct + 0.5)
  local sig = table.concat({tostring(pct), tostring(R.pompe), tostring(R.auto), tostring(R.configure())}, ";")
  return sig, function()
    titre("R É S E R V O I R   E A U")
    local cw = math.min(W-6, 44)
    local cx, cy, ch = (W-cw)//2 + 1, 5, H - 9
    bloc(cx, cy, cw, ch, 0x787878)
    local ix, iy, iw, ih = cx+2, cy+1, cw-4, ch-2
    bloc(ix, iy, iw, ih, 0x0F0F2D)
    local n = pct and math.floor(ih*e.pct/100 + 0.5) or 0
    if n > 0 then bloc(ix, iy+ih-n, iw, n, 0x006DFF) end
    local ys = iy + ih - 1 - math.floor(ih*R.cfg.bas/100)
    gpu.setForeground(0xFF4940) gpu.setBackground(ys >= iy+ih-n and 0x006DFF or 0x0F0F2D)
    gpu.set(ix, ys, string.rep("─", iw))
    gros(iy + math.max(1, ih//4 - 2), pct and (pct.."%") or "--", 0xFFFFFF)
    fond(0x000000)
    if not R.configure() then centre(H-2, "Réservoir pas encore cherché", 0xFFB600)
    elseif not pct then centre(H-2, "Lecture du réservoir…", 0xC3C3C3)
    else
      centre(H-2, (R.pompe and "● Pompe en marche" or "● Pompe à l'arrêt")..(R.auto and " (AUTO)" or " (manuel)"),
        R.pompe and 0x00FF80 or 0xC3C3C3)
      centre(H-1, pct < 5 and "ALERTE : le réservoir se vide !" or R.pompe and "Le niveau remonte" or "Niveau normal",
        pct < 5 and 0xFF4940 or 0x969696)
    end
  end
end
VUES.labo = function()
  local G = require("misterart_graines")
  local reseau = package.loaded.misterart_reseau
  local nom, stats, etat = nil, nil, "Aucune graine"
  local direct = reseau and reseau.labo
  local function lire(m)
    if not component.isAvailable("agricraft_peripheral") then return nil end
    local ok, a, b, c = pcall(component.agricraft_peripheral[m])
    if ok then return a, b, c end
  end
  if direct and direct.seed then nom, stats, etat = direct.seed, direct.stats, direct.state == "analyse" and "Analyse en cours…" or "Graine déposée"
  else
    local s = lire("getSpecimen")
    if type(s) == "string" and s ~= "" and s ~= "Air" and not s:find("air.name", 1, true) then
      nom, etat = s, "Graine déposée"
      if lire("isAnalyzed") then local g, r, f = lire("getSpecimenStats") stats = {tonumber(g) or 0, tonumber(r) or 0, tonumber(f) or 0} end
    end
  end
  if nom then nom = G.nom(nom) end
  if stats then etat = "Analyse terminée" end
  local sig = table.concat({tostring(nom), etat, stats and table.concat(stats, ",") or ""}, ";")
  return sig, function()
    titre("L A B O R A T O I R E")
    centre(H//2 - 5, etat, 0x66FF40)
    centre(H//2 - 2, nom or "—", 0xFFFFFF)
    if stats then
      for i,v in ipairs({{"Croissance", 0x009240}, {"Gain", 0xFFB600}, {"Force", 0xFF4940}}) do
        local y = H//2 - 1 + i*2
        local x = math.max(1, (W-32)//2)
        txt(x, y, v[1], 0xC3C3C3)
        for k=1,10 do bloc(x + 11 + (k-1)*2, y, 1, 1, k <= stats[i] and v[2] or 0x2D2D2D) end
      end
    end
  end
end
VUES.lumieres = function()
  local serialization = require("serialization")
  local function compte(chemin, defaut)
    local f = io.open(chemin, "r")
    if not f then return nil end
    local ok, t = pcall(serialization.unserialize, f:read("*a"))
    f:close()
    if not ok or type(t) ~= "table" or type(t.on) ~= "table" then return nil end
    local n = 0
    for i=1,16 do if t.on[i] == true then n = n + 1 end end
    return n
  end
  local a, b = compte("/etc/base.cfg"), compte("/etc/arc.cfg")
  return tostring(a)..";"..tostring(b), function()
    titre("L U M I È R E S")
    for i,v in ipairs({{"Pièces allumées", a}, {"Lampes arc allumées", b}}) do
      local y = 5 + (i-1)*((H-5)//2)
      centre(y, v[1], 0xC3C3C3)
      gros(y+2, v[2] and tostring(v[2]) or "--", 0xFFDB00)
    end
  end
end
VUES.heure = function()
  local h = os.date("%H:%M")
  return h, function()
    titre("H E U R E   D U   J E U")
    gros(H//2 - 1, h, 0x00FF80)
  end
end
VUES.rien = function() return "rien", function() end end

---------------------------------------------------------------- affichage
-- travaille sur un autre écran, puis revient sur le principal
local function surEcran(adresse, dessin)
  gpu = component.gpu
  local principal = gpu.getScreen()
  if adresse == principal then return end
  local tampon = gpu.getActiveBuffer and gpu.getActiveBuffer() or 0
  if tampon ~= 0 then gpu.setActiveBuffer(0) end
  local fg, fp = gpu.getForeground()
  local bg, bp = gpu.getBackground()
  if gpu.bind(adresse, false) then
    pcall(function()
      pcall(component.invoke, adresse, "turnOn")
      local mw, mh = gpu.maxResolution()
      local ok, aw, ah = pcall(component.invoke, adresse, "getAspectRatio")
      if not ok or not aw or not ah then aw, ah = 1, 1 end
      H = math.min(24, mh)
      W = math.max(48, math.min(mw, math.floor(2*H*aw/ah + 0.5)))
      local cw, ch = gpu.getResolution()
      if cw ~= W or ch ~= H then gpu.setResolution(W, H) end
      bloc(1, 1, W, H, 0x000000)
      dessin()
    end)
    gpu.bind(principal, false)
  end
  gpu.setForeground(fg, fp) gpu.setBackground(bg, bp)
  if tampon ~= 0 then gpu.setActiveBuffer(tampon) end
end

function M.effacer(adresse)
  signatures[adresse] = nil
  surEcran(adresse, function() end)
end

function M.montrer(adresse, numero)
  signatures[adresse], jusqua[adresse] = nil, computer.uptime() + 5
  surEcran(adresse, function()
    gros(H//2 - 2, tostring(numero), 0x00FF80)
    centre(H-2, "ÉCRAN "..numero, 0xFFFFFF)
  end)
end

function M.rafraichir()
  local choix = S.lire().ecrans
  if not next(choix) then return end
  local V = package.loaded.misterart_securite
  if V and V.mode == "arret" then return end
  for _,a in ipairs(M.autres()) do
    local vue = VUES[choix[a]]
    if vue and computer.uptime() >= (jusqua[a] or 0) then
      local ok, sig, dessin = pcall(vue)
      if ok and signatures[a] ~= choix[a].."|"..sig then
        signatures[a] = choix[a].."|"..sig
        surEcran(a, dessin)
      end
    end
  end
end

return M
--@@FIN
--@@FICHIER /usr/lib/misterart_reglages.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Réglages communs de Misterart OS
local serialization = require("serialization")
local CHEMIN = "/etc/misterart.cfg"
local S = {}
S.defaut = function()
  return {base="MA BASE", taille=2, jeu=true, reel=true, batterie=true, decalage=1, fond=1, barre=2, cadre=1,
    pc="", seuil=10, veille=5, anim="E", son=true, bip=true, avant=3, detecteur=true, installees={}, ecrans={}, principal="",
    faces={eclairage=2, arc=5, alerte=1, compresseur=4, pompe=3}}
end
function S.lire()
  local cfg = S.defaut()
  local f = io.open(CHEMIN, "r")
  if not f then return cfg end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" then
    for k,v in pairs(t) do
      if k == "faces" and type(v) == "table" then for a,b in pairs(v) do cfg.faces[a] = b end
      elseif type(v) == type(cfg[k]) then cfg[k] = v end
    end
  end
  return cfg
end
function S.ecrire(cfg)
  local f = io.open(CHEMIN, "w")
  if not f then return false end
  f:write(serialization.serialize(cfg)) f:close()
  return true
end
-- envoie les 16 fils sur la face choisie (-1 = toutes)
function S.envoyer(rs, face, values)
  if face >= 0 then return pcall(rs.setBundledOutput, face, values) end
  local ok = true
  for side=0,5 do ok = pcall(rs.setBundledOutput, side, values) and ok end
  return ok
end
return S
--@@FIN
--@@FICHIER /usr/lib/misterart_icones.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Icônes des applications (24 x 24 points, style vieux Windows)
local L = require("misterart_lib")
local unicode = require("unicode")
local P = {["a"]=0x0F0F0F, ["b"]=0xE1E1E1, ["c"]=0xFF9100, ["d"]=0xA5A5A5, ["e"]=0x0048BF, ["f"]=0x3391FF, ["g"]=0xCCFFFF, ["h"]=0xFFDA00, ["i"]=0xFFFFBF, ["j"]=0xCC6D00, ["k"]=0xC3C3C3, ["l"]=0x787878, ["m"]=0x4B4B4B, ["n"]=0x878787, ["o"]=0xD2D2D2, ["p"]=0xFFFF7F, ["q"]=0x5A5A5A, ["r"]=0xFFFFFF, ["s"]=0x696969, ["t"]=0xF0F0F0, ["u"]=0x99B6BF, ["v"]=0xCCDAFF, ["w"]=0xCCFFBF, ["x"]=0x33B63F, ["y"]=0x99FFBF, ["z"]=0xCC0000, ["A"]=0xCC483F, ["B"]=0x969696, ["C"]=0xFF917F, ["D"]=0xFFB600, ["E"]=0xB4B4B4}
local D = {
reservoir={"........................","...aaaaaaaaaaaaaaaaaa...","...aaaaaaaaaaaaaaaaaa...","...agggggggggggggggga...","...agggggggggggggggga...","...agggggggggggggggga...","...agggggggggggggggga...","...agggggggggggggggga...","...agggggggggggggggga...","...agggggggggggggggga...","...agggggggggggggggga...","...affffffffffffffffa...","...affffffffffffffffa...","...affffffffffffffffa...","...affffffffffffffffa...","...affffffffffffffffa...","...aeeeeeeeeeeeeeeeea...","...aeeeeeeeeeeeeeeeea...","...aeeeeeeeeeeeeeeeea...","...aeeeeeeeeeeeeeeeea...","...aeeeeeeeeeeeeeeeea...","...aaaaaaaaaaaaaaaaaa...","........................","........................"},
ecrans={"........................","........................",".aaaaaaaaaaaaaaaa.......",".akkkkkkkkkkkkkka.......",".akffffffffffffka.......",".akffffffffffffka.......",".akffffffffffffka.......",".akffffffffffffka.......",".akffffffffffffka.......",".akffffaaaaaaaaaaaaaaaa.",".akffffakkkkkkkkkkkkkka.",".akffffakeeeeeeeeeeeeka.",".akkkkkakeeeeeeeeeeeeka.",".aaaaaaakeeeeeeeeeeeeka.",".......akeeeeeeeeeeeeka.",".......akeeeeeeeeeeeeka.",".......akeeeeeeeeeeeeka.",".......akeeeeeeeeeeeeka.",".......akeeeeeeeeeeeeka.",".......akkkkkkkkkkkkkka.",".......aaaaaaaaaaaaaaaa.",".............aaaa.......",".............aaaa.......","........................"},
e2pz={"......aaaaaaaaaaa.......",".....aacccccccccaa......","....accacccccccacca.....","...acccacccccccaccca....","..acccccaaaaaaaccccca...",".acccccaacccccaaccccca..","aaccccaccacccaccaccccaa.","acaacacccaaaaacccacaaca.","acccaaccacacacaccaaccca.","acccacaaccaaaccaacaccca.","acccaccaaaazzaaaccaccca.","acccaccacazzzzaaccaccca.","acccaccaaazzzzaaccaccca.","acccacaaccazzacaacaccca.","acccaaccacaaacaccaaccca.","acaacacccaaaaacccacaaca.","aaccccaccacccaccaccccaa.",".acccccaacccccaaccccca..","..acccccaaaaaaaccccca...","...acccacccccccaccca....","....accacccccccacca.....",".....aacccccccccaa......","......aaaaaaaaaaa.......","........................"},
rapport={"........................","........aaaaaaaa........","........alllllla........","....aaaaallllllaaaaa....","....aDDDaaaaaaaaDDDa....","....aDrrrrrrrrrrrrDa....","....aDrrrrrrrrrrrrDa....","....aDrrrrrrrrrrrrDa....","....aDrreeeeeeeerrDa....","....aDrrrrrrrrrrrrDa....","....aDrrrrrrrrrrrrDa....","....aDrraaaaaaaarrDa....","....aDrrrrrrrrrrrrDa....","....aDrrrrrrrrrrrrDa....","....aDrraaaaaaaarrDa....","....aDrrrrrrrrrrrrDa....","....aDrrrrrrrrrrrrDa....","....aDrrzzzzzzzzrrDa....","....aDrrrrrrrrrrrrDa....","....aDrrrrrrrrrrrrDa....","....aDrraaaaaaaarrDa....","....aDrrrrrrrrrrrrDa....","....aDDDDDDDDDDDDDDa....","....aaaaaaaaaaaaaaaa...."},
central={"........................","...aaaaaaaaaaaaaaaaaa...","...akkkkkkkkkkkkkkkka...","...akkkkkkkkkkkkkkkka...","...akkaaaaaaaaaaaakka...","...akkaeeeeeeeeeeakka...","...akkaegggeeeeeeakka...","...akkaeeeeeeeeeeakka...","...akkaeeeeeeeeeeakka...","...akkaeeeeeeeeeeakka...","...akkaaaaaaaaaaaakka...","...akkkkkkkkkkkkkkkka...","...akkkkkkkkkkkkkkkka...","...aaaaaaaaaaaaaaaaaa...","...........aa...........","...........aa...........","...........aa...........","...aaaaaaaaaaaaaaaaaa...","...aa......aa......aa...",".aaaaaa..aaaaaa..aaaaaa.",".affffa..affffa..affffa.",".affffa..affffa..affffa.",".affffa..affffa..affffa.",".aaaaaa..aaaaaa..aaaaaa."},
porte={"........................",".........aaaaaa.........",".......aabbccbbaa.......","......abbbbccbbbba......","...aaabbbddddddbbdaa....","..accbbdddddddddddcca...","..accbddddeeeeddddcca...","..abbdddeeeeeeeeddddda..","..abbddeeeffffeeedddda..",".abbdddeefgggffeeddddda.",".abbddeeffgggfffeedddda.",".abbddeeffgggfffeedddda.",".abbddeeffffffffeedddda.",".abbddeeffffffffeedddda.",".accdddeeffffffeeddccda.",".accbddeeeffffeeeddcca..","..abddddeeeeeeeeddddda..","...addddddeeeedddddda...","....adddddddddddddda....",".....accdddddddccda.....",".....accdddddddcca......","......aaaddddddaa.......",".........aaaaaa.........","........................"},
eclairage={"........................","..........aaaa..........","........aahhhhaa........",".......ahhhhhhhha.......","......ahiiihhhhhha......",".....ahiiiiihhhhhha.....",".....ahiiiiihhhhhha.....","....ahhiiiiihhhhhhha....","....ahhhiiihhhhhhhha....","....ahhhhhhhhhhhhhha....","....ahhhhhjjjjhhhhha....",".....ahhhhjhhjhhhha.....",".....ahhhhjhhjhhhha.....","......ahhhjhhjhhha......","......ahhhjhhjhhha......",".......ahhjhhjhha.......",".......ahhjhhjhha.......",".......akkkkkkkka.......",".......alllllllla.......",".......akkkkkkkka.......",".......alllllllla.......","........aammmmaa........","..........aaaa..........","........................"},
arc={"........................","........................","....a...................","...anaa.................","...anooaaa..............","..annnnoonaa............","..annnnnnoooaaa.........","..annnnnnnnnoina........",".annnnnnnnnniiia........",".annnnnnnnnniiiia.......","..annnnnnnniiiiaa.......","...annnnnnniiiippaa.....","....aqqnnniiiipppppaa...","....aqqnniiiippppppppaa.","....aqqnniiiippppppppppa","....aqqaiiiipppppppppppa","....aqqaaiiipppppppppppa","....aqqa.aiaappppppppppa","..aaaqqaaaa..aappppppppa",".aqqqqqqqqa....aappppppa",".aqqqqqqqqa......aaapppa",".aqqqqqqqqa.........aapa","..aaaaaaaa............a.","........................"},
reacteur={".........aaaarrrra......","........arrrrrrrrra.....",".......arrrrrrrrrrra....","......arrrrrrrrrrrra....","......arrrrrrrrrrra.....",".......arrrrrrrrra......","......aasrrrssssaa......",".....assssssssssssa.....",".....assssssssssssa.....",".....attsssssssskka.....",".....attttkkkkkkkka.....","......atttkkkkkkka......","......atttkkkkkkka......","......atttaaaakkka......","......atthaaahhkka......",".....atthhhaahhhkka.....",".....atthhhahhhhkka.....","....atttaaaaaaaakkka....","....attthaaaaaahkkka....","...attttkaahhaakkkkka...","...attttkkahhakkkkkka...","..atttttkkkkkkkkkkkkka..","...aaaaaaaaaaaaaaaaaa...","........................"},
labo={"........aaaaaaaa........",".......auuuuuuuua.......",".......auuuuuuuua.......","........avvvvvva........","........avrvvvva........","........avrvvvva........","........avrvwwva........","........avrvwwva........","........avrvvvva........","........avrvvvva........",".......avvvvvvvva.......",".......avvvwwvvva.......","......avvvvwwvvvva......","......axyyyyyyyyxa......",".....axxxxxxxxxxxxa.....",".....axxxxxxxxxxxxa.....","....axxxxwwxxxxxxxxa....","...avxxxxwwxxwwxxxxva...","...axxxxxxxxxwwxxxxxa...","..avxxxxxxxxxxxxxxxxva..","..axxxxxxxxxxxxxxxxxxa..",".avvvvvvvvvvvvvvvvvvvva.","..aaaaaaaaaaaaaaaaaaaa..","........................"},
compresseur={".........atttta.........","........atttttta........",".......attttttzta.......","......atttttzzttta......","......attttattttta......","......atttttttttta......",".......atttttttta.......","........atttttta........",".....aaaaattttaaaaa.....","...aaAAAAAABBAAAAAAaa...","..aAAAAAAAAAAAAAAAAAAa..","..aAACCCCCCCCCCCCCCAAa..",".aAAAAAAAAAAAAAAAAAAAAa.",".aAAAAAAAAAAAAAAAAAAAAa.",".aAAAAAAAAAAAAAAAAAAAAa.",".aAAAAAAAAAAAAAAAAAAAAa.",".aAAAAAAAAAAAAAAAAAAAAa.","..aAAAAAAAAAAAAAAAAAAa..","..aAAAAAAAAAAAAAAAAAAa..","...aammmAAAAAAAAmmmaa...","....ammmaaaaaaaammma....","....ammma......ammma....",".....aaa........aaa.....","........................"},
parametres={"..............aaaaaa....",".............aDDDDDDa...",".............aDDDDDDaaa.","............aaDDpppDDDDa","...........aDDDpaaaDDDDa","...........aDDpaaaaaDDDa","......aaa.aaDDpaaaaaDDDa",".....aEEEaEEDDpaaaaaDDDa",".....aEEEEEEDDDDaaaDDDDa",".....aErrrrrDDDDDDDDDaa.","..aaaErEEEEEEEaDDDDDDa..",".aEEErEEEEEEEEEDDDDDDa..",".aEErEEEaaaEEEEEEaaaa...",".aEErEEaaaaaEEEEEa......","..aErEEaaaaaEEEEa.......",".aEErEEaaaaaEEEEEa......",".aEErEEEaaaEEEEEEa......",".aEEEEEEEEEEEEEEEa......","..aaaEEEEEEEEEaaa.......",".....aEEEEEEEa..........",".....aEEEEEEEa..........",".....aEEEaEEEa..........","......aaa.aaa...........","........................"},
}
local M = {}
-- grandes icônes (écrans de chargement) : 1 point = 1 demi-case, centrées en (cx, cy)
function M.grande(nom, cx, cy)
  for y,l in ipairs(D[nom]) do
    for x=1,24 do
      local c = P[l:sub(x,x)]
      if c then L.pix(cx - 12 + x - 1, cy - 12 + y - 1, c) end
    end
  end
end
-- petites icônes du bureau : 12 x 6 cases en points fins, 2 couleurs par case
local BITS = {1, 2, 4, 64, 8, 16, 32, 128}
function M.petite(nom, x0, y0, fond)
  local d = D[nom]
  for cy=0,5 do
    for cx=0,11 do
      local pts, nb, ordre = {}, {}, {}
      for i=0,1 do
        for j=0,3 do
          local k = cx*2 + i + 1
          local c = P[d[cy*4 + j + 1]:sub(k,k)] or fond
          pts[#pts+1] = c
          if not nb[c] then nb[c] = 0 ordre[#ordre+1] = c end
          nb[c] = nb[c] + 1
        end
      end
      local a, b = nil, nil
      for _,c in ipairs(ordre) do
        if not a or nb[c] > nb[a] then a, b = c, a
        elseif not b or nb[c] > nb[b] then b = c end
      end
      b = b or a
      if a == fond or b == fond then
        if b == fond then a, b = b, a end     -- a = couleur du fond de la case
      end
      local m = 0
      for n,c in ipairs(pts) do
        local function ecart(q)
          local s = 0
          for _,dec in ipairs({16, 8, 0}) do s = s + (((c >> dec) & 255) - ((q >> dec) & 255))^2 end
          return s
        end
        if ecart(b) < ecart(a) then m = m + BITS[n] end
      end
      L.cell(x0 + cx, y0 + cy, m == 0 and " " or unicode.char(0x2800 + m), b, a)
    end
  end
end
return setmetatable(M, {__call=function(_, nom, cx, cy) M.grande(nom, cx, cy) end})
--@@FIN
--@@FICHIER /usr/lib/misterart_logo.lua
-- Misterart OS : créé par LeMisterart et IA Claude
local PAL={[0]=0x000000,0xF0DBBF,0xB4A082,0x696455,0x002800,0x66FF40,0x009240,0x969696,0x2D2D2D,0x4B4B4B,0x1E1E1E,0xFFFFFF,0x33B600}
local LOGO={
{56,0,10,0,'c0'},
{57,0,1,0,'e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4c0'},
{55,1,9,0,'b0'},
{56,1,2,1,'01'},
{57,1,0,1,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{104,1,10,0,'e7'},
{55,2,1,0,'b8'},
{56,2,0,1,'00000000'},
{60,2,7,1,'80'},
{61,2,3,1,'f4'},
{62,2,1,3,'0b09090909090909090909090909090909090909090909090909090909090909090909091b'},
{99,2,3,1,'40'},
{100,2,0,1,'00000000'},
{104,2,8,1,'b8'},
{55,3,1,0,'b8'},
{56,3,0,1,'00000000'},
{60,3,2,3,'03'},
{61,3,0,3,'00'},
{62,3,8,3,'e0'},
{63,3,3,4,'0b'},
{64,3,8,4,'09'},
{65,3,0,4,'000000000000000000000000000000000000000000000000000000000000'},
{95,3,8,4,'08'},
{96,3,9,4,'19'},
{97,3,10,3,'c4'},
{98,3,0,3,'00'},
{99,3,7,3,'08'},
{100,3,2,1,'40'},
{101,3,0,1,'000000'},
{104,3,8,1,'b8'},
{55,4,1,0,'b8'},
{56,4,0,1,'00000000'},
{60,4,0,3,'00'},
{61,4,9,3,'b8'},
{62,4,0,4,'00000000000000000000'},
{72,4,12,4,'e0'},
{73,4,5,4,'e4'},
{74,4,12,4,'c4'},
{75,4,0,4,'00000000000000000000'},
{85,4,12,4,'e0'},
{86,4,5,4,'e4'},
{87,4,12,4,'c4'},
{88,4,0,4,'00000000000000000000'},
{98,4,9,3,'c7'},
{99,4,0,3,'00'},
{100,4,1,2,'b8'},
{101,4,0,1,'000000'},
{104,4,8,1,'b8'},
{55,5,1,0,'b8'},
{56,5,0,1,'00000000'},
{60,5,0,3,'00'},
{61,5,4,3,'b8'},
{62,5,0,4,'00000000000000000000'},
{72,5,5,12,'b8'},
{73,5,0,5,'0000'},
{75,5,12,5,'19'},
{76,5,12,4,'c4'},
{77,5,0,4,'000000000000'},
{83,5,12,4,'e0'},
{84,5,12,5,'0b'},
{85,5,0,5,'0000'},
{87,5,12,5,'b8'},
{88,5,0,4,'00000000000000000000'},
{98,5,9,4,'b8'},
{99,5,0,3,'00'},
{100,5,1,2,'b8'},
{101,5,0,1,'000000'},
{104,5,8,1,'b8'},
{55,6,1,0,'b8'},
{56,6,0,1,'00000000'},
{60,6,0,3,'00'},
{61,6,4,3,'b8'},
{62,6,0,4,'00000000000000000000'},
{72,6,5,12,'b8'},
{73,6,0,5,'00'},
{74,6,12,5,'a0'},
{75,6,4,5,'40'},
{76,6,0,5,'00'},
{77,6,12,5,'19'},
{78,6,5,4,'c4'},
{79,6,0,4,'0000'},
{81,6,12,4,'e0'},
{82,6,12,5,'0b'},
{83,6,0,5,'00'},
{84,6,4,5,'80'},
{85,6,12,5,'44'},
{86,6,0,5,'00'},
{87,6,12,5,'b8'},
{88,6,0,4,'00000000000000000000'},
{98,6,9,4,'b8'},
{99,6,0,3,'00'},
{100,6,1,2,'b8'},
{101,6,0,1,'000000'},
{104,6,8,1,'b8'},
{55,7,1,0,'b8'},
{56,7,0,1,'00000000'},
{60,7,0,3,'00'},
{61,7,4,3,'b8'},
{62,7,0,4,'00000000000000000000'},
{72,7,5,12,'b8'},
{73,7,0,5,'00'},
{74,7,8,5,'b8'},
{75,7,4,0,'fe'},
{76,7,5,4,'19'},
{77,7,4,5,'40'},
{78,7,0,5,'00'},
{79,7,4,5,'18'},
{80,7,12,5,'0b'},
{81,7,0,5,'00'},
{82,7,4,5,'80'},
{83,7,5,4,'0b'},
{84,7,4,0,'f7'},
{85,7,5,8,'b8'},
{86,7,0,5,'00'},
{87,7,12,5,'b8'},
{88,7,0,4,'00000000000000000000'},
{98,7,9,4,'b8'},
{99,7,0,3,'00'},
{100,7,1,2,'b8'},
{101,7,0,1,'000000'},
{104,7,8,1,'b8'},
{55,8,1,0,'b8'},
{56,8,0,1,'00000000'},
{60,8,0,3,'00'},
{61,8,4,3,'b8'},
{62,8,0,4,'00000000000000000000'},
{72,8,5,12,'b8'},
{73,8,0,5,'00'},
{74,8,8,5,'b8'},
{75,8,0,4,'000000'},
{78,8,5,4,'19'},
{79,8,4,5,'c0'},
{80,8,12,5,'c0'},
{81,8,5,4,'0b'},
{82,8,0,4,'000000'},
{85,8,5,8,'b8'},
{86,8,0,5,'00'},
{87,8,12,5,'b8'},
{88,8,0,4,'00000000000000000000'},
{98,8,9,4,'b8'},
{99,8,0,3,'00'},
{100,8,1,2,'b8'},
{101,8,0,1,'000000'},
{104,8,8,1,'b8'},
{55,9,1,0,'b8'},
{56,9,0,1,'00000000'},
{60,9,0,3,'00'},
{61,9,4,3,'b8'},
{62,9,0,4,'00000000000000000000'},
{72,9,5,12,'b8'},
{73,9,0,5,'00'},
{74,9,8,5,'b8'},
{75,9,0,4,'00000000000000000000'},
{85,9,5,8,'b8'},
{86,9,0,5,'00'},
{87,9,12,5,'b8'},
{88,9,0,4,'00000000000000000000'},
{98,9,9,4,'b8'},
{99,9,0,3,'00'},
{100,9,1,2,'b8'},
{101,9,0,1,'000000'},
{104,9,8,1,'b8'},
{55,10,1,0,'b8'},
{56,10,0,1,'00000000'},
{60,10,0,3,'00'},
{61,10,4,3,'b8'},
{62,10,0,4,'00000000000000000000'},
{72,10,5,12,'b8'},
{73,10,0,5,'00'},
{74,10,8,5,'b8'},
{75,10,0,4,'00000000000000000000'},
{85,10,8,5,'47'},
{86,10,0,5,'00'},
{87,10,12,5,'b8'},
{88,10,0,4,'00000000000000000000'},
{98,10,9,4,'b8'},
{99,10,0,3,'00'},
{100,10,1,2,'b8'},
{101,10,0,1,'000000'},
{104,10,8,1,'b8'},
{55,11,1,0,'b8'},
{56,11,0,1,'00000000'},
{60,11,0,3,'00'},
{61,11,4,3,'b8'},
{62,11,0,4,'00000000000000000000'},
{72,11,5,4,'3b'},
{73,11,12,5,'e4'},
{74,11,5,4,'0b'},
{75,11,0,4,'00000000000000000000'},
{85,11,5,4,'19'},
{86,11,12,5,'e4'},
{87,11,5,4,'1f'},
{88,11,0,4,'00000000000000000000'},
{98,11,9,4,'b8'},
{99,11,0,3,'00'},
{100,11,1,2,'b8'},
{101,11,0,1,'000000'},
{104,11,8,1,'b8'},
{55,12,1,0,'b8'},
{56,12,0,1,'00000000'},
{60,12,0,3,'00'},
{61,12,4,3,'b8'},
{62,12,0,4,'000000'},
{65,12,6,4,'80'},
{66,12,5,4,'e4'},
{67,12,8,4,'e4e4e4e4e4'},
{72,12,5,4,'e4'},
{73,12,12,4,'c4'},
{74,12,0,4,'000000000000000000000000000000000000000000000000'},
{98,12,9,4,'b8'},
{99,12,0,3,'00'},
{100,12,1,2,'b8'},
{101,12,0,1,'000000'},
{104,12,8,1,'b8'},
{55,13,1,0,'b8'},
{56,13,0,1,'00000000'},
{60,13,0,3,'00'},
{61,13,4,3,'38'},
{62,13,8,4,'40'},
{63,13,0,4,'0000'},
{65,13,12,4,'08'},
{66,13,5,4,'1b1b1b1b1b1b1b'},
{73,13,12,4,'0b'},
{74,13,0,4,'000000000000000000000000000000000000000000000000'},
{98,13,4,3,'0f'},
{99,13,0,3,'00'},
{100,13,1,2,'b8'},
{101,13,0,1,'000000'},
{104,13,8,1,'b8'},
{55,14,1,0,'b8'},
{56,14,0,1,'00000000'},
{60,14,2,3,'44'},
{61,14,0,3,'00'},
{62,14,10,3,'08'},
{63,14,3,4,'e6c4'},
{65,14,9,4,'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0'},
{96,14,3,4,'e4'},
{97,14,9,3,'0b'},
{98,14,0,3,'00'},
{99,14,7,3,'a0'},
{100,14,2,1,'01'},
{101,14,0,1,'000000'},
{104,14,8,1,'b8'},
{55,15,1,0,'b8'},
{56,15,0,1,'0000000000'},
{61,15,3,1,'19'},
{62,15,1,3,'e4'},
{63,15,2,3,'e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4'},
{97,15,1,3,'e4'},
{98,15,3,1,'0b'},
{99,15,2,1,'01'},
{100,15,0,1,'00000000'},
{104,15,8,1,'b8'},
{55,16,1,0,'b8'},
{56,16,0,1,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{104,16,8,1,'b8'},
{55,17,3,0,'08'},
{56,17,1,0,'bf'},
{57,17,7,1,'40'},
{58,17,0,1,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{102,17,2,1,'80'},
{103,17,1,0,'7f'},
{104,17,2,0,'03'},
{49,18,10,0,'80'},
{57,18,10,0,'08'},
{58,18,8,0,'0909090909090909090909090909'},
{72,18,2,0,'f9'},
{73,18,0,2,'0000000000000000000000000000'},
{87,18,8,2,'b8'},
{88,18,8,0,'8909090909090909090909090909'},
{102,18,10,0,'01'},
{48,19,1,0,'fe'},
{49,19,0,1,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{111,19,7,1,'19'},
{112,19,8,0,'44'},
{48,20,0,1,'00000000'},
{52,20,1,2,'09'},
{53,20,0,1,'0000'},
{55,20,1,2,'09'},
{56,20,0,1,'0000'},
{58,20,1,2,'09'},
{59,20,0,1,'0000'},
{61,20,1,2,'09'},
{62,20,0,1,'0000'},
{64,20,1,2,'09'},
{65,20,0,1,'0000'},
{67,20,1,2,'09'},
{68,20,0,1,'0000000000000000'},
{76,20,5,1,'e0c4'},
{78,20,0,1,'0000000000000000'},
{86,20,8,1,'e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4'},
{106,20,2,1,'44'},
{107,20,0,1,'0000000000'},
{112,20,8,0,'47'},
{48,21,0,1,'00000000'},
{52,21,0,2,'00'},
{53,21,0,1,'0000'},
{55,21,0,2,'00'},
{56,21,0,1,'0000'},
{58,21,0,2,'00'},
{59,21,0,1,'0000'},
{61,21,0,2,'00'},
{62,21,0,1,'0000'},
{64,21,0,2,'00'},
{65,21,0,1,'0000'},
{67,21,0,2,'00'},
{68,21,0,1,'00000000000000'},
{75,21,2,1,'18'},
{76,21,1,5,'4080'},
{78,21,5,1,'03'},
{79,21,0,1,'00000000000000'},
{86,21,2,1,'1b'},
{87,21,8,1,'1b1b1b1b1b1b1b'},
{94,21,8,3,'c9c9c9c9'},
{98,21,2,1,'1b'},
{99,21,8,1,'1b1b1b1b1b1b'},
{105,21,2,1,'1b01'},
{107,21,0,1,'0000000000'},
{112,21,8,0,'47'},
{48,22,0,1,'00000000'},
{52,22,2,1,'09'},
{53,22,0,1,'0000'},
{55,22,2,1,'09'},
{56,22,0,1,'0000'},
{58,22,2,1,'09'},
{59,22,0,1,'0000'},
{61,22,2,1,'09'},
{62,22,0,1,'0000'},
{64,22,2,1,'09'},
{65,22,0,1,'0000'},
{67,22,2,1,'09'},
{68,22,0,1,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{112,22,8,0,'47'},
{48,23,0,2,'00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{112,23,8,0,'47'},
{48,24,10,0,'09'},
{49,24,8,0,'090989e9ededededededededededededededededededededededededededededededededededededededededededededededededededededededed49090909'},
{50,25,10,0,'a0'},
{51,25,1,0,'fe'},
{52,25,0,1,'0000'},
{54,25,3,1,'e4e4e4'},
{57,25,0,1,'00'},
{58,25,3,1,'e4e4e4'},
{61,25,0,1,'00'},
{62,25,3,1,'e4e4e4'},
{65,25,0,1,'00'},
{66,25,3,1,'e4e4e4'},
{69,25,0,1,'00'},
{70,25,3,1,'e4e4e4'},
{73,25,0,1,'00'},
{74,25,3,1,'e4e4e4'},
{77,25,0,1,'00'},
{78,25,3,1,'e4e4e4'},
{81,25,0,1,'00'},
{82,25,3,1,'e4e4e4'},
{85,25,0,1,'00'},
{86,25,3,1,'e4e4e4'},
{89,25,0,1,'00'},
{90,25,3,1,'e4e4e4'},
{93,25,0,1,'00'},
{94,25,3,1,'e4e4e4'},
{97,25,0,1,'00'},
{98,25,3,1,'e4e4e4'},
{101,25,0,1,'00'},
{102,25,3,1,'e4e4e4'},
{105,25,2,1,'40'},
{106,25,0,1,'0000'},
{108,25,10,1,'18'},
{109,25,8,0,'44'},
{49,26,3,0,'e0'},
{50,26,8,1,'03'},
{51,26,0,1,'00'},
{52,26,2,1,'c0c0'},
{54,26,1,3,'e6'},
{55,26,3,1,'5b'},
{56,26,1,3,'ee'},
{57,26,2,1,'c0'},
{58,26,1,3,'e6'},
{59,26,3,1,'5b9b'},
{61,26,2,1,'c0'},
{62,26,1,3,'e6'},
{63,26,7,3,'f6'},
{64,26,3,1,'1b'},
{65,26,2,1,'c0'},
{66,26,1,3,'e6'},
{67,26,7,3,'f6'},
{68,26,3,1,'5b'},
{69,26,2,1,'c0'},
{70,26,1,3,'e6'},
{71,26,7,3,'f6'},
{72,26,3,1,'5b'},
{73,26,2,1,'80'},
{74,26,1,3,'e6'},
{75,26,7,3,'f6'},
{76,26,1,3,'ee'},
{77,26,2,1,'80'},
{78,26,1,3,'e6'},
{79,26,7,3,'f6'},
{80,26,1,3,'ee'},
{81,26,2,1,'40'},
{82,26,1,3,'e6'},
{83,26,7,3,'f6'},
{84,26,1,3,'ee'},
{85,26,2,1,'40'},
{86,26,1,3,'e6'},
{87,26,7,3,'f6'},
{88,26,1,3,'ee'},
{89,26,2,1,'c0'},
{90,26,3,1,'9b'},
{91,26,7,3,'f6'},
{92,26,1,3,'ee'},
{93,26,2,1,'c0'},
{94,26,3,1,'1b'},
{95,26,7,3,'f6'},
{96,26,1,3,'ee'},
{97,26,2,1,'c0'},
{98,26,3,1,'5b9b'},
{100,26,1,3,'ee'},
{101,26,2,1,'c0'},
{102,26,7,3,'f6'},
{103,26,3,1,'9b'},
{104,26,1,3,'e6'},
{105,26,2,1,'c1c0'},
{107,26,0,1,'0000'},
{109,26,3,1,'08'},
{110,26,10,0,'c6'},
{48,27,8,0,'f0'},
{49,27,7,1,'01'},
{50,27,0,1,'0000'},
{52,27,1,3,'c0c0'},
{54,27,9,3,'e8'},
{55,27,3,1,'07'},
{56,27,9,2,'78'},
{57,27,1,3,'c0c0'},
{59,27,9,2,'97'},
{60,27,3,1,'38'},
{61,27,1,3,'c0c0'},
{63,27,2,3,'c0'},
{64,27,2,1,'28'},
{65,27,9,3,'c5'},
{66,27,1,3,'c0'},
{67,27,9,3,'e8'},
{68,27,2,1,'07'},
{69,27,9,3,'ea'},
{70,27,1,3,'c0c0'},
{72,27,9,2,'97'},
{73,27,3,1,'38'},
{74,27,1,3,'c0c0'},
{76,27,9,3,'d5'},
{77,27,2,1,'38'},
{78,27,9,3,'c5'},
{79,27,1,3,'c0'},
{80,27,9,3,'e8'},
{81,27,2,1,'07'},
{82,27,9,3,'ea'},
{83,27,1,3,'c0c0'},
{85,27,3,1,'07'},
{86,27,9,2,'7a'},
{87,27,1,3,'c0c0'},
{89,27,9,3,'d5'},
{90,27,2,1,'38'},
{91,27,9,3,'c5'},
{92,27,1,3,'c0'},
{93,27,9,3,'e8'},
{94,27,2,1,'05'},
{95,27,1,3,'c0c0c0'},
{98,27,3,1,'07'},
{99,27,9,2,'7a'},
{100,27,2,3,'c0'},
{101,27,1,3,'c0'},
{102,27,9,2,'87'},
{103,27,3,1,'38'},
{104,27,9,3,'c5'},
{105,27,2,3,'c0'},
{106,27,9,3,'c8'},
{107,27,2,1,'05'},
{108,27,0,1,'0000'},
{110,27,2,1,'08'},
{111,27,1,0,'e6'},
{47,28,1,0,'fc'},
{48,28,0,1,'0000'},
{50,28,1,3,'090909'},
{53,28,3,1,'46b0'},
{55,28,1,3,'090989'},
{58,28,2,1,'46'},
{59,28,1,3,'8f090979'},
{63,28,2,1,'b0'},
{64,28,1,3,'4909090909090909090909090909090909090909090909090909'},
{90,28,3,1,'46b0'},
{92,28,1,3,'090989'},
{95,28,2,1,'46'},
{96,28,1,3,'8f090979'},
{100,28,2,1,'b0'},
{101,28,1,3,'490909'},
{104,28,3,1,'46b0'},
{106,28,1,3,'090909'},
{109,28,2,1,'44'},
{110,28,0,1,'0000'},
{112,28,1,0,'e7'},
{113,28,10,0,'40'},
{46,29,1,0,'fe'},
{47,29,2,1,'c0c0c0'},
{50,29,7,1,'c9c9c9'},
{53,29,2,1,'c1c8'},
{55,29,7,1,'c9c9'},
{57,29,2,1,'c9c1c9'},
{60,29,7,1,'c9c9'},
{62,29,2,1,'c9c8c9'},
{65,29,7,1,'c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9c9'},
{90,29,2,1,'c1c8'},
{92,29,7,1,'c9c9'},
{94,29,2,1,'c9c1c9'},
{97,29,7,1,'c9c9'},
{99,29,2,1,'c9c8c9'},
{102,29,7,1,'c9c9'},
{104,29,2,1,'c1c8'},
{106,29,7,1,'c9c9'},
{108,29,2,1,'c9c0c0c0c0'},
{113,29,2,0,'f7'},
{114,29,8,0,'40'},
{46,30,2,0,'3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f'},
{114,30,8,0,'03'},
}
local MINI={
{1,0,3,1,'b0'},
{2,0,1,4,'1b1b1b1b1b1b1b1b'},
{10,0,3,1,'46'},
{1,1,3,1,'b8'},
{2,1,0,4,'00'},
{3,1,5,4,'b8'},
{4,1,4,5,'a0'},
{5,1,5,4,'a6e01e'},
{8,1,0,5,'00'},
{9,1,0,4,'00'},
{10,1,1,3,'b8'},
{1,2,3,1,'b8'},
{2,2,0,4,'00'},
{3,2,5,4,'3807'},
{5,2,0,4,'000000'},
{8,2,4,5,'c0'},
{9,2,0,4,'00'},
{10,2,1,3,'b8'},
{1,3,1,0,'3f'},
{2,3,4,0,'3f3fbf'},
{5,3,3,4,'f6f6'},
{7,3,4,0,'7f3f3f'},
{10,3,1,0,'3f'},
{0,4,1,0,'3f3f3f3f3f3f3f3f3f3f3f3f'},
{0,5,0,1,'00'},
{1,5,3,1,'22222222222222222222'},
{11,5,0,1,'00'},
}
return {PAL=PAL, LOGO=LOGO, MINI=MINI}
--@@FIN
--@@FICHIER /usr/lib/misterart_veille.lua
-- Misterart OS : créé par LeMisterart et IA Claude
local component = require("component")
-- Écran de veille de Misterart OS (5 animations) et mélodie de bienvenue
local computer = require("computer")
local event = require("event")
local unicode = require("unicode")
local L = require("misterart_lib")
local V = {}
V.NOMS = {"A Ordinateur", "B Étoiles", "C Code vert", "D Horloge", "E Grand logo", "X Écran éteint"}

local CAR = "01MISTERART{}[]<>=+*#"
local function lettre(n) return CAR:sub(n % #CAR + 1, n % #CAR + 1) end

local function braille(d, liste, ox, oy)
  for _,r in ipairs(liste) do
    local fg, bg = d.PAL[r[3]], d.PAL[r[4]]
    local x = ox + r[1]
    for m in r[5]:gmatch("%x%x") do
      local n = tonumber(m, 16)
      L.cell(x, oy + r[2], n == 0 and " " or unicode.char(0x2800 + n), fg, bg)
      x = x + 1
    end
  end
end
local function noir() L.fill(0, 0, 160, 50, 0x000000) end

---------------------------------------------------------------- les animations
local ANIM = {}

ANIM.A = function(d)                      -- l'ordinateur qui rebondit
  local x, y, dx, dy = math.random(0, 112), math.random(0, 30), 1, 1
  return 0.15, function()
    noir()
    braille(d, d.MOYEN, x, y)
    if x + dx < 0 or x + dx > 112 then dx = -dx end
    if y + dy < 0 or y + dy > 30 then dy = -dy end
    x, y = x + dx, y + dy
  end
end

ANIM.B = function()                       -- le voyage dans les étoiles
  local etoiles = {}
  for i=1,70 do etoiles[i] = {x=math.random()*2-1, y=math.random()*2-1, z=math.random()} end
  return 0.1, function()
    noir()
    for _,e in ipairs(etoiles) do
      e.z = e.z + 0.02
      local px, py = math.floor(80 + e.x*e.z*e.z*110), math.floor(50 + e.y*e.z*e.z*70)
      if e.z > 1 or px < 0 or px > 158 or py < 0 or py > 98 then
        e.x, e.y, e.z = math.random()*2-1, math.random()*2-1, math.random()*0.3
      else
        local c = e.z < 0.4 and 0x4B4B87 or e.z < 0.7 and 0x9999FF or 0xFFFFFF
        local r = e.z > 0.8 and 2 or 1
        L.rect(px, py, r, r, c)
      end
    end
  end
end

-- pluie de caractères : "place(x, y)" dit si la case peut recevoir la pluie
local function pluie(colonnes, haut, bas, fond, place)
  local cycle = bas - haut + 11
  local gouttes = {}
  for _,x in ipairs(colonnes) do
    local o = math.random(0, cycle-1)
    gouttes[#gouttes+1] = {x=x, p=o, l=math.random(5, 9)}
    gouttes[#gouttes+1] = {x=x, p=(o + cycle//2 + math.random(0, 2)) % cycle, l=math.random(5, 9)}
  end
  local teintes = {0xCCFFC0, 0x66FF40, 0x66DB00, 0x33B600, 0x33B600, 0x009200, 0x009200, 0x006D00, 0x006D00}
  return function()
    for _,g in ipairs(gouttes) do
      local tete = haut + g.p
      local efface = tete - g.l
      if efface >= haut and efface <= bas and place(g.x, efface) then L.cell(g.x, efface, " ", 0xFFFFFF, fond) end
      for i=0,g.l-1 do
        local y = tete - i
        if y >= haut and y <= bas and place(g.x, y) then L.cell(g.x, y, lettre(g.x*7 + y*3), teintes[i+1], fond) end
      end
      g.p = (g.p + 1) % cycle
    end
  end
end

ANIM.C = function()                       -- la pluie de code vert, plein écran
  noir()
  local cols = {}
  for x=2,158,5 do cols[#cols+1] = x end
  local tombe = pluie(cols, 0, 49, 0x000000, function() return true end)
  return 0.15, function() noir() tombe() end
end

ANIM.D = function(_, infos)               -- l'horloge qui se déplace
  local CHIFFRES = {["0"]="111101101101111", ["1"]="010110010010111", ["2"]="111001111100111",
    ["3"]="111001111001111", ["4"]="101101111001001", ["5"]="111100111001111", ["6"]="111100111101111",
    ["7"]="111001001001001", ["8"]="111101111101111", ["9"]="111101111001111", [":"]="000010000010000",
    ["-"]="000000111000000"}
  local ox, oy, avant = 10, 8, computer.uptime()
  return 0.5, function()
    if computer.uptime() - avant > 10 then
      avant = computer.uptime()
      ox, oy = math.random(1, 86), math.random(1, 28)
    end
    local i = infos()
    noir()
    local x = ox
    for c in i.grand:gmatch(".") do
      local m = CHIFFRES[c] or CHIFFRES["-"]
      for k=0,14 do
        if m:sub(k+1, k+1) == "1" then L.rect(x + (k%3)*4, oy*2 + (k//3)*5, 4, 5, 0x66FF40) end
      end
      x = x + 14
    end
    local y = oy + 14
    L.text(ox, y, i.ligne, 0xC3C3C3, 0x000000)
    if i.pct then
      L.text(ox, y+3, "Batterie", 0xC3C3C3, 0x000000)
      L.fill(ox+10, y+3, 25, 1, 0x333340)
      L.fill(ox+10, y+3, math.floor(i.pct/4 + 0.5), 1, i.pct <= 15 and 0xFF2400 or i.pct <= 40 and 0xFF9200 or 0x66FF40)
      L.text(ox+37, y+3, i.pct.." %", 0x66FF40, 0x000000)
    end
  end
end

ANIM.E = function(d)                      -- le grand logo, la pluie dans son écran
  noir()
  braille(d, d.GRAND, 0, 0)
  local lettreM, dedans, cols = {}, {}, {}
  for _,n in ipairs(d.LETTRE) do lettreM[n] = true end
  local x0, x1, y0, y1 = 159, 0, 49, 0
  for _,s in ipairs(d.ECRAN) do
    local y = s[1]
    y0, y1 = math.min(y0, y), math.max(y1, y)
    x0, x1 = math.min(x0, s[2]), math.max(x1, s[3])
    for x=s[2],s[3] do
      local n = y*160 + x
      if not lettreM[n] then dedans[n] = true  L.cell(x, y, " ", 0xFFFFFF, 0x002800) end
    end
  end
  for x=x0,x1,2 do cols[#cols+1] = x end
  local tombe = pluie(cols, y0, y1, 0x002800, function(x, y) return dedans[y*160 + x] end)
  return 0.15, tombe
end

-- affiche l'animation choisie jusqu'à un clic ou une touche
function V.jouer(nom, infos)
  local d = require("misterart_veille_dessins")
  L.clear()
  local delai, image
  if nom == "X" then                                  -- « Écran éteint »
    L.flush()
    pcall(component.invoke, component.gpu.getScreen(), "turnOff")
    delai, image = 1, function() end
  else
    delai, image = (ANIM[nom] or ANIM.E)(d, infos)
  end
  while true do
    image()
    L.flush()
    local e = L.pull(delai)
    -- « motion » : un détecteur de mouvement posé près de l'ordinateur réveille l'écran
    if e[1] == "touch" or e[1] == "key_down" or (e[1] == "motion" and V.mouvement ~= false) or e[1] == "interrupted" then break end
  end
  if nom == "X" then pcall(component.invoke, component.gpu.getScreen(), "turnOn") end
  L.invalidate()
  package.loaded["misterart_veille_dessins"] = nil   -- rend la mémoire aux applications
end

-- mélodie de bienvenue « Station militaire »
function V.melodie()
  for _,n in ipairs({{440, 0.09}, {440, 0.09}, {659, 0.4}}) do
    local debut = computer.uptime()
    pcall(computer.beep, n[1], n[2])
    event.pull(math.max(0.05, n[2] + 0.06 - (computer.uptime() - debut)), "misterart_attente")
  end
end
return V
--@@FIN
--@@FICHIER /usr/lib/misterart_veille_dessins.lua
-- Misterart OS : créé par LeMisterart et IA Claude
local PAL={[0]=0x000000,0xF0DBBF,0xB4A082,0x696455,0x002800,0x66FF40,0x009240,0x969696,0x2D2D2D,0x4B4B4B,0x1E1E1E,0xFFFFFF,0x33B600}
local GRAND={
{40,0,2,0,'e0'},
{41,0,1,0,'fe'},
{42,0,3,1,'09'},
{43,0,0,1,'00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{116,0,2,1,'08'},
{117,0,3,1,'09'},
{118,0,1,0,'e6'},
{119,0,2,0,'40'},
{39,1,1,0,'fe'},
{40,1,0,1,'00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{119,1,3,1,'08'},
{120,1,10,0,'46'},
{38,2,9,0,'b8'},
{39,2,0,1,'0000000000000000000000'},
{50,2,2,1,'80c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0'},
{109,2,0,1,'0000000000000000000000'},
{120,2,9,1,'b8'},
{38,3,9,0,'b8'},
{39,3,0,1,'0000000000000000'},
{47,3,3,1,'80'},
{48,3,1,3,'1b'},
{49,3,2,3,'01'},
{50,3,0,3,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{110,3,2,3,'19'},
{111,3,3,1,'c4'},
{112,3,0,1,'0000000000000000'},
{120,3,9,1,'b8'},
{38,4,9,0,'b8'},
{39,4,0,1,'00000000000000'},
{46,4,3,1,'b0'},
{47,4,7,3,'01'},
{48,4,0,3,'000000'},
{51,4,9,3,'c0'},
{52,4,4,3,'e4'},
{53,4,3,4,'0b09'},
{55,4,9,4,'0909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909'},
{105,4,3,4,'091b'},
{107,4,4,3,'c4'},
{108,4,9,3,'40'},
{109,4,0,3,'000000'},
{112,4,7,3,'19'},
{113,4,0,1,'00000000000000'},
{120,4,9,1,'b8'},
{38,5,9,0,'b8'},
{39,5,0,1,'00000000000000'},
{46,5,3,2,'b8'},
{47,5,0,3,'0000'},
{49,5,8,3,'80'},
{50,5,9,4,'0b'},
{51,5,0,4,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{108,5,9,4,'08'},
{109,5,4,3,'c6'},
{110,5,0,3,'000000'},
{113,5,1,2,'b8'},
{114,5,0,1,'000000000000'},
{120,5,9,1,'b8'},
{38,6,9,0,'b8'},
{39,6,0,1,'00000000000000'},
{46,6,3,2,'b8'},
{47,6,0,3,'0000'},
{49,6,3,4,'03'},
{50,6,0,4,'0000000000000000000000000000000000'},
{67,6,12,4,'c0'},
{68,6,5,4,'e4c4'},
{70,6,6,4,'40'},
{71,6,0,4,'000000000000000000000000000000000000'},
{89,6,8,4,'e0'},
{90,6,5,4,'e4c4'},
{92,6,0,4,'000000000000000000000000000000000000'},
{110,6,4,3,'46'},
{111,6,0,3,'0000'},
{113,6,1,2,'b8'},
{114,6,0,1,'000000000000'},
{120,6,9,1,'b8'},
{38,7,9,0,'b8'},
{39,7,0,1,'00000000000000'},
{46,7,3,2,'b8'},
{47,7,0,3,'00'},
{48,7,9,3,'b8'},
{49,7,0,4,'0000000000000000000000000000000000'},
{66,7,5,4,'b0'},
{67,7,0,5,'000000'},
{70,7,6,5,'08'},
{71,7,5,4,'e6'},
{72,7,6,4,'40'},
{73,7,0,4,'0000000000000000000000000000'},
{87,7,5,4,'e0'},
{88,7,4,5,'01'},
{89,7,0,5,'000000'},
{92,7,5,12,'5e'},
{93,7,0,4,'0000000000000000000000000000000000'},
{110,7,9,4,'b8'},
{111,7,0,3,'0000'},
{113,7,1,2,'b8'},
{114,7,0,1,'000000000000'},
{120,7,9,1,'b8'},
{38,8,9,0,'b8'},
{39,8,0,1,'00000000000000'},
{46,8,3,2,'b8'},
{47,8,0,3,'00'},
{48,8,9,3,'b8'},
{49,8,0,4,'0000000000000000000000000000000000'},
{66,8,5,4,'b8'},
{67,8,0,5,'0000000000'},
{72,8,6,5,'08'},
{73,8,5,4,'e6'},
{74,8,6,4,'40'},
{75,8,0,4,'00000000000000000000'},
{85,8,5,4,'e0'},
{86,8,4,5,'01'},
{87,8,0,5,'0000000000'},
{92,8,12,5,'b8'},
{93,8,0,4,'0000000000000000000000000000000000'},
{110,8,9,4,'b8'},
{111,8,0,3,'0000'},
{113,8,1,2,'b8'},
{114,8,0,1,'000000000000'},
{120,8,9,1,'b8'},
{38,9,9,0,'b8'},
{39,9,0,1,'00000000000000'},
{46,9,3,2,'b8'},
{47,9,0,3,'00'},
{48,9,9,3,'b8'},
{49,9,0,4,'0000000000000000000000000000000000'},
{66,9,5,4,'b8'},
{67,9,0,5,'00000000000000'},
{74,9,12,5,'08'},
{75,9,5,0,'ef'},
{76,9,5,4,'40'},
{77,9,0,4,'000000000000'},
{83,9,5,4,'e0'},
{84,9,4,5,'01'},
{85,9,0,5,'00000000000000'},
{92,9,12,5,'b8'},
{93,9,0,4,'0000000000000000000000000000000000'},
{110,9,9,4,'b8'},
{111,9,0,3,'0000'},
{113,9,1,2,'b8'},
{114,9,0,1,'000000000000'},
{120,9,9,1,'b8'},
{38,10,9,0,'b8'},
{39,10,0,1,'00000000000000'},
{46,10,3,2,'b8'},
{47,10,0,3,'00'},
{48,10,9,3,'b8'},
{49,10,0,4,'0000000000000000000000000000000000'},
{66,10,5,4,'b8'},
{67,10,0,5,'000000'},
{70,10,6,5,'b8'},
{71,10,4,0,'fb'},
{72,10,4,5,'c0'},
{73,10,0,5,'00000000'},
{77,10,4,5,'19'},
{78,10,5,4,'40'},
{79,10,0,4,'0000'},
{81,10,5,4,'e0'},
{82,10,4,5,'01'},
{83,10,0,5,'000000'},
{86,10,6,5,'80'},
{87,10,4,5,'f4'},
{88,10,5,0,'fd'},
{89,10,0,5,'000000'},
{92,10,12,5,'b8'},
{93,10,0,4,'0000000000000000000000000000000000'},
{110,10,9,4,'b8'},
{111,10,0,3,'0000'},
{113,10,1,2,'b8'},
{114,10,0,1,'000000000000'},
{120,10,9,1,'b8'},
{38,11,9,0,'b8'},
{39,11,0,1,'00000000000000'},
{46,11,3,2,'b8'},
{47,11,0,3,'00'},
{48,11,9,3,'b8'},
{49,11,0,4,'0000000000000000000000000000000000'},
{66,11,5,4,'b8'},
{67,11,0,5,'000000'},
{70,11,6,5,'b8'},
{71,11,0,4,'00'},
{72,11,4,0,'f7'},
{73,11,6,4,'19'},
{74,11,12,5,'c4'},
{75,11,0,5,'00000000'},
{79,11,4,5,'1901'},
{81,11,0,5,'000000'},
{84,11,6,5,'80'},
{85,11,4,5,'f4'},
{86,11,6,4,'01'},
{87,11,0,4,'00'},
{88,11,5,4,'b8'},
{89,11,0,5,'000000'},
{92,11,12,5,'b8'},
{93,11,0,4,'0000000000000000000000000000000000'},
{110,11,9,4,'b8'},
{111,11,0,3,'0000'},
{113,11,1,2,'b8'},
{114,11,0,1,'000000000000'},
{120,11,9,1,'b8'},
{38,12,9,0,'b8'},
{39,12,0,1,'00000000000000'},
{46,12,3,2,'b8'},
{47,12,0,3,'00'},
{48,12,9,3,'b8'},
{49,12,0,4,'0000000000000000000000000000000000'},
{66,12,5,4,'b8'},
{67,12,0,5,'000000'},
{70,12,6,5,'b8'},
{71,12,0,4,'00000000'},
{75,12,6,4,'19'},
{76,12,6,5,'c4'},
{77,12,0,5,'0000000000'},
{82,12,6,5,'80'},
{83,12,4,5,'f4'},
{84,12,6,4,'01'},
{85,12,0,4,'000000'},
{88,12,5,4,'b8'},
{89,12,0,5,'000000'},
{92,12,12,5,'b8'},
{93,12,0,4,'0000000000000000000000000000000000'},
{110,12,9,4,'b8'},
{111,12,0,3,'0000'},
{113,12,1,2,'b8'},
{114,12,0,1,'000000000000'},
{120,12,9,1,'b8'},
{38,13,9,0,'b8'},
{39,13,0,1,'00000000000000'},
{46,13,3,2,'b8'},
{47,13,0,3,'00'},
{48,13,9,3,'b8'},
{49,13,0,4,'0000000000000000000000000000000000'},
{66,13,5,4,'b8'},
{67,13,0,5,'000000'},
{70,13,6,5,'b8'},
{71,13,0,4,'000000000000'},
{77,13,6,4,'19'},
{78,13,4,5,'c4'},
{79,13,12,5,'c0c0'},
{81,13,4,5,'f4'},
{82,13,6,4,'01'},
{83,13,0,4,'0000000000'},
{88,13,5,4,'b8'},
{89,13,0,5,'000000'},
{92,13,12,5,'b8'},
{93,13,0,4,'0000000000000000000000000000000000'},
{110,13,9,4,'b8'},
{111,13,0,3,'0000'},
{113,13,1,2,'b8'},
{114,13,0,1,'000000000000'},
{120,13,9,1,'b8'},
{38,14,9,0,'b8'},
{39,14,0,1,'00000000000000'},
{46,14,3,2,'b8'},
{47,14,0,3,'00'},
{48,14,9,3,'b8'},
{49,14,0,4,'0000000000000000000000000000000000'},
{66,14,5,4,'b8'},
{67,14,0,5,'000000'},
{70,14,6,5,'b8'},
{71,14,0,4,'0000000000000000000000000000000000'},
{88,14,5,4,'b8'},
{89,14,0,5,'000000'},
{92,14,12,5,'b8'},
{93,14,0,4,'0000000000000000000000000000000000'},
{110,14,9,4,'b8'},
{111,14,0,3,'0000'},
{113,14,1,2,'b8'},
{114,14,0,1,'000000000000'},
{120,14,9,1,'b8'},
{38,15,9,0,'b8'},
{39,15,0,1,'00000000000000'},
{46,15,3,2,'b8'},
{47,15,0,3,'00'},
{48,15,9,3,'b8'},
{49,15,0,4,'0000000000000000000000000000000000'},
{66,15,5,4,'b8'},
{67,15,0,5,'000000'},
{70,15,6,5,'b8'},
{71,15,0,4,'0000000000000000000000000000000000'},
{88,15,5,4,'b8'},
{89,15,0,5,'000000'},
{92,15,12,5,'b8'},
{93,15,0,4,'0000000000000000000000000000000000'},
{110,15,9,4,'b8'},
{111,15,0,3,'0000'},
{113,15,1,2,'b8'},
{114,15,0,1,'000000000000'},
{120,15,9,1,'b8'},
{38,16,9,0,'b8'},
{39,16,0,1,'00000000000000'},
{46,16,3,2,'b8'},
{47,16,0,3,'00'},
{48,16,9,3,'b8'},
{49,16,0,4,'0000000000000000000000000000000000'},
{66,16,5,4,'b8'},
{67,16,0,5,'000000'},
{70,16,6,5,'b8'},
{71,16,0,4,'0000000000000000000000000000000000'},
{88,16,5,4,'b8'},
{89,16,0,5,'000000'},
{92,16,12,5,'b8'},
{93,16,0,4,'0000000000000000000000000000000000'},
{110,16,9,4,'b8'},
{111,16,0,3,'0000'},
{113,16,1,2,'b8'},
{114,16,0,1,'000000000000'},
{120,16,9,1,'b8'},
{38,17,9,0,'b8'},
{39,17,0,1,'00000000000000'},
{46,17,3,2,'b8'},
{47,17,0,3,'00'},
{48,17,9,3,'b8'},
{49,17,0,4,'0000000000000000000000000000000000'},
{66,17,5,4,'b8'},
{67,17,0,5,'000000'},
{70,17,12,5,'88'},
{71,17,0,4,'0000000000000000000000000000000000'},
{88,17,5,4,'b8'},
{89,17,0,5,'000000'},
{92,17,12,5,'b8'},
{93,17,0,4,'0000000000000000000000000000000000'},
{110,17,9,4,'b8'},
{111,17,0,3,'0000'},
{113,17,1,2,'b8'},
{114,17,0,1,'000000000000'},
{120,17,9,1,'b8'},
{38,18,9,0,'b8'},
{39,18,0,1,'00000000000000'},
{46,18,3,2,'b8'},
{47,18,0,3,'00'},
{48,18,9,3,'b8'},
{49,18,0,4,'000000000000000000000000000000000000'},
{67,18,5,4,'19'},
{68,18,4,5,'e4e4'},
{70,18,5,4,'01'},
{71,18,0,4,'0000000000000000000000000000000000'},
{88,18,12,4,'08'},
{89,18,5,4,'1b'},
{90,18,4,5,'e4f4'},
{92,18,12,4,'01'},
{93,18,0,4,'0000000000000000000000000000000000'},
{110,18,9,4,'b8'},
{111,18,0,3,'0000'},
{113,18,1,2,'b8'},
{114,18,0,1,'000000000000'},
{120,18,9,1,'b8'},
{38,19,9,0,'b8'},
{39,19,0,1,'00000000000000'},
{46,19,3,2,'b8'},
{47,19,0,3,'00'},
{48,19,9,3,'b8'},
{49,19,0,4,'00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{110,19,9,4,'b8'},
{111,19,0,3,'0000'},
{113,19,1,2,'b8'},
{114,19,0,1,'000000000000'},
{120,19,9,1,'b8'},
{38,20,9,0,'b8'},
{39,20,0,1,'00000000000000'},
{46,20,3,2,'b8'},
{47,20,0,3,'00'},
{48,20,9,3,'b8'},
{49,20,0,4,'00000000000000'},
{56,20,4,5,'0b'},
{57,20,6,5,'09'},
{58,20,4,5,'09090909090909090909'},
{68,20,6,5,'09'},
{69,20,12,4,'44'},
{70,20,0,4,'00000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{110,20,9,4,'b8'},
{111,20,0,3,'0000'},
{113,20,1,2,'b8'},
{114,20,0,1,'000000000000'},
{120,20,9,1,'b8'},
{38,21,9,0,'b8'},
{39,21,0,1,'00000000000000'},
{46,21,3,2,'b8'},
{47,21,0,3,'0000'},
{49,21,10,4,'46'},
{50,21,0,4,'000000000000'},
{56,21,5,4,'19'},
{57,21,4,5,'e4e4e4e4e4e4e4e4e4e4e4'},
{68,21,5,4,'1b'},
{69,21,12,4,'01'},
{70,21,0,4,'00000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{110,21,4,3,'07'},
{111,21,0,3,'0000'},
{113,21,1,2,'b8'},
{114,21,0,1,'000000000000'},
{120,21,9,1,'b8'},
{38,22,9,0,'b8'},
{39,22,0,1,'00000000000000'},
{46,22,3,2,'b8'},
{47,22,0,3,'0000'},
{49,22,8,3,'08'},
{50,22,3,4,'c6'},
{51,22,0,4,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{108,22,3,4,'80'},
{109,22,4,3,'0b'},
{110,22,0,3,'000000'},
{113,22,1,2,'b8'},
{114,22,0,1,'000000000000'},
{120,22,9,1,'b8'},
{38,23,9,0,'b8'},
{39,23,0,1,'00000000000000'},
{46,23,3,1,'38'},
{47,23,7,3,'40'},
{48,23,0,3,'000000'},
{51,23,10,3,'08'},
{52,23,4,3,'1b'},
{53,23,3,4,'e4c0'},
{55,23,9,4,'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0'},
{105,23,3,4,'e0e4'},
{107,23,4,3,'0b'},
{108,23,0,3,'00000000'},
{112,23,7,3,'f0'},
{113,23,0,1,'00000000000000'},
{120,23,9,1,'b8'},
{38,24,9,0,'b8'},
{39,24,0,1,'0000000000000000'},
{47,24,3,1,'08'},
{48,24,1,3,'e4c0'},
{50,24,0,3,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{109,24,7,3,'80'},
{110,24,1,3,'e0'},
{111,24,3,1,'0b'},
{112,24,0,1,'0000000000000000'},
{120,24,9,1,'b8'},
{38,25,9,0,'b8'},
{39,25,0,1,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{120,25,9,1,'b8'},
{38,26,9,0,'b8'},
{39,26,0,1,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{120,26,9,1,'b8'},
{38,27,8,0,'08'},
{39,27,7,1,'44'},
{40,27,0,1,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{120,27,1,0,'4f'},
{39,28,9,0,'08'},
{40,28,1,0,'3b'},
{41,28,8,1,'c0'},
{42,28,0,1,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{117,28,2,1,'80'},
{118,28,1,0,'7f0b'},
{42,29,9,0,'09'},
{43,29,2,0,'090909090909090909090909090909090909090909090909'},
{67,29,3,2,'46'},
{68,29,0,2,'000000000000000000000000000000000000000000000000'},
{92,29,3,0,'4f'},
{93,29,2,0,'090909090909090909090909090909090909090909090909'},
{117,29,9,0,'01'},
{27,30,9,0,'80'},
{28,30,2,0,'c0'},
{29,30,1,0,'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0'},
{67,30,2,3,'f8'},
{68,30,1,2,'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0'},
{92,30,3,0,'c7'},
{93,30,1,0,'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0'},
{131,30,2,0,'c0'},
{26,31,1,0,'f4'},
{27,31,7,1,'01'},
{28,31,0,1,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{132,31,1,0,'f7'},
{133,31,10,0,'44'},
{26,32,1,9,'b8'},
{27,32,0,1,'000000000000'},
{33,32,2,1,'c040'},
{35,32,0,1,'000000'},
{38,32,2,1,'c040'},
{40,32,0,1,'000000'},
{43,32,2,1,'c040'},
{45,32,0,1,'000000'},
{48,32,2,1,'c040'},
{50,32,0,1,'000000'},
{53,32,2,1,'c040'},
{55,32,0,1,'000000'},
{58,32,2,1,'c040'},
{60,32,0,1,'00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{133,32,9,0,'47'},
{26,33,1,9,'b8'},
{27,33,0,1,'000000000000'},
{33,33,0,2,'0000'},
{35,33,0,1,'000000'},
{38,33,0,2,'0000'},
{40,33,0,1,'000000'},
{43,33,0,2,'0000'},
{45,33,0,1,'000000'},
{48,33,0,2,'0000'},
{50,33,0,1,'000000'},
{53,33,0,2,'0000'},
{55,33,0,1,'000000'},
{58,33,0,2,'0000'},
{60,33,0,1,'00000000000000000000000000'},
{73,33,5,1,'e0e4e440'},
{77,33,0,1,'000000000000000000000000'},
{89,33,3,1,'b0'},
{90,33,1,8,'5d1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1bab'},
{123,33,2,1,'46'},
{124,33,0,1,'000000000000000000'},
{133,33,9,0,'47'},
{26,34,1,9,'b8'},
{27,34,0,1,'000000000000'},
{33,34,0,2,'0000'},
{35,34,0,1,'000000'},
{38,34,0,2,'0000'},
{40,34,0,1,'000000'},
{43,34,0,2,'0000'},
{45,34,0,1,'000000'},
{48,34,0,2,'0000'},
{50,34,0,1,'000000'},
{53,34,0,2,'0000'},
{55,34,0,1,'000000'},
{58,34,0,2,'0000'},
{60,34,0,1,'000000000000000000000000'},
{72,34,5,1,'b8'},
{73,34,0,5,'000000'},
{76,34,2,5,'08'},
{77,34,0,1,'000000000000000000000000'},
{89,34,3,1,'38'},
{90,34,10,8,'f6f6f6f6f6f6f6f6f6f6f6f6f6'},
{103,34,3,8,'e4e4e4e4e4e4e4'},
{110,34,10,8,'f6f6f6f6f6f6f6f6f6f6f6f6'},
{122,34,7,10,'e5'},
{123,34,2,1,'03'},
{124,34,0,1,'000000000000000000'},
{133,34,9,0,'47'},
{26,35,1,9,'b8'},
{27,35,0,1,'000000000000'},
{33,35,0,2,'0000'},
{35,35,0,1,'000000'},
{38,35,0,2,'0000'},
{40,35,0,1,'000000'},
{43,35,0,2,'0000'},
{45,35,0,1,'000000'},
{48,35,0,2,'0000'},
{50,35,0,1,'000000'},
{53,35,0,2,'0000'},
{55,35,0,1,'000000'},
{58,35,0,2,'0000'},
{60,35,0,1,'00000000000000000000000000'},
{73,35,5,1,'19'},
{74,35,1,5,'c0e0'},
{76,35,5,1,'01'},
{77,35,0,1,'0000000000000000000000000000000000000000000000000000'},
{103,35,3,1,'1b'},
{104,35,1,3,'e4e4e4e4'},
{108,35,3,1,'1b'},
{109,35,9,1,'1b'},
{110,35,0,1,'0000000000000000000000000000000000000000000000'},
{133,35,9,0,'47'},
{26,36,1,9,'b8'},
{27,36,0,1,'000000000000'},
{33,36,2,1,'0909'},
{35,36,0,1,'000000'},
{38,36,2,1,'0909'},
{40,36,0,1,'000000'},
{43,36,2,1,'0909'},
{45,36,0,1,'000000'},
{48,36,2,1,'0909'},
{50,36,0,1,'000000'},
{53,36,2,1,'0909'},
{55,36,0,1,'000000'},
{58,36,2,1,'0909'},
{60,36,0,1,'00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{133,36,9,0,'47'},
{26,37,1,9,'fc'},
{27,37,2,1,'e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4'},
{133,37,9,0,'47'},
{26,38,2,8,'b8'},
{27,38,0,2,'00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{133,38,8,0,'47'},
{26,39,8,0,'09'},
{27,39,3,0,'09090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909090909'},
{133,39,8,0,'01'},
{32,40,10,0,'f0'},
{33,40,1,0,'f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6'},
{127,40,8,0,'40'},
{31,41,1,0,'f0'},
{32,41,2,1,'01'},
{33,41,0,1,'000000'},
{36,41,7,1,'e0e4e4e4e444'},
{42,41,0,1,'00'},
{43,41,7,1,'e4e4e4e4e4'},
{48,41,2,1,'44a0'},
{50,41,7,1,'e4e4e4e4e4'},
{55,41,0,1,'00'},
{56,41,7,1,'e0e4e4e4e444'},
{62,41,0,1,'00'},
{63,41,7,1,'e4e4e4e4e4'},
{68,41,2,1,'44a0'},
{70,41,7,1,'e4e4e4e4e4'},
{75,41,0,1,'00'},
{76,41,2,1,'e4'},
{77,41,7,1,'e4e4e4e444'},
{82,41,0,1,'00'},
{83,41,7,1,'e4e4e4e4e4'},
{88,41,2,1,'40a0'},
{90,41,7,1,'e4e4e4e4e4'},
{95,41,0,1,'00'},
{96,41,2,1,'e4'},
{97,41,7,1,'e4e4e4e444'},
{102,41,0,1,'00'},
{103,41,7,1,'e4e4e4e4e4'},
{108,41,2,1,'40a0'},
{110,41,7,1,'e4e4e4e4e4'},
{115,41,0,1,'00'},
{116,41,2,1,'e4'},
{117,41,7,1,'e4e4e4e444'},
{122,41,0,1,'0000000000'},
{127,41,1,0,'f7'},
{128,41,3,0,'40'},
{30,42,1,0,'fc'},
{31,42,0,1,'0000000000'},
{36,42,3,2,'b8'},
{37,42,0,3,'00000000'},
{41,42,1,3,'b8'},
{42,42,0,1,'00'},
{43,42,0,3,'00000000'},
{47,42,9,3,'80'},
{48,42,1,2,'b8'},
{49,42,7,1,'b8'},
{50,42,9,3,'40'},
{51,42,0,3,'000000'},
{54,42,7,3,'78'},
{55,42,0,1,'00'},
{56,42,3,2,'b8'},
{57,42,0,3,'00000000'},
{61,42,1,3,'b8'},
{62,42,0,1,'00'},
{63,42,0,3,'00000000'},
{67,42,9,3,'80'},
{68,42,1,2,'b8'},
{69,42,7,1,'b8'},
{70,42,9,3,'40'},
{71,42,0,3,'000000'},
{74,42,7,3,'78'},
{75,42,0,1,'00'},
{76,42,3,2,'b8'},
{77,42,0,3,'00000000'},
{81,42,1,3,'b8'},
{82,42,0,1,'00'},
{83,42,0,3,'00000000'},
{87,42,9,3,'80'},
{88,42,1,2,'b8'},
{89,42,7,1,'b8'},
{90,42,9,3,'40'},
{91,42,0,3,'000000'},
{94,42,3,7,'47'},
{95,42,0,1,'00'},
{96,42,3,2,'b8'},
{97,42,0,3,'00000000'},
{101,42,1,3,'b8'},
{102,42,0,1,'00'},
{103,42,0,3,'00000000'},
{107,42,9,3,'80'},
{108,42,1,2,'b8'},
{109,42,7,1,'b8'},
{110,42,9,3,'40'},
{111,42,0,3,'000000'},
{114,42,3,7,'47'},
{115,42,0,1,'00'},
{116,42,3,2,'b8'},
{117,42,0,3,'00000000'},
{121,42,1,3,'b8'},
{122,42,0,1,'000000000000'},
{128,42,8,1,'18'},
{129,42,3,0,'44'},
{28,43,9,0,'80'},
{29,43,1,0,'fe'},
{30,43,0,1,'000000'},
{33,43,2,1,'c0c0c0c8'},
{37,43,1,2,'36'},
{38,43,2,1,'4909'},
{40,43,1,2,'36'},
{41,43,2,1,'c1c0'},
{43,43,1,2,'3636'},
{45,43,2,1,'4909'},
{47,43,1,2,'36'},
{48,43,2,1,'c0c8'},
{50,43,1,2,'363636'},
{53,43,2,1,'0989c0c8'},
{57,43,1,2,'363636'},
{60,43,2,1,'0981c0'},
{63,43,1,2,'36363636'},
{67,43,2,1,'49'},
{68,43,0,1,'00'},
{69,43,2,1,'c8'},
{70,43,1,2,'36363636'},
{74,43,2,1,'49'},
{75,43,0,1,'00'},
{76,43,2,1,'c8'},
{77,43,1,2,'36363636'},
{81,43,2,1,'41'},
{82,43,0,1,'00'},
{83,43,1,2,'3636363636'},
{88,43,2,1,'c00889'},
{91,43,1,2,'36363636'},
{95,43,2,1,'c00889'},
{98,43,1,2,'363636'},
{101,43,2,1,'c1c00989'},
{105,43,1,2,'363636'},
{108,43,2,1,'c0c84909'},
{112,43,1,2,'363636'},
{115,43,2,1,'c0c84909'},
{119,43,1,2,'3636'},
{121,43,2,1,'c1c0c0c0'},
{125,43,0,1,'00000000'},
{129,43,7,1,'08'},
{130,43,10,0,'c6'},
{27,44,8,0,'a0'},
{28,44,10,1,'03'},
{29,44,0,1,'00000000'},
{33,44,0,3,'0000000000'},
{38,44,1,3,'b9'},
{39,44,0,1,'00'},
{40,44,9,3,'08'},
{41,44,0,3,'00000000'},
{45,44,3,2,'47'},
{46,44,0,1,'00'},
{47,44,3,7,'b8'},
{48,44,0,3,'0000000000'},
{53,44,0,1,'00'},
{54,44,3,1,'b8'},
{55,44,0,3,'0000000000'},
{60,44,0,1,'00'},
{61,44,3,1,'b8'},
{62,44,9,3,'01'},
{63,44,0,3,'000000'},
{66,44,9,3,'08'},
{67,44,7,1,'47'},
{68,44,2,1,'b8'},
{69,44,9,3,'01'},
{70,44,0,3,'000000'},
{73,44,9,3,'08'},
{74,44,1,3,'b8'},
{75,44,0,1,'00'},
{76,44,9,3,'01'},
{77,44,0,3,'00000000'},
{81,44,3,2,'47'},
{82,44,0,1,'00'},
{83,44,3,7,'b8'},
{84,44,0,3,'00000000'},
{88,44,3,7,'47'},
{89,44,0,1,'00'},
{90,44,3,2,'b8'},
{91,44,0,3,'00000000'},
{95,44,9,3,'08'},
{96,44,0,1,'00'},
{97,44,3,1,'b8'},
{98,44,9,3,'01'},
{99,44,0,3,'000000'},
{102,44,9,3,'08'},
{103,44,1,2,'b8'},
{104,44,7,1,'b8'},
{105,44,9,3,'01'},
{106,44,0,3,'000000'},
{109,44,9,3,'08'},
{110,44,1,3,'b8'},
{111,44,0,1,'00'},
{112,44,0,3,'0000000000'},
{117,44,1,3,'b8'},
{118,44,0,1,'00'},
{119,44,0,3,'0000000000'},
{124,44,3,7,'47'},
{125,44,0,1,'000000000000'},
{131,44,1,0,'e7'},
{26,45,7,0,'e0'},
{27,45,3,1,'01'},
{28,45,0,1,'0000000000'},
{33,45,3,1,'1b1b1b1b1b'},
{38,45,9,1,'0b'},
{39,45,0,1,'00'},
{40,45,3,1,'1b1b1b1b1b'},
{45,45,2,1,'1b'},
{46,45,0,1,'00'},
{47,45,7,1,'1b'},
{48,45,3,1,'1b1b1b1b1b'},
{53,45,0,1,'00'},
{54,45,3,1,'181b1b1b1b1b'},
{60,45,0,1,'00'},
{61,45,3,1,'181b1b1b1b'},
{66,45,7,1,'1b03'},
{68,45,2,1,'18'},
{69,45,7,1,'1b'},
{70,45,3,1,'1b1b1b'},
{73,45,7,1,'1b'},
{74,45,3,1,'03'},
{75,45,0,1,'00'},
{76,45,7,1,'1b'},
{77,45,3,1,'1b1b1b1b'},
{81,45,2,1,'1b'},
{82,45,0,1,'00'},
{83,45,7,1,'1b'},
{84,45,3,1,'1b1b1b1b'},
{88,45,7,1,'1b'},
{89,45,0,1,'00'},
{90,45,2,1,'1b'},
{91,45,3,1,'1b1b1b1b'},
{95,45,7,1,'1b'},
{96,45,0,1,'00'},
{97,45,3,1,'181b1b1b1b'},
{102,45,7,1,'1b'},
{103,45,2,1,'03'},
{104,45,3,1,'18'},
{105,45,7,1,'1b'},
{106,45,3,1,'1b1b1b1b03'},
{111,45,0,1,'00'},
{112,45,3,1,'1b1b1b1b1b03'},
{118,45,0,1,'00'},
{119,45,3,1,'1b1b1b1b1b'},
{124,45,7,1,'1b'},
{125,45,0,1,'00000000000000'},
{132,45,1,0,'e7'},
{133,45,8,0,'40'},
{25,46,1,0,'f4'},
{26,46,2,1,'01'},
{27,46,0,1,'0000'},
{29,46,7,1,'b8'},
{30,46,2,3,'0b09090909'},
{35,46,3,2,'4e'},
{36,46,0,1,'00'},
{37,46,2,7,'b9'},
{38,46,2,3,'0909090919'},
{43,46,3,1,'47'},
{44,46,2,1,'b0'},
{45,46,2,3,'0b0909090919'},
{51,46,2,1,'02'},
{52,46,3,1,'b8'},
{53,46,2,3,'0b09090909090909090909090909090909090909090909090909090909090909090909090909090909090919'},
{97,46,7,1,'47'},
{98,46,2,1,'b0'},
{99,46,2,3,'0b0909090909'},
{105,46,0,1,'00'},
{106,46,3,1,'b8'},
{107,46,2,3,'0909090909'},
{112,46,3,2,'4e'},
{113,46,0,1,'00'},
{114,46,3,2,'b3'},
{115,46,2,3,'0909090919'},
{120,46,3,1,'47'},
{121,46,0,1,'00'},
{122,46,2,3,'090909090919'},
{128,46,2,1,'46'},
{129,46,0,1,'00000000'},
{133,46,1,0,'f7'},
{134,46,10,0,'44'},
{23,47,10,0,'80'},
{24,47,1,0,'fc'},
{25,47,0,1,'00000000'},
{29,47,7,1,'38'},
{30,47,1,3,'c2c0c0c0c0'},
{35,47,3,2,'c7'},
{36,47,0,1,'00'},
{37,47,3,7,'fc'},
{38,47,1,3,'c0c0c0c0c0'},
{43,47,3,1,'07'},
{44,47,2,1,'18'},
{45,47,1,3,'c0c0c0c0c0c0'},
{51,47,0,1,'00'},
{52,47,3,1,'38'},
{53,47,1,3,'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0d0'},
{97,47,7,1,'07'},
{98,47,2,1,'38'},
{99,47,1,3,'c2c0c0c0c0c0'},
{105,47,0,1,'00'},
{106,47,3,1,'38'},
{107,47,1,3,'c0c0c0c0c0'},
{112,47,3,2,'c7'},
{113,47,0,1,'00'},
{114,47,3,2,'f8'},
{115,47,1,3,'c0c0c0c0c0'},
{120,47,3,1,'07'},
{121,47,0,1,'00'},
{122,47,1,3,'c0c0c0c0c0d0'},
{128,47,2,1,'07'},
{129,47,0,1,'0000000000'},
{134,47,8,1,'18'},
{135,47,3,0,'c4'},
{23,48,2,0,'fe'},
{24,48,2,1,'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c8'},
{136,48,2,0,'46'},
{23,49,0,2,'0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'},
{136,49,2,0,'47'},
}
local MOYEN={
{7,0,1,0,'f0'},
{8,0,9,1,'09'},
{9,0,0,1,'0000000000000000000000000000000000000000000000000000000000'},
{38,0,2,1,'08'},
{39,0,1,0,'f7'},
{40,0,8,0,'40'},
{7,1,1,9,'b8'},
{8,1,0,1,'0000'},
{10,1,2,1,'a0'},
{11,1,1,3,'0f'},
{12,1,2,3,'89e9'},
{14,1,3,2,'f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6'},
{34,1,2,3,'c909'},
{36,1,2,1,'e6'},
{37,1,0,1,'000000'},
{40,1,9,0,'47'},
{7,2,1,9,'b8'},
{8,2,0,1,'0000'},
{10,2,3,2,'b8'},
{11,2,4,3,'f0'},
{12,2,10,4,'01'},
{13,2,0,4,'0000000000'},
{18,2,5,4,'80c4'},
{20,2,6,4,'40'},
{21,2,0,4,'000000000000'},
{27,2,6,4,'e0'},
{28,2,12,4,'c4'},
{29,2,0,4,'000000000000'},
{35,2,10,4,'19'},
{36,2,9,3,'40'},
{37,2,1,2,'b8'},
{38,2,0,1,'0000'},
{40,2,9,0,'47'},
{7,3,1,9,'b8'},
{8,3,0,1,'0000'},
{10,3,3,2,'b8'},
{11,3,4,9,'b8'},
{12,3,0,4,'000000000000'},
{18,3,5,4,'b8'},
{19,3,0,5,'00'},
{20,3,6,5,'08'},
{21,3,5,4,'e6'},
{22,3,12,4,'40'},
{23,3,0,4,'0000'},
{25,3,12,4,'e0'},
{26,3,12,5,'0b'},
{27,3,0,5,'0000'},
{29,3,0,4,'00000000000000'},
{36,3,3,9,'b8'},
{37,3,1,2,'b8'},
{38,3,0,1,'0000'},
{40,3,9,0,'47'},
{7,4,1,9,'b8'},
{8,4,0,1,'0000'},
{10,4,3,2,'b8'},
{11,4,4,9,'b8'},
{12,4,0,4,'000000000000'},
{18,4,5,4,'b8'},
{19,4,0,5,'00'},
{20,4,4,0,'df'},
{21,4,4,5,'c4'},
{22,4,12,5,'08'},
{23,4,4,5,'1b'},
{24,4,12,5,'0b'},
{25,4,4,5,'80'},
{26,4,4,0,'df'},
{27,4,6,5,'47'},
{28,4,0,5,'00'},
{29,4,0,4,'00000000000000'},
{36,4,3,9,'b8'},
{37,4,1,2,'b8'},
{38,4,0,1,'0000'},
{40,4,9,0,'47'},
{7,5,1,9,'b8'},
{8,5,0,1,'0000'},
{10,5,3,2,'b8'},
{11,5,4,9,'b8'},
{12,5,0,4,'000000000000'},
{18,5,5,4,'b8'},
{19,5,0,5,'00'},
{20,5,4,8,'b8'},
{21,5,0,4,'00'},
{22,5,5,4,'08'},
{23,5,4,5,'e4'},
{24,5,5,4,'0b'},
{25,5,0,4,'0000'},
{27,5,5,6,'b8'},
{28,5,0,5,'00'},
{29,5,0,4,'00000000000000'},
{36,5,3,9,'b8'},
{37,5,1,2,'b8'},
{38,5,0,1,'0000'},
{40,5,9,0,'47'},
{7,6,1,9,'b8'},
{8,6,0,1,'0000'},
{10,6,3,2,'b8'},
{11,6,4,9,'b8'},
{12,6,0,4,'000000000000'},
{18,6,5,4,'b8'},
{19,6,0,5,'00'},
{20,6,8,4,'43'},
{21,6,0,4,'000000000000'},
{27,6,6,5,'47'},
{28,6,0,5,'00'},
{29,6,0,4,'00000000000000'},
{36,6,3,9,'b8'},
{37,6,1,2,'b8'},
{38,6,0,1,'0000'},
{40,6,9,0,'47'},
{7,7,1,9,'b8'},
{8,7,0,1,'0000'},
{10,7,3,2,'b8'},
{11,7,4,9,'b8'},
{12,7,0,4,'000000000000'},
{18,7,5,4,'181b'},
{20,7,6,4,'01'},
{21,7,0,4,'000000000000'},
{27,7,12,4,'19'},
{28,7,5,4,'0b'},
{29,7,0,4,'00000000000000'},
{36,7,3,9,'b8'},
{37,7,1,2,'b8'},
{38,7,0,1,'0000'},
{40,7,9,0,'47'},
{7,8,1,9,'b8'},
{8,8,0,1,'0000'},
{10,8,3,2,'b8'},
{11,8,9,4,'c7'},
{12,8,0,4,'0000'},
{14,8,12,4,'3a'},
{15,8,5,12,'f6f6f6f6'},
{19,8,12,4,'07'},
{20,8,0,4,'000000000000000000000000000000'},
{35,8,8,4,'80'},
{36,8,9,3,'03'},
{37,8,1,2,'b8'},
{38,8,0,1,'0000'},
{40,8,9,0,'47'},
{7,9,1,9,'b8'},
{8,9,0,1,'0000'},
{10,9,2,1,'39'},
{11,9,2,3,'40'},
{12,9,8,3,'19'},
{13,9,4,3,'1b'},
{14,9,3,4,'e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4e4'},
{34,9,4,3,'1b'},
{35,9,8,3,'01'},
{36,9,2,3,'e0'},
{37,9,2,1,'01'},
{38,9,0,1,'0000'},
{40,9,9,0,'47'},
{7,10,9,1,'47'},
{8,10,0,1,'0000000000000000000000000000000000000000000000000000000000000000'},
{40,10,9,0,'47'},
{7,11,2,0,'18'},
{8,11,1,0,'3f3f3f3f3f3f3f3f3f3fbf'},
{19,11,2,1,'c0c0c0c0c0c0c0c0c0e0'},
{29,11,1,0,'3f3f3f3f3f3f3f3f3f3f1f'},
{2,12,9,0,'f4'},
{3,12,1,0,'f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6fe'},
{19,12,2,1,'09090909090909090909'},
{29,12,1,0,'f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6'},
{45,12,10,0,'44'},
{2,13,1,9,'b8'},
{3,13,0,1,'0000'},
{5,13,1,2,'09'},
{6,13,0,1,'00'},
{7,13,1,2,'09'},
{8,13,0,1,'00'},
{9,13,1,2,'09'},
{10,13,0,1,'00'},
{11,13,1,2,'09'},
{12,13,0,1,'00'},
{13,13,1,2,'09'},
{14,13,0,1,'00'},
{15,13,1,2,'09'},
{16,13,0,1,'0000000000'},
{21,13,1,5,'1b'},
{22,13,5,1,'44'},
{23,13,0,1,'00000000'},
{27,13,7,1,'b0'},
{28,13,1,0,'fb'},
{29,13,3,1,'f6f6f6f6'},
{33,13,1,9,'6d2d'},
{35,13,9,1,'f6'},
{36,13,3,1,'f6f6f6f6'},
{40,13,1,0,'df'},
{41,13,2,1,'06'},
{42,13,0,1,'000000'},
{45,13,9,0,'47'},
{2,14,1,9,'b8'},
{3,14,0,1,'0000'},
{5,14,1,2,'e4'},
{6,14,0,1,'00'},
{7,14,1,2,'e4'},
{8,14,0,1,'00'},
{9,14,1,2,'e4'},
{10,14,0,1,'00'},
{11,14,1,2,'e4'},
{12,14,0,1,'00'},
{13,14,1,2,'e4'},
{14,14,0,1,'00'},
{15,14,1,2,'e4'},
{16,14,0,1,'0000000000'},
{21,14,5,1,'0901'},
{23,14,0,1,'00000000000000000000'},
{33,14,2,1,'09'},
{34,14,7,1,'0909'},
{36,14,0,1,'000000000000000000'},
{45,14,9,0,'47'},
{2,15,8,0,'3f'},
{3,15,2,0,'3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f3f'},
{45,15,8,0,'07'},
{4,16,1,0,'f4'},
{5,16,3,1,'0be9'},
{7,16,1,3,'b6'},
{8,16,3,1,'4d'},
{9,16,1,3,'b6b6'},
{11,16,3,1,'a9'},
{12,16,1,3,'76'},
{13,16,3,2,'5b'},
{14,16,3,1,'a9'},
{15,16,1,3,'b6'},
{16,16,3,1,'4d'},
{17,16,1,3,'b6b6'},
{19,16,3,1,'a9'},
{20,16,1,3,'76'},
{21,16,3,2,'5b'},
{22,16,3,1,'a9'},
{23,16,1,3,'b6'},
{24,16,3,1,'4d'},
{25,16,1,3,'b6b6'},
{27,16,3,1,'a9'},
{28,16,1,3,'76f6'},
{30,16,3,1,'a9'},
{31,16,1,3,'b6'},
{32,16,3,1,'4d'},
{33,16,1,3,'b6b6'},
{35,16,3,1,'a9'},
{36,16,1,3,'76f6'},
{38,16,3,1,'a9'},
{39,16,1,3,'b6'},
{40,16,3,1,'4d09'},
{42,16,1,0,'f7'},
{43,16,10,0,'44'},
{2,17,10,0,'80'},
{3,17,1,0,'fc'},
{4,17,0,1,'00'},
{5,17,3,1,'e4'},
{6,17,1,3,'97'},
{7,17,2,1,'cd'},
{8,17,1,3,'dad6'},
{10,17,3,1,'a9ec'},
{12,17,1,3,'76'},
{13,17,3,1,'a9ec'},
{15,17,1,3,'f2'},
{16,17,3,1,'a1'},
{17,17,1,3,'76f2'},
{19,17,2,1,'a8'},
{20,17,1,3,'f6'},
{21,17,3,1,'4dec'},
{23,17,1,3,'96'},
{24,17,3,1,'45'},
{25,17,1,3,'9696'},
{27,17,2,1,'4c'},
{28,17,1,3,'969e'},
{30,17,3,1,'4c'},
{31,17,1,3,'f2'},
{32,17,3,1,'e5'},
{33,17,2,1,'e9'},
{34,17,1,3,'f2'},
{35,17,3,1,'eca9'},
{37,17,1,3,'7a'},
{38,17,3,1,'eca9'},
{40,17,1,3,'7a'},
{41,17,3,1,'e4'},
{42,17,0,1,'00'},
{43,17,9,1,'08'},
{44,17,3,0,'c4'},
{1,18,3,0,'80'},
{2,18,1,0,'fe'},
{3,18,7,1,'a0'},
{4,18,3,1,'e4'},
{5,18,1,3,'9b'},
{6,18,1,7,'56'},
{7,18,3,1,'e5'},
{8,18,7,3,'9b'},
{9,18,7,2,'1b'},
{10,18,3,1,'ec'},
{11,18,7,3,'9b'},
{12,18,7,1,'4d'},
{13,18,3,1,'ec'},
{14,18,7,3,'1b'},
{15,18,1,3,'1b1b'},
{17,18,7,3,'1b'},
{18,18,1,3,'1b1b'},
{20,18,7,3,'1b'},
{21,18,1,3,'1b1b'},
{23,18,7,3,'1b'},
{24,18,1,3,'1b1b'},
{26,18,7,3,'1b'},
{27,18,1,3,'1b'},
{28,18,7,3,'1b1b'},
{30,18,2,1,'e5'},
{31,18,7,1,'a9'},
{32,18,7,3,'1b'},
{33,18,3,1,'ec'},
{34,18,7,1,'a9'},
{35,18,7,3,'1b'},
{36,18,1,3,'1b'},
{37,18,7,1,'a9'},
{38,18,1,3,'5b1b'},
{40,18,1,7,'56'},
{41,18,1,3,'5b'},
{42,18,3,1,'e4'},
{43,18,2,1,'4408'},
{45,18,1,0,'c6'},
{1,19,1,2,'19'},
{2,19,2,1,'e4e4'},
{4,19,1,2,'1212'},
{6,19,2,1,'e4'},
{7,19,1,2,'1212'},
{9,19,2,1,'e4'},
{10,19,1,2,'1212'},
{12,19,2,1,'e4'},
{13,19,1,2,'12121212121212121212121212121212121a13121a131212131212'},
{40,19,2,1,'e4'},
{41,19,1,2,'1212'},
{43,19,2,1,'e4e4e4'},
{46,19,2,0,'47'},
}
local ECRAN={{5,51,107},{6,50,109},{7,49,109},{8,49,109},{9,49,109},{10,49,109},{11,49,109},{12,49,109},{13,49,109},{14,49,109},{15,49,109},{16,49,109},{17,49,109},{18,49,109},{19,49,109},{20,49,109},{21,50,109},{22,51,107}}
local LETTRE={1027,1028,1029,1049,1050,1051,1186,1187,1188,1189,1190,1191,1207,1208,1209,1210,1211,1212,1346,1347,1348,1349,1350,1351,1352,1353,1365,1366,1367,1368,1369,1370,1371,1372,1506,1507,1508,1509,1510,1511,1512,1513,1514,1515,1523,1524,1525,1526,1527,1528,1529,1530,1531,1532,1666,1667,1668,1669,1670,1671,1672,1673,1674,1675,1676,1677,1681,1682,1683,1684,1685,1686,1687,1688,1689,1690,1691,1692,1826,1827,1828,1829,1830,1833,1834,1835,1836,1837,1838,1839,1840,1841,1842,1843,1844,1845,1848,1849,1850,1851,1852,1986,1987,1988,1989,1990,1995,1996,1997,1998,1999,2000,2001,2002,2003,2008,2009,2010,2011,2012,2146,2147,2148,2149,2150,2157,2158,2159,2160,2161,2168,2169,2170,2171,2172,2306,2307,2308,2309,2310,2328,2329,2330,2331,2332,2466,2467,2468,2469,2470,2488,2489,2490,2491,2492,2626,2627,2628,2629,2630,2648,2649,2650,2651,2652,2786,2787,2788,2789,2790,2808,2809,2810,2811,2812,2947,2948,2949,2969,2970,2971,3256,3257,3258,3259,3260,3261,3262,3263,3264,3265,3266,3267,3268,3269,3416,3417,3418,3419,3420,3421,3422,3423,3424,3425,3426,3427,3428}
return {PAL=PAL, GRAND=GRAND, MOYEN=MOYEN, ECRAN=ECRAN, LETTRE=LETTRE}
--@@FIN
--@@FICHIER /usr/lib/misterart_securite.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Misterart OS : mot de passe, cadenas, alertes d'énergie et arrêt
-- Tout passe par ce module, quelle que soit l'application ouverte.
local component = require("component")
local computer = require("computer")
local unicode = require("unicode")
local serialization = require("serialization")

local V = {mode=nil, bouton=nil, bip=true, reprise=0, cachee=false}
local FICHIER = "/etc/misterart_session.cfg"
local BL, NOIR, GR, NV, ROUGE, VERT, JAUNE = 0xFFFFFF, 0x000000, 0xC3C3C3, 0x000080, 0x990000, 0x66FF40, 0xFFDB00

---------------------------------------------------------------- session (nom et mot de passe)
local function empreinte(s)
  local h = 2166136261
  for i=1,#s do h = ((h ~ s:byte(i)) * 16777619) % 4294967296 end
  return string.format("%.0f:%d", h, #s)
end
V.empreinte = empreinte
function V.lire()
  local s = {actif=false, nom="", hash=""}
  local f = io.open(FICHIER, "r")
  if f then
    local ok, t = pcall(serialization.unserialize, f:read("*a"))
    f:close()
    if ok and type(t) == "table" then
      for k,v in pairs(s) do if type(t[k]) == type(v) then s[k] = t[k] end end
    end
  end
  return s
end
local session = V.lire()
function V.ecrire(s)
  local f = io.open(FICHIER, "w")
  if not f then return false end
  f:write(serialization.serialize(s)) f:close()
  session = V.lire()
  return true
end
function V.actif() return session.actif and session.hash ~= "" end
function V.nom() return session.nom ~= "" and session.nom or "Utilisateur" end
function V.verrouille() return V.mode == "verrou" end

---------------------------------------------------------------- dessin direct (indépendant des applications)
local function gpu() return component.gpu end
local function couleurs(fg, bg) gpu().setForeground(fg) gpu().setBackground(bg) end
local function bloc(x, y, w, h, c) couleurs(BL, c) gpu().fill(x+1, y+1, w, h, " ") end
local function txt(x, y, s, fg, bg) couleurs(fg, bg) gpu().set(x+1, y+1, s) end
local function centre(x, w, y, s, fg, bg) txt(x + math.floor((w - unicode.len(s))/2), y, s, fg, bg) end
local function espace(s)
  local t = {}
  for i=1,unicode.len(s) do t[#t+1] = unicode.sub(s, i, i) end
  return table.concat(t, " ")
end
local function bouton(x, y, w, s, bg, fg) bloc(x, y, w, 3, bg) centre(x, w, y+1, s, fg, bg) end

local OUVERT = {".###.", ".#.#.", ".#...", "#####", "#####", "#####"}
local FERME  = {".###.", ".#.#.", ".#.#.", "#####", "#####", "#####"}
function V.motif(ferme)                             -- les 3 lignes du dessin
  local m, lignes = ferme and FERME or OUVERT, {}
  for r=0,2 do
    local ligne = {}
    for i=1,5 do
      local h, b = m[r*2+1]:sub(i,i) == "#", m[r*2+2]:sub(i,i) == "#"
      ligne[i] = h and (b and "█" or "▀") or (b and "▄" or " ")
    end
    lignes[r+1] = table.concat(ligne)
  end
  return lignes
end
function V.cadenas(x, y, ferme, fond)
  for r,l in ipairs(V.motif(ferme)) do txt(x, y+r-1, l, JAUNE, fond) end
end
-- petit cadenas (2 caractères de large, 3 de haut) en points braille
local PETIT = {"....","....","....",".##.","#..#","#..#","####","####","####","....","....","...."}
function V.petit()
  local bits, lignes = {{1,2,4,64},{8,16,32,128}}, {}
  for r=0,2 do
    local ligne = ""
    for c=0,1 do
      local m = 0
      for i=1,2 do for j=1,4 do
        if PETIT[r*4+j]:sub(c*2+i, c*2+i) == "#" then m = m + bits[i][j] end
      end end
      ligne = ligne..require("unicode").char(0x2800+m)
    end
    lignes[r+1] = ligne
  end
  return lignes
end
local function logo()
  local l = require("misterart_logo")
  bloc(0, 0, 160, 50, NOIR)
  for _,r in ipairs(l.LOGO) do
    local x, s = r[1], {}
    for m in r[5]:gmatch("%x%x") do
      local n = tonumber(m, 16)
      s[#s+1] = n == 0 and " " or unicode.char(0x2800 + n)
    end
    txt(x, r[2], table.concat(s), l.PAL[r[3]], r[4] == 0 and NOIR or l.PAL[r[4]])
  end
  centre(0, 160, 32, espace("MISTERART OS").."     v1.1", BL, NOIR)
  centre(0, 160, 34, "système d'exploitation pour quelques mods", VERT, NOIR)
end
local function ecranAllume()                       -- « turnOn » est lent : seulement si l'écran est éteint
  local e = gpu().getScreen()
  local ok, allume = pcall(component.invoke, e, "isOn")
  if not ok or not allume then pcall(component.invoke, e, "turnOn") end
end

---------------------------------------------------------------- calques : l'application continue derrière
local calque = nil
local function ouvrirCalque()
  local g = gpu()
  calque = {w0=0}
  if g.getForeground then calque.fg, calque.fp = g.getForeground() calque.bg, calque.bp = g.getBackground() end
  local lw, lh = g.getResolution()
  calque.w0, calque.h0 = lw, lh
  if g.allocateBuffer then
    local w, h = g.getResolution()
    local ok, b = pcall(g.allocateBuffer, w, h)
    if ok and b then
      g.bitblt(b, 1, 1, w, h, 0, 1, 1)
      g.setActiveBuffer(b)
      calque.buf, calque.w, calque.h = b, w, h
    end
  end
end
local function surEcran(dessin)
  local g = gpu()
  if calque and calque.buf then g.setActiveBuffer(0) end
  ecranAllume()
  local w, h = g.getResolution()
  if w ~= 160 or h ~= 50 then g.setResolution(160, 50) end
  dessin()
  if calque and calque.buf then g.setActiveBuffer(calque.buf) end
end
local function fermerCalque()
  local g = gpu()
  if calque and calque.buf then
    g.setActiveBuffer(0)
    local w, h = g.getResolution()
    if w ~= calque.w or h ~= calque.h then g.setResolution(calque.w, calque.h) end
    g.bitblt(0, 1, 1, calque.w, calque.h, calque.buf, 1, 1)
    g.freeBuffer(calque.buf)
  else
    if calque and (calque.w0 ~= 160 or calque.h0 ~= 50) then g.setResolution(calque.w0, calque.h0) end
    V.aRedessiner = true
    V.reprise = V.reprise + 1                       -- les applications redessinent tout
  end
  if calque and calque.fg then g.setForeground(calque.fg, calque.fp) g.setBackground(calque.bg, calque.bp) end
  calque = nil
end

---------------------------------------------------------------- arrêt de l'ordinateur
local tirer                                        -- lecture directe des signaux (posée à l'installation)
local function attendre(duree)
  local fin = computer.uptime() + duree
  while computer.uptime() < fin do
    local reste = fin - computer.uptime()
    if tirer then tirer(nil, math.max(0.05, reste)) else require("event").pull(reste, "misterart_attente") end
  end
end
function V.melodieArret()                          -- la mélodie d'accueil à l'envers
  for _,n in ipairs({{659, 0.4}, {440, 0.09}, {440, 0.09}}) do
    local debut = computer.uptime()
    pcall(computer.beep, n[1], n[2])
    attendre(math.max(0.05, n[2] + 0.06 - (computer.uptime() - debut)))
  end
end
function V.eteindre(faible)
  V.mode, V.bouton = "arret", nil
  local g = gpu()
  if g.setActiveBuffer then pcall(g.setActiveBuffer, 0) end
  ecranAllume()
  g.setResolution(160, 50)
  logo()
  if faible then centre(0, 160, 37, "Énergie à 5 % : sauvegarde en cours", 0xFF2400, NOIR) end
  centre(0, 160, 40, "Mise hors tension de l'appareil", BL, NOIR)
  centre(0, 160, 43, "Arrêt en cours...", VERT, NOIR)
  local debut = computer.uptime()
  V.melodieArret()
  attendre(math.max(0, 15 - (computer.uptime() - debut)))
  computer.shutdown()
end

---------------------------------------------------------------- verrouillage
-- Deux façons : « plein » (démarrage et réveil : écran entier) ou sur place
-- (l'application reste affichée, une petite fenêtre demande le mot de passe).
local saisie
local dernierDessin = 0
local function place() return V.bouton end        -- aucun bouton sur le bureau

local function champ()
  local x, y = saisie.plein and 68 or 57, saisie.plein and 39 or 23
  bloc(x, y, 46, 3, BL)
  local v = string.rep("●", math.min(40, unicode.len(saisie.mdp)))
  txt(x+2, y+1, v.."_", NOIR, BL)
end
local function dessinerChamps()
  champ()
  if saisie.plein then
    bloc(0, 45, 160, 1, NOIR)
    if saisie.erreur then centre(0, 160, 45, saisie.erreur, 0xFF2400, NOIR) end
  else
    bloc(50, 27, 60, 1, GR)
    if saisie.erreur then centre(50, 60, 27, saisie.erreur, 0x990000, GR) end
  end
end
local function dessinerVerrou()                    -- écran entier
  logo()
  V.cadenas(33, 38, true, NOIR)
  txt(46, 40, "Mot de passe :", BL, NOIR)
  bouton(58, 46, 20, "OK", 0xD2D2D2, NOIR)
  bouton(82, 46, 20, "Éteindre", 0xD2D2D2, NOIR)
  dessinerChamps()
end
local function dessinerFenetre()                   -- petite fenêtre sur l'application
  bloc(51, 18, 60, 15, NOIR)
  bloc(50, 17, 60, 15, GR)
  bloc(50, 17, 60, 3, NV)
  txt(53, 18, "Déverrouiller", BL, NV)
  centre(50, 60, 21, "Mot de passe :", NOIR, GR)
  bouton(58, 28, 20, "OK", 0xD2D2D2, NOIR)
  bouton(82, 28, 20, "Annuler", 0xD2D2D2, NOIR)
  dessinerChamps()
end

local function fondSous(x, y)
  local ok, _, _, fond = pcall(gpu().get, x+1, y+1)
  return ok and fond or NOIR
end
local function cadre(b, texte)                     -- bouton encadré de la porte
  local w = unicode.len(texte) + 2
  bloc(b.x, b.y, 15, 3, NOIR)
  txt(b.x, b.y,   "┌"..string.rep("─", w-2).."┐", b.couleur, NOIR)
  txt(b.x, b.y+1, "│"..texte.."│", b.couleur, NOIR)
  txt(b.x, b.y+2, "└"..string.rep("─", w-2).."┘", b.couleur, NOIR)
end
local function cadenasPetit(b, verrouille)
  for r,l in ipairs(V.petit()) do                  -- sur le fond de l'application
    local fond = fondSous(b.x+5, b.y+r-1)
    local clair = (fond//65536)*3 + (fond//256%256)*6 + fond%256 > 1400
    local encre = clair and NOIR or (verrouille and 0xFFDB00 or BL)
    txt(b.x+6, b.y+r-1, l, encre, fond)
  end
end
local function dessinerBouton()
  local g = gpu()
  local fg, fp, bg, bp
  if g.getForeground then fg, fp = g.getForeground() bg, bp = g.getBackground() end
  local b, verrouille = place(), V.mode == "verrou"
  if not b then                                    -- bureau : rien à dessiner
  elseif b.texte then
    if verrouille then cadre(b, "Déverrouiller") end
  else
    cadenasPetit(b, verrouille)
  end
  if fg then g.setForeground(fg, fp) g.setBackground(bg, bp) end
end

function V.verrouiller(plein)
  if not V.actif() or V.mode == "verrou" then return end
  if V.mode == "alerte" then fermerCalque() end
  V.mode = "verrou"
  saisie = {mdp="", plein=plein and true or false}
  if plein then
    saisie.fenetre = true
    ouvrirCalque()
    surEcran(dessinerVerrou)
  else
    dessinerBouton()
  end
end
local function ouvrirFenetre()                     -- l'application dessine « derrière » pendant la saisie
  saisie.fenetre, saisie.mdp, saisie.erreur = true, "", nil
  ouvrirCalque()
  surEcran(dessinerFenetre)
end
local function fermerFenetre()
  saisie.fenetre = false
  fermerCalque()
  dessinerBouton()
end
local function deverrouiller()
  local plein, b = saisie.plein, place()
  fermerCalque()
  V.mode, saisie = nil, nil
  if plein or not b then return end
  if b.texte then                                  -- on remet « Verrouiller »
    local g = gpu()
    local fg, fp, bg, bp
    if g.getForeground then fg, fp = g.getForeground() bg, bp = g.getBackground() end
    cadre(b, "Verrouiller")
    if fg then g.setForeground(fg, fp) g.setBackground(bg, bp) end
  else
    dessinerBouton()
  end
end
local function valider()
  if empreinte(saisie.mdp) == session.hash then return deverrouiller() end
  saisie.mdp, saisie.erreur = "", "Mot de passe incorrect"
  pcall(computer.beep, 220, 0.2)
  surEcran(dessinerChamps)
end
local function saisieSignal(s)
  if s[1] == "touch" then
    local x, y = s[3]-1, s[4]-1
    if not saisie.fenetre then
      local b = place()
      local x1, x2
      if b then x1, x2 = b.x+4, b.x+9 end
      if not b then return ouvrirFenetre() end       -- bureau : un clic n'importe où
      if b.texte then x1, x2 = b.x, b.x+15 end
      if y >= b.y and y < b.y+3 and x >= x1 and x < x2 then ouvrirFenetre() end
      return
    end
    local yb = saisie.plein and 46 or 28
    if y >= yb and y < yb+3 and x >= 58 and x < 78 then return valider()
    elseif y >= yb and y < yb+3 and x >= 82 and x < 102 then
      if saisie.plein then return surEcran(function() V.eteindre(false) end) end
      return fermerFenetre()
    end
  elseif s[1] == "key_down" and saisie.fenetre then
    local c, code = s[3], s[4]
    if code == 28 then return valider()
    elseif code == 14 then saisie.mdp = unicode.sub(saisie.mdp, 1, unicode.len(saisie.mdp) - 1)
    elseif c >= 32 and c ~= 127 and unicode.len(saisie.mdp) < 24 then saisie.mdp = saisie.mdp..unicode.char(c)
    else return end
    saisie.erreur = nil
    surEcran(dessinerChamps)
  end
end

---------------------------------------------------------------- alertes d'énergie
local fermerAlerte
local vu20, vu10, dernierTest = false, false, -10
function V.energie()
  local ok, p = pcall(function() return 100*computer.energy()/computer.maxEnergy() end)
  return ok and p or 100
end
local function alerte(pct)
  V.mode = "alerte"
  ouvrirCalque()
  surEcran(function()
    bloc(46, 15, 70, 18, NOIR) bloc(45, 14, 70, 18, GR) bloc(45, 14, 70, 3, NV)
    txt(48, 15, "Énergie faible", BL, NV)
    for r=0,6 do bloc(52-r, 19+r, 2*r+2, 1, 0xFFB600) end
    txt(52, 22, "█", NOIR, 0xFFB600) txt(52, 23, "▀", NOIR, 0xFFB600) txt(52, 25, "■", NOIR, 0xFFB600)
    txt(64, 20, "Il reste à l'ordinateur "..math.floor(pct).." % d'énergie.", NOIR, GR)
    txt(64, 22, "Vérifiez l'alimentation de la base.", NOIR, GR)
    bouton(68, 27, 24, "OK", 0xD2D2D2, NOIR)
  end)
  if V.bip then pcall(computer.beep, 880, 0.15) pcall(computer.beep, 880, 0.15) end
end
function fermerAlerte() V.mode = nil fermerCalque() end
local function surveiller()
  if computer.uptime() - dernierTest < 2 then return end
  dernierTest = computer.uptime()
  local p = V.energie()
  if p > 25 then vu20 = false end
  if p > 15 then vu10 = false end
  if p <= 5 then
    if V.mode == "alerte" then fermerAlerte() end
    return V.eteindre(true)
  end
  if V.mode == nil or V.mode == "libre" then
    if p <= 10 and not vu10 then vu10, vu20 = true, true alerte(p)
    elseif p <= 20 and not vu20 then vu20 = true alerte(p) end
  end
end

---------------------------------------------------------------- « Sonner » : cet ordinateur se fait repérer
local sonFin, sonProchain, sonNom = 0, 0, ""
local function dessinerSonnerie()
  bloc(40, 13, 80, 24, JAUNE)
  centre(40, 80, 17, "♪   BIP !  BIP !   ♪", NOIR, JAUNE)
  centre(40, 80, 22, "C'EST MOI :", NOIR, JAUNE)
  centre(40, 80, 26, sonNom, ROUGE, JAUNE)
  centre(40, 80, 33, "(un clic arrête la sonnerie)", NOIR, JAUNE)
end
local function finSonnerie() V.mode = nil fermerCalque() end
function V.sonner(nom)
  if V.mode == "verrou" or V.mode == "arret" or V.mode == "bloque" then
    pcall(computer.beep, 880, 0.4) pcall(computer.beep, 880, 0.4) return
  end
  if V.mode == "alerte" or V.mode == "e2pz" then fermerAlerte() end
  sonNom, sonFin, sonProchain = nom, computer.uptime() + 10, 0
  if V.mode ~= "sonne" then V.mode = "sonne" ouvrirCalque() end
  surEcran(dessinerSonnerie)
end

---------------------------------------------------------------- alerte « E2PZ faibles » (PC CENTRAL)
function V.alerteE2PZ(pct, seuil)
  if V.mode ~= nil then return false end
  V.mode = "e2pz"
  ouvrirCalque()
  surEcran(function()
    bloc(35, 18, 92, 13, ROUGE)
    centre(34, 92, 20, "⚠  ATTENTION : E2PZ FAIBLES  ⚠", BL, ROUGE)
    centre(34, 92, 23, "Il reste "..pct.." %  (seuil choisi : "..seuil.." %)", BL, ROUGE)
    bouton(68, 27, 24, "OK, j'ai vu", 0xD2D2D2, NOIR)
  end)
  if V.bip then pcall(computer.beep, 660, 0.3) pcall(computer.beep, 440, 0.4) end
  return true
end

---------------------------------------------------------------- boutons « — » et « × » sur les applications
local REDUIRE, FERMER = {x=152}, {x=156}           -- 3 colonnes sur la 2e ligne : un espace reste au-dessus
local function boutonFenetre(x, signe, couleur)
  local g, u = gpu(), require("unicode")
  local function fond(col)                          -- la couleur du bandeau autour du bouton
    if not g.get then return NOIR end
    local ok, _, _, bg = pcall(g.get, col+1, 2)
    return ok and bg or NOIR
  end
  txt(x, 1, u.char(0x2800+190), couleur, fond(x))   -- bords arrondis
  txt(x+1, 1, signe, BL, couleur)
  txt(x+2, 1, u.char(0x2800+119), couleur, fond(x+2))
end
local function dessinerReduire()
  local g = gpu()
  local fg, fp, bg, bp
  if g.getForeground then fg, fp = g.getForeground() bg, bp = g.getBackground() end
  boutonFenetre(REDUIRE.x, "▬", 0x245EDB)
  boutonFenetre(FERMER.x, "╳", 0xD9482B)
  if fg then g.setForeground(fg, fp) g.setBackground(bg, bp) end
end

---------------------------------------------------------------- la blague, sur n'importe quel écran
-- L'écran est photographié avant et remis exactement après, quelle que soit l'application.
local finBlague = -10
local dernierReduire = 0
local function jouerBlague()
  V.blague = nil
  if computer.uptime() - finBlague < 5 then return end
  V.enBlague = true
  if V.mode == "alerte" then fermerAlerte() end
  local g = gpu()
  local ok, allume = pcall(component.invoke, g.getScreen(), "isOn")
  local eteint = ok and allume == false
  local fg, fp, bg, bp
  if g.getForeground then fg, fp = g.getForeground() bg, bp = g.getBackground() end
  local w, h = g.getResolution()
  local actif, photo = 0, nil
  if g.allocateBuffer then
    actif = g.getActiveBuffer()
    local bon, b = pcall(g.allocateBuffer, w, h)
    if bon and b then g.bitblt(b, 1, 1, w, h, 0, 1, 1) photo = b end
    g.setActiveBuffer(0)
  end
  ecranAllume()
  g.setResolution(160, 50)
  pcall(V.lancerBlague)
  g.setResolution(w, h)
  if photo then
    g.bitblt(0, 1, 1, w, h, photo, 1, 1)
    g.freeBuffer(photo)
    g.setActiveBuffer(actif)
  end
  V.aRedessiner = true                              -- le bureau se redessine
  if fg then g.setForeground(fg, fp) g.setBackground(bg, bp) end
  if eteint then pcall(component.invoke, g.getScreen(), "turnOff") end
  V.enBlague, V.blague, finBlague, dernierDessin = nil, nil, computer.uptime(), 0
end

---------------------------------------------------------------- le filtre des signaux
local SAISIES = {touch=true, drag=true, drop=true, scroll=true, key_down=true, key_up=true, clipboard=true, interrupted=true}
-- la liste des claviers est lente à demander : on la garde 30 secondes
local claviersGardes = {}
local function claviers(ecran)
  local c, t = claviersGardes[ecran], require("computer").uptime()
  if not c or t - c.t > 30 then
    local ok, liste = pcall(require("component").invoke, ecran, "getKeyboards")
    if not ok or not liste then return nil end
    c = {t=t, liste=liste}
    claviersGardes[ecran] = c
  end
  return c.liste
end
local function monEcran(s)
  if s[1] == "touch" or s[1] == "drag" or s[1] == "drop" or s[1] == "scroll" then return s[2] == gpu().getScreen() end
  if s[1] == "key_down" or s[1] == "key_up" or s[1] == "clipboard" then
    local liste = claviers(gpu().getScreen())
    if liste and #liste > 0 then
      for _,k in ipairs(liste) do if k == s[2] then return true end end
      return false
    end
  end
  return true
end
-- renvoie true si le signal ne doit pas arriver jusqu'à l'application
local function traiter(s)
  if V.mode == "arret" then return SAISIES[s[1]] end
  surveiller()
  local nom = s[1]
  if V.blague and not V.enBlague and V.lancerBlague then jouerBlague() end
  -- mise à jour demandée : réessayée toutes les 2 s tant que la porte n'est pas au repos
  if V.maj and not V.enBlague and not V.enMaj and V.lancerMaj and computer.uptime() >= (V.majApres or 0) then
    V.enMaj = true
    local central, avant = V.maj, V.mode
    V.mode = "bloque"
    local ok, resultat = pcall(V.lancerMaj, central)
    V.mode, V.enMaj = avant, nil
    if ok and resultat == "plus tard" then V.majApres = computer.uptime() + 2
    else
      V.maj = nil
      if ok and resultat == "échec" then V.aRedessiner = true end
    end
  end
  if V.mode == "verrou" then
    if computer.uptime() - dernierDessin >= 1 then
      dernierDessin = computer.uptime()
      if not saisie.fenetre then dessinerBouton()      -- l'application a pu redessiner par-dessus
      elseif calque and not calque.buf then            -- sans mémoire vidéo
        surEcran(saisie.plein and dessinerVerrou or dessinerFenetre)
      end
    end
    if SAISIES[nom] and monEcran(s) then saisieSignal(s) return true end
  elseif V.mode == "alerte" then
    if SAISIES[nom] and monEcran(s) then
      if (nom == "touch" and s[3]-1 >= 68 and s[3]-1 < 92 and s[4]-1 >= 27 and s[4]-1 <= 29)
          or (nom == "key_down" and s[4] == 28) then fermerAlerte() end
      return true
    end
  elseif V.mode == "sonne" then
    local fini = computer.uptime() >= sonFin
    if SAISIES[nom] and monEcran(s) then
      if nom == "touch" or nom == "key_down" then fini = true end
      if fini then finSonnerie() end
      return true
    end
    if fini then finSonnerie()
    elseif computer.uptime() >= sonProchain then
      sonProchain = computer.uptime() + 1
      pcall(computer.beep, 988, 0.12) pcall(computer.beep, 1319, 0.12)
    end
  elseif V.mode == "e2pz" then
    if SAISIES[nom] and monEcran(s) then
      if (nom == "touch" and s[3]-1 >= 68 and s[3]-1 < 92 and s[4]-1 >= 27 and s[4]-1 <= 29)
          or (nom == "key_down" and s[4] == 28) then fermerAlerte() end
      return true
    end
  elseif V.mode == "bloque" then
    if SAISIES[nom] and monEcran(s) then return true end
  end
  local apps = package.loaded.misterart_apps
  if V.mode == nil and apps and apps.co and not V.cachee then      -- une application est à l'écran
    if nom == "touch" and monEcran(s) and s[4]-1 < 2 and s[3]-1 >= REDUIRE.x then
      if s[3]-1 >= FERMER.x then computer.pushSignal("misterart_fermer")   -- comme l'ancien « Quitter »
      elseif s[3]-1 < REDUIRE.x+3 then apps.reduire = true end
      return true
    end
    if computer.uptime() - dernierReduire >= 0.4 then
      dernierReduire = computer.uptime()
      dessinerReduire()
    end
  end
  if V.mode == nil and V.bouton and not V.bouton.texte and V.actif() then
    local b = V.bouton
    if nom == "touch" and monEcran(s) and s[3]-1 >= b.x+4 and s[3]-1 < b.x+9 and s[4]-1 >= b.y and s[4]-1 < b.y+3 then
      V.verrouiller()
      return true
    end
    if computer.uptime() - dernierDessin >= 0.4 then
      dernierDessin = computer.uptime()
      dessinerBouton()
    end
  end
  return false
end

function V.placer(b) V.bouton, dernierDessin = b, 0 end

---------------------------------------------------------------- installation dans le système
local racine, origine
local function urgent(nom)
  return nom == "modem_message" or nom == "code_respond" or nom == "received_code" or nom:find("^stargate") ~= nil
end
function V.installer()
  if origine then return true end
  local ok = pcall(function()
    require("thread")                              -- met en place la gestion des tâches d'OpenOS
    local process = require("process")
    for _,p in pairs(process.list) do
      if not p.parent then racine = p.data break end
    end
    origine = assert(racine.pull)
  end)
  if not ok then origine = nil return false end
  tirer = origine
  racine.pull = function(t, delai)
    local apps = package.loaded.misterart_apps
    if apps then
      if apps.doitCeder() then coroutine.yield() return end     -- l'application passe dans la barre
      pcall(apps.tourner)                                       -- les applications réduites travaillent
    end
    if delai == nil or delai > 1 then delai = 1 end
    local s = table.pack(origine(t, delai))
    local bien, avale = pcall(traiter, s)
    if not bien then
      if V.mode == "verrou" and SAISIES[s[1]] then return end
      return table.unpack(s, 1, s.n)
    end
    -- Fenêtre du mot de passe ouverte : on reste ici pour que chaque touche soit traitée
    -- tout de suite, l'application attend (15 s sans touche au maximum). La porte et le
    -- réseau (appel entrant, code reçu, message) passent immédiatement ; le reste est
    -- gardé et rendu ensuite.
    if avale and V.mode == "verrou" and saisie and saisie.fenetre and not saisie.plein then
      local garde, rendu = {}, nil
      local fin = computer.uptime() + 15
      while V.mode == "verrou" and saisie.fenetre and computer.uptime() < fin do
        local n = table.pack(origine(t, 1))
        if n[1] ~= nil then
          local bon, pris = pcall(traiter, n)
          if not bon then pris = SAISIES[n[1]] end
          if pris then fin = computer.uptime() + 15
          elseif urgent(n[1]) then rendu = n break
          elseif #garde < 64 then garde[#garde+1] = n end
        end
      end
      for _,g in ipairs(garde) do computer.pushSignal(table.unpack(g, 1, g.n)) end
      if rendu then return table.unpack(rendu, 1, rendu.n) end
      return
    end
    if avale then return end
    return table.unpack(s, 1, s.n)
  end
  return true
end
function V.desinstaller()
  if origine then racine.pull = origine origine, tirer = nil, nil end
  V.mode, V.bouton = nil, nil
end
return V
--@@FIN
--@@FICHIER /usr/lib/misterart_blague.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Misterart OS : « Qui a voulu effacer LeMisterart ? » (1 minute, rien n'est abîmé)
local component = require("component")
local computer = require("computer")
local event = require("event")
local unicode = require("unicode")
local serialization = require("serialization")
local S = require("misterart_reglages")

local B = {}
local DUREE = 60
local ETAT = "/etc/misterart_blague"
local GLYPHES = {"Andromeda","Aquarius","Aries","Auriga","Bootes","Cancer","Canis Minor","Capricornus","Centaurus","Cetus",
  "Crater","Equuleus","Eridanus","Gemini","Hydra","Leo","Libra","Lynx","Monoceros","Norma","Orion","Pegasus","Perseus",
  "Pisces","Sagittarius","Scorpius","Sculptor","Scutum","Sextans","Taurus","Triangulum","Virgo"}

local PEGASE = {"Aaxel","Abrin","Acjesis","Aldeni","Alura","Amiwill","Arami","Avoniv","Baselai","Bydo","Ca Po","Danami",
  "Dawnre","Ecrumig","Elenami","Gilltin","Hacemill","Hamlinto","Illume","Laylox","Lenchan","Olavii","Ramnon","Salma","Setas","Zeo"}
local UNIVERS = {}
for i=1,36 do if i ~= 17 then UNIVERS[#UNIVERS+1] = "G"..i end end
local LANGUES = {MILKYWAY={GLYPHES, "Point of Origin"}, PEGASUS={PEGASE, "Subido"}, UNIVERSE={UNIVERS, "G17"}}

local function proxy(genre)
  if component.isAvailable(genre) then return component[genre] end
end
local function essayer(f, ...)
  if not f then return nil end
  local r = table.pack(pcall(f, ...))
  if r[1] then return table.unpack(r, 2, r.n) end
end
local function faces(f) if f >= 0 then return {f} end return {0,1,2,3,4,5} end

---------------------------------------------------------------- avant : on note l'état des machines
local function noter(cfg)
  local e = {}
  local rs = proxy("redstone")
  if rs and rs.getOutput then
    e.compresseur = {}
    for _,f in ipairs(faces(cfg.faces.compresseur)) do e.compresseur[f] = essayer(rs.getOutput, f) end
  end
  if rs and rs.getBundledOutput then                     -- les lampes, exactement comme elles étaient
    e.lampes = {}
    for _,f in ipairs({cfg.faces.eclairage, cfg.faces.arc}) do
      for _,face in ipairs(faces(f)) do e.lampes[face] = essayer(rs.getBundledOutput, face) end
    end
  end
  local br = proxy("br_reactor")
  if br and essayer(br.getActive) == true then
    local a, b = essayer(br.getEnergyStored), essayer(br.getEnergyCapacity)
    -- compromis : on ne coupe le réacteur que s'il reste au moins 25 % de réserve
    if a and b and b > 0 and a/b >= 0.25 then e.reacteur = true end
  end
  local sg = proxy("stargate")
  if sg and essayer(sg.getGateStatus) == "idle" then      -- jamais si un vortex est ouvert ou arrive
    e.porte = true
    local t = essayer(sg.getIrisType)
    if t and t ~= "NULL" then e.iris = essayer(sg.getIrisState) end
  end
  return e
end
local function ecrireEtat(e)
  local f = io.open(ETAT, "w")
  if f then f:write(serialization.serialize(e)) f:close() end
end

local function iris(sg, ferme)
  local s = essayer(sg.getIrisState)
  if (ferme and s == "OPENED") or (not ferme and s == "CLOSED") then essayer(sg.toggleIris) end
end

---------------------------------------------------------------- après : tout revient comme avant
function B.restaurer(cfg, lumieres)
  local f = io.open(ETAT, "r")
  if not f then return false end
  local ok, e = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(e) == "table" then
    local rs = proxy("redstone")
    if rs and e.compresseur then
      for face,v in pairs(e.compresseur) do essayer(rs.setOutput, face, v) end
    end
    if rs and e.lampes then
      for face,v in pairs(e.lampes) do essayer(rs.setBundledOutput, face, v) end
    end
    local br = proxy("br_reactor")
    if br and e.reacteur then essayer(br.setActive, true) end
    local sg = proxy("stargate")
    local st0 = sg and essayer(sg.getGateStatus)     -- un appel est arrivé : on ne touche plus à la porte
    if sg and e.porte and st0 ~= "open" and st0 ~= "unstable" and st0 ~= "incoming" then
      for _=1,20 do                                  -- efface l'adresse bidon
        local st = essayer(sg.getGateStatus)
        if st == "open" or st == "unstable" or st == "incoming" then break end
        if st == "idle" and (sg.dialedAddress == nil or sg.dialedAddress == "[]") then break end
        local _, r = essayer(sg.abortDialing)
        event.pull(0.5, "misterart_attente")
        if r == "stargate_aborting" then break end
      end
      if e.iris == "OPENED" then iris(sg, false) elseif e.iris == "CLOSED" then iris(sg, true) end
    end
  end
  os.remove(ETAT)
  if lumieres then pcall(lumieres) end
  return true
end

local function lampes(cfg, allume)
  local rs = proxy("redstone")
  if not rs or not rs.setBundledOutput then return end
  for _,v in ipairs({{cfg.faces.eclairage, false}, {cfg.faces.arc, true}}) do   -- les lampes arc sont inversées
    local values = {}
    for i=0,15 do values[i] = (allume ~= v[2]) and 255 or 0 end
    S.envoyer(rs, v[1], values)
  end
end

---------------------------------------------------------------- l'écran qui se décompose
local CARACTERES = "01#%&$@?/\\<>[]{}"
local VIVES = {0xFF00C0, 0x00DBDB, 0xFFDB00, 0xFFFFFF, 0x3349FF}
local function image(g)
  g.setBackground(0x000000)
  for _=1,14 do                                   -- lignes de caractères
    local y, x, t = math.random(1, 50), math.random(1, 120), {}
    for i=1,math.random(8, 40) do
      local n = math.random(1, #CARACTERES)
      t[i] = math.random(3) == 1 and " " or CARACTERES:sub(n, n)
    end
    g.setForeground(math.random(3) == 1 and 0x66FF40 or 0x009200)
    g.set(x, y, table.concat(t))
  end
  for _=1,4 do                                    -- barres de couleur
    g.setBackground(VIVES[math.random(#VIVES)])
    g.fill(math.random(1, 140), math.random(1, 49), math.random(6, 30), math.random(1, 2), " ")
  end
  g.setBackground(0x000000)
  g.fill(37, 20, 88, 11, " ")
  local function c(y, s, fg)
    g.setForeground(fg)
    g.set(1 + math.floor((160 - unicode.len(s))/2), y, s)
  end
  c(22, "S Y S T È M E   C O R R O M P U", 0xFF2400)
  c(25, "Qui a voulu effacer LeMisterart ?", 0xFFFFFF)
  c(28, "IA Claude va vous détruire... On ne touche pas au créateur .", 0x66FF40)
end

function B.lancer(cfg, securite, lumieres)
  local g = component.gpu
  local e = noter(cfg)
  ecrireEtat(e)
  local avant = securite.mode
  securite.mode, securite.bouton = "bloque", nil   -- clics et touches sans effet
  local ok, err = pcall(function()
    local rs = proxy("redstone")
    if rs and e.compresseur then
      for face in pairs(e.compresseur) do essayer(rs.setOutput, face, 0) end
    end
    local br = proxy("br_reactor")
    if br and e.reacteur then essayer(br.setActive, false) end
    g.setBackground(0x000000) g.fill(1, 1, 160, 50, " ")

    local debut = computer.uptime()
    local lum, fermeIris, symbole, prochainIris, prochainSymbole = nil, false, 0, debut + 2, debut + 1
    local adresse = {}
    while computer.uptime() - debut < DUREE do
      if e.porte and proxy("stargate") and essayer(component.stargate.getGateStatus) == "incoming" then
        break                                       -- appel entrant : la porte redevient prioritaire
      end
      local t = computer.uptime()
      image(g)
      local allume = math.floor((t - debut)/5) % 2 == 1     -- 5 s éteintes, 5 s allumées
      if allume ~= lum then lum = allume lampes(cfg, allume) end
      local sg = e.porte and proxy("stargate")
      if sg and t >= prochainIris and e.iris then
        prochainIris = t + 6
        local st = essayer(sg.getGateStatus)
        if st == "idle" then fermeIris = not fermeIris iris(sg, fermeIris) end
      end
      if sg and t >= prochainSymbole then
        prochainSymbole = t + 1.5
        local st = essayer(sg.getGateStatus)
        if st == "idle" then
          local langue = LANGUES[essayer(sg.getGateType)] or LANGUES.MILKYWAY
          if symbole < 6 then
            local nom
            repeat nom = langue[1][math.random(#langue[1])] until not adresse[nom]
            adresse[nom], symbole = true, symbole + 1
            essayer(sg.engageSymbol, nom)
          else
            essayer(sg.engageSymbol, langue[2])
            essayer(sg.engageGate)                  -- adresse invalide : la porte échoue
            symbole, adresse, prochainSymbole = 0, {}, t + 6
          end
        end
      end
      pcall(computer.beep, 200 + math.random(1400), 0.04)
      event.pull(0.15, "misterart_attente")
    end
  end)
  B.restaurer(cfg, lumieres)
  securite.mode = avant
  g.setBackground(0x000000) g.fill(1, 1, 160, 50, " ")
  return ok, err
end
return B
--@@FIN
--@@FICHIER /usr/lib/misterart_reseau.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Envoie l'état de la machine reliée à cet ordinateur vers le Centre de contrôle
-- et exécute ses ordres. Tourne en arrière-plan tant que Misterart OS est ouvert.
local component = require("component")
local computer = require("computer")
local event = require("event")
local serialization = require("serialization")

local PORT, MARQUE, CONFIG = 4210, "MOS1", "/etc/reacteur.cfg"
-- les états partent sur un port à part, ouvert seulement par le central : les autres
-- ordinateurs ne les reçoivent plus et leurs clics ne font plus la queue
local PORT_ETAT = 4211
local R = {}                              -- R.ordre : ordre en attente pour l'application Réacteur
local minuterie, maxProduit, surveillance = nil, 1, nil

local function reglages()
  local f = io.open(CONFIG, "r")
  if not f then return {} end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  return ok and type(t) == "table" and t or {}
end

local function lire(nom)
  local ok, v = pcall(component.br_reactor[nom])
  if ok then return v end
end

local function milliers(n)
  local s = tostring(math.floor(n + 0.5))
  return (s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

local function etatReacteur()
  if lire("getMultiblockAssembled") == false then
    return {etat="Mal assemblé", niveau="alerte", info="Vérifier le réacteur"}
  end
  local actif = lire("getActive")
  if actif == nil then return {etat="Ne répond pas", niveau="alerte", info="Vérifier le câble"} end
  local cfg = reglages()
  local reserve = math.max(0, math.min(1, (lire("getEnergyStored") or 0) / math.max(1, lire("getEnergyCapacity") or 10000000)))
  local combustible = math.max(0, math.min(1, (lire("getFuelAmount") or 0) / math.max(1, lire("getFuelAmountMax") or 1)))
  local produit = lire("getEnergyProducedLastTick") or 0
  local chaleur = lire("getFuelTemperature") or 0
  maxProduit = math.max(maxProduit, produit)
  local t = {
    etat = actif and "En marche" or "À l'arrêt", niveau = actif and "ok" or "arret",
    info = "Réserve : "..math.floor(100*reserve + 0.5).." %",
    actions = {actif and {"Arrêter", "arret"} or {"Démarrer", "marche"}},
    valeurs = {
      {nom="Réserve d'énergie", texte=math.floor(100*reserve + 0.5).." %", part=reserve},
      {nom="Combustible", texte=math.floor(100*combustible + 0.5).." %", part=combustible},
      {nom="Production", texte=milliers(produit).." RF/t", part=produit/maxProduit},
      {nom="Température du cœur", texte=milliers(chaleur).." °C", part=math.min(1, chaleur/2000)},
    },
  }
  if combustible*100 < (tonumber(cfg.alarmFuel) or 20) then t.niveau, t.info = "alerte", "Combustible bas" end
  return t
end

-- un ordre du central passe le réacteur en mode manuel, sinon le mode auto l'annulerait
local function commander(marche)
  if not component.isAvailable("br_reactor") then return end
  pcall(component.br_reactor.setActive, marche)
  local cfg = reglages()
  cfg.mode, cfg.wanted = "man", marche
  local f = io.open(CONFIG, "w")
  if f then f:write(serialization.serialize(cfg)) f:close() end
  R.ordre = marche
end

---------------------------------------------------------------- porte des étoiles
local ETATS = {idle={"Au repos", "ok"}, dialing={"Composition...", "arret"}, dialing_computer={"Composition...", "arret"},
  failing={"Échec", "arret"}, unstable={"Instable", "alerte"}}

local function porte(nom, ...)
  local ok, a, b = pcall(component.stargate[nom], ...)
  if ok then return a, b end
end

local dernierePorte
local function etatPorte()
  -- pendant une composition, on ne questionne pas la porte : cela la ralentirait
  if _G.misterartCompose and dernierePorte then return dernierePorte end
  local statut, sortant = porte("getGateStatus")
  if not statut then return {etat="Ne répond pas", niveau="alerte", info="Vérifier le câble"} end
  local e = ETATS[statut] or {"Au repos", "ok"}
  if statut == "open" then
    e = sortant == false and {"Appel entrant", "alerte"} or {"Vortex ouvert", "ok"}
  end
  local t = {etat=e[1], niveau=e[2], info="Aucun iris posé", actions={}, valeurs={}}
  local genre, iris = porte("getIrisType"), porte("getIrisState")
  if genre and genre ~= "NULL" and iris then
    local bouclier = genre == "SHIELD"
    local ferme = iris == "CLOSED" or iris == "CLOSING"
    local mot = bouclier and "Bouclier" or "Iris"
    t.info = mot.." : "..(ferme and "fermé" or "ouvert")
    t.actions[1] = {(ferme and "Ouvrir " or "Fermer ")..(bouclier and "bouclier" or "l'iris"), ferme and "iris_ouvrir" or "iris_fermer"}
    t.valeurs[1] = {nom=mot, texte=ferme and "Fermé" or "Ouvert"}
  end
  local a, b = porte("getEnergyStored"), porte("getMaxEnergyStored")
  if a and b and b > 0 then
    local part = math.max(0, math.min(1, a/b))
    t.valeurs[#t.valeurs+1] = {nom="Énergie de la porte", texte=math.floor(100*part + 0.5).." %", part=part}
  end
  dernierePorte = t
  return t
end

local function commanderPorte(action)
  if action ~= "iris_fermer" and action ~= "iris_ouvrir" then return end
  local iris = porte("getIrisState")
  if (action == "iris_fermer" and iris == "OPENED") or (action == "iris_ouvrir" and iris == "CLOSED") then
    porte("toggleIris")
  end
end

---------------------------------------------------------------- éclairage et lampes arc
-- R.lumiere / R.arc : changements en attente pour l'application (si elle est ouverte)
local ECLAIRAGE = {fichier="/etc/base.cfg", app="eclairage", attente="lumiere", ouverte="eclairageOuvert",
  nom="Pièce ", un=" pièce allumée", plusieurs=" pièces allumées", defaut=false, signal=255, repos=0}
-- une lampe arc est INVERSÉE : sans signal elle est allumée
local ARC = {fichier="/etc/arc.cfg", app="arc", attente="arc", ouverte="arcOuvert",
  nom="Lampe ", un=" lampe allumée", plusieurs=" lampes allumées", defaut=true, signal=0, repos=255}

local function reglagesLampes(k)
  local b = {base=require("misterart_reglages").lire().base, names={}, on={}}
  local t
  local f = io.open(k.fichier, "r")
  if f then
    local ok, v = pcall(serialization.unserialize, f:read("*a"))
    f:close()
    if ok and type(v) == "table" then t = v end
  end
  if t and type(t.base) == "string" then b.base = t.base end
  for i=1,16 do
    b.names[i] = t and t.names and type(t.names[i]) == "string" and t.names[i] or k.nom..i
    local v = t and t.on and t.on[i]
    if type(v) ~= "boolean" then v = k.defaut end
    b.on[i] = v
  end
  return b
end

local function etatLampes(k)
  if not component.redstone.setBundledOutput then
    return {etat="Ne répond pas", niveau="alerte", info="Redstone de niveau 2 requise"}
  end
  local b, n, pieces = reglagesLampes(k), 0, {}
  for i=1,16 do
    if b.on[i] then n = n + 1 end
    pieces[i] = {nom=b.names[i], on=b.on[i]}
  end
  return {
    etat = n == 0 and "Tout éteint" or n..(n > 1 and k.plusieurs or k.un),
    niveau = n > 0 and "ok" or "eteint", info = n.." sur 16", pieces = pieces,
    actions = {{"Tout allumer", "tout_on"}, {"Tout éteindre", "tout_off"}},
  }
end

-- codes : tout_on, tout_off, on:3, off:3
local function commanderLampes(k, action)
  local changes = {}
  if action == "tout_on" or action == "tout_off" then
    for i=1,16 do changes[i] = action == "tout_on" end
  else
    local mot, i = tostring(action):match("^(%a+):(%d+)$")
    i = tonumber(i)
    if (mot ~= "on" and mot ~= "off") or not i or i < 1 or i > 16 then return end
    changes[i] = mot == "on"
  end
  local b = reglagesLampes(k)
  R[k.attente] = R[k.attente] or {}
  for i,on in pairs(changes) do b.on[i] = on R[k.attente][i] = on end
  R.ecrireLampes(k.app, b)             -- enregistre et prévient les autres ordinateurs
  if R[k.ouverte] then return end      -- l'application envoie elle-même le signal
  local values = {}
  for i=1,16 do values[i-1] = b.on[i] and k.signal or k.repos end
  local reglages = require("misterart_reglages")
  reglages.envoyer(component.redstone, reglages.lire().faces[k.app], values)
end

-- ordinateur des lampes : application installée et redstone, sans réacteur ni porte
local function lampes(k)
  return {
    etat = function() return etatLampes(k) end,
    commander = function(action) commanderLampes(k, action) end,
    presente = function()
      return component.isAvailable("redstone") and not component.isAvailable("br_reactor")
        and not component.isAvailable("stargate") and require("misterart_reglages").lire().installees[k.app] == true
    end,
  }
end

---------------------------------------------------------------- liste commune des lumières
-- Tous les ordinateurs des lampes partagent les mêmes noms et le même état. Chaque case garde
-- l'heure de son dernier changement (ts : état, nts : nom) : la plus récente l'emporte.
local LAMPES = {eclairage=ECLAIRAGE, arc=ARC}
R.version = {}                           -- avance quand la liste change d'ailleurs : l'application relit

local function horloge()
  local f = io.open("/tmp/.heure_lumieres", "w")
  if f then f:write("") f:close() end
  local ok, t = pcall(function() return require("filesystem").lastModified("/tmp/.heure_lumieres") end)
  return ok and type(t) == "number" and t or 0
end

local function listeComplete(k)
  local b = reglagesLampes(k)
  b.ts, b.nts = {}, {}
  local f = io.open(k.fichier, "r")
  if f then
    local ok, v = pcall(serialization.unserialize, f:read("*a"))
    f:close()
    if ok and type(v) == "table" then
      for i=1,16 do
        b.ts[i] = type(v.ts) == "table" and tonumber(v.ts[i]) or nil
        b.nts[i] = type(v.nts) == "table" and tonumber(v.nts[i]) or nil
      end
    end
  end
  for i=1,16 do b.ts[i], b.nts[i] = b.ts[i] or 0, b.nts[i] or 0 end
  return b
end

local function ecrireListe(k, b)
  local f = io.open(k.fichier, "w")
  if f then f:write(serialization.serialize(b)) f:close() end
end

local function diffuserListe(id, destinataire)
  if not component.isAvailable("modem") or not LAMPES[id] then return end
  local b = listeComplete(LAMPES[id])
  local paquet = serialization.serialize({names=b.names, on=b.on, ts=b.ts, nts=b.nts})
  if destinataire then pcall(component.modem.send, destinataire, PORT, MARQUE, "lumieres", id, paquet)
  else pcall(component.modem.broadcast, PORT, MARQUE, "lumieres", id, paquet) end
end

-- changement fait sur CET ordinateur (application, ordre du central, minuteur)
function R.ecrireLampes(id, cfg)
  local k = LAMPES[id]
  local b, t, change = listeComplete(k), horloge(), false
  for i=1,16 do
    if cfg.on[i] ~= b.on[i] then b.on[i], b.ts[i], change = cfg.on[i], math.max(t, b.ts[i]+1), true end
    if cfg.names[i] ~= b.names[i] then b.names[i], b.nts[i], change = cfg.names[i], math.max(t, b.nts[i]+1), true end
  end
  b.base = cfg.base
  ecrireListe(k, b)
  if change then diffuserListe(id) end
end

local function appliquerListe(k, b)
  if R[k.ouverte] or not component.redstone.setBundledOutput then return end
  local f = io.open("/etc/misterart_blague", "r")
  if f then f:close() return end
  local values = {}
  for i=1,16 do values[i-1] = b.on[i] and k.signal or k.repos end
  local reglages = require("misterart_reglages")
  reglages.envoyer(component.redstone, reglages.lire().faces[k.app], values)
end

-- liste reçue d'un autre ordinateur
local function fusionner(id, paquet, emetteur)
  local k = LAMPES[id]
  local ok, d = pcall(serialization.unserialize, paquet)
  if not ok or type(d) ~= "table" or type(d.on) ~= "table" or type(d.names) ~= "table"
    or type(d.ts) ~= "table" or type(d.nts) ~= "table" then return end
  local b, change, enAvance = listeComplete(k), false, false
  for i=1,16 do
    local on, t = d.on[i], tonumber(d.ts[i]) or 0
    if type(on) == "boolean" then
      -- jamais daté : c'est la lampe qui reçoit vraiment un signal qui compte
      if t > b.ts[i] or (t == 0 and b.ts[i] == 0 and on ~= k.defaut and b.on[i] == k.defaut) then
        if on ~= b.on[i] or t ~= b.ts[i] then b.on[i], b.ts[i], change = on, t, true end
      elseif b.ts[i] > t or (t == 0 and on == k.defaut and b.on[i] ~= k.defaut) then enAvance = true end
    end
    local nom, nt = d.names[i], tonumber(d.nts[i]) or 0
    if type(nom) == "string" and nom ~= "" then
      nom = require("unicode").sub((nom:gsub("%c", " ")), 1, 16)
      local defaut = k.nom..i
      -- jamais daté : un nom que tu as choisi l'emporte sur le nom d'origine
      if nt > b.nts[i] or (nt == 0 and b.nts[i] == 0 and nom ~= b.names[i] and nom ~= defaut
          and (b.names[i] == defaut or nom > b.names[i])) then
        if nom ~= b.names[i] or nt ~= b.nts[i] then b.names[i], b.nts[i], change = nom, nt, true end
      elseif b.nts[i] > nt or (nt == 0 and nom ~= b.names[i]) then enAvance = true end
    end
  end
  if change then
    ecrireListe(k, b)
    R.version[id] = (R.version[id] or 0) + 1
    pcall(appliquerListe, k, b)
  end
  if enAvance then diffuserListe(id, emetteur) end
end

---------------------------------------------------------------- compresseur
-- Application ouverte : c'est elle qui règle (R.compOuvert, ordres dans R.compresseur).
-- Application fermée : la surveillance continue ici, avec les mêmes coupures de sécurité.
local COMP, MAXI = "/etc/compresseur.cfg", 4.9
R.comp = {marche=false, fond=false, surchauffe=false}

local function reglagesComp()
  local cfg = {auto=true, arret=4.5, relance=3.5, volume=0, alarme=true, seuil=40, chaleur=100}
  local f = io.open(COMP, "r")
  if f then
    local ok, t = pcall(serialization.unserialize, f:read("*a"))
    f:close()
    if ok and type(t) == "table" then for k,v in pairs(t) do if type(v) == type(cfg[k]) then cfg[k] = v end end end
  end
  return cfg
end

local function mesures()                  -- pression en bar, température en °C
  local adresse
  for a, genre in component.list() do
    local ok, m = pcall(component.methods, a)
    if ok and m and m.getPressure ~= nil then
      adresse = a
      if genre:find("compressor") then break end
    end
  end
  if not adresse then return nil end
  local ok, p = pcall(component.invoke, adresse, "getPressure")
  local ok2, t = pcall(component.invoke, adresse, "getTemperature")
  return ok and type(p) == "number" and p or nil, ok2 and type(t) == "number" and t - 273.15 or nil
end

local function sortie(on)
  if not component.isAvailable("redstone") then return end
  for side=0,5 do pcall(component.redstone.setOutput, side, on and 15 or 0) end
end

local function presenteComp()
  return component.isAvailable("redstone") and not component.isAvailable("stargate")
    and require("misterart_reglages").lire().installees.compresseur == true
end

local function blagueEnCours()
  local f = io.open("/etc/misterart_blague", "r")
  if f then f:close() return true end
  return false
end

local function reglerComp()
  if R.compOuvert or not presenteComp() or blagueEnCours() then return end
  local cfg, s = reglagesComp(), R.comp
  local p, t = mesures()
  if t and t >= cfg.chaleur then s.surchauffe = true
  elseif s.surchauffe and (not t or t < cfg.chaleur - 10) then s.surchauffe = false end
  if not p or p >= MAXI then s.marche, s.fond = false, false     -- sans mesure, on coupe
  elseif s.fond then
    s.marche = true
    if p >= cfg.arret then s.marche, s.fond = false, false end
  elseif cfg.auto then
    if p < cfg.relance then s.marche = true elseif p >= cfg.arret then s.marche = false end
  end
  if s.surchauffe then s.marche, s.fond = false, false end
  sortie(s.marche)
end

local function virgule(v) return (string.format("%.1f", v):gsub("%.", ",")) end

local function etatComp()
  local cfg, s = reglagesComp(), R.comp
  local p, t = mesures()
  if not p then return {etat="Ne répond pas", niveau="alerte", info="Vérifier l'adaptateur"} end
  local etat, niveau = s.marche and "En marche" or "À l'arrêt", s.marche and "ok" or "arret"
  if s.surchauffe then etat, niveau = "Surchauffe", "alerte" end
  return {
    etat = etat, niveau = niveau, info = "Pression : "..virgule(p).." bar",
    actions = {s.marche and {"Arrêter", "arret"} or {"Démarrer", "marche"}},
    comp = {pression=p, temperature=t, auto=cfg.auto, fond=s.fond, volume=cfg.volume,
      arret=cfg.arret, relance=cfg.relance, maxi=MAXI},
  }
end

local ORDRES = {marche=true, arret=true, auto=true, fond=true}
local function commanderComp(action)
  if not ORDRES[action] then return end
  if R.compOuvert then R.compresseur = action return end
  local cfg, s = reglagesComp(), R.comp
  local p = mesures()
  if action == "marche" then cfg.auto, s.fond, s.marche = false, false, p ~= nil and p < MAXI
  elseif action == "arret" then cfg.auto, s.fond, s.marche = false, false, false
  elseif action == "auto" then cfg.auto, s.fond = not cfg.auto, false
  else s.fond = not s.fond and p ~= nil and p < cfg.arret end
  local f = io.open(COMP, "w")
  if f then f:write(serialization.serialize(cfg)) f:close() end
  reglerComp()
end

-- extinction ou sortie de Misterart OS : le compresseur ne reste jamais sans surveillance
local function couperComp()
  if presenteComp() then R.comp.marche, R.comp.fond = false, false sortie(false) end
end

---------------------------------------------------------------- hub d'E2PZ
local function etatHub()
  local e = require("misterart_e2pz").lire()
  if not e then return {etat="Ne répond pas", niveau="alerte", info="Vérifier le câble"} end
  local n, somme, valeurs = 0, 0, {}
  for i=1,e.taille do
    local p = e.pct[i]
    if p then n, somme = n + 1, somme + p end
    valeurs[#valeurs+1] = {nom="E2PZ "..i, texte=not e.present[i] and "vide" or p and (p.." %") or "-- %", part=p and p/100}
  end
  local pct = n > 0 and math.floor(somme/n + 0.5) or nil
  local etat = e.mouvement and "En mouvement" or e.engage and "Engagés" or "Désengagés"
  return {etat=etat, niveau=e.engage and "ok" or "arret", info=pct and ("Réserve : "..pct.." %") or "Réserve illisible",
    pct=pct, valeurs=valeurs,
    actions = e.mouvement and {} or {e.engage and {"Désengager", "desengager"} or {"Engager", "engager"}}}
end
local function commanderHub(action)
  local M = require("misterart_e2pz")
  local e = M.lire()
  if e and not e.mouvement and ((action == "engager" and not e.engage) or (action == "desengager" and e.engage)) then M.basculer() end
end

---------------------------------------------------------------- laboratoire (consultation seulement)
local function nomPlante(s)
  for _,p in ipairs({"^Graines de ", "^Graine de ", "^Graines d'", "^Graine d'", "^Graines ", "^Graine ", " Seeds$", " Seed$"}) do s = s:gsub(p, "") end
  return s
end

local function analyseur(nom)
  local ok, a, b, c = pcall(component.agricraft_peripheral[nom])
  if ok then return a, b, c end
end

local function records()
  local liste = {}
  local f = io.open("/etc/labo.cfg", "r")
  if not f then return liste end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" then
    for nom,r in pairs(t) do
      if type(r) == "table" and tonumber(r.total) then
        liste[#liste+1] = {nom=tostring(nom), total=r.total, g=r.g, r=r.r, f=r.f}
      end
    end
  end
  table.sort(liste, function(a, b) if a.total == b.total then return a.nom < b.nom end return a.total > b.total end)
  while #liste > 5 do table.remove(liste) end
  return liste
end

local function etatLabo()
  local etatApp, graine, pct, stats = "attente", nil, nil, nil
  if R.labo then                                   -- application ouverte : c'est elle qui sait
    etatApp, graine, pct, stats = R.labo.state, R.labo.seed, R.labo.pct, R.labo.stats
  else
    local s = analyseur("getSpecimen")
    if type(s) == "string" and s ~= "" and s ~= "Air" and not s:find("air.name", 1, true) then
      graine = s
      if analyseur("isAnalyzed") then
        local g, r, f = analyseur("getSpecimenStats")
        etatApp, stats = "resultat", {tonumber(g) or 0, tonumber(r) or 0, tonumber(f) or 0}
      else etatApp = "graine" end
    end
  end
  local t = {actions={}, valeurs={}, labo={records=records()}}
  local eau
  local Res = package.loaded.misterart_reservoir
  if Res and Res.configure() and Res.etat then eau = {pct=math.floor(Res.etat.pct + 0.5), pompe=Res.pompe, auto=Res.auto} end
  t.eau = eau
  if graine then t.labo.graine = nomPlante(graine) end
  if etatApp == "analyse" then
    t.etat, t.niveau, t.info = "Analyse "..(pct or 0).." %", "arret", t.labo.graine
    t.labo.pct = pct or 0
  elseif etatApp == "resultat" and stats then
    t.etat, t.niveau, t.info, t.labo.stats = "Analyse terminée", "ok", t.labo.graine, {stats[1], stats[2], stats[3]}
  elseif etatApp == "echec" then t.etat, t.niveau, t.info = "Analyse ratée", "alerte", "Retirer puis remettre la graine"
  elseif etatApp == "graine" then t.etat, t.niveau, t.info = "Graine déposée", "arret", "Ouvrir l'appli Laboratoire"
  else t.etat, t.niveau, t.info = "En attente", "eteint", "Aucune graine" end
  if eau and eau.pct < 5 then t.niveau, t.info = "alerte", "ALERTE : le réservoir se vide !" end
  return t
end

---------------------------------------------------------------- envoi et réception
local MACHINES = {
  reacteur = {composant="br_reactor", etat=etatReacteur,
    commander=function(action) if action == "marche" or action == "arret" then commander(action == "marche") end end},
  porte = {composant="stargate", etat=etatPorte, commander=commanderPorte},
  eclairage = lampes(ECLAIRAGE),
  arc = lampes(ARC),
  labo = {composant="agricraft_peripheral", etat=etatLabo, commander=function() end},
  compresseur = {etat=etatComp, commander=commanderComp, presente=presenteComp},
  -- seul l'ordinateur qui LIT le hub (Carte de débogueur) l'annonce au central
  hub = {etat=etatHub, commander=commanderHub,
    presente=function() return component.isAvailable("zpmhub") and component.isAvailable("debug") and require("misterart_e2pz").trouve() end},
}

local function presente(m)
  if m.presente then return m.presente() end
  return component.isAvailable(m.composant)
end

-- La porte est lente à interroger : on ne la relit que toutes les 10 s, ou quand elle
-- signale un changement, et on n'envoie que toutes les 4 à 6 s. Son écran reste réactif.
local porteLue, porteRelue, porteEnvoyee, porteChangee = nil, -100, -100, true
local SIGNAUX = {"stargate_open", "stargate_close", "stargate_incoming_wormhole", "stargate_wormhole_closed_fully", "stargate_failed"}
local function changement() porteChangee = true end

local function envoyer(maintenant)
  if not component.isAvailable("modem") then return end
  for id,m in pairs(MACHINES) do
    if presente(m) then
      pcall(function()
        local etat
        if id == "porte" then
          local t, urgent = computer.uptime(), maintenant or porteChangee
          if not urgent and t - porteEnvoyee < 4 then return end
          if urgent or t - porteRelue >= 10 then
            porteLue, porteRelue, porteChangee = serialization.serialize(m.etat()), t, false
          end
          etat, porteEnvoyee = porteLue, t
        else
          etat = serialization.serialize(m.etat())
        end
        component.modem.broadcast(PORT_ETAT, MARQUE, "etat", id, etat)
      end)
    end
  end
end

local function recevoir(_, _, emetteur, port, _, marque, genre, id, action)
  if port ~= PORT or marque ~= MARQUE then return end
  if genre == "blague" then if R.surBlague then R.surBlague() end return end
  if genre == "maj" then if R.surMaj then R.surMaj(emetteur) end return end
  if genre == "lumieres" then
    if LAMPES[id] and type(action) == "string" and presente(MACHINES[id]) then pcall(fusionner, id, action, emetteur) end
    return
  end
  if genre == "e2pzdemande" then        -- un autre ordinateur veut les chiffres du hub
    if component.isAvailable("debug") then
      local e = require("misterart_e2pz").lire()
      if e and e.local_ then pcall(component.modem.send, emetteur, PORT, MARQUE, "e2pzdonnees", serialization.serialize(e)) end
    end
    return
  end
  if genre == "e2pzdonnees" then
    if type(id) == "string" then require("misterart_e2pz").recu(id) end
    return
  end
  if genre ~= "ordre" then return end
  local m = MACHINES[id]
  if m and presente(m) then
    pcall(m.commander, action)
    pcall(envoyer, true)
  end
end

-- la blague part sur tous les ordinateurs de la base en même temps
function R.diffuserBlague()
  if not component.isAvailable("modem") then return end
  local modem = component.modem
  if modem.isWireless() then modem.setStrength(400) end
  pcall(modem.broadcast, PORT, MARQUE, "blague")
end

---------------------------------------------------------------- mise à jour de toute la base
function R.diffuserMaj()
  if not component.isAvailable("modem") then return false end
  local modem = component.modem
  if modem.isWireless() then modem.setStrength(400) end
  return (pcall(modem.broadcast, PORT, MARQUE, "maj"))
end

local function mesMachines()
  local ids = {}
  for id,m in pairs(MACHINES) do if presente(m) then ids[#ids+1] = id end end
  return ids
end

R.mesMachines = mesMachines

-- « ids » : les machines de cet ordinateur ; « statut » : où en est sa mise à jour
function R.annoncerMaj(central, statut)
  if not central or not component.isAvailable("modem") then return end
  pcall(component.modem.send, central, PORT, MARQUE, "majetat", serialization.serialize(mesMachines()), statut)
end

-- réservoir d'eau, pompe et écrans en plus
local function reservoir()
  if not component.isAvailable("debug") then return nil end
  local M = require("misterart_reservoir")
  return M.configure() and M or nil
end
local tourEcrans = 0
local function fond()
  pcall(function()
    local M = reservoir()
    if M then M.avancer(3) M.regler() end
  end)
  pcall(function()
    if component.isAvailable("debug") and component.isAvailable("zpmhub") then require("misterart_e2pz").chercher(6) end
  end)
  tourEcrans = tourEcrans + 1
  if tourEcrans % 4 == 0 then
    pcall(function()
      if next(require("misterart_reglages").lire().ecrans) then require("misterart_ecrans").rafraichir() end
    end)
  end
end
local function couperPompe()
  local M = package.loaded.misterart_reservoir
  if M and M.configure() then pcall(M.couper) end
end

local minuterieFond
function R.couper() pcall(couperComp) pcall(couperPompe) end

-- démarre dès qu'il y a une carte réseau : la machine peut être installée ensuite
local listeEnvoyee = -100
local function rappelerListes()
  if computer.uptime() - listeEnvoyee < 10 then return end
  listeEnvoyee = computer.uptime()
  for id in pairs(LAMPES) do if presente(MACHINES[id]) then diffuserListe(id) end end
end

function R.demarrer()
  if not minuterieFond then                  -- même sans carte réseau
    minuterieFond = event.timer(0.5, fond, math.huge)
    event.listen("shutdown", couperPompe)
  end
  if minuterie or not component.isAvailable("modem") then return end
  local modem = component.modem
  modem.open(PORT)
  if modem.isWireless() then modem.setStrength(400) end
  event.listen("modem_message", recevoir)
  event.listen("shutdown", couperComp)
  for _,n in ipairs(SIGNAUX) do event.listen(n, changement) end
  surveillance = event.timer(0.5, function() pcall(reglerComp) end, math.huge)
  minuterie = event.timer(2, function() pcall(envoyer) pcall(rappelerListes) end, math.huge)
end

function R.arreter()
  if minuterieFond then
    event.cancel(minuterieFond) minuterieFond = nil
    event.ignore("shutdown", couperPompe)
    couperPompe()
  end
  if not minuterie then return end
  event.cancel(minuterie)
  event.ignore("modem_message", recevoir)
  event.cancel(surveillance)
  event.ignore("shutdown", couperComp)
  for _,n in ipairs(SIGNAUX) do event.ignore(n, changement) end
  pcall(couperComp)
  minuterie = nil
end

return R
--@@FIN
--@@FICHIER /usr/lib/misterart_maj.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Misterart OS : mise à jour du système, lancée depuis le Centre de contrôle
local component = require("component")
local computer = require("computer")
local serialization = require("serialization")

local M = {}
M.URL = "https://raw.githubusercontent.com/realmisterart-eng/misterart-os/main/leger.lua"
local FICHIER, ATTENTE = "/home/installation.lua", "/home/installation.tmp"
local MARQUE = "/etc/misterart_maj"                -- ce qu'il faut annoncer après le redémarrage

local function ecran(ligne, couleur)
  local g = component.gpu
  if g.setActiveBuffer then pcall(g.setActiveBuffer, 0) end
  g.setResolution(160, 50)
  g.setBackground(0x000080) g.fill(1, 1, 160, 50, " ")
  local function c(y, s, fg) g.setForeground(fg) g.set(1 + math.floor((160 - require("unicode").len(s))/2), y, s) end
  c(22, "Mise à jour du système", 0xFFFFFF)
  c(26, ligne, couleur or 0xC3C3C3)
  c(30, "N'éteins pas l'ordinateur.", 0xFFDB00)
end

-- le fichier doit être arrivé en entier : il se termine toujours par la même ligne
local function telecharger()
  local ok = pcall(function()
    local reponse = require("internet").request(M.URL)
    local f = assert(io.open(ATTENTE, "w"))
    local taille, fin = 0, ""
    for morceau in reponse do
      assert(f:write(morceau))
      taille = taille + #morceau
      fin = (fin..morceau):sub(-32)
    end
    f:close()
    assert(taille > 2000 and fin:match("%-%-@@LEGER%s*$"), "fichier incomplet")
  end)
  if ok then
    os.remove(FICHIER)
    ok = os.rename(ATTENTE, FICHIER) and true or false
  end
  if not ok then os.remove(ATTENTE) end
  return ok
end

-- annoncer(statut) prévient le central ; renvoie "plus tard" si la porte n'est pas au repos
function M.executer(central, annoncer, couper)
  if component.isAvailable("stargate") then
    local ok, etat = pcall(component.stargate.getGateStatus)
    if not ok or etat ~= "idle" then annoncer("attente") return "plus tard" end
  end
  if not component.isAvailable("internet") then annoncer("internet") return "échec" end
  annoncer("telecharge")
  ecran("Téléchargement de la nouvelle version...")
  if not telecharger() then
    annoncer("echec")
    ecran("Téléchargement impossible : rien n'a été changé.", 0xFF9200)
    return "échec"
  end
  local f = io.open(MARQUE, "w")
  if f then f:write(serialization.serialize({central=central, ok=false})) f:close() end
  annoncer("redemarre")
  ecran("Redémarrage...")
  if couper then pcall(couper) end                 -- le compresseur ne reste pas en marche
  computer.shutdown(true)
  return "redémarre"
end

-- à l'allumage, avant tout le reste : installer le fichier téléchargé
function M.installer()
  local f = io.open(MARQUE, "r")
  if not f then return end
  f:close()
  local programme = loadfile(FICHIER)
  if programme then pcall(programme, "auto") end   -- redémarre si tout va bien
  os.remove(FICHIER)
end

-- après le redémarrage : ce qu'il faut répondre au central (une seule fois)
function M.bilan()
  local f = io.open(MARQUE, "r")
  if not f then return nil end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  os.remove(MARQUE)
  if not ok or type(t) ~= "table" then return nil end
  return t.central, t.ok and "ajour" or "echec"
end
return M
--@@FIN
--@@FICHIER /usr/lib/misterart_e2pz.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Fenêtre des E2PZ : lecture du hub et dessin (colonnes 41 à 120, lignes 2 à 40)
local component = require("component")
local unicode = require("unicode")
local computer = require("computer")
local M = {}
local PLEIN = 4398046511104          -- capacité d'un E2PZ (réglage d'origine de Just Stargate)
local dessins

-- Just Stargate 4.11 ne donne à OpenComputers que « toggleSlots » : les chiffres sont lus
-- par la Carte de débogueur, ou demandés à l'ordinateur qui en a une.
local serialization = require("serialization")
local SAVE = "/etc/e2pz.cfg"
local pos, cherche, garde, lu = nil, nil, nil, -10
local distant, recuLe, demandeLe, pause = nil, -100, -100, 0

local function plat(v)                     -- enlève les enveloppes {type, value}
  if type(v) ~= "table" then return v end
  if type(v.type) == "number" and v.value ~= nil then return plat(v.value) end
  local t = {}
  for k,x in pairs(v) do t[k] = plat(x) end
  return t
end
local function hubEn(w, x, y, z)
  local ok, n = pcall(w.getTileNBT, x, y, z)
  if not ok or type(n) ~= "table" then return nil end
  n = plat(n)
  if type(n) == "table" and n.itemStackHandler and n.energyStorage then return n end
end
local function position()
  if pos then return pos end
  local f = io.open(SAVE, "r")
  if not f then return nil end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" and #t == 3 then pos = t end
  return pos
end
function M.trouve() return position() ~= nil end
-- cherche le hub autour de l'ordinateur puis autour des joueurs, quelques blocs à la fois
function M.chercher(n)
  if position() or not component.isAvailable("debug") or computer.uptime() < pause then return end
  local d = component.debug
  if not cherche then
    local centres = {{math.floor(d.getX()), math.floor(d.getY()), math.floor(d.getZ())}}
    pcall(function()
      for _,nom in ipairs(d.getPlayers()) do
        local x, y, z = d.getPlayer(nom).getPosition()
        if x then centres[#centres+1] = {math.floor(x), math.floor(y), math.floor(z)} end
      end
    end)
    local autour = {}
    for x=-5,5 do for y=-3,3 do for z=-5,5 do autour[#autour+1] = {x, y, z, x*x+y*y+z*z} end end end
    table.sort(autour, function(a, b) return a[4] < b[4] end)
    local liste, vus = {}, {}
    for _,c in ipairs(centres) do
      for _,p in ipairs(autour) do
        local q = {c[1]+p[1], c[2]+p[2], c[3]+p[3]}
        local cle = table.concat(q, ",")
        if not vus[cle] then vus[cle] = true liste[#liste+1] = q end
      end
    end
    cherche = {i=0, liste=liste}
  end
  local w = d.getWorld()
  for _=1,n do
    cherche.i = cherche.i + 1
    local p = cherche.liste[cherche.i]
    if not p then cherche, pause = nil, computer.uptime() + 15 return end
    local x, y, z = p[1], p[2], p[3]
    if hubEn(w, x, y, z) then
      pos, cherche = {x, y, z}, nil
      local f = io.open(SAVE, "w")
      if f then f:write(serialization.serialize(pos)) f:close() end
      return
    end
  end
end

local function lireLocal()
  local p = position()
  if not p then return nil end
  if computer.uptime() - lu < 0.9 then return garde end
  lu = computer.uptime()
  local n = hubEn(component.debug.getWorld(), p[1], p[2], p[3])
  if not n then
    garde, pos, cherche = nil, nil, nil
    local f = io.open(SAVE, "w")
    if f then f:write("") f:close() end
    return nil
  end
  local mouvement = n.isAnimating == 1 or n.isAnimating == true
  local haut = n.isSlidingUp == 1 or n.isSlidingUp == true
  local e = {local_=true, mouvement=mouvement, haut=haut, engage=not mouvement and not haut, present={}, pct={}}
  local items = {}
  for _,it in pairs(n.itemStackHandler.Items or {}) do
    if type(it) == "table" and tonumber(it.Slot) then items[math.floor(it.Slot)+1] = it end
  end
  local taille = 3
  if tonumber(n.itemStackHandler.Size) then taille = math.floor(n.itemStackHandler.Size) end
  e.taille = taille == 1 and 1 or 3
  local total, nombre = 0, 0
  for i=1,e.taille do
    local it = items[i]
    e.present[i] = it ~= nil
    if it then
      local q = tonumber(it.tag and (it.tag.longEnergy or it.tag.energy)) or 0
      total, nombre = total + q, nombre + 1
      e.pct[i] = math.max(0, math.min(100, math.floor(100*q/PLEIN + 0.5)))
    end
  end
  e.total = nombre > 0 and total or nil
  garde = e
  return e
end

-- chiffres envoyés par l'ordinateur du hub
function M.recu(paquet)
  local ok, e = pcall(serialization.unserialize, paquet)
  if ok and type(e) == "table" and type(e.present) == "table" and type(e.pct) == "table" then
    e.local_, e.taille = nil, e.taille == 1 and 1 or 3
    distant, recuLe = e, computer.uptime()
  end
end

function M.disponible() return component.isAvailable("zpmhub") end

function M.lire()
  if not M.disponible() then return nil end
  if component.isAvailable("debug") then return lireLocal() end
  if component.isAvailable("modem") and computer.uptime() - demandeLe >= 2 then
    demandeLe = computer.uptime()
    local modem = component.modem
    pcall(modem.open, 4210)
    if modem.isWireless() then pcall(modem.setStrength, 400) end
    pcall(modem.broadcast, 4210, "MOS1", "e2pzdemande")
  end
  if computer.uptime() - recuLe < 8 then return distant end
end

-- consommation : ce qui sort du hub, mesuré sur au moins une seconde de jeu
local avant, conso
function M.mesurer(e)
  if not e or not e.total then avant, conso = nil, nil return nil end
  local t = computer.uptime()
  if not avant then avant = {t=t, total=e.total}
  elseif t - avant.t >= 1 then
    conso = math.max(0, math.floor((avant.total - e.total)/((t - avant.t)*20) + 0.5))
    avant = {t=t, total=e.total}
  end
  return conso
end

function M.consommation(gpu, e)
  if not e then return end
  local s = "--"
  if e.total then
    s = conso and (tostring(conso):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "").." RF/t") or "mesure..."
  end
  gpu.setBackground(0x000000)
  gpu.setForeground(0x969696) gpu.set(87, 35, "Consommation :")
  gpu.setForeground(e.total and 0xFFFFFF or 0x969696)
  gpu.set(102, 35, s..string.rep(" ", 17 - unicode.len(s)))
  gpu.setForeground(0xFFFFFF)
end

function M.signature(e)              -- change dès qu'il faut redessiner
  if not e then return "absent" end
  local t = {tostring(e.mouvement), tostring(e.haut), tostring(e.total and math.floor(e.total/1e9))}
  for i=1,e.taille do t[#t+1] = tostring(e.present[i])..tostring(e.pct[i]) end
  return table.concat(t, ";")
end

function M.basculer()
  if M.disponible() then pcall(component.zpmhub.toggleSlots) end
end

local function energie(n)
  if n >= 1e9 then
    local s = tostring(math.floor(n/1e9))
    s = s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")
    return s.." milliards RF"
  end
  return math.floor(n).." RF"
end

-- dessin en points fins
local function image(gpu, liste, ox, oy)
  for _,r in ipairs(liste) do
    local s = r[5]:gsub("%x%x", function(hexa)
      local n = tonumber(hexa, 16)
      return n == 0 and " " or unicode.char(0x2800 + n)
    end)
    gpu.setForeground(r[3]) gpu.setBackground(r[4])
    gpu.set(ox + r[1], oy + r[2], s)
  end
end

function M.dessiner(gpu, e)
  dessins = dessins or require("misterart_e2pz_dessins")
  local function texte(x, y, s, fg, bg)
    gpu.setForeground(fg or 0xFFFFFF) gpu.setBackground(bg or 0x000000) gpu.set(x, y, s)
  end
  local function centre(c, y, s, fg) texte(c - unicode.len(s)//2, y, s, fg) end
  local BLEU = 0x66B6FF
  gpu.setBackground(0x000000)
  gpu.fill(41, 2, 80, 39, " ")
  texte(41, 2, "┌"..string.rep("─", 78).."┐", BLEU)
  for y=3,39 do texte(41, y, "│", BLEU) texte(120, y, "│", BLEU) end
  texte(41, 40, "└"..string.rep("─", 78).."┘", BLEU)
  if not e then
    centre(81, 20, "En attente des chiffres du PC du HUB…", 0xFFB600)
    return
  end
  texte(44, 2, e.taille == 1 and " SLOT E2PZ (TAU'RI) " or " HUB D'E2PZ DES ANCIENS ", 0x000000, BLEU)

  if e.taille == 3 then
    -- vue de dessus : chaque emplacement montre son E2PZ, ou un trou s'il est vide
    local base = e.engage and dessins.hubOn or dessins.hubOff
    image(gpu, base, 56, 3)
    for k=1,3 do
      if not e.present[k] then image(gpu, dessins[(e.engage and "trouOn" or "trouOff")..k], 56, 3) end
    end
  end

  local centres = e.taille == 1 and {81} or {57, 81, 105}
  local oy = e.taille == 1 and 14 or 21
  for i,c in ipairs(centres) do
    if e.present[i] then
      image(gpu, e.engage and dessins.cristalOn or dessins.cristalOff, c-7, oy)
      local s = "E2PZ "..i.." : "..(e.pct[i] and (e.pct[i].." %") or "-- %")
      centre(c, oy+13, s, e.pct[i] and 0x66FF40 or 0x969696)
    else
      centre(c, oy+13, "E2PZ "..i.." : vide", 0x969696)
    end
  end

  texte(45, 35, "Énergie totale :", 0x969696)
  if e.total then texte(62, 35, energie(e.total))
  elseif e.mouvement then texte(62, 35, "emplacements en mouvement...", 0xFFB600)
  else texte(62, 35, "illisible (désengagés)", 0x969696) end
  local nombre, somme = 0, 0
  for i=1,e.taille do
    if e.pct[i] then nombre, somme = nombre + 1, somme + e.pct[i] end
  end
  texte(45, 36, string.rep("▀", 72), 0x2D2D2D)
  local plein = nombre > 0 and math.floor(72*somme/nombre/100 + 0.5) or 0
  if plein > 0 then texte(45, 36, string.rep("▀", plein), 0x66FF40) end
  gpu.setForeground(0xFFFFFF) gpu.setBackground(0x000000)
end

return M
--@@FIN
--@@FICHIER /usr/lib/misterart_e2pz_dessins.lua
-- Dessins des E2PZ, créés par LeMisterart et IA Claude
return {
 hubOn={
  {8,0,0x996D40,0x000000,"60"},
  {9,0,0x662400,0x000000,"f4"},
  {10,0,0x662400,0x996D40,"e4f6f6f6f6e6e4c0"},
  {18,0,0x664900,0x996D40,"a4e4e4e4e4e4e4e4e4e4e4e4e4e484"},
  {33,0,0x662400,0x996D40,"e0e4f6f6f6f6e6ec"},
  {41,0,0x996D40,0x000000,"2440"},
  {5,1,0x996D40,0x000000,"80"},
  {6,1,0x662400,0x000000,"f4"},
  {7,1,0x662400,0x996D40,"f6"},
  {8,1,0x140800,0x662400,"60"},
  {9,1,0xCC4900,0x140800,"f4f6f6f6b0f6f6e6"},
  {17,1,0x140800,0x662400,"84"},
  {18,1,0x996D40,0x662400,"08"},
  {19,1,0x662400,0x996D40,"ee"},
  {20,1,0x996D40,0x664900,"84"},
  {21,1,0x664900,0x664900,"0000000000000000"},
  {29,1,0x996D40,0x664900,"8014"},
  {31,1,0x662400,0x996D40,"f6"},
  {32,1,0x140800,0x662400,"80"},
  {33,1,0xCC4900,0x662400,"e0"},
  {34,1,0xCC4900,0x140800,"f6f6f6b0f6f6e6"},
  {41,1,0x140800,0x662400,"84"},
  {42,1,0x996D40,0x662400,"08"},
  {43,1,0x662400,0x996D40,"ee"},
  {44,1,0x996D40,0x000000,"84"},
  {3,2,0x996D40,0x000000,"c0f4"},
  {5,2,0x662400,0x996D40,"f4"},
  {6,2,0x140800,0x662400,"80"},
  {7,2,0xCC4900,0x140800,"e0"},
  {8,2,0x140800,0xCC4900,"84"},
  {9,2,0xFF9200,0xCC4900,"fe"},
  {10,2,0x140800,0xFF9200,"60"},
  {11,2,0xFFDB00,0x140800,"ededa8ed"},
  {15,2,0x140800,0xFF9200,"2240"},
  {17,2,0x140800,0xCC4900,"60"},
  {18,2,0xCC4900,0x140800,"e4"},
  {19,2,0x140800,0x662400,"84"},
  {20,2,0x996D40,0x662400,"08"},
  {21,2,0x996D40,0x664900,"a2"},
  {22,2,0x664900,0x664900,"000000000000"},
  {28,2,0x996D40,0x664900,"a0"},
  {29,2,0x662400,0x996D40,"f5"},
  {30,2,0x140800,0x662400,"80"},
  {31,2,0xCC4900,0x140800,"e0dc"},
  {33,2,0x140800,0xFF9200,"4060"},
  {35,2,0xFFDB00,0x140800,"ededa8ed"},
  {39,2,0x140800,0xFF9200,"2240"},
  {41,2,0x140800,0xCC4900,"60"},
  {42,2,0xCC4900,0x140800,"e4"},
  {43,2,0x140800,0x662400,"84"},
  {44,2,0x996D40,0x662400,"08"},
  {45,2,0x996D40,0x000000,"b2c4"},
  {0,3,0x996D40,0x000000,"80e0fe"},
  {3,3,0x664900,0x996D40,"74"},
  {4,3,0x662400,0x996D40,"f8"},
  {5,3,0x140800,0x662400,"b0"},
  {6,3,0xCC4900,0x140800,"fe"},
  {7,3,0xFF9200,0xCC4900,"fe"},
  {8,3,0x140800,0xFF9200,"60"},
  {9,3,0xFFDB00,0x140800,"e4"},
  {10,3,0x140800,0xFFDB00,"846024"},
  {13,3,0xFFDB00,0x140800,"d8"},
  {14,3,0x140800,0xFFDB00,"8460"},
  {16,3,0xFFDB00,0x140800,"e5"},
  {17,3,0x140800,0xFF9200,"84"},
  {18,3,0xCC4900,0xFF9200,"08"},
  {19,3,0xFF9200,0xCC4900,"44"},
  {20,3,0xCC4900,0x140800,"46"},
  {21,3,0x662400,0x662400,"00"},
  {22,3,0x664900,0x996D40,"78"},
  {23,3,0x664900,0x664900,"00000000"},
  {27,3,0x996D40,0x664900,"80"},
  {28,3,0x662400,0x996D40,"f8"},
  {29,3,0x140800,0x662400,"b0"},
  {30,3,0xCC4900,0x140800,"fe"},
  {31,3,0xFF9200,0xCC4900,"f4"},
  {32,3,0x140800,0xFF9200,"60"},
  {33,3,0xFFDB00,0x140800,"f5"},
  {34,3,0x140800,0xFFDB00,"22c024"},
  {37,3,0xFFDB00,0x140800,"d8"},
  {38,3,0x140800,0xFFDB00,"84801c"},
  {41,3,0xFFDB00,0x140800,"dc"},
  {42,3,0x140800,0xFF9200,"40"},
  {43,3,0xFF9200,0xCC4900,"e6"},
  {44,3,0xCC4900,0x140800,"46"},
  {45,3,0x662400,0x662400,"00"},
  {46,3,0x664900,0x996D40,"60"},
  {47,3,0x000000,0x996D40,"08"},
  {48,3,0x996D40,0x000000,"c440"},
  {0,4,0x996D40,0x996D40,"00"},
  {1,4,0x664900,0x996D40,"be"},
  {2,4,0x664900,0x664900,"00"},
  {3,4,0x996D40,0x664900,"b8"},
  {4,4,0x662400,0x662400,"00"},
  {5,4,0x140800,0x662400,"f8"},
  {6,4,0x140800,0xCC4900,"c0"},
  {7,4,0x140800,0xFF9200,"c0"},
  {8,4,0xFFDB00,0x140800,"38"},
  {9,4,0x140800,0xFFDB00,"c0"},
  {10,4,0xFFFF80,0x140800,"310a"},
  {12,4,0xFF2400,0x140800,"f6f6"},
  {14,4,0x140800,0xFFFF80,"ee"},
  {15,4,0xFFFF80,0x140800,"0e"},
  {16,4,0x140800,0xFFDB00,"c0f8"},
  {18,4,0x140800,0xFF9200,"c0c0"},
  {20,4,0x140800,0xCC4900,"f8"},
  {21,4,0x662400,0x662400,"00"},
  {22,4,0x996D40,0x662400,"b8"},
  {23,4,0x664900,0x664900,"00000000"},
  {27,4,0x996D40,0x664900,"b8"},
  {28,4,0x662400,0x662400,"00"},
  {29,4,0x140800,0x662400,"f8"},
  {30,4,0x140800,0xCC4900,"c0"},
  {31,4,0x140800,0xFF9200,"c0"},
  {32,4,0xFFDB00,0x140800,"38"},
  {33,4,0x140800,0xFFDB00,"c0f0"},
  {35,4,0xFFFF80,0x140800,"56"},
  {36,4,0xFF2400,0x140800,"f5f6"},
  {38,4,0x140800,0xFFFF80,"e6"},
  {39,4,0xFFFF80,0x140800,"76"},
  {40,4,0x140800,0xFFDB00,"c6c0"},
  {42,4,0xFF9200,0x140800,"38"},
  {43,4,0x140800,0xFF9200,"c0"},
  {44,4,0x140800,0xCC4900,"f8"},
  {45,4,0x140800,0x662400,"40"},
  {46,4,0x996D40,0x662400,"b8"},
  {47,4,0x664900,0x664900,"00"},
  {48,4,0x996D40,0x664900,"88"},
  {49,4,0x996D40,0x996D40,"00"},
  {0,5,0x996D40,0x000000,"08"},
  {1,5,0x000000,0x996D40,"40"},
  {2,5,0x996D40,0x664900,"c4b8"},
  {4,5,0x662400,0x662400,"00"},
  {5,5,0x140800,0x662400,"b8"},
  {6,5,0xFF9200,0xCC4900,"b8"},
  {7,5,0xFF9200,0xFF9200,"00"},
  {8,5,0xFFDB00,0x140800,"b8"},
  {9,5,0xFFDB00,0xFFDB00,"00"},
  {10,5,0xFFFF80,0x140800,"7884"},
  {12,5,0x140800,0xFF2400,"c0c0"},
  {14,5,0xFFFF80,0x140800,"60"},
  {15,5,0x140800,0xFFFF80,"78"},
  {16,5,0xFFDB00,0xFFDB00,"00"},
  {17,5,0x140800,0xFFDB00,"b8"},
  {18,5,0xFF9200,0xFF9200,"00"},
  {19,5,0xCC4900,0xFF9200,"b8"},
  {20,5,0x140800,0xCC4900,"b8"},
  {21,5,0x662400,0x662400,"00"},
  {22,5,0x996D40,0x662400,"b8"},
  {23,5,0x664900,0x664900,"00000000"},
  {27,5,0x996D40,0x664900,"b8"},
  {28,5,0x662400,0x662400,"00"},
  {29,5,0x140800,0x662400,"b8"},
  {30,5,0xCC4900,0xCC4900,"00"},
  {31,5,0xFF9200,0xFF9200,"00"},
  {32,5,0xFFDB00,0x140800,"b8"},
  {33,5,0xFFDB00,0xFFDB00,"00"},
  {34,5,0x140800,0xFFDB00,"38"},
  {35,5,0x140800,0xFFFF80,"d8"},
  {36,5,0x140800,0xFF2400,"84c0"},
  {38,5,0xFFFF80,0x140800,"e0"},
  {39,5,0x140800,0xFFFF80,"c0"},
  {40,5,0xFFDB00,0x140800,"f8"},
  {41,5,0xFFDB00,0xFFDB00,"00"},
  {42,5,0xFF9200,0x140800,"b8"},
  {43,5,0xFF9200,0xFF9200,"00"},
  {44,5,0x140800,0xCC4900,"b8"},
  {45,5,0x662400,0x662400,"00"},
  {46,5,0x996D40,0x662400,"b8"},
  {47,5,0x996D40,0x664900,"e0"},
  {48,5,0x000000,0x996D40,"80fe"},
  {2,6,0x000000,0x996D40,"c4"},
  {3,6,0x996D40,0x664900,"e6"},
  {4,6,0x662400,0x996D40,"38"},
  {5,6,0x140800,0x662400,"18"},
  {6,6,0x140800,0xCC4900,"c4"},
  {7,6,0xCC4900,0xFF9200,"40"},
  {8,6,0x140800,0xFF9200,"88"},
  {9,6,0x140800,0xFFDB00,"624a"},
  {11,6,0xFFDB00,0x140800,"eeeda8f5ee"},
  {16,6,0x140800,0xFFDB00,"d4"},
  {17,6,0xFF9200,0x140800,"be"},
  {18,6,0xCC4900,0xFF9200,"80"},
  {19,6,0x140800,0xCC4900,"80fc"},
  {21,6,0x996D40,0x662400,"80"},
  {22,6,0xFF9200,0x996D40,"c0"},
  {23,6,0xFF9200,0x664900,"40"},
  {24,6,0x66B6FF,0x664900,"c0c0"},
  {26,6,0x996D40,0x664900,"40"},
  {27,6,0xFF9200,0x664900,"c0"},
  {28,6,0x662400,0x996D40,"38"},
  {29,6,0x140800,0x662400,"18"},
  {30,6,0x140800,0xCC4900,"c4"},
  {31,6,0xCC4900,0xFF9200,"c4"},
  {32,6,0x140800,0xFF9200,"08"},
  {33,6,0x140800,0xFFDB00,"e254"},
  {35,6,0xFFDB00,0x140800,"f6eda8f5f6"},
  {40,6,0x140800,0xFFDB00,"62"},
  {41,6,0xFF9200,0x140800,"b5"},
  {42,6,0xFF9200,0xFF9200,"00"},
  {43,6,0x140800,0xFF9200,"80"},
  {44,6,0x140800,0xCC4900,"fc"},
  {45,6,0x996D40,0x662400,"80"},
  {46,6,0x664900,0x996D40,"08"},
  {47,6,0x000000,0x996D40,"e0"},
  {3,7,0x996D40,0x000000,"18"},
  {4,7,0x000000,0x996D40,"40"},
  {5,7,0x996D40,0x662400,"e6"},
  {6,7,0x662400,0x662400,"00"},
  {7,7,0x662400,0x140800,"ca"},
  {8,7,0xCC4900,0x140800,"be"},
  {9,7,0xCC4900,0xFF9200,"40"},
  {10,7,0x140800,0xFF9200,"08"},
  {11,7,0xFF9200,0x140800,"ededa8edf5"},
  {16,7,0xCC4900,0xFF9200,"80"},
  {17,7,0x140800,0xCC4900,"88f6"},
  {19,7,0x662400,0x140800,"fe"},
  {20,7,0x996D40,0x662400,"a0"},
  {21,7,0x664900,0x996D40,"f5"},
  {22,7,0x664900,0xFF9200,"f6"},
  {23,7,0x66B6FF,0x996D40,"fe"},
  {24,7,0x66B6FF,0x66B6FF,"0000"},
  {26,7,0x996D40,0x66B6FF,"08"},
  {27,7,0x996D40,0xFF9200,"f6"},
  {28,7,0x664900,0xFF9200,"fe"},
  {29,7,0x996D40,0x662400,"a2"},
  {30,7,0x662400,0x662400,"00"},
  {31,7,0x662400,0x140800,"ce"},
  {32,7,0x140800,0xCC4900,"ce"},
  {33,7,0xCC4900,0xFF9200,"c4"},
  {34,7,0x140800,0xFF9200,"08"},
  {35,7,0xFF9200,0x140800,"ededa8edf5"},
  {40,7,0xCC4900,0xFF9200,"80"},
  {41,7,0x140800,0xCC4900,"88"},
  {42,7,0x140800,0xFF9200,"f6"},
  {43,7,0x662400,0x140800,"fe"},
  {44,7,0x996D40,0x662400,"a0fe"},
  {46,7,0x000000,0x996D40,"f4"},
  {4,8,0x996D40,0x000000,"08"},
  {5,8,0x000000,0x996D40,"44"},
  {6,8,0x662400,0x996D40,"28"},
  {7,8,0x996D40,0x662400,"2440"},
  {9,8,0x662400,0xCC4900,"e6"},
  {10,8,0x140800,0xFF9200,"e4e4e4"},
  {13,8,0xFF9200,0x140800,"18"},
  {14,8,0x140800,0xFF9200,"e4e4"},
  {16,8,0x662400,0xCC4900,"f4"},
  {17,8,0x662400,0x140800,"fe"},
  {18,8,0x996D40,0x662400,"6014"},
  {20,8,0x664900,0x996D40,"7e"},
  {21,8,0x996D40,0x664900,"602c"},
  {23,8,0x662400,0x66B6FF,"e6"},
  {24,8,0x996D40,0x66B6FF,"c0c0"},
  {26,8,0x662400,0x66B6FF,"f4"},
  {27,8,0x662400,0x996D40,"dc"},
  {28,8,0x996D40,0x664900,"24c0"},
  {30,8,0x664900,0x996D40,"ee"},
  {31,8,0x996D40,0x662400,"2440"},
  {33,8,0x662400,0x140800,"ee"},
  {34,8,0x140800,0xCC4900,"e4"},
  {35,8,0x140800,0xFF9200,"e4e4"},
  {37,8,0xFF9200,0x140800,"18"},
  {38,8,0x140800,0xFF9200,"e4e4"},
  {40,8,0x662400,0xCC4900,"f4"},
  {41,8,0x662400,0x140800,"fe"},
  {42,8,0x996D40,0x662400,"60f4"},
  {44,8,0x000000,0x996D40,"80fe"},
  {6,9,0x000000,0x996D40,"c6"},
  {7,9,0x664900,0x996D40,"18"},
  {8,9,0x996D40,0x664900,"48"},
  {9,9,0x664900,0x996D40,"eeed"},
  {11,9,0x996D40,0x662400,"2424242414"},
  {16,9,0x664900,0x996D40,"edf6"},
  {18,9,0x996D40,0x664900,"60"},
  {19,9,0x662400,0x996D40,"edfe"},
  {21,9,0x140800,0x662400,"60"},
  {22,9,0xCC4900,0x662400,"e4e4e4"},
  {25,9,0xCC4900,0x140800,"a0"},
  {26,9,0xCC4900,0x662400,"e4e4c4"},
  {29,9,0x140800,0x662400,"40"},
  {30,9,0x662400,0x996D40,"ee"},
  {31,9,0x996D40,0x664900,"2248"},
  {33,9,0x664900,0x996D40,"eeed"},
  {35,9,0x996D40,0x662400,"2424242414"},
  {40,9,0x664900,0x996D40,"edf6"},
  {42,9,0x996D40,0x664900,"f4"},
  {43,9,0x000000,0x996D40,"e0"},
  {7,10,0x996D40,0x000000,"18"},
  {8,10,0x000000,0x996D40,"40"},
  {9,10,0x996D40,0x664900,"44"},
  {10,10,0x664900,0x664900,"000000000000"},
  {16,10,0x996D40,0x664900,"80"},
  {17,10,0x662400,0x996D40,"e3"},
  {18,10,0x662400,0x662400,"00"},
  {19,10,0x140800,0x662400,"70"},
  {20,10,0xCC4900,0x140800,"70"},
  {21,10,0xFF9200,0xCC4900,"f4"},
  {22,10,0x140800,0xFF9200,"802424"},
  {25,10,0xFF9200,0x140800,"98"},
  {26,10,0x140800,0xFF9200,"2484"},
  {28,10,0xCC4900,0xFF9200,"08"},
  {29,10,0x140800,0xCC4900,"88"},
  {30,10,0xCC4900,0x140800,"c0"},
  {31,10,0x140800,0x662400,"40"},
  {32,10,0x996D40,0x662400,"18"},
  {33,10,0x996D40,0x664900,"84"},
  {34,10,0x664900,0x664900,"000000000000"},
  {40,10,0x996D40,0x664900,"80fe"},
  {42,10,0x000000,0x996D40,"f4"},
  {9,11,0x000000,0x996D40,"c4"},
  {10,11,0x996D40,0x664900,"e6"},
  {11,11,0x664900,0x664900,"0000000000"},
  {16,11,0x662400,0x996D40,"b1"},
  {17,11,0x140800,0x662400,"a0"},
  {18,11,0xCC4900,0x140800,"f4"},
  {19,11,0xFF9200,0xCC4900,"fe"},
  {20,11,0x140800,0xFF9200,"80"},
  {21,11,0xFFDB00,0x140800,"ea7a"},
  {23,11,0x140800,0xFFDB00,"8024"},
  {25,11,0xFFDB00,0x140800,"98"},
  {26,11,0x140800,0xFFDB00,"8460"},
  {28,11,0xFFDB00,0x140800,"e4"},
  {29,11,0xFF9200,0x140800,"7a"},
  {30,11,0xCC4900,0xFF9200,"08"},
  {31,11,0x140800,0xCC4900,"08"},
  {32,11,0xCC4900,0x662400,"44"},
  {33,11,0x996D40,0x662400,"08"},
  {34,11,0x996D40,0x664900,"46"},
  {35,11,0x664900,0x664900,"00000000"},
  {39,11,0x996D40,0x664900,"e0"},
  {40,11,0x000000,0x996D40,"80fe"},
  {10,12,0x000000,0x996D40,"e6"},
  {11,12,0x664900,0x996D40,"08"},
  {12,12,0x996D40,0x664900,"40"},
  {13,12,0x664900,0x664900,"0000"},
  {15,12,0x996D40,0x664900,"b8"},
  {16,12,0x662400,0x662400,"00"},
  {17,12,0x140800,0x662400,"b8"},
  {18,12,0xFF9200,0xCC4900,"b8"},
  {19,12,0xFF9200,0xFF9200,"00"},
  {20,12,0xFFDB00,0x140800,"b8"},
  {21,12,0xFFDB00,0xFFDB00,"00"},
  {22,12,0x140800,0xFFDB00,"b0"},
  {23,12,0xFFFF80,0x140800,"5e"},
  {24,12,0xFF2400,0x140800,"f5f6"},
  {26,12,0x140800,0xFFFF80,"ee"},
  {27,12,0xFFFF80,0x140800,"4e"},
  {28,12,0xFFDB00,0xFFDB00,"0000"},
  {30,12,0xFF9200,0x140800,"b8"},
  {31,12,0xCC4900,0xFF9200,"b8"},
  {32,12,0x140800,0xCC4900,"b8"},
  {33,12,0x662400,0x662400,"00"},
  {34,12,0x996D40,0x662400,"b8"},
  {35,12,0x664900,0x664900,"000000"},
  {38,12,0x996D40,0x664900,"f4"},
  {39,12,0x000000,0x996D40,"e0"},
  {11,13,0x996D40,0x000000,"08"},
  {12,13,0x000000,0x996D40,"40"},
  {13,13,0x996D40,0x664900,"c4"},
  {14,13,0x664900,0x664900,"00"},
  {15,13,0x996D40,0x664900,"b8"},
  {16,13,0x662400,0x662400,"00"},
  {17,13,0x662400,0x140800,"46"},
  {18,13,0xCC4900,0x140800,"f6"},
  {19,13,0xFF9200,0x140800,"f6"},
  {20,13,0xFFDB00,0x140800,"b0f6c6"},
  {23,13,0x140800,0xFFFF80,"58"},
  {24,13,0x140800,0xFF2400,"84c0"},
  {26,13,0xFFFF80,0x140800,"60"},
  {27,13,0x140800,0xFFFF80,"78"},
  {28,13,0xFFDB00,0x140800,"f6f6"},
  {30,13,0xFF9200,0x140800,"b0f6"},
  {32,13,0xCC4900,0x140800,"46"},
  {33,13,0x662400,0x140800,"fe"},
  {34,13,0x996D40,0x662400,"b8"},
  {35,13,0x664900,0x664900,"00"},
  {36,13,0x996D40,0x664900,"80fe"},
  {38,13,0x000000,0x996D40,"f4"},
  {13,14,0x000000,0x996D40,"c4"},
  {14,14,0x996D40,0x664900,"e608"},
  {16,14,0x996D40,0x662400,"46"},
  {17,14,0x140800,0x662400,"38"},
  {18,14,0x140800,0xCC4900,"40"},
  {19,14,0xCC4900,0xFF9200,"40"},
  {20,14,0xFF9200,0x140800,"ee"},
  {21,14,0x140800,0xFFDB00,"e40a08"},
  {24,14,0xFFDB00,0x140800,"ed"},
  {25,14,0x140800,0xFFFF80,"56"},
  {26,14,0xFFDB00,0x140800,"f5ee"},
  {28,14,0x140800,0xFFDB00,"8414"},
  {30,14,0xFF9200,0x140800,"fe"},
  {31,14,0xCC4900,0xFF9200,"fc"},
  {32,14,0x140800,0xCC4900,"f8"},
  {33,14,0x662400,0x662400,"00"},
  {34,14,0x664900,0x996D40,"b1"},
  {35,14,0x996D40,0x664900,"e0"},
  {36,14,0x000000,0x996D40,"80fe"},
  {14,15,0x000000,0x996D40,"e640"},
  {16,15,0x996D40,0x664900,"5c"},
  {17,15,0x996D40,0x662400,"84"},
  {18,15,0x140800,0x662400,"08"},
  {19,15,0x140800,0xCC4900,"e654"},
  {21,15,0xFF9200,0x140800,"feee"},
  {23,15,0x140800,0xFFDB00,"2424"},
  {25,15,0xFFDB00,0x140800,"98"},
  {26,15,0x140800,0xFFDB00,"2414"},
  {28,15,0xFF9200,0x140800,"fe"},
  {29,15,0xCC4900,0x140800,"ee"},
  {30,15,0x140800,0xCC4900,"e4"},
  {31,15,0x662400,0x140800,"f5"},
  {32,15,0x996D40,0x662400,"80"},
  {33,15,0x664900,0x996D40,"e3"},
  {34,15,0x996D40,0x664900,"f4"},
  {35,15,0x000000,0x996D40,"e0"},
  {15,16,0x996D40,0x000000,"08"},
  {16,16,0x000000,0x996D40,"44"},
  {17,16,0x996D40,0x664900,"ce"},
  {18,16,0x996D40,0x662400,"22c0"},
  {20,16,0x140800,0x662400,"08"},
  {21,16,0x662400,0xCC4900,"e6"},
  {22,16,0x140800,0xCC4900,"c0c0c0"},
  {25,16,0xCC4900,0x140800,"38"},
  {26,16,0x140800,0xCC4900,"c0c0e0"},
  {29,16,0x662400,0x140800,"f5"},
  {30,16,0x996D40,0x662400,"8060"},
  {32,16,0x664900,0x996D40,"75"},
  {33,16,0x996D40,0x664900,"fe"},
  {34,16,0x000000,0x996D40,"f4"},
  {17,17,0x000000,0x996D40,"c6"},
  {18,17,0x664900,0x996D40,"18"},
  {19,17,0x996D40,0x664900,"e4"},
  {20,17,0x664900,0x996D40,"0a"},
  {21,17,0x996D40,0x662400,"e6e4c0c0c0c0e0e4f6"},
  {30,17,0x664900,0x996D40,"1a"},
  {31,17,0x996D40,0x664900,"e4"},
  {32,17,0x000000,0x996D40,"80fe"}},
 trouOn1={
  {8,1,0x5A5A5A,0x662400,"60"},
  {9,1,0x0F0F0F,0x5A5A5A,"f5f6f6f6f6f6f6ee"},
  {17,1,0x5A5A5A,0x662400,"84"},
  {6,2,0x5A5A5A,0x662400,"80"},
  {7,2,0x0F0F0F,0x5A5A5A,"e3"},
  {8,2,0x0F0F0F,0x0F0F0F,"00000000000000000000"},
  {18,2,0x0F0F0F,0x5A5A5A,"ee"},
  {19,2,0x5A5A5A,0x662400,"84"},
  {5,3,0x5A5A5A,0x662400,"b0"},
  {6,3,0x0F0F0F,0x5A5A5A,"fe"},
  {7,3,0x0F0F0F,0x0F0F0F,"00000000000000000000000000"},
  {20,3,0x0F0F0F,0x5A5A5A,"4e"},
  {5,4,0x5A5A5A,0x662400,"b8"},
  {6,4,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {20,4,0x5A5A5A,0x0F0F0F,"b8"},
  {5,5,0x5A5A5A,0x662400,"b8"},
  {6,5,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {20,5,0x5A5A5A,0x0F0F0F,"b8"},
  {5,6,0x5A5A5A,0x662400,"18"},
  {6,6,0x5A5A5A,0x0F0F0F,"84"},
  {7,6,0x0F0F0F,0x0F0F0F,"000000000000000000000000"},
  {19,6,0x5A5A5A,0x0F0F0F,"80"},
  {20,6,0x662400,0x5A5A5A,"e3"},
  {7,7,0x662400,0x5A5A5A,"ce"},
  {8,7,0x5A5A5A,0x0F0F0F,"40"},
  {9,7,0x0F0F0F,0x0F0F0F,"0000000000000000"},
  {17,7,0x5A5A5A,0x0F0F0F,"80"},
  {18,7,0x662400,0x0F0F0F,"f4"},
  {19,7,0x662400,0x5A5A5A,"fe"},
  {8,8,0x5A5A5A,0x662400,"48"},
  {9,8,0x662400,0x0F0F0F,"e6"},
  {10,8,0x5A5A5A,0x0F0F0F,"242424242424"},
  {16,8,0x662400,0x0F0F0F,"f4"},
  {17,8,0x662400,0x5A5A5A,"fe"}},
 trouOn2={
  {32,1,0x5A5A5A,0x662400,"80"},
  {33,1,0x0F0F0F,0x662400,"e0"},
  {34,1,0x0F0F0F,0x5A5A5A,"f6f6f6f6f6f6ee"},
  {41,1,0x5A5A5A,0x662400,"84"},
  {30,2,0x5A5A5A,0x662400,"80"},
  {31,2,0x0F0F0F,0x662400,"e0"},
  {32,2,0x0F0F0F,0x5A5A5A,"fe"},
  {33,2,0x0F0F0F,0x0F0F0F,"000000000000000000"},
  {42,2,0x0F0F0F,0x5A5A5A,"ee"},
  {43,2,0x5A5A5A,0x662400,"84"},
  {29,3,0x5A5A5A,0x662400,"b0"},
  {30,3,0x0F0F0F,0x5A5A5A,"fe"},
  {31,3,0x0F0F0F,0x0F0F0F,"00000000000000000000000000"},
  {44,3,0x0F0F0F,0x5A5A5A,"4e"},
  {29,4,0x5A5A5A,0x662400,"b8"},
  {30,4,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {44,4,0x5A5A5A,0x0F0F0F,"b8"},
  {45,4,0x662400,0x662400,"00"},
  {29,5,0x5A5A5A,0x662400,"b8"},
  {30,5,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {44,5,0x5A5A5A,0x0F0F0F,"b8"},
  {29,6,0x5A5A5A,0x662400,"18"},
  {30,6,0x5A5A5A,0x0F0F0F,"84"},
  {31,6,0x0F0F0F,0x0F0F0F,"000000000000000000000000"},
  {43,6,0x5A5A5A,0x0F0F0F,"80"},
  {44,6,0x662400,0x5A5A5A,"e3"},
  {31,7,0x662400,0x5A5A5A,"ee"},
  {32,7,0x5A5A5A,0x0F0F0F,"84"},
  {33,7,0x0F0F0F,0x0F0F0F,"0000000000000000"},
  {41,7,0x5A5A5A,0x0F0F0F,"80"},
  {42,7,0x662400,0x0F0F0F,"f4"},
  {43,7,0x662400,0x5A5A5A,"fe"},
  {33,8,0x662400,0x5A5A5A,"ee"},
  {34,8,0x5A5A5A,0x0F0F0F,"242424242424"},
  {40,8,0x662400,0x0F0F0F,"f4"},
  {41,8,0x662400,0x5A5A5A,"fe"}},
 trouOn3={
  {21,9,0x5A5A5A,0x662400,"60"},
  {22,9,0x0F0F0F,0x5A5A5A,"edededededed"},
  {28,9,0x0F0F0F,0x662400,"c4"},
  {29,9,0x5A5A5A,0x662400,"40"},
  {19,10,0x5A5A5A,0x662400,"60"},
  {20,10,0x0F0F0F,0x5A5A5A,"f5"},
  {21,10,0x0F0F0F,0x0F0F0F,"0000000000000000"},
  {29,10,0x5A5A5A,0x0F0F0F,"08"},
  {30,10,0x0F0F0F,0x662400,"c4"},
  {31,10,0x5A5A5A,0x662400,"40"},
  {17,11,0x5A5A5A,0x662400,"a0"},
  {18,11,0x0F0F0F,0x5A5A5A,"f5"},
  {19,11,0x0F0F0F,0x0F0F0F,"000000000000000000000000"},
  {31,11,0x5A5A5A,0x0F0F0F,"08"},
  {32,11,0x5A5A5A,0x662400,"a2"},
  {17,12,0x5A5A5A,0x662400,"b8"},
  {18,12,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {32,12,0x5A5A5A,0x0F0F0F,"b8"},
  {17,13,0x5A5A5A,0x662400,"b8"},
  {18,13,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {32,13,0x5A5A5A,0x0F0F0F,"b8"},
  {33,13,0x662400,0x662400,"00"},
  {17,14,0x5A5A5A,0x662400,"38"},
  {18,14,0x5A5A5A,0x0F0F0F,"40"},
  {19,14,0x0F0F0F,0x0F0F0F,"00000000000000000000000000"},
  {32,14,0x5A5A5A,0x0F0F0F,"78"},
  {18,15,0x5A5A5A,0x662400,"08"},
  {19,15,0x662400,0x0F0F0F,"e6"},
  {20,15,0x5A5A5A,0x0F0F0F,"40"},
  {21,15,0x0F0F0F,0x0F0F0F,"000000000000000000"},
  {30,15,0x5A5A5A,0x0F0F0F,"60"},
  {31,15,0x662400,0x5A5A5A,"f5"},
  {20,16,0x5A5A5A,0x662400,"08"},
  {21,16,0x662400,0x0F0F0F,"e6"},
  {22,16,0x5A5A5A,0x0F0F0F,"c0c0c0c0c0c060"},
  {29,16,0x662400,0x5A5A5A,"f5"}},
 cristalOn={
  {1,0,0x140800,0x000000,"c0"},
  {2,0,0xCC4900,0x000000,"c0"},
  {3,0,0xCC4900,0x140800,"24"},
  {4,0,0xFF9200,0x140800,"76360636"},
  {8,0,0xFFDB00,0x140800,"b6"},
  {9,0,0xFF9200,0x140800,"f624"},
  {11,0,0xFF9200,0x000000,"c0"},
  {12,0,0x140800,0x000000,"c0"},
  {0,1,0xFF9200,0x140800,"40"},
  {1,1,0x140800,0xCC4900,"24"},
  {2,1,0x140800,0xFF9200,"24"},
  {3,1,0xFFDB00,0x140800,"91d2"},
  {5,1,0xFFFF80,0x140800,"5d"},
  {6,1,0xFF2400,0x140800,"e5"},
  {7,1,0xFF2400,0xFFFF80,"f6"},
  {8,1,0xFFFF80,0x140800,"a1"},
  {9,1,0xFFDB00,0x140800,"c2"},
  {10,1,0x140800,0xFFDB00,"66"},
  {11,1,0x140800,0xFF9200,"2424"},
  {13,1,0x000000,0x140800,"98"},
  {0,2,0xFF9200,0x000000,"a0"},
  {1,2,0xFF9200,0x140800,"9b"},
  {2,2,0x140800,0xFF9200,"c0"},
  {3,2,0xFF9200,0x140800,"d2ed"},
  {5,2,0xFFDB00,0x140800,"da"},
  {6,2,0xFFFF80,0x140800,"42d2"},
  {8,2,0xFFDB00,0x140800,"d2"},
  {9,2,0xFF9200,0x140800,"edda"},
  {11,2,0x140800,0xFF9200,"c0a4"},
  {13,2,0x000000,0x140800,"fc"},
  {0,3,0x140800,0x000000,"20"},
  {1,3,0xFF9200,0x140800,"38"},
  {2,3,0x140800,0xFF9200,"40"},
  {3,3,0xFF9200,0x140800,"f6a9"},
  {5,3,0xFFDB00,0x140800,"ede5eded"},
  {9,3,0x140800,0xFF9200,"b2"},
  {10,3,0xFF9200,0x140800,"f6"},
  {11,3,0x140800,0xFF9200,"80f8"},
  {13,3,0x140800,0x000000,"04"},
  {1,4,0xCC4900,0xCC4900,"00"},
  {2,4,0x140800,0xCC4900,"08"},
  {3,4,0xFF9200,0x140800,"a8"},
  {4,4,0x140800,0xFFDB00,"12"},
  {5,4,0xFFFF80,0x140800,"eded"},
  {7,4,0xFF9200,0x140800,"ed"},
  {8,4,0xCC4900,0x140800,"ed"},
  {9,4,0x140800,0xFFDB00,"b2"},
  {10,4,0x992400,0x140800,"f5fe"},
  {12,4,0x992400,0x992400,"00"},
  {1,5,0xCC4900,0xCC4900,"00"},
  {2,5,0x140800,0xCC4900,"a0"},
  {3,5,0xFF9200,0x140800,"cc"},
  {4,5,0x140800,0xFFDB00,"40"},
  {5,5,0xFFFF80,0xFFFF80,"0000"},
  {7,5,0xFF9200,0xFFFF80,"b8"},
  {8,5,0x140800,0xCC4900,"70"},
  {9,5,0xCC4900,0x140800,"f6"},
  {10,5,0x140800,0x992400,"46"},
  {11,5,0x992400,0x992400,"0000"},
  {1,6,0xCC4900,0xCC4900,"00"},
  {2,6,0x140800,0xCC4900,"4e"},
  {3,6,0xFF9200,0xFF9200,"00"},
  {4,6,0xFF9200,0x140800,"4e"},
  {5,6,0xFFFF80,0xFFFF80,"0000"},
  {7,6,0x140800,0xFFFF80,"b8"},
  {8,6,0xFFDB00,0xCC4900,"c4"},
  {9,6,0x992400,0xCC4900,"b8"},
  {10,6,0x140800,0x992400,"b8"},
  {11,6,0x992400,0x992400,"0000"},
  {1,7,0xCC4900,0xCC4900,"00"},
  {2,7,0xCC4900,0x140800,"5c"},
  {3,7,0xFF9200,0xFF9200,"00"},
  {4,7,0x140800,0xFF9200,"b8"},
  {5,7,0xFFFF80,0xFFFF80,"0000"},
  {7,7,0x140800,0xFF9200,"b8"},
  {8,7,0xFFDB00,0xFFDB00,"00"},
  {9,7,0x992400,0xFFDB00,"08"},
  {10,7,0x140800,0x992400,"4e"},
  {11,7,0x992400,0x992400,"0000"},
  {1,8,0xCC4900,0xCC4900,"00"},
  {2,8,0x140800,0xCC4900,"b8"},
  {3,8,0x140800,0xFF9200,"801e"},
  {5,8,0xFFFF80,0x140800,"bb"},
  {6,8,0xFF9200,0xFFFF80,"80"},
  {7,8,0x140800,0xFF9200,"5c"},
  {8,8,0xFFDB00,0xFFDB00,"00"},
  {9,8,0x140800,0xFFDB00,"a0"},
  {10,8,0x992400,0x140800,"5c"},
  {11,8,0x992400,0x992400,"0000"},
  {1,9,0x140800,0xCC4900,"a0"},
  {2,9,0xCC4900,0x140800,"fc"},
  {3,9,0x140800,0xFF9200,"4e"},
  {4,9,0xFFDB00,0xFF9200,"b8"},
  {5,9,0x140800,0xFFDB00,"18"},
  {6,9,0x140800,0xFFFF80,"fc"},
  {7,9,0xFF9200,0xFF9200,"00"},
  {8,9,0xCC4900,0xFFDB00,"40"},
  {9,9,0x992400,0x140800,"b8"},
  {10,9,0x992400,0x992400,"00"},
  {11,9,0x992400,0x140800,"5c"},
  {12,9,0x992400,0x992400,"00"},
  {1,10,0x000000,0xCC4900,"44"},
  {2,10,0xCC4900,0xCC4900,"00"},
  {3,10,0xFF9200,0x140800,"5c"},
  {4,10,0xFFDB00,0xFF9200,"b8"},
  {5,10,0x140800,0xFFDB00,"a0"},
  {6,10,0xFF9200,0x140800,"fcb8"},
  {8,10,0xFF9200,0xCC4900,"4c"},
  {9,10,0xCC4900,0x140800,"4e"},
  {10,10,0x000000,0x992400,"c680fe"},
  {2,11,0x000000,0xCC4900,"fc"},
  {3,11,0x140800,0xFF9200,"18"},
  {4,11,0x000000,0xFF9200,"80"},
  {5,11,0x000000,0xFFDB00,"5c"},
  {6,11,0x000000,0xFF9200,"40"},
  {7,11,0x140800,0xFF9200,"38"},
  {8,11,0x000000,0xFF9200,"b8"},
  {9,11,0x000000,0xCC4900,"fc"},
  {3,12,0xFF9200,0x000000,"38"},
  {4,12,0x000000,0xFF9200,"fe"},
  {6,12,0xFF9200,0x000000,"08"},
  {7,12,0x000000,0xFF9200,"a0"}},
 hubOff={
  {8,0,0x696969,0x000000,"6014"},
  {10,0,0x242424,0x696969,"e4f6f6f6f6e6e4c0"},
  {18,0,0x3C3C3C,0x696969,"a4e4e4e4e4e4e4e4e4e4e4e4e4e484"},
  {33,0,0x242424,0x696969,"e0e4f6f6f6f6e6ec"},
  {41,0,0x696969,0x000000,"2440"},
  {5,1,0x696969,0x000000,"8014"},
  {7,1,0x242424,0x696969,"f6"},
  {8,1,0x000000,0x242424,"60"},
  {9,1,0x662400,0x000000,"f4f6f6f6b0f6f6e6"},
  {17,1,0x000000,0x242424,"84"},
  {18,1,0x696969,0x242424,"08"},
  {19,1,0x242424,0x696969,"ee"},
  {20,1,0x696969,0x3C3C3C,"84"},
  {21,1,0x3C3C3C,0x3C3C3C,"0000000000000000"},
  {29,1,0x696969,0x3C3C3C,"8014"},
  {31,1,0x242424,0x696969,"f6"},
  {32,1,0x000000,0x242424,"80"},
  {33,1,0x662400,0x242424,"e0"},
  {34,1,0x662400,0x000000,"f6f6f6b0f6f6e6"},
  {41,1,0x000000,0x242424,"84"},
  {42,1,0x696969,0x242424,"08"},
  {43,1,0x242424,0x696969,"ee"},
  {44,1,0x696969,0x000000,"84"},
  {3,2,0x696969,0x000000,"c0f4"},
  {5,2,0x242424,0x696969,"f4"},
  {6,2,0x000000,0x242424,"80"},
  {7,2,0x662400,0x000000,"e0"},
  {8,2,0x000000,0x662400,"84"},
  {9,2,0x664900,0x662400,"fe"},
  {10,2,0x000000,0x664900,"60"},
  {11,2,0x994900,0x000000,"ededa8ed"},
  {15,2,0x000000,0x664900,"2240"},
  {17,2,0x000000,0x662400,"60"},
  {18,2,0x662400,0x000000,"e4"},
  {19,2,0x000000,0x242424,"84"},
  {20,2,0x696969,0x242424,"08"},
  {21,2,0x696969,0x3C3C3C,"a2"},
  {22,2,0x3C3C3C,0x3C3C3C,"000000000000"},
  {28,2,0x696969,0x3C3C3C,"a0"},
  {29,2,0x242424,0x696969,"f5"},
  {30,2,0x000000,0x242424,"80"},
  {31,2,0x662400,0x000000,"e0dc"},
  {33,2,0x000000,0x664900,"4060"},
  {35,2,0x994900,0x000000,"ededa8ed"},
  {39,2,0x000000,0x664900,"2240"},
  {41,2,0x000000,0x662400,"60"},
  {42,2,0x662400,0x000000,"e4"},
  {43,2,0x000000,0x242424,"84"},
  {44,2,0x696969,0x242424,"08"},
  {45,2,0x696969,0x000000,"b2c4"},
  {0,3,0x696969,0x000000,"80e0fe"},
  {3,3,0x3C3C3C,0x696969,"74"},
  {4,3,0x242424,0x696969,"f8"},
  {5,3,0x000000,0x242424,"b0"},
  {6,3,0x662400,0x000000,"fe"},
  {7,3,0x664900,0x662400,"fe"},
  {8,3,0x000000,0x664900,"60"},
  {9,3,0x994900,0x000000,"e4"},
  {10,3,0x000000,0x994900,"846024"},
  {13,3,0x994900,0x000000,"d8"},
  {14,3,0x000000,0x994900,"8460"},
  {16,3,0x994900,0x000000,"e5"},
  {17,3,0x000000,0x664900,"84"},
  {18,3,0x662400,0x664900,"08"},
  {19,3,0x664900,0x662400,"44"},
  {20,3,0x662400,0x000000,"46"},
  {21,3,0x242424,0x242424,"00"},
  {22,3,0x3C3C3C,0x696969,"78"},
  {23,3,0x3C3C3C,0x3C3C3C,"00000000"},
  {27,3,0x696969,0x3C3C3C,"80"},
  {28,3,0x242424,0x696969,"f8"},
  {29,3,0x000000,0x242424,"b0"},
  {30,3,0x662400,0x000000,"fe"},
  {31,3,0x664900,0x662400,"f4"},
  {32,3,0x000000,0x664900,"60"},
  {33,3,0x994900,0x000000,"f5"},
  {34,3,0x000000,0x994900,"22c024"},
  {37,3,0x994900,0x000000,"d8"},
  {38,3,0x000000,0x994900,"84801c"},
  {41,3,0x994900,0x000000,"dc"},
  {42,3,0x000000,0x664900,"40"},
  {43,3,0x664900,0x662400,"e6"},
  {44,3,0x662400,0x000000,"46"},
  {45,3,0x242424,0x242424,"00"},
  {46,3,0x3C3C3C,0x696969,"60"},
  {47,3,0x000000,0x696969,"08"},
  {48,3,0x696969,0x000000,"c440"},
  {0,4,0x696969,0x696969,"00"},
  {1,4,0x3C3C3C,0x696969,"be"},
  {2,4,0x3C3C3C,0x3C3C3C,"00"},
  {3,4,0x696969,0x3C3C3C,"b8"},
  {4,4,0x242424,0x242424,"00"},
  {5,4,0x000000,0x242424,"f8"},
  {6,4,0x000000,0x662400,"c0"},
  {7,4,0x000000,0x664900,"c0"},
  {8,4,0x994900,0x000000,"38"},
  {9,4,0x000000,0x994900,"c0"},
  {10,4,0x996D40,0x000000,"310a"},
  {12,4,0x660000,0x000000,"f6f6"},
  {14,4,0x000000,0x996D40,"ee"},
  {15,4,0x996D40,0x000000,"0e"},
  {16,4,0x000000,0x994900,"c0f8"},
  {18,4,0x000000,0x664900,"c0c0"},
  {20,4,0x000000,0x662400,"f8"},
  {21,4,0x242424,0x242424,"00"},
  {22,4,0x696969,0x242424,"b8"},
  {23,4,0x3C3C3C,0x3C3C3C,"00000000"},
  {27,4,0x696969,0x3C3C3C,"b8"},
  {28,4,0x242424,0x242424,"00"},
  {29,4,0x000000,0x242424,"f8"},
  {30,4,0x000000,0x662400,"c0"},
  {31,4,0x000000,0x664900,"c0"},
  {32,4,0x994900,0x000000,"38"},
  {33,4,0x000000,0x994900,"c0f0"},
  {35,4,0x996D40,0x000000,"56"},
  {36,4,0x660000,0x000000,"f5f6"},
  {38,4,0x000000,0x996D40,"e6"},
  {39,4,0x996D40,0x000000,"76"},
  {40,4,0x000000,0x994900,"c6c0"},
  {42,4,0x664900,0x000000,"38"},
  {43,4,0x000000,0x664900,"c0"},
  {44,4,0x000000,0x662400,"f8"},
  {45,4,0x000000,0x242424,"40"},
  {46,4,0x696969,0x242424,"b8"},
  {47,4,0x3C3C3C,0x3C3C3C,"00"},
  {48,4,0x696969,0x3C3C3C,"88"},
  {49,4,0x696969,0x696969,"00"},
  {0,5,0x696969,0x000000,"08"},
  {1,5,0x000000,0x696969,"40"},
  {2,5,0x696969,0x3C3C3C,"c4b8"},
  {4,5,0x242424,0x242424,"00"},
  {5,5,0x000000,0x242424,"b8"},
  {6,5,0x664900,0x662400,"b8"},
  {7,5,0x664900,0x664900,"00"},
  {8,5,0x994900,0x000000,"b8"},
  {9,5,0x994900,0x994900,"00"},
  {10,5,0x996D40,0x000000,"7884"},
  {12,5,0x000000,0x660000,"c0c0"},
  {14,5,0x996D40,0x000000,"60"},
  {15,5,0x000000,0x996D40,"78"},
  {16,5,0x994900,0x994900,"00"},
  {17,5,0x000000,0x994900,"b8"},
  {18,5,0x664900,0x664900,"00"},
  {19,5,0x662400,0x664900,"b8"},
  {20,5,0x000000,0x662400,"b8"},
  {21,5,0x242424,0x242424,"00"},
  {22,5,0x696969,0x242424,"b8"},
  {23,5,0x3C3C3C,0x3C3C3C,"00000000"},
  {27,5,0x696969,0x3C3C3C,"b8"},
  {28,5,0x242424,0x242424,"00"},
  {29,5,0x000000,0x242424,"b8"},
  {30,5,0x662400,0x662400,"00"},
  {31,5,0x664900,0x664900,"00"},
  {32,5,0x994900,0x000000,"b8"},
  {33,5,0x994900,0x994900,"00"},
  {34,5,0x000000,0x994900,"38"},
  {35,5,0x000000,0x996D40,"d8"},
  {36,5,0x000000,0x660000,"84c0"},
  {38,5,0x996D40,0x000000,"e0"},
  {39,5,0x000000,0x996D40,"c0"},
  {40,5,0x994900,0x000000,"f8"},
  {41,5,0x994900,0x994900,"00"},
  {42,5,0x664900,0x000000,"b8"},
  {43,5,0x664900,0x664900,"00"},
  {44,5,0x000000,0x662400,"b8"},
  {45,5,0x242424,0x242424,"00"},
  {46,5,0x696969,0x242424,"b8"},
  {47,5,0x696969,0x3C3C3C,"e0"},
  {48,5,0x000000,0x696969,"80fe"},
  {2,6,0x000000,0x696969,"c4"},
  {3,6,0x696969,0x3C3C3C,"e6"},
  {4,6,0x242424,0x696969,"38"},
  {5,6,0x000000,0x242424,"18"},
  {6,6,0x000000,0x662400,"c4"},
  {7,6,0x662400,0x664900,"40"},
  {8,6,0x000000,0x664900,"88"},
  {9,6,0x000000,0x994900,"624a"},
  {11,6,0x994900,0x000000,"eeeda8f5ee"},
  {16,6,0x000000,0x994900,"d4"},
  {17,6,0x664900,0x000000,"be"},
  {18,6,0x662400,0x664900,"80"},
  {19,6,0x000000,0x662400,"80"},
  {20,6,0x242424,0x000000,"e3"},
  {21,6,0x696969,0x242424,"80"},
  {22,6,0x3C3C3C,0x696969,"f8"},
  {23,6,0x696969,0x3C3C3C,"80242440"},
  {27,6,0x3C3C3C,0x3C3C3C,"00"},
  {28,6,0x242424,0x696969,"78"},
  {29,6,0x000000,0x242424,"18"},
  {30,6,0x000000,0x662400,"c4"},
  {31,6,0x662400,0x664900,"c4"},
  {32,6,0x000000,0x664900,"08"},
  {33,6,0x000000,0x994900,"e254"},
  {35,6,0x994900,0x000000,"f6eda8f5f6"},
  {40,6,0x000000,0x994900,"62"},
  {41,6,0x664900,0x000000,"b5"},
  {42,6,0x664900,0x664900,"00"},
  {43,6,0x000000,0x664900,"80"},
  {44,6,0x242424,0x000000,"e3"},
  {45,6,0x696969,0x242424,"80"},
  {46,6,0x3C3C3C,0x696969,"08"},
  {47,6,0x000000,0x696969,"e0"},
  {3,7,0x696969,0x000000,"18"},
  {4,7,0x000000,0x696969,"40"},
  {5,7,0x696969,0x242424,"e6"},
  {6,7,0x242424,0x242424,"00"},
  {7,7,0x242424,0x000000,"ca"},
  {8,7,0x662400,0x000000,"be"},
  {9,7,0x662400,0x664900,"40"},
  {10,7,0x000000,0x664900,"08"},
  {11,7,0x664900,0x000000,"ededa8edf5"},
  {16,7,0x662400,0x664900,"80"},
  {17,7,0x000000,0x662400,"88f6"},
  {19,7,0x242424,0x000000,"fe"},
  {20,7,0x696969,0x242424,"a0"},
  {21,7,0x3C3C3C,0x696969,"f5"},
  {22,7,0x696969,0x3C3C3C,"b0"},
  {23,7,0x3C3C3C,0x696969,"fe"},
  {24,7,0x3C3C3C,0x3C3C3C,"0000"},
  {26,7,0x696969,0x3C3C3C,"084608"},
  {29,7,0x696969,0x242424,"a2"},
  {30,7,0x242424,0x242424,"00"},
  {31,7,0x242424,0x000000,"ce"},
  {32,7,0x000000,0x662400,"ce"},
  {33,7,0x662400,0x664900,"c4"},
  {34,7,0x000000,0x664900,"08"},
  {35,7,0x664900,0x000000,"ededa8edf5"},
  {40,7,0x662400,0x664900,"80"},
  {41,7,0x000000,0x662400,"88"},
  {42,7,0x000000,0x664900,"f6"},
  {43,7,0x242424,0x000000,"fe"},
  {44,7,0x696969,0x242424,"a0fe"},
  {46,7,0x000000,0x696969,"f4"},
  {4,8,0x696969,0x000000,"08"},
  {5,8,0x000000,0x696969,"44"},
  {6,8,0x242424,0x696969,"28"},
  {7,8,0x696969,0x242424,"2440"},
  {9,8,0x242424,0x662400,"e6"},
  {10,8,0x000000,0x664900,"e4e4e4"},
  {13,8,0x664900,0x000000,"18"},
  {14,8,0x000000,0x664900,"e4e4"},
  {16,8,0x242424,0x662400,"f4"},
  {17,8,0x242424,0x000000,"fe"},
  {18,8,0x696969,0x242424,"6014"},
  {20,8,0x3C3C3C,0x696969,"7e"},
  {21,8,0x696969,0x3C3C3C,"602c22c0c014"},
  {27,8,0x242424,0x696969,"dc"},
  {28,8,0x696969,0x3C3C3C,"24c0"},
  {30,8,0x3C3C3C,0x696969,"ee"},
  {31,8,0x696969,0x242424,"2440"},
  {33,8,0x242424,0x000000,"ee"},
  {34,8,0x000000,0x662400,"e4"},
  {35,8,0x000000,0x664900,"e4e4"},
  {37,8,0x664900,0x000000,"18"},
  {38,8,0x000000,0x664900,"e4e4"},
  {40,8,0x242424,0x662400,"f4"},
  {41,8,0x242424,0x000000,"fe"},
  {42,8,0x696969,0x242424,"60f4"},
  {44,8,0x000000,0x696969,"80fe"},
  {6,9,0x000000,0x696969,"c6"},
  {7,9,0x3C3C3C,0x696969,"18"},
  {8,9,0x696969,0x3C3C3C,"48"},
  {9,9,0x3C3C3C,0x696969,"eeed"},
  {11,9,0x696969,0x242424,"2424242414"},
  {16,9,0x3C3C3C,0x696969,"edf6"},
  {18,9,0x696969,0x3C3C3C,"60"},
  {19,9,0x242424,0x696969,"edfe"},
  {21,9,0x000000,0x242424,"60"},
  {22,9,0x662400,0x242424,"e4e4e4"},
  {25,9,0x662400,0x000000,"a0"},
  {26,9,0x662400,0x242424,"e4e4c4"},
  {29,9,0x000000,0x242424,"40"},
  {30,9,0x242424,0x696969,"ee"},
  {31,9,0x696969,0x3C3C3C,"2248"},
  {33,9,0x3C3C3C,0x696969,"eeed"},
  {35,9,0x696969,0x242424,"2424242414"},
  {40,9,0x3C3C3C,0x696969,"edf6"},
  {42,9,0x696969,0x3C3C3C,"f4"},
  {43,9,0x000000,0x696969,"e0"},
  {7,10,0x696969,0x000000,"18"},
  {8,10,0x000000,0x696969,"40"},
  {9,10,0x696969,0x3C3C3C,"44"},
  {10,10,0x3C3C3C,0x3C3C3C,"000000000000"},
  {16,10,0x696969,0x3C3C3C,"80"},
  {17,10,0x242424,0x696969,"e3"},
  {18,10,0x242424,0x242424,"00"},
  {19,10,0x000000,0x242424,"70"},
  {20,10,0x662400,0x000000,"70"},
  {21,10,0x664900,0x662400,"f4"},
  {22,10,0x000000,0x664900,"802424"},
  {25,10,0x664900,0x000000,"98"},
  {26,10,0x000000,0x664900,"2484"},
  {28,10,0x662400,0x664900,"08"},
  {29,10,0x000000,0x662400,"88"},
  {30,10,0x662400,0x000000,"c0"},
  {31,10,0x000000,0x242424,"40"},
  {32,10,0x696969,0x242424,"18"},
  {33,10,0x696969,0x3C3C3C,"84"},
  {34,10,0x3C3C3C,0x3C3C3C,"000000000000"},
  {40,10,0x696969,0x3C3C3C,"80fe"},
  {42,10,0x000000,0x696969,"f4"},
  {9,11,0x000000,0x696969,"c4"},
  {10,11,0x696969,0x3C3C3C,"e6"},
  {11,11,0x3C3C3C,0x3C3C3C,"0000000000"},
  {16,11,0x242424,0x696969,"b1"},
  {17,11,0x000000,0x242424,"a0"},
  {18,11,0x662400,0x000000,"f4"},
  {19,11,0x664900,0x662400,"fe"},
  {20,11,0x000000,0x664900,"80"},
  {21,11,0x994900,0x000000,"ea7a"},
  {23,11,0x000000,0x994900,"8024"},
  {25,11,0x994900,0x000000,"98"},
  {26,11,0x000000,0x994900,"8460"},
  {28,11,0x994900,0x000000,"e4"},
  {29,11,0x664900,0x000000,"7a"},
  {30,11,0x662400,0x664900,"08"},
  {31,11,0x000000,0x662400,"08"},
  {32,11,0x000000,0x242424,"a2"},
  {33,11,0x696969,0x242424,"08"},
  {34,11,0x696969,0x3C3C3C,"46"},
  {35,11,0x3C3C3C,0x3C3C3C,"00000000"},
  {39,11,0x696969,0x3C3C3C,"e0"},
  {40,11,0x000000,0x696969,"80fe"},
  {10,12,0x000000,0x696969,"e6"},
  {11,12,0x3C3C3C,0x696969,"08"},
  {12,12,0x696969,0x3C3C3C,"40"},
  {13,12,0x3C3C3C,0x3C3C3C,"0000"},
  {15,12,0x696969,0x3C3C3C,"b8"},
  {16,12,0x242424,0x242424,"00"},
  {17,12,0x000000,0x242424,"b8"},
  {18,12,0x664900,0x662400,"b8"},
  {19,12,0x664900,0x664900,"00"},
  {20,12,0x994900,0x000000,"b8"},
  {21,12,0x994900,0x994900,"00"},
  {22,12,0x000000,0x994900,"b0"},
  {23,12,0x996D40,0x000000,"5e"},
  {24,12,0x660000,0x000000,"f5f6"},
  {26,12,0x000000,0x996D40,"ee"},
  {27,12,0x996D40,0x000000,"4e"},
  {28,12,0x994900,0x994900,"0000"},
  {30,12,0x664900,0x000000,"b8"},
  {31,12,0x662400,0x664900,"b8"},
  {32,12,0x000000,0x662400,"b8"},
  {33,12,0x242424,0x242424,"00"},
  {34,12,0x696969,0x242424,"b8"},
  {35,12,0x3C3C3C,0x3C3C3C,"000000"},
  {38,12,0x696969,0x3C3C3C,"f4"},
  {39,12,0x000000,0x696969,"e0"},
  {11,13,0x696969,0x000000,"08"},
  {12,13,0x000000,0x696969,"40"},
  {13,13,0x696969,0x3C3C3C,"c4"},
  {14,13,0x3C3C3C,0x3C3C3C,"00"},
  {15,13,0x696969,0x3C3C3C,"b8"},
  {16,13,0x242424,0x242424,"00"},
  {17,13,0x242424,0x000000,"46"},
  {18,13,0x662400,0x000000,"f6"},
  {19,13,0x664900,0x000000,"f6"},
  {20,13,0x994900,0x000000,"b0f6c6"},
  {23,13,0x000000,0x996D40,"58"},
  {24,13,0x000000,0x660000,"84c0"},
  {26,13,0x996D40,0x000000,"60"},
  {27,13,0x000000,0x996D40,"78"},
  {28,13,0x994900,0x000000,"f6f6"},
  {30,13,0x664900,0x000000,"b0f6"},
  {32,13,0x662400,0x000000,"46"},
  {33,13,0x242424,0x000000,"fe"},
  {34,13,0x696969,0x242424,"b8"},
  {35,13,0x3C3C3C,0x3C3C3C,"00"},
  {36,13,0x696969,0x3C3C3C,"80fe"},
  {38,13,0x000000,0x696969,"f4"},
  {13,14,0x000000,0x696969,"c4"},
  {14,14,0x696969,0x3C3C3C,"e608"},
  {16,14,0x696969,0x242424,"46"},
  {17,14,0x000000,0x242424,"38"},
  {18,14,0x000000,0x662400,"40"},
  {19,14,0x662400,0x664900,"40"},
  {20,14,0x664900,0x000000,"ee"},
  {21,14,0x000000,0x994900,"e40a08"},
  {24,14,0x994900,0x000000,"ed"},
  {25,14,0x000000,0x996D40,"56"},
  {26,14,0x994900,0x000000,"f5ee"},
  {28,14,0x000000,0x994900,"8414"},
  {30,14,0x664900,0x000000,"fe"},
  {31,14,0x662400,0x664900,"fc"},
  {32,14,0x000000,0x662400,"f8"},
  {33,14,0x242424,0x242424,"00"},
  {34,14,0x3C3C3C,0x696969,"b1"},
  {35,14,0x696969,0x3C3C3C,"e0"},
  {36,14,0x000000,0x696969,"80fe"},
  {14,15,0x000000,0x696969,"e640"},
  {16,15,0x696969,0x3C3C3C,"5c"},
  {17,15,0x696969,0x242424,"84"},
  {18,15,0x000000,0x242424,"08"},
  {19,15,0x000000,0x662400,"e654"},
  {21,15,0x664900,0x000000,"feee"},
  {23,15,0x000000,0x994900,"2424"},
  {25,15,0x994900,0x000000,"98"},
  {26,15,0x000000,0x994900,"2414"},
  {28,15,0x664900,0x000000,"fe"},
  {29,15,0x662400,0x000000,"ee"},
  {30,15,0x000000,0x662400,"e4"},
  {31,15,0x242424,0x000000,"f5"},
  {32,15,0x696969,0x242424,"80"},
  {33,15,0x3C3C3C,0x696969,"e3"},
  {34,15,0x696969,0x3C3C3C,"f4"},
  {35,15,0x000000,0x696969,"e0"},
  {15,16,0x696969,0x000000,"08"},
  {16,16,0x000000,0x696969,"44"},
  {17,16,0x696969,0x3C3C3C,"ce"},
  {18,16,0x696969,0x242424,"22c0"},
  {20,16,0x000000,0x242424,"08"},
  {21,16,0x242424,0x662400,"e6"},
  {22,16,0x000000,0x662400,"c0c0c0"},
  {25,16,0x662400,0x000000,"38"},
  {26,16,0x000000,0x662400,"c0c0e0"},
  {29,16,0x242424,0x000000,"f5"},
  {30,16,0x696969,0x242424,"8060"},
  {32,16,0x3C3C3C,0x696969,"75"},
  {33,16,0x696969,0x3C3C3C,"fe"},
  {34,16,0x000000,0x696969,"f4"},
  {17,17,0x000000,0x696969,"c6"},
  {18,17,0x3C3C3C,0x696969,"18"},
  {19,17,0x696969,0x3C3C3C,"e4"},
  {20,17,0x3C3C3C,0x696969,"0a"},
  {21,17,0x696969,0x242424,"e6e4c0c0c0c0e0e4f6"},
  {30,17,0x3C3C3C,0x696969,"1a"},
  {31,17,0x696969,0x3C3C3C,"e4"},
  {32,17,0x000000,0x696969,"80fe"}},
 trouOff1={
  {8,1,0x5A5A5A,0x242424,"60"},
  {9,1,0x0F0F0F,0x5A5A5A,"f5f6f6f6f6f6f6ee"},
  {17,1,0x5A5A5A,0x242424,"84"},
  {6,2,0x5A5A5A,0x242424,"80"},
  {7,2,0x0F0F0F,0x5A5A5A,"e3"},
  {8,2,0x0F0F0F,0x0F0F0F,"00000000000000000000"},
  {18,2,0x0F0F0F,0x5A5A5A,"ee"},
  {19,2,0x5A5A5A,0x242424,"84"},
  {5,3,0x5A5A5A,0x242424,"b0"},
  {6,3,0x0F0F0F,0x5A5A5A,"fe"},
  {7,3,0x0F0F0F,0x0F0F0F,"00000000000000000000000000"},
  {20,3,0x0F0F0F,0x5A5A5A,"4e"},
  {5,4,0x5A5A5A,0x242424,"b8"},
  {6,4,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {20,4,0x5A5A5A,0x0F0F0F,"b8"},
  {5,5,0x5A5A5A,0x242424,"b8"},
  {6,5,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {20,5,0x5A5A5A,0x0F0F0F,"b8"},
  {5,6,0x5A5A5A,0x242424,"18"},
  {6,6,0x5A5A5A,0x0F0F0F,"84"},
  {7,6,0x0F0F0F,0x0F0F0F,"000000000000000000000000"},
  {19,6,0x5A5A5A,0x0F0F0F,"80"},
  {20,6,0x242424,0x5A5A5A,"e3"},
  {7,7,0x242424,0x5A5A5A,"ce"},
  {8,7,0x5A5A5A,0x0F0F0F,"40"},
  {9,7,0x0F0F0F,0x0F0F0F,"0000000000000000"},
  {17,7,0x5A5A5A,0x0F0F0F,"8014"},
  {19,7,0x242424,0x5A5A5A,"fe"},
  {8,8,0x5A5A5A,0x242424,"48"},
  {9,8,0x5A5A5A,0x0F0F0F,"2224242424242414"},
  {17,8,0x242424,0x5A5A5A,"fe"}},
 trouOff2={
  {32,1,0x5A5A5A,0x242424,"8014"},
  {34,1,0x0F0F0F,0x5A5A5A,"f6f6f6f6f6f6ee"},
  {41,1,0x5A5A5A,0x242424,"84"},
  {30,2,0x5A5A5A,0x242424,"8014"},
  {32,2,0x0F0F0F,0x5A5A5A,"fe"},
  {33,2,0x0F0F0F,0x0F0F0F,"000000000000000000"},
  {42,2,0x0F0F0F,0x5A5A5A,"ee"},
  {43,2,0x5A5A5A,0x242424,"84"},
  {29,3,0x5A5A5A,0x242424,"b0"},
  {30,3,0x0F0F0F,0x5A5A5A,"fe"},
  {31,3,0x0F0F0F,0x0F0F0F,"00000000000000000000000000"},
  {44,3,0x0F0F0F,0x5A5A5A,"4e"},
  {29,4,0x5A5A5A,0x242424,"b8"},
  {30,4,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {44,4,0x5A5A5A,0x0F0F0F,"b8"},
  {45,4,0x242424,0x242424,"00"},
  {29,5,0x5A5A5A,0x242424,"b8"},
  {30,5,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {44,5,0x5A5A5A,0x0F0F0F,"b8"},
  {29,6,0x5A5A5A,0x242424,"18"},
  {30,6,0x5A5A5A,0x0F0F0F,"84"},
  {31,6,0x0F0F0F,0x0F0F0F,"000000000000000000000000"},
  {43,6,0x5A5A5A,0x0F0F0F,"80"},
  {44,6,0x242424,0x5A5A5A,"e3"},
  {31,7,0x242424,0x5A5A5A,"ee"},
  {32,7,0x5A5A5A,0x0F0F0F,"84"},
  {33,7,0x0F0F0F,0x0F0F0F,"0000000000000000"},
  {41,7,0x5A5A5A,0x0F0F0F,"8014"},
  {43,7,0x242424,0x5A5A5A,"fe"},
  {33,8,0x242424,0x5A5A5A,"ee"},
  {34,8,0x5A5A5A,0x0F0F0F,"24242424242414"},
  {41,8,0x242424,0x5A5A5A,"fe"}},
 trouOff3={
  {21,9,0x5A5A5A,0x242424,"60"},
  {22,9,0x0F0F0F,0x5A5A5A,"edededededed"},
  {28,9,0x5A5A5A,0x242424,"2240"},
  {19,10,0x5A5A5A,0x242424,"60"},
  {20,10,0x0F0F0F,0x5A5A5A,"f5"},
  {21,10,0x0F0F0F,0x0F0F0F,"0000000000000000"},
  {29,10,0x5A5A5A,0x0F0F0F,"08"},
  {30,10,0x5A5A5A,0x242424,"2240"},
  {17,11,0x5A5A5A,0x242424,"a0"},
  {18,11,0x0F0F0F,0x5A5A5A,"f5"},
  {19,11,0x0F0F0F,0x0F0F0F,"000000000000000000000000"},
  {31,11,0x5A5A5A,0x0F0F0F,"08"},
  {32,11,0x5A5A5A,0x242424,"a2"},
  {17,12,0x5A5A5A,0x242424,"b8"},
  {18,12,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {32,12,0x5A5A5A,0x0F0F0F,"b8"},
  {17,13,0x5A5A5A,0x242424,"b8"},
  {18,13,0x0F0F0F,0x0F0F0F,"0000000000000000000000000000"},
  {32,13,0x5A5A5A,0x0F0F0F,"b8"},
  {33,13,0x242424,0x242424,"00"},
  {17,14,0x5A5A5A,0x242424,"38"},
  {18,14,0x5A5A5A,0x0F0F0F,"40"},
  {19,14,0x0F0F0F,0x0F0F0F,"00000000000000000000000000"},
  {32,14,0x5A5A5A,0x0F0F0F,"78"},
  {18,15,0x5A5A5A,0x242424,"08"},
  {19,15,0x5A5A5A,0x0F0F0F,"2240"},
  {21,15,0x0F0F0F,0x0F0F0F,"000000000000000000"},
  {30,15,0x5A5A5A,0x0F0F0F,"60"},
  {31,15,0x242424,0x5A5A5A,"f5"},
  {20,16,0x5A5A5A,0x242424,"08"},
  {21,16,0x5A5A5A,0x0F0F0F,"22c0c0c0c0c0c060"},
  {29,16,0x242424,0x5A5A5A,"f5"}},
 cristalOff={
  {2,0,0x662400,0x000000,"c024"},
  {4,0,0x664900,0x000000,"76360636"},
  {8,0,0x994900,0x000000,"b6"},
  {9,0,0x664900,0x000000,"f624c0"},
  {0,1,0x664900,0x000000,"40"},
  {1,1,0x000000,0x662400,"24"},
  {2,1,0x000000,0x664900,"24"},
  {3,1,0x994900,0x000000,"91d2"},
  {5,1,0x996D40,0x000000,"5d"},
  {6,1,0x660000,0x000000,"e5"},
  {7,1,0x660000,0x996D40,"f6"},
  {8,1,0x996D40,0x000000,"a1"},
  {9,1,0x994900,0x000000,"c2"},
  {10,1,0x000000,0x994900,"66"},
  {11,1,0x000000,0x664900,"2424"},
  {0,2,0x664900,0x000000,"a09b"},
  {2,2,0x000000,0x664900,"c0"},
  {3,2,0x664900,0x000000,"d2ed"},
  {5,2,0x994900,0x000000,"da"},
  {6,2,0x996D40,0x000000,"42d2"},
  {8,2,0x994900,0x000000,"d2"},
  {9,2,0x664900,0x000000,"edda"},
  {11,2,0x000000,0x664900,"c0a4"},
  {1,3,0x664900,0x000000,"38"},
  {2,3,0x000000,0x664900,"40"},
  {3,3,0x664900,0x000000,"f6a9"},
  {5,3,0x994900,0x000000,"ede5eded"},
  {9,3,0x000000,0x664900,"b2"},
  {10,3,0x664900,0x000000,"f6"},
  {11,3,0x000000,0x664900,"80f8"},
  {1,4,0x662400,0x662400,"00"},
  {2,4,0x000000,0x662400,"08"},
  {3,4,0x664900,0x000000,"a8"},
  {4,4,0x000000,0x994900,"12"},
  {5,4,0x996D40,0x000000,"eded"},
  {7,4,0x664900,0x000000,"ed"},
  {8,4,0x662400,0x000000,"ed"},
  {9,4,0x000000,0x994900,"b2"},
  {10,4,0x332400,0x000000,"f5fe"},
  {12,4,0x332400,0x332400,"00"},
  {1,5,0x662400,0x662400,"00"},
  {2,5,0x000000,0x662400,"a0"},
  {3,5,0x664900,0x000000,"cc"},
  {4,5,0x000000,0x994900,"40"},
  {5,5,0x996D40,0x996D40,"0000"},
  {7,5,0x664900,0x996D40,"b8"},
  {8,5,0x000000,0x662400,"70"},
  {9,5,0x332400,0x662400,"b9"},
  {10,5,0x000000,0x332400,"46"},
  {11,5,0x332400,0x332400,"0000"},
  {1,6,0x662400,0x662400,"00"},
  {2,6,0x000000,0x662400,"4e"},
  {3,6,0x664900,0x664900,"00"},
  {4,6,0x664900,0x000000,"4e"},
  {5,6,0x996D40,0x996D40,"0000"},
  {7,6,0x000000,0x996D40,"b8"},
  {8,6,0x994900,0x662400,"c4"},
  {9,6,0x332400,0x662400,"b8"},
  {10,6,0x000000,0x332400,"b8"},
  {11,6,0x332400,0x332400,"0000"},
  {1,7,0x662400,0x662400,"00"},
  {2,7,0x662400,0x000000,"5c"},
  {3,7,0x664900,0x664900,"00"},
  {4,7,0x000000,0x664900,"b8"},
  {5,7,0x996D40,0x996D40,"0000"},
  {7,7,0x000000,0x664900,"b8"},
  {8,7,0x994900,0x994900,"00"},
  {9,7,0x332400,0x994900,"08"},
  {10,7,0x000000,0x332400,"4e"},
  {11,7,0x332400,0x332400,"0000"},
  {1,8,0x662400,0x662400,"00"},
  {2,8,0x000000,0x662400,"b8"},
  {3,8,0x000000,0x664900,"801e"},
  {5,8,0x996D40,0x000000,"bb"},
  {6,8,0x664900,0x996D40,"80"},
  {7,8,0x000000,0x664900,"5c"},
  {8,8,0x994900,0x994900,"00"},
  {9,8,0x000000,0x994900,"a0"},
  {10,8,0x332400,0x000000,"5c"},
  {11,8,0x332400,0x332400,"0000"},
  {1,9,0x000000,0x662400,"a0"},
  {2,9,0x662400,0x000000,"fc"},
  {3,9,0x000000,0x664900,"4e"},
  {4,9,0x994900,0x664900,"b8"},
  {5,9,0x000000,0x994900,"18"},
  {6,9,0x000000,0x996D40,"fc"},
  {7,9,0x664900,0x664900,"00"},
  {8,9,0x662400,0x994900,"40"},
  {9,9,0x332400,0x000000,"b8"},
  {10,9,0x332400,0x332400,"00"},
  {11,9,0x332400,0x000000,"5c"},
  {12,9,0x332400,0x332400,"00"},
  {1,10,0x000000,0x662400,"44"},
  {2,10,0x662400,0x662400,"00"},
  {3,10,0x664900,0x000000,"5c"},
  {4,10,0x994900,0x664900,"b8"},
  {5,10,0x000000,0x994900,"a0"},
  {6,10,0x664900,0x000000,"fcb8"},
  {8,10,0x664900,0x662400,"4c"},
  {9,10,0x662400,0x000000,"4e"},
  {10,10,0x000000,0x332400,"c680fe"},
  {2,11,0x000000,0x662400,"fc"},
  {3,11,0x000000,0x664900,"1880"},
  {5,11,0x000000,0x994900,"5c"},
  {6,11,0x000000,0x664900,"4038b8"},
  {9,11,0x000000,0x662400,"fc"},
  {3,12,0x664900,0x000000,"38"},
  {4,12,0x000000,0x664900,"fe"},
  {6,12,0x664900,0x000000,"08"},
  {7,12,0x000000,0x664900,"a0"}},
}
--@@FIN
--@@FICHIER /usr/lib/misterart_base.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- La vie commune de la base, en arrière-plan : noms des ordinateurs, « Sonner », messages,
-- rapport (gardé par le PC CENTRAL), alerte E2PZ et « Je pars ».
local component = require("component")
local computer = require("computer")
local event = require("event")
local filesystem = require("filesystem")
local serialization = require("serialization")
local S = require("misterart_reglages")

local PORT, PORT_ETAT, MARQUE = 4210, 4211, "MOS1"
local F_PCS, F_MSG, F_RAPPORT, F_DEPART = "/etc/misterart_pcs.cfg", "/etc/misterart_messages.cfg",
  "/etc/misterart_rapport.cfg", "/etc/misterart_depart.cfg"
local EN_LIGNE = 30                          -- secondes sans nouvelles : « Pas de réponse »
local B = {etats={}, rapport=nil, rapportDemande=nil}

local function lireFichier(chemin)
  local f = io.open(chemin, "r")
  if not f then return {} end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  return ok and type(t) == "table" and t or {}
end
local function ecrireFichier(chemin, t)
  local f = io.open(chemin, "w")
  if not f then return false end
  f:write(serialization.serialize(t)) f:close()
  return true
end
local function propre(v, n)
  if type(v) ~= "string" and type(v) ~= "number" then return "" end
  local s = tostring(v):gsub("%c", " ")
  local u = require("unicode")
  return u.sub(s, 1, n)
end

local cfg = S.lire()
function B.recharger() cfg = S.lire() B.annoncer() end
function B.central() return cfg.installees.central == true end
function B.nom() return cfg.pc ~= "" and cfg.pc or "Ordinateur sans nom" end

-- heure réelle (le jeu ne la donne qu'à travers la date d'un fichier)
function B.temps()
  local f = io.open("/tmp/.heure", "w")
  if f then f:write("") f:close() end
  local ok, t = pcall(filesystem.lastModified, "/tmp/.heure")
  return (ok and t or 0)//1000 + (cfg.decalage or 0)*3600
end
local function heure(t) return string.format("%02d:%02d", (t//3600) % 24, (t//60) % 60) end
local function dateHeure(t)
  local ok, s = pcall(os.date, "!%d/%m  %H:%M", t)
  return ok and type(s) == "string" and s or heure(t)
end

local function modem()
  if not component.isAvailable("modem") then return nil end
  return component.modem
end
local function diffuser(...)
  local m = modem()
  if m then pcall(m.broadcast, PORT, MARQUE, ...) end
end
local function envoyer(a, ...)
  local m = modem()
  if m then pcall(m.send, a, PORT, MARQUE, ...) end
end

---------------------------------------------------------------- les ordinateurs de la base
local connus = lireFichier(F_PCS)            -- adresse -> {nom, machines}
local vus = {}                               -- adresse -> heure du dernier signe de vie

function B.annoncer()
  local reseau = require("misterart_reseau")
  diffuser("pc", cfg.pc, serialization.serialize(reseau.mesMachines()))
end
function B.ordinateurs()                     -- les autres ordinateurs, triés par nom
  local liste = {}
  for a,p in pairs(connus) do
    liste[#liste+1] = {adresse=a, nom=p.nom ~= "" and p.nom or "Ordinateur sans nom", machines=p.machines or {},
      enLigne = vus[a] ~= nil and computer.uptime() - vus[a] < EN_LIGNE}
  end
  table.sort(liste, function(x, y) if x.nom == y.nom then return x.adresse < y.adresse end return x.nom < y.nom end)
  return liste
end
function B.nomDe(a)
  local p = connus[a]
  return p and p.nom ~= "" and p.nom or "Ordinateur sans nom"
end
local REVEIL = "MOS_REVEIL"                  -- rallume un ordinateur éteint (carte réseau)
function B.reveiller(a)
  local m = modem()
  if m then pcall(m.send, a, PORT, REVEIL) end
end
function B.oublier(a) connus[a], vus[a] = nil, nil ecrireFichier(F_PCS, connus) end

local function presence(a, nom, machines)
  local ok, ids = pcall(serialization.unserialize, type(machines) == "string" and machines or "{}")
  local liste = {}
  if ok and type(ids) == "table" then for _,id in pairs(ids) do liste[#liste+1] = propre(id, 20) end end
  table.sort(liste)
  nom = propre(nom, 20)
  vus[a] = computer.uptime()
  local p = connus[a]
  if not p or p.nom ~= nom or table.concat(p.machines or {}, ",") ~= table.concat(liste, ",") then
    connus[a] = {nom=nom, machines=liste}
    ecrireFichier(F_PCS, connus)
  end
end

function B.sonner(a) envoyer(a, "sonne") end

---------------------------------------------------------------- messages
local messages = lireFichier(F_MSG)
messages.liste, messages.nonlu = messages.liste or {}, messages.nonlu or {}

local function ajouterMessage(m)
  table.insert(messages.liste, m)
  while #messages.liste > 60 do table.remove(messages.liste, 1) end
  ecrireFichier(F_MSG, messages)
end
-- conv : "tous" ou l'adresse d'un ordinateur
function B.conversation(conv)
  local t = {}
  for _,m in ipairs(messages.liste) do if m.conv == conv then t[#t+1] = m end end
  return t
end
function B.nonLu(conv)
  if conv then return messages.nonlu[conv] == true end
  return next(messages.nonlu) ~= nil
end
function B.lu(conv)
  if messages.nonlu[conv] then messages.nonlu[conv] = nil ecrireFichier(F_MSG, messages) end
end
function B.ecrire(conv, texte)
  texte = propre(texte, 120)
  if texte == "" then return false, "Écris d'abord ton message." end
  if not modem() then return false, "Il faut une carte sans fil." end
  if conv == "tous" then diffuser("msgtous", cfg.pc, texte)
  else
    if not (vus[conv] and computer.uptime() - vus[conv] < EN_LIGNE) then
      return false, B.nomDe(conv).." ne répond pas : message non envoyé."
    end
    envoyer(conv, "msg", cfg.pc, texte)
  end
  ajouterMessage({conv=conv, moi=true, texte=texte, h=heure(B.temps())})
  return true
end
local function recevoirMessage(a, conv, nom, texte)
  ajouterMessage({conv=conv, nom=(propre(nom, 20) ~= "" and propre(nom, 20) or "Ordinateur sans nom"),
    texte=propre(texte, 120), h=heure(B.temps())})
  messages.nonlu[conv] = true
  ecrireFichier(F_MSG, messages)
  pcall(computer.beep, 1047, 0.1) pcall(computer.beep, 1568, 0.1)
end

---------------------------------------------------------------- rapport
local journal = lireFichier(F_RAPPORT)        -- le plus récent en premier

function B.noter(qui, texte, alerte)
  if not B.central() then return end
  table.insert(journal, 1, {d=dateHeure(B.temps()), q=propre(qui, 20), t=propre(texte, 60), a=alerte or nil})
  while #journal > 100 do table.remove(journal) end
  ecrireFichier(F_RAPPORT, journal)
end
-- renvoie la liste, ou nil tant que le PC CENTRAL n'a pas répondu
function B.lireRapport()
  if B.central() then return journal end
  return B.rapport
end
function B.demanderRapport()
  if B.central() then return end
  B.rapport, B.rapportDemande = nil, computer.uptime()
  diffuser("rapport?")
end
local function repondreRapport(a)
  local t = {}
  for i=1,math.min(40, #journal) do t[i] = journal[i] end
  envoyer(a, "rapport", serialization.serialize(t))
end

---------------------------------------------------------------- PC CENTRAL : ce que disent les machines
local NOMS = {porte="Porte des étoiles", reacteur="Réacteur", compresseur="Compresseur", eclairage="Éclairage",
  arc="Lampes arc", hub="Hub d'E2PZ"}
local e2pzDit = false

local function surveiller(a, id, t)
  local avant = B.etats[id]
  B.etats[id] = {adresse=a, t=computer.uptime(), etat=t.etat, niveau=t.niveau, info=t.info,
    pct=tonumber(t.pct), pieces=t.pieces, comp=t.comp}
  local qui = B.nomDe(a)
  if id == "hub" then
    local pct = tonumber(t.pct)
    if pct and pct < cfg.seuil then
      if not e2pzDit then
        e2pzDit = true
        B.noter(qui, "E2PZ faibles : "..pct.." %", true)
        B.alerteE2PZ = pct
      end
    elseif pct and pct > cfg.seuil + 2 then e2pzDit, B.alerteE2PZ = false, nil end
  end
  if not avant or (avant.etat == t.etat and avant.niveau == t.niveau) then return end
  local e = tostring(t.etat)
  if id == "porte" then
    if e == "Vortex ouvert" then B.noter(qui, "Porte ouverte (appel sortant)")
    elseif e == "Appel entrant" then B.noter(qui, "Appel entrant", true)
    elseif e == "Au repos" and (avant.etat == "Vortex ouvert" or avant.etat == "Appel entrant") then B.noter(qui, "Porte refermée") end
  elseif id == "reacteur" and (e == "En marche" or e == "À l'arrêt") and avant.etat ~= t.etat then
    B.noter(qui, e == "En marche" and "Réacteur démarré" or "Réacteur arrêté")
  elseif id == "compresseur" and t.niveau ~= "alerte" then
    -- en mode automatique il s'arrête et repart sans cesse : on ne note que le manuel
    if type(t.comp) == "table" and not t.comp.auto and avant.etat ~= t.etat then
      B.noter(qui, e == "En marche" and "Compresseur mis en marche" or "Compresseur arrêté")
    end
  elseif t.niveau == "alerte" then
    B.noter(qui, (NOMS[id] or id).." : "..e, true)
  elseif id == "eclairage" or id == "arc" or id == "hub" then
    B.noter(qui, (NOMS[id]).." : "..e)
  end
end

---------------------------------------------------------------- « Je pars » / « Je rentre »
local depart = lireFichier(F_DEPART)          -- {parti, lum, arc, comp}
local compte = nil                            -- heure de la coupure

local function ordre(id, action)
  local d = B.etats[id]
  if not d or computer.uptime() - d.t > EN_LIGNE then return false end
  envoyer(d.adresse, "ordre", id, action)
  return true
end
local function allumees(id)
  local t, d = {}, B.etats[id]
  if d and type(d.pieces) == "table" then
    for i=1,16 do if type(d.pieces[i]) == "table" and d.pieces[i].on then t[#t+1] = i end end
  end
  return t
end
local function couper()
  compte = nil
  local d = B.etats.compresseur
  depart = {parti=true, lum=allumees("eclairage"), arc=allumees("arc"),
    comp={auto = d and type(d.comp) == "table" and d.comp.auto == true, marche = d ~= nil and d.etat == "En marche"}}
  ecrireFichier(F_DEPART, depart)
  local absents = {}
  for _,v in ipairs({{"eclairage", "tout_off"}, {"arc", "tout_off"}, {"compresseur", "arret"}}) do
    if B.etats[v[1]] and not ordre(v[1], v[2]) then absents[#absents+1] = NOMS[v[1]] end
  end
  B.noter(B.nom(), "Départ : éclairage, arcs et compresseur coupés")
  if #absents > 0 then B.noter(B.nom(), "Pas de réponse : "..table.concat(absents, ", "), true) end
  pcall(computer.beep, 523, 0.4)
end
function B.partir(secondes)
  if secondes <= 0 then couper() else compte = computer.uptime() + secondes end
end
function B.annulerDepart() compte = nil end
function B.restant() return compte and math.max(0, math.ceil(compte - computer.uptime())) end
function B.parti() return depart.parti == true end
function B.rentrer()
  if not depart.parti then return end
  for _,id in ipairs({"eclairage", "arc"}) do
    for _,i in ipairs(depart[id == "eclairage" and "lum" or "arc"] or {}) do ordre(id, "on:"..i) end
  end
  if depart.comp and depart.comp.auto then ordre("compresseur", "auto")
  elseif depart.comp and depart.comp.marche then ordre("compresseur", "marche") end
  depart = {}
  ecrireFichier(F_DEPART, depart)
  B.noter(B.nom(), "Retour : tout est rallumé")
end

---------------------------------------------------------------- réception
local function recevoir(_, _, a, port, _, marque, genre, p1, p2)
  if marque ~= MARQUE then return end
  if port == PORT_ETAT then
    if genre == "etat" and B.central() and NOMS[p1] and type(p2) == "string" then
      local ok, t = pcall(serialization.unserialize, p2)
      if ok and type(t) == "table" then surveiller(a, p1, t) end
    end
    return
  end
  if port ~= PORT then return end
  if genre == "pc" then presence(a, p1, p2)
  elseif genre == "sonne" then
    local secu = package.loaded.misterart_securite
    if secu then secu.sonner(B.nom()) end
  elseif genre == "msg" then recevoirMessage(a, a, p1, p2)
  elseif genre == "msgtous" then recevoirMessage(a, "tous", p1, p2)
  elseif genre == "rapport?" and B.central() then repondreRapport(a)
  elseif genre == "rapport" and B.rapportDemande and type(p1) == "string" then
    local ok, t = pcall(serialization.unserialize, p1)
    if ok and type(t) == "table" then B.rapport = t end
  end
end

---------------------------------------------------------------- battement
local dernierAnnonce = -100
local function battement()
  local t = computer.uptime()
  if t - dernierAnnonce >= 8 then dernierAnnonce = t B.annoncer() end
  if compte and t >= compte then couper() end
  if B.alerteE2PZ then
    local secu = package.loaded.misterart_securite
    if secu and secu.alerteE2PZ(B.alerteE2PZ, cfg.seuil) then B.alerteE2PZ = nil end
  end
end

local minuterie
function B.demarrer()
  local m = modem()
  if minuterie or not m then return end
  m.open(PORT)
  if m.setWakeMessage then pcall(m.setWakeMessage, REVEIL) end
  if B.central() then m.open(PORT_ETAT) end
  if m.isWireless and m.isWireless() then m.setStrength(400) end
  event.listen("modem_message", recevoir)
  minuterie = event.timer(1, function() pcall(battement) end, math.huge)
end
function B.arreter()
  if not minuterie then return end
  event.cancel(minuterie)
  event.ignore("modem_message", recevoir)
  minuterie = nil
end
return B
--@@FIN
--@@FICHIER /usr/lib/misterart_apps.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Les applications ouvertes. Chacune tourne dans sa propre « case » : on peut la réduire
-- dans la barre du bas sans la fermer ; elle continue alors à travailler sans rien afficher.
local component = require("component")
local computer = require("computer")
local shell = require("shell")

local A = {liste={}, co=nil, cachee=false, reduire=false}
local enTravail, dernier = false, 0

local function securite() return require("misterart_securite") end

-- le programme a ses propres variables, comme lorsqu'il est lancé par OpenOS
local function charger(chemin)
  local env = setmetatable({}, {__index=_G})
  env.load = function(code, nom, mode, e) return load(code, nom, mode, e or env) end
  env.loadfile = function(f, mode, e) return loadfile(f, mode or "t", e or env) end
  env.dofile = function(f)
    local g, err = env.loadfile(f)
    if not g then error(err, 0) end
    return g()
  end
  return loadfile(chemin, "t", env)
end

local function terminee(ok, err)                  -- un « os.exit » n'est pas une erreur
  if ok then return nil end
  if type(err) == "table" then return nil end
  return tostring(err)
end

function A.trouver(id)
  for i,e in ipairs(A.liste) do if e.id == id then return e, i end end
end
local function retirer(e)
  local _, i = A.trouver(e.id)
  if i then table.remove(A.liste, i) end
  if e.id == "porte" then _G.misterartPorteCachee = nil end
end

-- met l'application à l'écran jusqu'à ce qu'elle se ferme ou soit réduite
function A.reprendre(e)
  local V = securite()
  local avant = shell.getWorkingDirectory()
  if e.dossier then shell.setWorkingDirectory(e.dossier) end
  local revient = e.reduite
  e.reduite = false
  if e.id == "porte" then _G.misterartPorteCachee = nil end
  V.placer(e.bouton)
  V.cachee, V.reprise = false, V.reprise + 1
  A.co, A.cachee, A.reduire = e.co, false, false
  if revient and e.id == "porte" then computer.pushSignal("misterart_reprise") end
  local ok, err = coroutine.resume(e.co)
  A.co, A.reduire = nil, false
  local bouton = V.bouton
  V.placer(nil)
  shell.setWorkingDirectory(avant)
  local gpu = component.gpu
  gpu.setResolution(160, 50)
  gpu.setBackground(0x000000) gpu.setForeground(0xFFFFFF)
  if coroutine.status(e.co) == "dead" then
    retirer(e)
    return "fermee", terminee(ok, err)
  end
  e.reduite, e.bouton = true, bouton
  if e.id == "porte" then _G.misterartPorteCachee = true end
  return "reduite"
end

function A.ouvrir(app, bouton)
  local prog, err = charger(app.chemin)
  if not prog then return "fermee", err end
  local e = {id=app.id, nom=app.nom, dossier=app.dossier, bouton=bouton, co=coroutine.create(prog)}
  A.liste[#A.liste+1] = e
  return A.reprendre(e)
end

-- appelé quand l'application à l'écran attend un évènement : doit-elle passer dans la barre ?
function A.doitCeder()
  return A.co ~= nil and (A.cachee or A.reduire) and coroutine.running() == A.co and coroutine.isyieldable()
end

-- les applications réduites font un tour de travail, sans rien dessiner
function A.tourner()
  if enTravail or computer.uptime() - dernier < 0.5 then return end
  local reduites = {}
  for _,e in ipairs(A.liste) do
    if e.reduite and coroutine.status(e.co) == "suspended" then reduites[#reduites+1] = e end
  end
  if #reduites == 0 then return end
  enTravail, dernier = true, computer.uptime()
  local V = securite()
  local L = require("misterart_lib")
  local co, cachee, reduire, bouton, visible = A.co, A.cachee, A.reduire, V.bouton, V.cachee
  for _,e in ipairs(reduites) do
    local ecran = L.sauver()
    A.co, A.cachee, V.cachee = e.co, true, true
    V.placer(e.bouton)
    local ok, err = coroutine.resume(e.co)
    e.bouton = V.bouton
    L.restaurer(ecran)
    if coroutine.status(e.co) == "dead" then
      retirer(e)
      A.erreur = terminee(ok, err)
    end
  end
  A.co, A.cachee, A.reduire, V.cachee = co, cachee, reduire, visible
  V.placer(bouton)
  enTravail = false
end

return A
--@@FIN
--@@FICHIER /usr/bin/misterart.lua
-- Misterart OS : créé par LeMisterart et IA Claude
--[[
Misterart OS : système d'exploitation pour quelques mods (OpenComputers)
Il faut : GPU et écran de niveau 3, 2 barrettes de mémoire de niveau 3.5.
]]--
local component = require("component")
local computer = require("computer")
local event = require("event")
local filesystem = require("filesystem")
local shell = require("shell")
local term = require("term")
local unicode = require("unicode")

local gpu = component.gpu
if gpu.maxResolution() < 160 then
  io.stderr:write("Misterart OS demande une carte graphique et un écran de niveau 3.\n")
  return
end

local L = require("misterart_lib")
local S = require("misterart_reglages")
local icone = require("misterart_icones")
local logo = require("misterart_logo")
local veille = require("misterart_veille")
local securite = require("misterart_securite")
local reseau = require("misterart_reseau")
local base = require("misterart_base")
local apps = require("misterart_apps")

local mode = ...            -- "boot" : lancement à l'allumage
-- une mise à jour a été téléchargée : on l'installe avant tout le reste
if mode == "boot" then
  local ok, maj = pcall(require, "misterart_maj")
  if ok then maj.installer() end
end
local cfg = S.lire()

---------------------------------------------------------------- plusieurs ordinateurs : chacun son écran
local function attacher(a)
  gpu.bind(a)
  gpu.setResolution(160, 50)
  pcall(term.bind, gpu)
  pcall(component.setPrimary, "screen", a)
  local k = component.invoke(a, "getKeyboards")[1]
  if k then pcall(component.setPrimary, "keyboard", k) end
end
local function choisirEcran()
  local liste = {}
  for a in component.list("screen") do liste[#liste+1] = a end
  if #liste < 2 then return end
  table.sort(liste)
  for _,b in ipairs(liste) do if cfg.principal == b then attacher(b) return end end
  local f = io.open("/ags/ecran.cfg", "r")
  if f then
    local a = f:read("*a") f:close()
    for _,b in ipairs(liste) do if a == b then attacher(a) return end end
  end
  local avecClavier = {}                           -- un seul écran a un clavier : c'est lui
  for _,a in ipairs(liste) do
    local ok, k = pcall(component.invoke, a, "getKeyboards")
    if ok and k and #k > 0 then avecClavier[#avecClavier+1] = a end
  end
  if #avecClavier == 1 then
    attacher(avecClavier[1])
    cfg.principal = avecClavier[1]
    S.ecrire(cfg)
    return
  end
  for i,a in ipairs(liste) do
    gpu.bind(a)
    local w, h = gpu.maxResolution()
    gpu.setResolution(w, h)
    gpu.setBackground(0x000000) gpu.setForeground(0xFFFFFF) gpu.fill(1, 1, w, h, " ")
    gpu.set(3, 3, "ÉCRAN "..i)
    gpu.set(3, 5, "Touchez l'écran qui est à côté de CET ordinateur.")
  end
  local choisi
  local fin = computer.uptime() + 180
  while not choisi and computer.uptime() < fin do
    local e, a = event.pull(1, "touch")
    for _,b in ipairs(liste) do if e and a == b then choisi = a end end
  end
  attacher(choisi or liste[1])
  if choisi then
    cfg.principal = choisi
    S.ecrire(cfg)
    filesystem.makeDirectory("/ags")
    local s = io.open("/ags/ecran.cfg", "w")
    if s then s:write(choisi) s:close() end
  end
end

---------------------------------------------------------------- lumières : on remet l'état enregistré
local function lireTable(chemin)
  local f = io.open(chemin, "r")
  if not f then return nil end
  local ok, t = pcall(require("serialization").unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" then return t end
end
local function remettreLumieres()
  if not component.isAvailable("redstone") or not component.redstone.setBundledOutput then return end
  for _,v in ipairs({{"/etc/base.cfg", cfg.faces.eclairage, false}, {"/etc/arc.cfg", cfg.faces.arc, true}}) do
    local t = lireTable(v[1])
    if t and t.on then
      local values = {}
      for i=1,16 do
        local on = t.on[i] == true
        if v[3] then values[i-1] = on and 0 or 255 else values[i-1] = on and 255 or 0 end
      end
      S.envoyer(component.redstone, v[2], values)
    end
  end
end

---------------------------------------------------------------- dessins en points fins
local function braille(liste, ox, oy, fond)
  for _,r in ipairs(liste) do
    local fg, bg = logo.PAL[r[3]], r[4] == 0 and fond or logo.PAL[r[4]]
    local x = ox + r[1]
    for m in r[5]:gmatch("%x%x") do
      local n = tonumber(m, 16)
      L.cell(x, oy + r[2], n == 0 and " " or unicode.char(0x2800 + n), fg, bg)
      x = x + 1
    end
  end
end

---------------------------------------------------------------- démarrage
local function demarrage()
  math.randomseed(math.floor(computer.uptime()*1000))
  local duree = 5
  L.clear()
  L.fill(0, 0, 160, 50, 0x000000)
  braille(logo.LOGO, 0, 0, 0x000000)
  L.ctext(0, 160, 32, L.spaced("MISTERART OS").."     v1.1", 0xFFFFFF, 0x000000)
  L.ctext(0, 160, 34, "système d'exploitation pour quelques mods", 0x66FF40, 0x000000)
  L.rect(52, 74, 56, 6, 0x787878) L.rect(53, 75, 54, 4, 0x000000)
  local start = computer.uptime()
  repeat
    local p = math.min(1, (computer.uptime()-start)/duree)
    for k=0,8 do L.rect(54 + k*6, 76, 5, 2, k < math.floor(p*9 + 0.5) and 0x66FF40 or 0x1E1E1E) end
    L.ctext(0, 160, 42, " Chargement...  "..math.floor(p*100).." % ", 0xC3C3C3, 0x000000)
    L.flush()
    event.pull(0.2, "misterart_attente")
  until computer.uptime() - start >= duree
end

---------------------------------------------------------------- heure et batterie
local function heureReelle()
  local f = io.open("/tmp/.heure", "w")
  if not f then return nil end
  f:write("") f:close()
  local t = filesystem.lastModified("/tmp/.heure") // 1000 + cfg.decalage*3600
  return string.format("%02d:%02d", (t//3600) % 24, (t//60) % 60)
end
local function reserve()
  if not component.isAvailable("br_reactor") then return nil end
  local br = component.br_reactor
  local ok1, a = pcall(br.getEnergyStored)
  local ok2, b = pcall(br.getEnergyCapacity)
  if not ok1 or not a then return nil end
  return math.max(0, math.min(100, math.floor(100*a/math.max(1, ok2 and b or 10000000) + 0.5)))
end

---------------------------------------------------------------- applications
local APPS = {
  {id="central", nom="Centre de contrôle", chemin="/usr/misterart/central.lua"},
  {id="porte", nom="Porte des étoiles", chemin="/ags/SG_Dialer_SGC.lua", dossier="/ags", besoin="stargate", manque="Aucune porte des étoiles reliée à cet ordinateur."},
  {id="eclairage", nom="Éclairage", chemin="/usr/misterart/eclairage.lua"},
  {id="arc", nom="Lampes arc", chemin="/usr/misterart/arc.lua"},
  {id="reacteur", nom="Réacteur", chemin="/usr/misterart/reacteur.lua"},
  {id="labo", nom="Laboratoire", chemin="/usr/misterart/labo.lua"},
  {id="compresseur", nom="Compresseur", chemin="/usr/misterart/compresseur.lua"},
  {id="e2pz", nom="E2PZ", chemin="/usr/misterart/e2pz_app.lua", besoin="zpmhub", manque="Aucun hub d'E2PZ relié à cet ordinateur."},
  {id="reservoir", nom="Réservoir eau", chemin="/usr/misterart/reservoir_app.lua", besoin="debug", manque="Il faut la Carte de débogueur dans cet ordinateur."},
  {id="ecrans", nom="Écrans", interne=true},
}
-- place du bouton cadenas dans chaque application (le réacteur la choisit selon son style)
local CADENAS = {eclairage={x=120, y=0}, arc={x=120, y=0}, labo={x=135, y=0}, compresseur={x=135, y=0}, central={x=118, y=0}, e2pz={x=135, y=0}, reservoir={x=135, y=0}}
local DESCRIPTIONS = {central="Toute la base", porte="Just Stargate", eclairage="Lampes de la base", arc="Projecteurs",
  reacteur="Extreme Reactors", labo="Cultures et recherche", compresseur="Air comprimé",
  e2pz="Centrale des Anciens", reservoir="Eau et pompe", ecrans="Écrans en plus"}
local running, menu, message = true, false, nil
local selection, dernierClic = nil, 0       -- icône en surbrillance, heure du clic
local cadenasVue = nil
local fenetres, glisse = {}, nil            -- fenêtres ouvertes (la dernière est au-dessus)
local vue, reglagesReduits = "bureau", false
local FONDS  = {0x006D80, 0x004980, 0x004900, 0x330049, 0x660000, 0x996D00, 0x1E1E1E, 0x787878}
local BARRES = {0x004980, 0xC3C3C3, 0x004900, 0x330049, 0x660000, 0x996D00, 0x006D80, 0x787878}
local CADRES = {0x000080, 0x1E1E1E, 0x004900, 0x330049, 0x660000, 0x996D00, 0x006D80, 0x787878}

local edit, props, saisie, info = nil, false, nil, nil
local saisieCle = "base"                    -- quel nom est en train d'être écrit
local saisieMin, dossier, histo, pos, deroule, recherche = nil, 0, {0}, 1, nil, nil
local onglet, compte = 1, nil              -- onglet ouvert, fenêtre « Session »
local dernier = computer.uptime()           -- dernier clic ou dernière touche
local attraper, deplacer, poser

---------------------------------------------------------------- écran de veille
local function infosVeille()
  local jeu = os.date("%H:%M")
  local reel = cfg.reel and heureReelle()
  return {grand = reel or jeu, ligne = reel and ("Heure du jeu   "..jeu) or "Heure du jeu", pct = cfg.batterie and reserve() or nil}
end
local function veiller(anim, essai)
  menu = false
  veille.mouvement = cfg.detecteur
  veille.jouer(anim or cfg.anim, infosVeille)
  if not essai then securite.verrouiller(true) end       -- ne fait rien sans mot de passe
  dernier = computer.uptime()
end

local function ouvrirParametres()
  if reglagesReduits then vue, reglagesReduits = "parametres", false return end
  edit = S.lire()
  vue = "parametres"
  dossier, histo, pos, deroule, recherche = 0, {0}, 1, nil, nil
  onglet, compte = 1, nil
  saisie, saisieMin, props, info = nil, nil, false, nil
end

local function apresApplication(etat, err)
  securite.placer(nil)
  cadenasVue = nil
  gpu.setResolution(160, 50)
  gpu.setBackground(0x000000) gpu.setForeground(0xFFFFFF)
  L.invalidate()
  if err then message = unicode.sub(err, 1, 96) end
  cfg = S.lire()
  base.recharger()
  dernier = computer.uptime()
end
local function reprendre(e)
  menu, message, selection = false, nil, nil
  L.liberer()
  apresApplication(apps.reprendre(e))
end
local ouvrirEcrans
local function lancer(app)
  if app.interne then return ouvrirEcrans() end
  local e = apps.trouver(app.id)
  if e then return reprendre(e) end                   -- déjà ouverte, réduite dans la barre
  if app.besoin and not component.isAvailable(app.besoin) then message = app.manque return end
  if not filesystem.exists(app.chemin) then message = "Programme introuvable : relancez l'installation." return end
  if #apps.liste > 0 and computer.freeMemory() < 350*1024 then
    message = "Pas assez de mémoire : ferme d'abord une application réduite." return
  end
  menu, message = false, nil
  L.liberer()
  apresApplication(apps.ouvrir(app, CADENAS[app.id]))
end

---------------------------------------------------------------- bureau (façon vieux Windows)
local GR2, FONCE, BLANC, NAVY2 = 0xC3C3C3, 0x787878, 0xFFFFFF, 0x000080

local function relief(x, y, w, h, c, enfonce, fg, label, action)
  -- bouton d'une case de haut : bords clair et foncé sur les côtés
  L.fill(x, y, w, h, c)
  for yy=y,y+h-1 do
    L.cell(x, yy, "▏", enfonce and FONCE or BLANC, c)
    L.cell(x+w-1, yy, "▕", enfonce and BLANC or FONCE, c)
  end
  if h >= 3 then
    for xx=x,x+w-1 do
      L.cell(xx, y, "▔", enfonce and FONCE or BLANC, c)
      L.cell(xx, y+h-1, "▁", enfonce and BLANC or FONCE, c)
    end
  end
  if label then L.ctext(x, w, y + h//2, label, fg or 0x000000, c) end
  if action then L.zone(x, y, w, h, action) end
end
local function jauge(x, y, w, frac, couleur)
  L.fill(x, y, w, 1, BLANC)
  local n = math.floor(w*math.max(0, math.min(1, frac)) + 0.5)
  if n > 0 then L.fill(x, y, n, 1, couleur) end
end

----------------- fenêtres
local TITRES = {ordinateur="Ordinateur", peripheriques="Périphériques", installer="Installer une application",
  messages="Messages", rapport="Rapport de la base"}
local TAILLE_F = {ordinateur={46, 34}, peripheriques={92, 43}, installer={114, 34}, messages={112, 40}, rapport={128, 38}}
local conv, msgSaisie, msgErreur, page = "tous", "", nil, 0     -- messagerie et rapport
local envoyerMessage
local function rang(id) for i,f in ipairs(fenetres) do if f.id == id then return i end end end
local function fermer(id) local i = rang(id) if i then table.remove(fenetres, i) end end
local function devant(id)
  local i = rang(id)
  if not i then return end
  local f = table.remove(fenetres, i)
  f.reduite = false
  fenetres[#fenetres+1] = f
end
local function ouvrirFenetre(id)
  menu, message = false, nil
  if id == "rapport" and not rang(id) then page = 0 base.demanderRapport() end
  if rang(id) then devant(id) return end
  if #fenetres >= 4 then table.remove(fenetres, 1) end
  local w, h = TAILLE_F[id][1], TAILLE_F[id][2]
  local d = #fenetres
  fenetres[#fenetres+1] = {id=id, w=w, h=h, x=math.min(160-w, 24 + d*14), y=math.min(47-h, 3 + d*5)}
end
-- clic sur une barre de titre : on attrape la fenêtre
function attraper(x, y)
  if menu then return false end
  for i=#fenetres,1,-1 do
    local f = fenetres[i]
    if not f.reduite and x >= f.x and x < f.x+f.w and y >= f.y and y < f.y+f.h then
      if y == f.y + 0 or y == f.y + 1 then
        if x < f.x + f.w - 9 then
          devant(f.id)
          glisse = {f=f, dx=x-f.x, dy=y-f.y, x=f.x, y=f.y}
          return true
        end
      end
      return false
    end
  end
  return false
end
function deplacer(x, y)
  if not glisse then return end
  glisse.x = math.max(0, math.min(160 - glisse.f.w, x - glisse.dx))
  glisse.y = math.max(0, math.min(47 - glisse.f.h, y - glisse.dy))
end
function poser()
  if glisse then glisse.f.x, glisse.f.y, glisse = glisse.x, glisse.y, nil end
end

----------------- disques
local function disques()
  local boot, tmp = computer.getBootAddress(), computer.tmpAddress and computer.tmpAddress()
  local liste, autres = {}, {}
  for a in component.list("filesystem") do
    if a ~= tmp then
      local ok, total, pris = pcall(function()
        local p = component.proxy(a) return p.spaceTotal(), p.spaceUsed()
      end)
      if ok and total then
        local d = {total=total, pris=pris, disquette = total <= 1048576 and a ~= boot, boot = a == boot}
        if d.boot then table.insert(liste, 1, d) else autres[#autres+1] = d end
      end
    end
  end
  table.sort(autres, function(a, b) return (a.disquette and 1 or 0) < (b.disquette and 1 or 0) end)
  local n, disq = 1, 0
  for _,d in ipairs(liste) do d.nom = "Disque dur (C:)" end
  for _,d in ipairs(autres) do
    if d.disquette then disq = disq + 1 d.nom = disq == 1 and "Disquette (A:)" or "Disquette (B:)"
    else n = n + 1 d.nom = "Disque dur n°"..n.." ("..string.char(66 + n)..":)" end
    liste[#liste+1] = d
  end
  return liste
end
local function taille(o)
  if o >= 1048576 then return (string.format("%.1f Mo", o/1048576):gsub("%.", ",")) end
  return math.floor(o/1024).." Ko"
end

----------------- pièces et branchements
local NOMS_C = {gpu="Carte graphique", eeprom="EEPROM", internet="Carte internet", redstone="Redstone",
  data="Carte de données", screen="Écran", keyboard="Clavier", motion_sensor="Détecteur de mouvement",
  stargate="Porte des étoiles", br_reactor="Réacteur", disk_drive="Lecteur de disquette", filesystem="Disque",
  flux_compressor="Compresseur", air_compressor="Compresseur", modem="Carte réseau", tunnel="Carte liée",
  adapter="Adaptateur", geolyzer="Géoanalyseur", transposer="Transposeur", hologram="Projecteur holographique"}
-- « getDeviceInfo » fige l'ordinateur une seconde : on ne relit le matériel que s'il change
local connu
local function releve()
  local dans, hors, total = {}, {}, 0
  local function ajouter(t, nom)
    for _,v in ipairs(t) do if v.nom == nom then v.n = v.n + 1 return end end
    t[#t+1] = {nom=nom, n=1}
  end
  local ok, infos = pcall(function() return computer.getDeviceInfo() end)
  if ok and infos then
    for _,d in pairs(infos) do
      if d.class == "processor" then ajouter(dans, "Processeur")
      elseif d.class == "memory" and d.description ~= "EEPROM" then ajouter(dans, "Barrette de mémoire") end
    end
  end
  table.sort(dans, function(a, b) return a.nom > b.nom end)
  local tmp = computer.tmpAddress and computer.tmpAddress()
  local tous = {}
  for a, genre in component.list() do tous[#tous+1] = {a, genre} end
  table.sort(tous, function(a, b) return a[2] < b[2] end)
  for _,v in ipairs(tous) do
    local a, genre = v[1], v[2]
    if genre ~= "computer" then
      total = total + 1
      local nom = NOMS_C[genre] or genre
      local ok2, emplacement = pcall(function() return component.slot(a) end)
      if genre == "modem" then
        local o, sf = pcall(component.invoke, a, "isWireless")
        if o and sf then nom = "Carte sans-fil" end
      elseif genre == "filesystem" then nom = "Disque dur ou disquette" end
      if a ~= tmp then
        ajouter((ok2 and type(emplacement) == "number" and emplacement >= 0) and dans or hors, nom)
      end
    end
  end
  return dans, hors, total
end
local function inventaire()
  local adresses = {}
  for a in component.list() do adresses[#adresses+1] = a end
  table.sort(adresses)
  local signature = table.concat(adresses, " ")
  if not connu or connu.signature ~= signature then
    connu = {signature=signature, releve()}
  end
  return connu[1], connu[2], connu[3]
end

----------------- contenu des fenêtres
local CONTENU = {}
CONTENU.ordinateur = function(f, x, y)
  L.fill(x+2, y+3, f.w-4, f.h-5, BLANC)
  local px, py = x + f.w//2 - 12, (y+5)*2          -- l'écran et son boîtier, en gros points
  L.rect(px+2, py, 18, 12, 0x4B4B4B) L.rect(px+3, py+1, 16, 10, 0x3391FF)
  L.rect(px+9, py+12, 4, 3, 0x787878) L.rect(px+5, py+15, 12, 2, 0x4B4B4B)
  L.rect(px+14, py+14, 8, 8, 0x996D00) L.rect(px+16, py+16, 4, 4, 0xFFDB00)
  L.ctext(x+2, f.w-4, y+17, "Périphériques", 0x000000, BLANC)
  L.zone(x+4, y+4, f.w-8, 15, function() ouvrirFenetre("peripheriques") end)
  icone.petite("parametres", x + f.w//2 - 6, y+22, BLANC)
  L.ctext(x+2, f.w-4, y+29, "Paramètres", 0x000000, BLANC)
  L.zone(x+4, y+21, f.w-8, 10, function() menu = false ouvrirParametres() end)
end
CONTENU.peripheriques = function(f, x, y)
  local yy = y + 3
  for i,d in ipairs(disques()) do
    if i > 3 then break end
    L.text(x+4, yy, d.nom, NAVY2, GR2)
    jauge(x+4, yy+1, f.w-8, d.pris/math.max(1, d.total), NAVY2)
    L.text(x+4, yy+2, taille(d.total - d.pris).." libres sur "..taille(d.total), 0x4B4B4B, GR2)
    yy = yy + 3
  end
  yy = yy + 1
  local dans, hors, total = inventaire()
  local function liste(titre, t, cx)
    local l = yy
    L.text(cx, l, titre, NAVY2, GR2) l = l + 1
    for _,v in ipairs(t) do
      if l >= y + f.h - 5 then return end
      L.text(cx+2, l, unicode.sub(v.nom..(v.n > 1 and ("  × "..v.n) or ""), 1, 40), 0x000000, GR2) l = l + 1
    end
  end
  local ecrans = 0
  for _ in component.list("screen") do ecrans = ecrans + 1 end
  if ecrans >= 2 then
    relief(x+f.w-30, y+f.h-5, 26, 1, GR2, false, 0x000000, "Régler les écrans ›", function() ouvrirEcrans() end)
  end
  liste("DANS LA TOUR", dans, x+4)
  liste("BRANCHÉ À L'ORDINATEUR", hors, x+48)
  L.text(x+4, y+f.h-4, "Composants : "..total.."   (maximum 16 avec un processeur de niveau 3)", 0x000000, GR2)
  jauge(x+4, y+f.h-3, f.w-8, total/16, total >= 15 and 0x990000 or 0x009240)
end

----------------- messages
local function destinataires()
  local t = {{id="tous", nom="Tout le monde"}}
  for _,p in ipairs(base.ordinateurs()) do t[#t+1] = {id=p.adresse, nom=p.nom, enLigne=p.enLigne} end
  return t
end
function envoyerMessage()
  local ok, err = base.ecrire(conv, msgSaisie)
  if ok then msgSaisie, msgErreur = "", nil else msgErreur = err end
end
local function couperLignes(s, n)
  local t = {}
  while unicode.len(s) > n do t[#t+1] = unicode.sub(s, 1, n) s = unicode.sub(s, n+1) end
  t[#t+1] = s
  return t
end
CONTENU.messages = function(f, x, y)
  local liste = destinataires()
  L.fill(x+3, y+3, 30, f.h-5, BLANC)
  L.text(x+5, y+4, "ÉCRIRE À :", NAVY2, BLANC)
  for i,d in ipairs(liste) do
    if i > 10 then break end
    local yy = y + 6 + (i-1)*3
    local choisi = d.id == conv
    local fond = choisi and NAVY2 or BLANC
    L.fill(x+3, yy, 30, 3, fond)
    L.text(x+5, yy+1, unicode.sub(d.nom, 1, 22), choisi and BLANC or (d.enLigne == false and FONCE or 0x000000), fond)
    if base.nonLu(d.id) and not choisi then L.text(x+30, yy+1, "●", 0xFF0000, fond) end
    L.zone(x+3, yy, 30, 3, function() conv, msgErreur = d.id, nil end)
  end
  if rang("messages") == #fenetres then base.lu(conv) end
  local mx, mw, mh = x+36, f.w-39, f.h-10
  L.fill(mx, y+3, mw, mh, BLANC)
  local lignes = {}
  for _,m in ipairs(base.conversation(conv)) do
    lignes[#lignes+1] = {(m.moi and "Moi" or m.nom).."  —  "..m.h, 0x4B4B4B, m.moi}
    for _,l in ipairs(couperLignes(m.texte, 44)) do lignes[#lignes+1] = {l, m.moi and NAVY2 or 0x000000, m.moi} end
    lignes[#lignes+1] = {"", 0, false}
  end
  local n = mh - 2
  for i=math.max(1, #lignes - n + 1), #lignes do
    local l = lignes[i]
    local yy = y + 4 + i - math.max(1, #lignes - n + 1)
    L.text(l[3] and mx + mw - 47 or mx + 3, yy, l[1], l[2], BLANC)
  end
  if #lignes == 0 then L.ctext(mx, mw, y+12, "Aucun message pour le moment.", FONCE, BLANC) end
  if msgErreur then L.text(mx, y+f.h-6, unicode.sub(msgErreur, 1, mw), 0x990000, GR2) end
  L.fill(mx, y+f.h-5, mw-20, 3, BLANC)
  if msgSaisie == "" then L.text(mx+2, y+f.h-4, "Écris ton message…", FONCE, BLANC)
  else L.text(mx+2, y+f.h-4, unicode.sub(msgSaisie.."_", math.max(1, unicode.len(msgSaisie) - (mw-27))), 0x000000, BLANC) end
  relief(mx+mw-18, y+f.h-5, 18, 3, 0xFFF0A0, false, 0x000000, "Envoyer", envoyerMessage)
end

----------------- rapport
CONTENU.rapport = function(f, x, y)
  L.fill(x+3, y+3, f.w-6, f.h-8, BLANC)
  L.fill(x+3, y+3, f.w-6, 1, GR2)
  L.text(x+6, y+3, "DATE ET HEURE", 0x000000, GR2)
  L.text(x+32, y+3, "ORDINATEUR", 0x000000, GR2)
  L.text(x+57, y+3, "CE QUI S'EST PASSÉ", 0x000000, GR2)
  local journal = base.lireRapport()
  local parPage = (f.h-10)//2
  if not journal then
    local muet = computer.uptime() - (base.rapportDemande or 0) > 4
    L.ctext(x, f.w, y+14, muet and "Le PC CENTRAL ne répond pas : vérifie qu'il est allumé." or "Je demande le rapport au PC CENTRAL…", 0x000000, BLANC)
  elseif #journal == 0 then
    L.ctext(x, f.w, y+14, "Rien à signaler pour le moment.", 0x000000, BLANC)
  else
    page = math.max(0, math.min(page, (#journal-1)//parPage))
    for i=1,parPage do
      local e = journal[page*parPage + i]
      if not e then break end
      local yy = y + 3 + i*2
      L.text(x+6, yy, unicode.sub(tostring(e.d), 1, 22), 0x000000, BLANC)
      L.text(x+32, yy, unicode.sub(tostring(e.q), 1, 22), 0x000000, BLANC)
      L.text(x+57, yy, unicode.sub(tostring(e.t), 1, 64), e.a and 0x990000 or 0x000000, BLANC)
    end
  end
  relief(x+3, y+f.h-4, 24, 3, GR2, false, 0x000000, "▲ Plus récent", function() page = page - 1 end)
  relief(x+29, y+f.h-4, 24, 3, GR2, false, 0x000000, "▼ Plus ancien", function() page = page + 1 end)
  if not base.central() then
    relief(x+55, y+f.h-4, 24, 3, GR2, false, 0x000000, "↻ Actualiser", function() base.demanderRapport() end)
  end
  relief(x+f.w-23, y+f.h-4, 20, 3, GR2, false, 0x000000, "Fermer", function() fermer("rapport") end)
end
CONTENU.installer = function(f, x, y)
  L.fill(x+2, y+3, f.w-4, f.h-6, BLANC)
  for i,app in ipairs(APPS) do
    local tx, ty = x + 2 + ((i-1)%5)*22, y + 3 + ((i-1)//5)*14
    local ok = cfg.installees[app.id]
    icone.petite(app.id, tx+5, ty+1, BLANC)
    if ok then L.text(tx+19, ty+1, "✓", 0x009240, BLANC) end
    L.ctext(tx, 22, ty+7, app.nom, 0x000000, BLANC)
    L.ctext(tx, 22, ty+8, DESCRIPTIONS[app.id], FONCE, BLANC)
    relief(tx+2, ty+10, 18, 3, GR2, false, 0x000000, ok and "Retirer" or "Installer", function()
      cfg.installees[app.id] = not ok or nil
      if not S.ecrire(cfg) then message = "Enregistrement impossible." end
    end)
  end
  L.text(x+3, y+f.h-2, "✓ = déjà installée (raccourci sur le bureau)", 0x000000, GR2)
end

local function dessinerFenetre(f, actif)
  local x, y, w, h = f.x, f.y, f.w, f.h
  L.fill(x, y, w, h, GR2)
  for xx=x,x+w-1 do L.cell(xx, y+h-1, "▁", FONCE, GR2) end
  for yy=y,y+h-1 do L.cell(x, yy, "▏", BLANC, GR2) L.cell(x+w-1, yy, "▕", FONCE, GR2) end
  local t = actif and (CADRES[cfg.cadre] or NAVY2) or FONCE
  L.fill(x+1, y, w-2, 2, t)
  L.text(x+3, y, TITRES[f.id], BLANC, t)
  L.zone(x, y, w, h, function() devant(f.id) end)
  CONTENU[f.id](f, x, y)
  if not actif then L.zone(x, y, w, h, function() devant(f.id) end) end
  relief(x+w-9, y, 4, 2, GR2, false, 0x000000, nil, function() f.reduite = true table.remove(fenetres, rang(f.id)) table.insert(fenetres, 1, f) end)
  L.text(x+w-8, y, "▁", 0x000000, GR2)
  relief(x+w-5, y, 4, 2, GR2, false, 0x000000, nil, function() fermer(f.id) end)
  L.text(x+w-4, y, "×", 0xD20000, GR2)
end

----------------- icônes du bureau
local function clicIcone(nom, action)       -- un clic sélectionne, un double clic ouvre
  local t = computer.uptime()
  local double = selection == nom and t - dernierClic <= 1.2
  selection, dernierClic, message = nom, t, nil
  if double then
    action()
    selection = nil
  end
end
local function iconesBureau()
  local liste = {
    {nom="Ordinateur", logo=true, action=function() ouvrirFenetre("ordinateur") end},
    {nom="Rapport", id="rapport", action=function() ouvrirFenetre("rapport") end},
  }
  for _,app in ipairs(APPS) do
    if cfg.installees[app.id] then
      liste[#liste+1] = {nom=app.nom, id=app.id, action=function() lancer(app) end}
    end
  end
  return liste
end

-- petite bulle au trait fin (points braille), point rouge dedans s'il y a un message non lu
local BULLE = {"..####..",".#....#.","#......#","#......#","#......#",".#....#.",".#.###..","#......."}
local ROUGE = {[3]="...##...", [4]="...##..."}
local function bulle(cx, cy, fond, encre, point)
  local bits = {{1,8},{2,16},{4,32},{64,128}}
  for l=0,2 do
    for c=0,3 do
      local m, r = 0, 0
      for dy=0,3 do
        for dx=0,1 do
          local y, x = l*4+dy-1, c*2+dx+1
          if BULLE[y] and BULLE[y]:sub(x,x) == "#" then m = m + bits[dy+1][dx+1] end
          if point and ROUGE[y] and ROUGE[y]:sub(x,x) == "#" then r = r + bits[dy+1][dx+1] end
        end
      end
      if m > 0 then L.cell(cx+c, cy+l, unicode.char(0x2800+m), encre, fond)
      elseif r > 0 then L.cell(cx+c, cy+l, unicode.char(0x2800+r), 0xFF0000, fond) end
    end
  end
end

local function bureau()
  L.clear()
  local fond = FONDS[cfg.fond] or FONDS[1]
  L.fill(0, 0, 160, 47, fond)
  L.zone(0, 0, 160, 47, function() selection = nil end)   -- clic dans le vide
  for i,e in ipairs(iconesBureau()) do
    local x, y = ((i-1)//6)*22, ((i-1)%6)*7 + 2        -- 6 par colonne, de haut en bas
    local choisie = selection == e.nom
    local sous = choisie and 0x3392C0 or fond
    if choisie then L.fill(x+4, y, 14, 6, sous) end
    if e.logo then braille(logo.MINI, x+5, y, sous) else icone.petite(e.id, x+5, y, sous) end
    if choisie then L.ctext(x, 22, y+6, " "..e.nom.." ", BLANC, NAVY2)
    else L.ctext(x, 22, y+6, e.nom, BLANC, fond) end
    L.zone(x, y, 22, 7, function() clicIcone(e.nom, e.action) end)
  end
  for i,f in ipairs(fenetres) do
    if not f.reduite then dessinerFenetre(f, i == #fenetres) end
  end
  if glisse then                                   -- contour pendant le déplacement
    local x, y, w, h = glisse.x, glisse.y, glisse.f.w, glisse.f.h
    for xx=x,x+w-1 do L.cell(xx, y, "▀", BLANC, fond) L.cell(xx, y+h-1, "▄", BLANC, fond) end
    for yy=y,y+h-1 do L.cell(x, yy, "▌", BLANC, fond) L.cell(x+w-1, yy, "▐", BLANC, fond) end
  end
  -- barre du bas
  local barre = BARRES[cfg.barre] or GR2
  local encre = barre == GR2 and 0x000000 or BLANC
  L.fill(0, 47, 160, 3, barre)
  for xx=0,159 do L.cell(xx, 47, "▔", BLANC, barre) end
  L.zone(0, 47, 160, 3, function() menu = false end)
  relief(1, 47, 14, 3, GR2, menu, 0x000000, "≡ Menu", function() menu = not menu end)
  -- à droite : heures, petite bulle des messages, nom de l'ordinateur
  local dx = 158
  local function droite(s)
    dx = dx - unicode.len(s)
    L.text(dx, 48, s, encre, barre)
    dx = dx - 3
  end
  if cfg.reel then droite(heureReelle() or "--:--") end
  if cfg.jeu then droite((cfg.reel and "Jeu " or "")..os.date("%H:%M")) end
  dx = dx - 4
  bulle(dx, 47, barre, barre == GR2 and 0x009240 or BLANC, base.nonLu())
  L.zone(dx-1, 47, 6, 3, function() menu = false ouvrirFenetre("messages") end)
  dx = dx - 2
  droite(unicode.sub(base.nom(), 1, 20))
  if cfg.batterie then
    local pct = reserve()
    if pct then droite("⚡"..pct.." %") end
  end
  -- puis les fenêtres ouvertes et les applications réduites
  local boutons = {}
  for _,id in ipairs({"ordinateur", "peripheriques", "installer", "messages", "rapport"}) do
    local i = rang(id)
    if i then
      local f = fenetres[i]
      boutons[#boutons+1] = {nom=TITRES[id], enfonce=not f.reduite and fenetres[#fenetres] == f, action=function() devant(id) end}
    end
  end
  if reglagesReduits then boutons[#boutons+1] = {nom="Paramètres", action=function() vue, reglagesReduits = "parametres", false end} end
  for _,e in ipairs(apps.liste) do boutons[#boutons+1] = {nom=e.nom, action=function() reprendre(e) end} end
  if #boutons > 0 then
    local place = math.max(6, (dx - 16) // #boutons - 1)
    local bx = 17
    for _,b in ipairs(boutons) do
      local w = math.min(unicode.len(b.nom) + 4, place)
      relief(bx, 47, w, 3, GR2, b.enfonce, 0x000000, unicode.sub(b.nom, 1, w-2), b.action)
      bx = bx + w + 1
    end
  end
  if cfg.batterie and securite.energie() <= 20 then L.text(40, 45, " PC : énergie faible ", BLANC, 0x990000) end
  if message then
    L.fill(30, 42, 100, 3, 0x990000)
    L.ctext(30, 100, 43, message, BLANC, 0x990000)
    L.zone(30, 42, 100, 3, function() message = nil end)
  end
  if menu then
    L.clear()
    L.zone(0, 0, 160, 50, function() menu = false end)
    local choixMenu = {
      {"Ordinateur", function() ouvrirFenetre("ordinateur") end},
      {"Paramètres", function() menu = false ouvrirParametres() end},
      {"Périphériques", function() ouvrirFenetre("peripheriques") end},
      {"Installer une application", function() ouvrirFenetre("installer") end},
      {"Messages", function() ouvrirFenetre("messages") end},
      {"Rapport", function() ouvrirFenetre("rapport") end},
      false,
      {"Veille", function() veiller() end},
      {"Redémarrer", function() computer.shutdown(true) end},
      {"Éteindre l'ordinateur", function() menu = false securite.eteindre(false) end},
      {"Quitter le programme", function()
        menu = false
        if #apps.liste > 0 then message = "Ferme d'abord les applications réduites (clique dessus, puis Quitter)."
        else running = false end
      end},
    }
    local h = #choixMenu*2 + 4
    local y0 = 47 - h
    L.fill(0, y0, 42, h, GR2)
    for yy=y0,46 do L.cell(41, yy, "▕", FONCE, GR2) end
    for xx=0,41 do L.cell(xx, y0, "▔", BLANC, GR2) end
    L.fill(1, y0+1, 4, h-2, NAVY2)
    L.zone(0, y0, 42, h, function() end)
    L.fill(5, y0+1, 36, 2, NAVY2)
    L.text(8, y0+1, "☻  "..unicode.sub(securite.nom(), 1, 28), BLANC, NAVY2)
    for i,c in ipairs(choixMenu) do
      local y = y0 + 4 + (i-1)*2
      if c then
        L.text(8, y, c[1], 0x000000, GR2)
        L.zone(5, y, 36, 2, c[2])
      else
        L.text(7, y, string.rep("─", 32), FONCE, GR2)
      end
    end
  end
end

-- « Fils redstone » : côtés du bloc Redstone E/S (0 dessous, 1 dessus, 2 nord, 3 sud, 4 ouest, 5 est)
-- nommés d'après l'avant choisi par le joueur (gauche et droite : les siennes, face à l'avant)
local E = {}
E.cotes = {[2]={3,5,4}, [3]={2,4,5}, [4]={5,2,3}, [5]={4,3,2}}     -- avant -> arrière, gauche, droite
function E.noms(avant)
  if not E.cotes[avant] then avant = 3 end
  local c = E.cotes[avant]
  local n = {[-1]="Toutes", [0]="Dessous", [1]="Dessus", [avant]="Avant"}
  n[c[1]], n[c[2]], n[c[3]] = "Arrière", "Gauche", "Droite"
  return n
end
function E.bloc() return component.isAvailable("redstone") and component.redstone or nil end
function E.remettre()                       -- rend aux côtés leur signal d'avant le test
  local rs, t = E.bloc(), E.test
  if not rs or not t then return end
  for f=0,5 do
    pcall(rs.setOutput, f, t.garde[f].v or 0)
    if t.garde[f].b then pcall(rs.setBundledOutput, f, t.garde[f].b) end
  end
end
function E.stop() E.remettre() E.test = nil end
function E.allumer()
  local rs, t = E.bloc(), E.test
  if not rs then E.test = nil return end
  E.remettre()
  local tous = {}
  for c=0,15 do tous[c] = 255 end           -- simple fil ou câble groupé : tout s'allume
  local face = t.faces[t.i]
  for f=0,5 do
    if f == face or face == -1 then pcall(rs.setOutput, f, 15) pcall(rs.setBundledOutput, f, tous) end
  end
  t.fin = computer.uptime() + 5
end
function E.lancer(genre, faces, cle)
  E.stop()
  local rs = E.bloc()
  if not rs then return false end
  local garde = {}
  for f=0,5 do
    local okv, v = pcall(rs.getOutput, f)
    local okb, b = pcall(rs.getBundledOutput, f)
    garde[f] = {v=okv and v or 0, b=okb and type(b) == "table" and b or nil}
  end
  E.test = {genre=genre, faces=faces, i=1, cle=cle, garde=garde}
  E.allumer()
  return true
end
function E.suivant()
  local t = E.test
  if not t then return end
  t.i = t.i + 1
  if t.i > #t.faces then
    if t.genre == "avant" then t.i = 1 else E.stop() return end
  end
  E.allumer()
end
---------------------------------------------------------------- paramètres (façon vieux Windows)
local GR, GC, NV, NOIR, BL, GS, FB = 0xC3C3C3, 0xE1E1E1, 0x000080, 0x000000, 0xFFFFFF, 0x787878, 0xF0F0F0
local GG = 0xD2D2D2
local DOSSIERS = {
  {nom="Apparence", mots="apparence couleur couleurs fond bureau barre fenetre fenetres"},
  {nom="Bureau", mots="bureau heure jeu reelle decalage batterie"},
  {nom="Énergie et veille", mots="energie alerte bip batterie reserve detecteur mouvement reveil veille son ecran duree minutes animation essayer melodie bienvenue musique bip logo horloge etoiles code"},
  {nom="Système", mots="systeme nom base disque proprietes place mot passe utilisateur session securite verrouiller"},
  {nom="Fils redstone", mots="fils fil redstone cable cables face cote eclairage lampes arc alerte porte compresseur pompe reservoir"},
  {nom="Écrans", mots="ecran ecrans moniteur affichage reservoir deuxieme grand"},
}
local function quitterParametres() vue = "bureau" edit = nil end
local function enregistrer()
  local avantTout = S.lire()
  local ancien = avantTout.base
  if not S.ecrire(edit) then return false end
  for a,v in pairs(edit.ecrans) do
    if v ~= avantTout.ecrans[a] then pcall(function() require("misterart_ecrans").effacer(a) end) end
  end
  cfg = S.lire()
  base.recharger()
  if cfg.base ~= ancien then       -- le nouveau nom passe sur les pupitres
    for _,p in ipairs({"/etc/base.cfg", "/etc/arc.cfg"}) do
      local t = lireTable(p)
      local f = t and io.open(p, "w")
      if f then t.base = cfg.base f:write(require("serialization").serialize(t)) f:close() end
    end
  end
  remettreLumieres()
  return true
end
local function minutes(n) edit.veille = math.max(0, math.min(999, n)) end
local function validerMinutes()
  local n = saisieMin and tonumber(saisieMin)
  if n then minutes(n) end
  saisieMin = nil
end

-- navigation entre les dossiers
local function montrer(i) dossier, deroule, recherche, info = i, nil, nil, nil validerMinutes() end
local function aller(i)
  if i ~= dossier then
    while #histo > pos do table.remove(histo) end
    histo[#histo+1] = i
    pos = #histo
  end
  montrer(i)
end
local function reculer() if pos > 1 then pos = pos - 1 montrer(histo[pos]) end end
local function avancer() if pos < #histo then pos = pos + 1 montrer(histo[pos]) end end

local ACCENTS = {["é"]="e", ["è"]="e", ["ê"]="e", ["à"]="a", ["â"]="a", ["î"]="i", ["ô"]="o", ["û"]="u", ["ç"]="c",
  ["É"]="e", ["È"]="e", ["À"]="a", ["Î"]="i"}
local function chercher()
  local s = (recherche or ""):gsub("[\194-\244][\128-\191]*", ACCENTS):lower()
  recherche = nil
  if s:gsub("%s", "") == "" then return end
  local meilleur, score = nil, 0
  for i,d in ipairs(DOSSIERS) do
    local n = 0
    for mot in s:gmatch("%a+") do
      if #mot > 2 then
        for m in d.mots:gmatch("%a+") do
          if m == mot then n = n + 3 elseif m:sub(1, #mot) == mot then n = n + 2 end
        end
      end
    end
    if n > score then meilleur, score = i, n end
  end
  if meilleur then aller(meilleur) else info = "Aucun réglage trouvé" end
end

-- les dossiers dessinés (petits)
local CX, CY = 0, 0
local function RX(v) return math.floor(CX + (v - CX)*0.62 + 0.5) end
local function RY(v) return math.floor(CY + (v - CY)*0.62 + 0.5) end
local function rect(x, y, w, h, c) L.rect(RX(x), RY(y), math.max(1, RX(x+w)-RX(x)), math.max(1, RY(y+h)-RY(y)), c) end
local function disc(x, y, r, c) L.disc(RX(x), RY(y), math.max(1, math.floor(r*0.62+0.5)), c) end
local function symbole(i, cx, cy)
  CX, CY = cx, cy
  if i == 1 then for k,c in ipairs({0xFF2400, 0x009200, 0x0049C0}) do disc(cx-8+(k-1)*8, cy, 3, c) end
  elseif i == 2 then rect(cx-9, cy-5, 18, 10, NOIR) rect(cx-8, cy-4, 16, 7, 0x66B6FF) rect(cx-3, cy+5, 6, 2, NOIR)
  elseif i == 3 then disc(cx, cy, 6, NV) disc(cx+4, cy-2, 5, 0xFFB600)
  elseif i == 4 then
    disc(cx, cy, 6, 0x4B4B4B)
    for _,d in ipairs({{-7,-1}, {6,-1}, {-1,-7}, {-1,6}}) do rect(cx+d[1], cy+d[2], 2, 2, 0x4B4B4B) end
    disc(cx, cy, 2, 0xFFB600)
  elseif i == 5 then rect(cx-9, cy-1, 18, 2, 0xFF2400) rect(cx-9, cy-5, 4, 10, 0x4B4B4B) rect(cx+5, cy-5, 4, 10, 0x4B4B4B)
  else
    rect(cx-9, cy-6, 13, 8, NOIR) rect(cx-8, cy-5, 11, 6, 0x66B6FF)
    rect(cx-3, cy-1, 13, 8, NOIR) rect(cx-2, cy, 11, 6, 0x66B6FF)
  end
end
local function dessinDossier(i, x, y)
  L.rect(x+1, y, 7, 3, 0x996D00) L.rect(x+2, y+1, 5, 2, 0xFFB600)
  L.rect(x, y+3, 17, 13, 0x996D00) L.rect(x+1, y+4, 15, 2, 0xFFDB80) L.rect(x+1, y+6, 15, 9, 0xFFB600)
  symbole(i, x+8, y+10)
end

local function txt(x, y, s, fg, bg) L.text(x, y, s, fg or NOIR, bg or BL) end
local function btn(x, y, w, h, s, action, bg, fg) L.button(x, y, w, h, s, bg or GC, fg or NOIR, action) end
-- liste à choix ▼ : options = { {valeur, "texte"}, ... }
local function choix(x, y, w, options, actuel, garder)
  local texte = tostring(actuel)
  for _,o in ipairs(options) do if o[1] == actuel then texte = o[2] end end
  if actuel == edit.veille and options.minutes then texte = actuel == 0 and "Jamais" or actuel.." min" end
  btn(x, y, w, 3, texte.."    ▼", function()
    validerMinutes()
    deroule = {x=x, y=y, w=w, options=options, actuel=actuel, garder=garder}
  end)
end
local function case(x, y, nom, on, action)
  txt(x, y, on and "[✔]" or "[  ]")
  txt(x+5, y, nom)
  L.zone(x, y, 7 + unicode.len(nom), 1, action)
end

local PAGES = {}
PAGES[1] = function()      -- apparence
  for r,v in ipairs({{"Fond du bureau :", "fond", FONDS}, {"Barre du bas :", "barre", BARRES}, {"Barre des fenêtres :", "cadre", CADRES}}) do
    local y = 8 + r*7
    txt(24, y+1, v[1])
    for k,c in ipairs(v[3]) do
      local x = 66 + (k-1)*9
      if edit[v[2]] == k then L.fill(x-1, y-1, 9, 5, NOIR) end
      L.fill(x, y, 7, 3, c)
      L.zone(x-1, y-1, 9, 5, function() edit[v[2]] = k end)
    end
  end
end
PAGES[2] = function()      -- bureau
  case(24, 13, "Heure du jeu", edit.jeu, function() edit.jeu = not edit.jeu end)
  case(24, 16, "Heure réelle", edit.reel, function() edit.reel = not edit.reel end)
  case(24, 19, "Batterie (en bas)", edit.batterie, function() edit.batterie = not edit.batterie end)
  txt(72, 16, "Décalage de l'heure :")
  btn(96, 15, 5, 3, "◄", function() edit.decalage = math.max(-12, edit.decalage-1) end)
  L.ctext(101, 8, 16, string.format("%+d h", edit.decalage), NOIR, BL)
  btn(109, 15, 5, 3, "►", function() edit.decalage = math.min(14, edit.decalage+1) end)
  L.fill(24, 23, 112, 1, GR)
  txt(24, 26, "Pour ajouter ou retirer une application :")
  txt(24, 28, "Menu, puis « Installer une application ».")
end
local function fiche(x, y, s, fg) txt(x, y, s, fg, GG) end
local function onglets()
  for i,n in ipairs({"Énergie", "Veille", "Son"}) do
    local x = 16 + (i-1)*22
    local on = i == onglet
    local y, h = on and 11 or 12, on and 4 or 3
    L.fill(x, y, 21, h, on and GG or GR)
    L.ctext(x, 21, 13, n, NOIR, on and GG or GR)
    L.zone(x, y, 21, h, function() validerMinutes() onglet = i end)
  end
  L.fill(14, 15, 132, 25, GG)
end
local ONGLETS = {}
ONGLETS[1] = function()    -- énergie
  local p = math.max(0, math.min(100, math.floor(securite.energie() + 0.5)))
  local c = p <= 10 and 0xFF2400 or p <= 20 and 0xFF9200 or 0x009200
  fiche(24, 19, "Réserve de l'ordinateur :")
  L.fill(66, 18, 48, 3, BL)
  for i=0,10 do if p >= (i+1)*9 then L.fill(67 + i*4, 19, 3, 1, c) end end
  fiche(117, 19, p.." %")
  fiche(24, 24, "Alertes :")
  fiche(66, 24, "à 20 % puis à 10 % de réserve")
  fiche(24, 27, "Arrêt automatique :")
  fiche(66, 27, "à 5 %, après sauvegarde")
  fiche(24, 32, "Bip d'alerte :")
  choix(66, 31, 48, {{true,"Oui"}, {false,"Non"}}, edit.bip, function(v) edit.bip = v end)
end
ONGLETS[2] = function()    -- veille
  fiche(24, 19, "Veille après :")
  choix(66, 18, 48, {{0,"Jamais"}, {1,"1 min"}, {5,"5 min"}, {10,"10 min"}, {30,"30 min"}, minutes=true}, edit.veille,
    function(v) minutes(v) end)
  btn(116, 18, 5, 3, "-", function() saisieMin = nil minutes(edit.veille - 1) end)
  local texte = saisieMin and (saisieMin.."_") or "✎"
  btn(122, 18, 9, 3, texte, function()
    if saisieMin then validerMinutes() else saisieMin = "" end
  end, saisieMin and NV or GC, saisieMin and BL or NOIR)
  btn(132, 18, 5, 3, "+", function() saisieMin = nil minutes(edit.veille + 1) end)
  if saisieMin then fiche(66, 21, "tapez les minutes puis Entrée", GS) end
  fiche(24, 24, "Pendant la veille :")
  local anims = {}
  for _,n in ipairs(veille.NOMS) do anims[#anims+1] = {n:sub(1,1), n} end
  choix(66, 23, 48, anims, edit.anim, function(v) edit.anim = v end)
  btn(116, 23, 21, 3, "▶ Essayer", function() validerMinutes() veille.mouvement = edit.detecteur veiller(edit.anim, true) end)
  fiche(66, 27, "ou « Écran éteint » pour consommer moins", GS)
  fiche(24, 31, "Réveil :")
  fiche(66, 31, "[✔]  Clic ou touche")
  fiche(66, 34, edit.detecteur and "[✔]" or "[  ]")
  fiche(71, 34, "Détecteur de mouvement : on approche, ça se rallume")
  L.zone(66, 33, 62, 3, function() edit.detecteur = not edit.detecteur end)
  fiche(71, 36, "(posez un Détecteur de mouvement près de l'ordinateur)", GS)
end
ONGLETS[3] = function()    -- son
  fiche(24, 20, "Mélodie de bienvenue :")
  choix(66, 19, 48, {{true,"Oui"}, {false,"Non"}}, edit.son, function(v) edit.son = v end)
  btn(116, 19, 21, 3, "♪ Écouter", function() veille.melodie() end)
end
PAGES[3] = function()      -- énergie et veille
  onglets()
  ONGLETS[onglet]()
end

---------------------------------------------------------------- système : base, mot de passe
local function ouvrirCompte(activer)
  local se = securite.lire()
  compte = {nom=se.nom, mdp="", conf="", champ=1, activer=activer}
end
local function validerCompte()
  local se = securite.lire()
  local nom = compte.nom:gsub("^%s+", ""):gsub("%s+$", "")
  if nom == "" then compte.erreur = "Écrivez un nom d'utilisateur." return end
  if compte.mdp ~= compte.conf then
    compte.erreur, compte.mdp, compte.conf, compte.champ = "Les deux mots de passe sont différents.", "", "", 2
    return
  end
  se.nom = nom
  if compte.mdp ~= "" then se.hash = securite.empreinte(compte.mdp) end
  if compte.activer then
    if se.hash == "" then compte.erreur, compte.champ = "Choisissez un mot de passe.", 2 return end
    se.actif = true
  end
  if securite.ecrire(se) then
    info = se.actif and "Mot de passe activé" or "Nom enregistré"
    compte = nil
  else compte.erreur = "Enregistrement impossible." end
end
PAGES[4] = function()      -- système
  local se = securite.lire()
  txt(24, 12, "Nom de cet ordinateur :")
  btn(66, 11, 48, 3, (edit.pc ~= "" and unicode.sub(edit.pc, 1, 20) or "sans nom").."  ✎",
    function() saisieCle, saisie = "pc", edit.pc end, 0xFFF0A0)
  txt(24, 16, "Nom de la base :")
  btn(66, 15, 48, 3, edit.base.."  ✎", function() saisieCle, saisie = "base", edit.base end)
  case(24, 19, "Demander un mot de passe pour ouvrir la session", securite.actif(), function()
    if securite.actif() then
      se.actif = false
      info = securite.ecrire(se) and "Mot de passe désactivé" or "Enregistrement impossible"
    elseif se.hash ~= "" and se.nom ~= "" then
      se.actif = true
      info = securite.ecrire(se) and "Mot de passe activé" or "Enregistrement impossible"
    else ouvrirCompte(true) end
  end)
  txt(24, 22, "Nom d'utilisateur :")
  btn(66, 21, 48, 3, (se.nom ~= "" and se.nom or "Utilisateur").."  ✎", function() ouvrirCompte(false) end)
  txt(24, 26, "Mot de passe :")
  btn(66, 25, 48, 3, (se.hash ~= "" and "●●●●●●" or "aucun").."  ✎", function() ouvrirCompte(false) compte.champ = 2 end)
  if edit.installees.central then
    txt(24, 30, "Alerte E2PZ sous :")
    btn(66, 29, 7, 3, "◄", function() edit.seuil = math.max(1, edit.seuil - (edit.seuil > 5 and 5 or 1)) end)
    L.ctext(73, 34, 30, edit.seuil.." %", NOIR, BL)
    btn(107, 29, 7, 3, "►", function() edit.seuil = math.min(90, edit.seuil < 5 and edit.seuil + 1 or edit.seuil + 5) end)
  end
  local frac = 0
  pcall(function() local p = component.proxy(computer.getBootAddress()) frac = p.spaceUsed()/p.spaceTotal() end)
  txt(24, 34, "Disque utilisé : "..math.floor(frac*100+0.5).." %")
  L.fill(66, 34, 48, 1, GR) L.fill(66, 34, math.floor(48*math.min(1, frac)), 1, NV)
  btn(66, 36, 48, 3, "▣ Propriétés", function() props = true end)
end
PAGES[5] = function()      -- fils redstone
  txt(24, 13, "De quel côté du bloc Redstone E/S part chaque fil ?")
  local noms, faces = E.noms(edit.avant), {}
  for i=0,5 do faces[#faces+1] = {i, noms[i]} end
  local function tester(genre, liste, cle)
    if not E.lancer(genre, liste, cle) then info = "Aucun bloc Redstone E/S relié à cet ordinateur" end
  end
  for i,v in ipairs({{"Éclairage", "eclairage"}, {"Lampes arc", "arc"}, {"Alerte porte", "alerte"}, {"Pompe", "pompe"}}) do
    local y = 10 + i*5
    txt(24, y+1, v[1].." :")
    choix(66, y, 40, faces, edit.faces[v[2]], function(f) edit.faces[v[2]] = f end)
    local t = E.test
    if t and t.cle == v[2] then
      btn(112, y, 22, 3, "● Allumé "..math.max(0, math.ceil(t.fin - computer.uptime())).." s", E.stop, 0xFFF0A0, NOIR)
    else
      btn(112, y, 22, 3, "▶ Tester", function() tester("fil", {edit.faces[v[2]]}, v[2]) end)
    end
  end
  btn(24, 35, 44, 3, "◎ Trouver l'avant", function() tester("avant", {3, 2, 4, 5}) end, 0xFFF0A0, NOIR)
  btn(74, 35, 44, 3, "▶ Tester les 6 côtés", function() tester("tour", {0, 1, 3, 2, 4, 5}) end)
end

PAGES[6] = function()      -- écrans en plus
  local autres = {}
  local ok, M = pcall(require, "misterart_ecrans")
  if ok then autres = M.autres() end
  txt(24, 12, "Choisis ce que chaque écran affiche, puis OK.")
  txt(24, 16, "Écran principal :")
  fiche(54, 16, "  Bureau Misterart OS (ne change pas)          ")
  if #autres == 0 then txt(24, 22, "Aucun autre écran relié à cet ordinateur.", GS) return end
  for i,a in ipairs(autres) do
    if i > 4 then break end
    local y = 15 + i*5
    txt(24, y+1, "Écran "..(i+1).." :")
    choix(54, y, 50, M.CHOIX, edit.ecrans[a] or "", function(v) edit.ecrans[a] = v ~= "" and v or nil end)
    btn(108, y, 30, 3, "Montrer cet écran", function() M.montrer(a, i+1) end)
  end
end

function E.fenetre()                        -- par-dessus la page pendant les deux tests guidés
  local t = E.test
  if not t or t.genre == "fil" then return end
  L.zone(0, 0, 160, 50, function() end)
  L.fill(45, 17, 74, 24, 0x4B4B4B) L.fill(44, 16, 74, 24, GR) L.fill(45, 16, 72, 2, NV)
  if t.genre == "tour" then
    L.text(47, 16, "Test des 6 côtés", BL, NV)
    L.ctext(44, 74, 21, "Côté allumé en ce moment :", NOIR, GR)
    local nom = unicode.upper(E.noms(edit.avant)[t.faces[t.i]]):gsub("[%z\1-\127\194-\244][\128-\191]*", "%0 ")
    L.ctext(44, 74, 24, (nom:gsub(" $", "")), 0xD20000, GR)
    L.ctext(44, 74, 27, t.i.." sur 6  ·  encore "..math.max(0, math.ceil(t.fin - computer.uptime())).." secondes", 0x4B4B4B, GR)
    L.ctext(44, 74, 30, "Regarde quel fil ou quelle machine réagit.", NOIR, GR)
    btn(69, 34, 24, 3, "Arrêter", E.stop)
  else
    L.text(47, 16, "Trouver l'avant", BL, NV)
    L.ctext(44, 74, 21, "Pose une lampe de redstone contre l'AVANT du bloc.", NOIR, GR)
    L.ctext(44, 74, 24, "La lampe est-elle allumée ?", NOIR, GR)
    L.ctext(44, 74, 27, "Essai "..t.i.." sur 4", 0x4B4B4B, GR)
    btn(47, 32, 28, 3, "Elle est allumée !", function()
      local avant = t.faces[t.i]
      E.stop()
      edit.avant = avant
      local c = S.lire()
      c.avant, cfg.avant = avant, avant
      S.ecrire(c)
      info = "Avant trouvé. Tu peux retirer la lampe."
    end, 0xFFF0A0, NOIR)
    btn(77, 32, 24, 3, "Non, suivant", E.suivant)
    btn(103, 32, 12, 3, "Annuler", E.stop)
  end
end

local function barreAdresse()
  local nom = dossier > 0 and DOSSIERS[dossier].nom
  L.fill(8, 5, 144, 5, FB)
  for k,v in ipairs({{"←", pos > 1, reculer}, {"→", pos < #histo, avancer}, {"↑", dossier > 0, function() aller(0) end},
      {"↻", true, function() edit = S.lire() saisie, saisieMin = nil, nil info = "Réglages rechargés" end}}) do
    btn(11 + (k-1)*7, 6, 5, 3, v[1], v[2] and v[3] or nil, FB, v[2] and NOIR or 0xB4B4B4)
  end
  local function menuDossiers() validerMinutes() deroule = {dossiers=true} end
  L.fill(40, 6, 76, 3, BL)
  L.rect(43, 13, 7, 4, NOIR) L.rect(44, 14, 5, 2, BL) L.rect(45, 17, 3, 1, NOIR)
  txt(53, 7, ">") L.zone(52, 6, 3, 3, menuDossiers)
  txt(57, 7, "Paramètres") L.zone(56, 6, 12, 3, function() aller(0) end)
  txt(69, 7, ">") L.zone(68, 6, 3, 3, menuDossiers)
  if nom then
    txt(73, 7, nom)
    local x = 74 + unicode.len(nom)
    txt(x, 7, ">") L.zone(x-1, 6, 3, 3, menuDossiers)
  end
  L.fill(119, 6, 30, 3, recherche and 0xCCDBFF or BL)
  if recherche then txt(121, 7, unicode.sub(recherche.."_", math.max(1, unicode.len(recherche) - 24)), NOIR, 0xCCDBFF)
  else txt(121, 7, "Rechercher un réglage", GS) txt(146, 7, "⌕") end
  L.zone(119, 6, 30, 3, function() validerMinutes() recherche = "" end)
end

local function parametres()
  L.clear()
  local titre = CADRES[edit.cadre] or NV
  L.fill(0, 0, 160, 50, 0x006D80)
  L.fill(8, 2, 144, 46, GR)
  L.fill(8, 2, 144, 3, titre)
  txt(11, 3, "Paramètres"..(dossier > 0 and "  >  "..DOSSIERS[dossier].nom or ""), BL, titre)
  btn(137, 2, 7, 3, "▁▁", function() vue, reglagesReduits = "bureau", true end, GC, NOIR)
  btn(145, 2, 7, 3, "×", quitterParametres, 0xC3C3C3, 0xD20000)
  if securite.actif() then
  end
  barreAdresse()
  L.fill(12, 10, 136, 31, BL)
  if dossier == 0 then
    for i,d in ipairs(DOSSIERS) do
      local x, y = 16 + (i-1)*22, 15
      dessinDossier(i, x+1, y*2)
      L.ctext(x-1, 21, y+10, d.nom, NOIR, BL)
      L.zone(x-1, y, 21, 11, function() aller(i) end)
    end
    txt(12, 44, info or "Cliquez sur un dossier pour l'ouvrir.", NOIR, GR)
  else
    PAGES[dossier]()
    btn(12, 43, 26, 3, "Par défaut", function()
      local d = S.defaut() d.base, d.installees, d.avant = edit.base, edit.installees, edit.avant
      d.principal, d.pc = edit.principal, edit.pc edit = d
      saisieMin, info = nil, "Valeurs par défaut : cliquez sur OK"
    end)
    btn(96, 43, 24, 3, "OK", function()
      validerMinutes()
      if enregistrer() then aller(0) info = "Réglages enregistrés" else info = "Enregistrement impossible" end
    end)
    btn(123, 43, 24, 3, "Annuler", function() edit = S.lire() saisieMin = nil aller(0) end)
    if info then L.ctext(40, 54, 44, info, NV, GR) end
  end

  if deroule then                              -- liste ouverte, par-dessus la page
    L.clear()
    L.zone(0, 0, 160, 50, function() deroule = nil end)
    if deroule.dossiers then
      L.fill(68, 9, 34, 21, GS) L.fill(69, 9, 32, 20, FB)
      for k,d in ipairs(DOSSIERS) do
        local y = 10 + (k-1)*3
        local f = k == dossier and 0xCCDBFF or FB
        btn(70, y, 30, 3, "", function() aller(k) end, f)
        txt(72, y+1, "▣", 0xFFB600, f) txt(75, y+1, d.nom, NOIR, f)
      end
    else
      local d = deroule
      local h = #d.options*3
      local y = d.y + 3
      if y + h > 47 then y = d.y - h end
      L.fill(d.x-1, y-1, d.w+2, h+2, GS)
      for k,o in ipairs(d.options) do
        local sel = o[1] == d.actuel
        btn(d.x, y + (k-1)*3, d.w, 3, o[2], function() d.garder(o[1]) deroule = nil end, sel and NV or FB, sel and BL or NOIR)
      end
    end
  end
  E.fenetre()
  if props then
    L.clear()
    L.fill(39, 14, 82, 21, GR) L.fill(39, 14, 82, 3, titre) txt(42, 15, "Propriétés", BL, titre)
    L.ctext(39, 82, 21, "Misterart OS v1.1", NV, GR)
    L.ctext(39, 82, 24, "Créé et développé par LeMisterart assisté par IA Claude", NOIR, GR)
    btn(52, 29, 24, 3, "Modifier", function()
      props = false
      reseau.diffuserBlague()                       -- tous les autres ordinateurs
      if securite.installer() then securite.blague = true
      else securite.lancerBlague() end
      L.invalidate()
      dernier = computer.uptime()
    end)
    btn(84, 29, 24, 3, "OK", function() props = false end)
  end
  if compte then
    L.clear()
    L.fill(35, 11, 90, 29, GR) L.fill(35, 11, 90, 3, titre) txt(38, 12, "Session", BL, titre)
    for i,c in ipairs({{"Nom d'utilisateur :", "nom"}, {"Mot de passe :", "mdp"}, {"Confirmer le mot de passe :", "conf"}}) do
      local y = 16 + (i-1)*5
      local actif = compte.champ == i
      txt(40, y+1, c[1], NOIR, GR)
      L.fill(70, y, 50, 3, actif and BL or GG)
      local v = compte[c[2]]
      if i > 1 then v = string.rep("●", unicode.len(v)) end
      txt(72, y+1, v..(actif and "_" or ""), NOIR, actif and BL or GG)
      L.zone(70, y, 50, 3, function() compte.champ = i end)
    end
    if securite.lire().hash ~= "" then txt(40, 30, "Laissez les mots de passe vides pour garder l'actuel.", GS, GR) end
    if compte.erreur then L.ctext(35, 90, 32, compte.erreur, 0x990000, GR) end
    btn(54, 35, 24, 3, "OK", validerCompte)
    btn(82, 35, 24, 3, "Annuler", function() compte = nil end)
  end
  if saisie then
    L.clear()
    local function valider()
      local s = saisie:gsub("^%s+", ""):gsub("%s+$", "")
      if s ~= "" or saisieCle == "pc" then edit[saisieCle] = s end
      saisie = nil
    end
    L.fill(43, 17, 74, 15, GR) L.fill(43, 17, 74, 3, titre) txt(46, 18, saisieCle == "pc" and "Nom de cet ordinateur" or "Nom de la base", BL, titre)
    L.fill(58, 22, 44, 3, BL)
    txt(61, 23, saisie.."_")
    btn(56, 27, 22, 3, "OK", valider)
    btn(82, 27, 22, 3, "Annuler", function() saisie = nil end)
  end
end

local function touche(char, code)
  if vue == "bureau" then
    local f = fenetres[#fenetres]
    if f and f.id == "messages" and not f.reduite then
      if code == 28 then envoyerMessage()
      elseif code == 14 then msgSaisie = unicode.sub(msgSaisie, 1, unicode.len(msgSaisie)-1)
      elseif char >= 32 and char ~= 127 and unicode.len(msgSaisie) < 120 then msgSaisie = msgSaisie..unicode.char(char) end
    end
    return
  end
  if compte then
    local k = ({"nom", "mdp", "conf"})[compte.champ]
    if code == 28 then
      if compte.champ < 3 then compte.champ = compte.champ + 1 else validerCompte() end
    elseif code == 15 then compte.champ = compte.champ % 3 + 1
    elseif code == 14 then compte[k] = unicode.sub(compte[k], 1, unicode.len(compte[k])-1) compte.erreur = nil
    elseif char >= 32 and char ~= 127 and unicode.len(compte[k]) < 24 then compte[k] = compte[k]..unicode.char(char) compte.erreur = nil end
  elseif saisieMin then                       -- durée de veille écrite au clavier
    if code == 28 then validerMinutes()
    elseif code == 14 then saisieMin = saisieMin:sub(1, -2)
    elseif char >= 48 and char <= 57 and #saisieMin < 3 then saisieMin = saisieMin..string.char(char) end
  elseif recherche then
    if code == 28 then chercher()
    elseif code == 14 then recherche = unicode.sub(recherche, 1, unicode.len(recherche)-1)
    elseif char >= 32 and char ~= 127 and unicode.len(recherche) < 40 then recherche = recherche..unicode.char(char) end
  elseif saisie then
    if code == 28 then
      local v = saisie:gsub("^%s+", ""):gsub("%s+$", "")
      if v ~= "" or saisieCle == "pc" then edit[saisieCle] = v end
      saisie = nil
    elseif code == 14 then saisie = unicode.sub(saisie, 1, unicode.len(saisie)-1)
    elseif char >= 32 and char ~= 127 and unicode.len(saisie) < (saisieCle == "pc" and 20 or 24) then saisie = saisie..unicode.char(char) end
  end
end

function ouvrirEcrans()
  reglagesReduits = false
  ouvrirParametres()
  aller(6)
end

---------------------------------------------------------------- boucle principale
choisirEcran()
local oldW, oldH = gpu.getResolution()
gpu.setResolution(160, 50)
if term.setCursorBlink then term.setCursorBlink(false) end

local function main()
  securite.bip = cfg.bip
  securite.installer()
  securite.lancerBlague = function()
    require("misterart_blague").lancer(cfg, securite, remettreLumieres)
    package.loaded["misterart_blague"] = nil
  end
  reseau.surBlague = function() securite.blague = true end
  reseau.surMaj = function(central) securite.maj = central end
  securite.lancerMaj = function(central)
    local maj = require("misterart_maj")
    local resultat = maj.executer(central, function(statut) reseau.annoncerMaj(central, statut) end, reseau.couper)
    package.loaded["misterart_maj"] = nil
    return resultat
  end
  pcall(reseau.demarrer)          -- envoie l'état de la machine au Centre de contrôle
  pcall(base.demarrer)            -- noms, messages, rapport, alertes
  -- après une mise à jour : on le dit au central, plusieurs fois au cas où
  local okBilan, central, statut = pcall(function() return require("misterart_maj").bilan() end)
  if okBilan and central then
    event.timer(3, function() reseau.annoncerMaj(central, statut) end, 5)
  end
  -- blague interrompue par une coupure : on remet tout en place
  local coupee = io.open("/etc/misterart_blague", "r")
  if coupee then
    coupee:close()
    require("misterart_blague").restaurer(cfg)
    package.loaded["misterart_blague"] = nil
  end
  if mode == "boot" then
    remettreLumieres()
    if securite.actif() then securite.mode = "bloque" end   -- rien ne répond avant le mot de passe
    demarrage()
    if securite.actif() then
      securite.mode = nil
      securite.verrouiller(true)
      while securite.verrouille() do L.pull(1) end
      L.invalidate()
    end
    if cfg.son then
      L.invalidate()
      bureau()
      L.flush()
      veille.melodie()
    end
  end
  L.invalidate()
  dernier = computer.uptime()
  while running do
    securite.bip = cfg.bip
    if securite.aRedessiner then securite.aRedessiner = nil L.invalidate() end
    if apps.erreur then message, apps.erreur = unicode.sub(apps.erreur, 1, 96), nil end
    -- cadenas des Paramètres (dessiné par le module de sécurité) ; aucun sur le bureau
    local ou = vue == "parametres" and "p" or "b"
    if ou ~= cadenasVue then cadenasVue = ou securite.placer(ou == "p" and {x=126, y=2} or nil) end
    if E.test then                           -- un test de côtés est en cours
      if vue ~= "parametres" or dossier ~= 5 then E.stop()
      elseif E.test.genre ~= "avant" and computer.uptime() >= E.test.fin then E.suivant() end
    end
    if vue == "parametres" then parametres() else bureau() end
    L.flush()
    local e = L.pull(1)
    if e[1] == "touch" or e[1] == "key_down" or e[1] == "drag" then dernier = computer.uptime() end
    -- la veille ne démarre que sur le bureau, jamais pendant qu'un programme est ouvert
    if securite.mode then dernier = computer.uptime() end
    if vue == "bureau" and cfg.veille > 0 and computer.uptime() - dernier >= cfg.veille*60 then veiller() end
    if e[1] == "touch" then
      if not (vue == "bureau" and attraper(e[3]-1, e[4]-1)) then L.click(e[3], e[4]) end
    elseif e[1] == "drag" then deplacer(e[3]-1, e[4]-1)
    elseif e[1] == "drop" then poser()
    elseif e[1] == "key_down" then touche(e[3], e[4])
    elseif e[1] == "interrupted" then running = false end
  end
end

local ok, err = xpcall(main, debug.traceback)
E.stop()
securite.desinstaller()
pcall(base.arreter)
pcall(reseau.arreter)
gpu.setBackground(0x000000)
gpu.setForeground(0xFFFFFF)
gpu.setResolution(oldW, oldH)
if term.setCursorBlink then term.setCursorBlink(true) end
term.clear()
if ok then print("Misterart OS v1.1 fermé. Tapez : misterart  pour revenir.")
else io.stderr:write(tostring(err).."\n") end
--@@FIN
--@@FICHIER /usr/misterart/eclairage.lua
-- Misterart OS : créé par LeMisterart et IA Claude
--[[
Pupitre d'éclairage de la base, pour OpenComputers + Project Red
Il faut : GPU et écran de niveau 3, une carte redstone de niveau 2
(ou un bloc Redstone I/O) reliée à un câble groupé.
Facultatif : un réacteur Extreme Reactors (port ordinateur + adaptateur).
]]--
local component = require("component")
local computer = require("computer")
local event = require("event")
local unicode = require("unicode")
local serialization = require("serialization")

local SAVE = "/etc/base.cfg"
local W, H = 160, 50
local gpu = component.gpu

---------------------------------------------------------------- dessin (mémoire d'écran, sans scintillement)
local C, F, B = {}, {}, {}      -- caractère, couleur du texte, couleur du fond
local oC, oF, oB = {}, {}, {}   -- ce qui est déjà affiché
local function cell(x, y, ch, fg, bg)
  if x < 0 or x >= W or y < 0 or y >= H then return end
  local i = y*W + x
  C[i], F[i], B[i] = ch, fg, bg
end
local function fill(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do cell(xx, yy, " ", 0xFFFFFF, color) end end
end
local function text(x, y, s, fg, bg)
  for i=1,unicode.len(s) do
    local xx = x+i-1
    if xx >= 0 and xx < W and y >= 0 and y < H then
      cell(xx, y, unicode.sub(s,i,i), fg or 0xFFFFFF, bg or B[y*W+xx] or 0)
    end
  end
end
local function ctext(x, w, y, s, fg, bg) text(x + math.floor((w-unicode.len(s))/2), y, s, fg, bg) end
-- pixel carré : un demi-caractère (160 x 100)
local function pix(x, y, color)
  x, y = math.floor(x), math.floor(y)
  if x < 0 or x >= W or y < 0 or y >= H*2 then return end
  local row = math.floor(y/2)
  local i = row*W + x
  local top, bottom
  if C[i] == "▀" then top, bottom = F[i], B[i] else top, bottom = B[i] or 0, B[i] or 0 end
  if y % 2 == 0 then top = color else bottom = color end
  if top == bottom then C[i], F[i], B[i] = " ", 0xFFFFFF, top
  else C[i], F[i], B[i] = "▀", top, bottom end
end
local function rect(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do pix(xx, yy, color) end end
end
local function frame(x, y, w, h, color, title, titleColor)
  local bg = B[y*W+x] or 0
  for xx=x+1,x+w-2 do text(xx, y, "─", color) text(xx, y+h-1, "─", color) end
  for yy=y+1,y+h-2 do text(x, yy, "│", color) text(x+w-1, yy, "│", color) end
  text(x, y, "┌", color) text(x+w-1, y, "┐", color)
  text(x, y+h-1, "└", color) text(x+w-1, y+h-1, "┘", color)
  if title then text(x+2, y, " "..title.." ", titleColor or color, bg) end
end
local vuReprise = nil
local function flush()
  local V = package.loaded.misterart_securite
  if V then
    if V.cachee then return end                        -- application réduite : rien à l'écran
    if V.reprise ~= vuReprise then vuReprise = V.reprise oC, oF, oB = {}, {}, {} end
  end
  local i = 0
  for y=0,H-1 do
    local x = 0
    while x < W do
      i = y*W + x
      if C[i] ~= oC[i] or F[i] ~= oF[i] or B[i] ~= oB[i] then
        local fg, bg, run, n = F[i], B[i], {}, 0
        while x+n < W do
          local j = i+n
          if B[j] ~= bg or (F[j] ~= fg and C[j] ~= " ") then break end
          if C[j] == oC[j] and F[j] == oF[j] and B[j] == oB[j] then break end
          run[#run+1] = C[j]
          oC[j], oF[j], oB[j] = C[j], F[j], B[j]
          n = n+1
        end
        gpu.setForeground(fg) gpu.setBackground(bg)
        gpu.set(x+1, y+1, table.concat(run))
        x = x+n
      else
        x = x+1
      end
    end
  end
end

---------------------------------------------------------------- boutons
local buttons = {}
local function button(x, y, w, h, label, bg, fg, action)
  fill(x, y, w, h, bg)
  ctext(x, w, y + math.floor(h/2), label, fg or 0xFFFFFF, bg)
  if action then buttons[#buttons+1] = {x=x, y=y, w=w, h=h, action=action} end
end

---------------------------------------------------------------- couleurs des fils (ordre du câble groupé 0..15)
local WIRES = {{"Blanc",0xFFFFFF},{"Orange",0xFF9200},{"Magenta",0xFF00C0},{"Bleu clair",0x66B6FF},
  {"Jaune",0xFFDB00},{"Vert clair",0x66FF40},{"Rose",0xFF92C0},{"Gris",0x787878},
  {"Gris clair",0xC3C3C3},{"Cyan",0x00DBDB},{"Violet",0x9949C0},{"Bleu",0x3349FF},
  {"Marron",0x996D40},{"Vert",0x009200},{"Rouge",0xFF2400},{"Noir",0x4B4B4B}}

---------------------------------------------------------------- réglages enregistrés
local cfg = {base="MA BASE", names={}, on={}}
for i=1,16 do cfg.names[i] = "Pièce "..i cfg.on[i] = false end
local function load()
  local f = io.open(SAVE, "r")
  if not f then return end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" then
    if type(t.base) == "string" then cfg.base = t.base end
    for i=1,16 do
      if t.names and type(t.names[i]) == "string" then cfg.names[i] = t.names[i] end
      cfg.on[i] = (t.on and t.on[i]) == true
    end
  end
end
local function save()
  local reseau = package.loaded.misterart_reseau
  if reseau and reseau.ecrireLampes then reseau.ecrireLampes("eclairage", cfg) return end   -- liste commune
  local f = io.open(SAVE, "w")
  if f then f:write(serialization.serialize(cfg)) f:close() end
end

---------------------------------------------------------------- état
local running, view = true, "pupitre"     -- accueil, pupitre, test
local opened = computer.uptime()
local window, input, pick = nil, nil, false -- fenêtre ouverte, saisie, choix d'une pièce
local timers, setting = {}, nil             -- minuteurs en cours, réglage en préparation
local testSel, testAuto, testNext = nil, false, 0
local sent = nil                            -- dernier signal envoyé
local redstoneError = nil
local reactor = nil

---------------------------------------------------------------- redstone
local function apply()
  local values, sig = {}, {}
  for i=1,16 do
    local on
    if view == "test" then on = (testSel == i) else on = cfg.on[i] end
    values[i-1] = on and 255 or 0
    sig[i] = on and "1" or "0"
  end
  sig = table.concat(sig)
  if sig == sent then return end
  if not component.isAvailable("redstone") then redstoneError = "Carte redstone non détectée" return end
  local rs = component.redstone
  if not rs.setBundledOutput then redstoneError = "Il faut une carte redstone de NIVEAU 2" return end
  local reglages = require("misterart_reglages")
  local ok = reglages.envoyer(rs, reglages.lire().faces.eclairage, values)
  if ok then sent, redstoneError = sig, nil else redstoneError = "Impossible d'envoyer le signal redstone" end
end

local function setRoom(i, on)
  cfg.on[i] = on
  timers[i] = nil   -- une action à la main annule le minuteur
  save()
end
local function setAll(on)
  for i=1,16 do cfg.on[i] = on timers[i] = nil end
  save()
end

---------------------------------------------------------------- réacteur
local function readReactor()
  if not component.isAvailable("br_reactor") then reactor = nil return end
  local br = component.br_reactor
  local function get(name, default)
    if not br[name] then return default end
    local ok, v = pcall(br[name])
    if ok and v ~= nil then return v end
    return default
  end
  local best = reactor and reactor.best or 1
  local prod = get("getEnergyProducedLastTick", 0)
  reactor = {stored=get("getEnergyStored", 0), capacity=get("getEnergyCapacity", 10000000),
    fuel=get("getFuelAmount", 0), fuelMax=get("getFuelAmountMax", 1), prod=prod,
    active=get("getActive", false), best=math.max(best, prod)}
end

---------------------------------------------------------------- outils
local function clock(s)
  s = math.max(0, math.ceil(s))
  return string.format("%02d:%02d", s//60, s%60)
end
local function disc(cx, cy, r, color)
  for y=-r,r do
    local w = math.floor(math.sqrt(r*r - y*y + r*0.8))
    rect(cx-w, cy+y, 2*w+1, 1, color)
  end
end
local function spaced(s)
  local t = {}
  for i=1,unicode.len(s) do t[#t+1] = unicode.sub(s,i,i) end
  return table.concat(t, " ")
end
local function background()
  for y=0,H-1 do fill(0, y, W, 1, y%2 == 0 and 0x2D2D2D or 0x333333) end
end
local function header(title)
  fill(0, 0, W, 3, 0x0F0F0F)
  for x=0,W-1 do pix(x, 5, (x//2)%2 == 0 and 0xFFDB00 or 0x0F0F0F) end
  ctext(0, W, 1, title, 0xFFDB00, 0x0F0F0F)
end

---------------------------------------------------------------- fenêtres
local function openName(kind, i)
  pick = false
  window = "nom"
  input = {kind=kind, i=i, text=(kind == "base") and cfg.base or cfg.names[i]}
  if kind == "room" and input.text == "Pièce "..i then input.text = "" end
end
local function validName()
  local s = input.text:gsub("^%s+", ""):gsub("%s+$", "")
  if s ~= "" then
    if input.kind == "base" then cfg.base = s else cfg.names[input.i] = s end
    save()
  end
  window, input = nil, nil
end
local function limit() return input.kind == "base" and 24 or 16 end
local function typeChar(code)
  if code >= 32 and code ~= 127 and unicode.len(input.text) < limit() then
    input.text = input.text..unicode.char(code)
  end
end
local function panel(x, y, w, h, edge)
  buttons = {}   -- seuls les boutons de la fenêtre restent actifs
  fill(x, y, w, h, edge)
  fill(x+1, y+1, w-2, h-2, 0x0F0F0F)
end

local function nameWindow()
  panel(44, 14, 72, 19, 0x00DBFF)
  ctext(44, 72, 17, input.kind == "base" and "NOMMER LA BASE" or "NOMMER LA PIÈCE", 0x00DBFF, 0x0F0F0F)
  if input.kind == "room" then ctext(44, 72, 19, "Fil "..WIRES[input.i][1]:lower(), WIRES[input.i][2], 0x0F0F0F) end
  fill(58, 21, 44, 3, 0x2D2D40)
  text(61, 22, input.text..((computer.uptime()%1 < 0.6) and "_" or " "), 0xFFFFFF, 0x2D2D40)
  ctext(44, 72, 25, "Tapez au clavier puis Entrée ("..limit().." lettres maximum)", 0xC3C3C3, 0x0F0F0F)
  button(56, 27, 22, 3, "✔ VALIDER", 0x009240, 0xFFFFFF, validName)
  button(82, 27, 22, 3, "✖ ANNULER", 0x990000, 0xFFFFFF, function() window, input = nil, nil end)
end

local function menuWindow()
  panel(108, 3, 50, 17, 0x00DBFF)
  ctext(108, 50, 5, "MENU", 0x00DBFF, 0x0F0F0F)
  button(114, 7, 38, 3, "✎ NOMMER LA BASE", 0x009240, 0xFFFFFF, function() openName("base") end)
  button(114, 11, 38, 3, "✎ NOMMER UNE PIÈCE", 0x3349AA, 0xFFFFFF, function() window, pick = nil, true end)
  button(114, 15, 38, 3, "✖ FERMER", 0x4B4B4B, 0xFFFFFF, function() window = nil end)
end

local function openTimer(i)
  window = "minuteur"
  local t = timers[i]
  setting = {i=i, minutes=t and t.minutes or 10, action=t and t.action or "off"}
end
local function timerWindow()
  local s, i = setting, setting.i
  panel(40, 10, 80, 28, 0xFFDB00)
  ctext(40, 80, 13, "MINUTEUR  —  "..cfg.names[i], 0xFFDB00, 0x0F0F0F)
  ctext(40, 80, 15, "Fil "..WIRES[i][1]:lower(), WIRES[i][2], 0x0F0F0F)
  if timers[i] then ctext(40, 80, 17, "En cours : "..clock(timers[i].ends - computer.uptime()), 0xFF9200, 0x0F0F0F)
  else ctext(40, 80, 17, "Choisissez une durée :", 0xC3C3C3, 0x0F0F0F) end
  for n,m in ipairs({1,5,10,30}) do
    button(46+(n-1)*18, 19, 15, 3, m.." min", s.minutes == m and 0xCC6D00 or 0x333340, 0xFFFFFF, function() s.minutes = m end)
  end
  button(58, 23, 6, 3, "-", 0x4B4B4B, 0xFFFFFF, function() s.minutes = math.max(1, s.minutes-1) end)
  ctext(64, 32, 24, s.minutes..(s.minutes > 1 and " minutes" or " minute"), 0xFFFFFF, 0x0F0F0F)
  button(96, 23, 6, 3, "+", 0x4B4B4B, 0xFFFFFF, function() s.minutes = math.min(180, s.minutes+1) end)
  text(52, 28, "À la fin :", 0x00DBFF, 0x0F0F0F)
  button(66, 27, 18, 3, "ÉTEINDRE", s.action == "off" and 0x3349AA or 0x333340, 0xFFFFFF, function() s.action = "off" end)
  button(86, 27, 18, 3, "ALLUMER", s.action == "on" and 0x3349AA or 0x333340, 0xFFFFFF, function() s.action = "on" end)
  button(46, 33, 30, 3, "▶ DÉMARRER", 0x009240, 0xFFFFFF, function()
    cfg.on[i] = (s.action == "off")   -- on part de l'état contraire
    save()
    timers[i] = {ends=computer.uptime() + s.minutes*60, action=s.action, minutes=s.minutes}
    window = nil
  end)
  button(79, 33, 20, 3, "■ ANNULER", 0x990000, 0xFFFFFF, function() timers[i] = nil window = nil end)
  button(102, 33, 13, 3, "FERMER", 0x4B4B4B, 0xFFFFFF, function() window = nil end)
end

---------------------------------------------------------------- pupitre
local function switch(i)
  local col_, row = (i-1)%8, (i-1)//8
  local x, y = 1 + col_*20, 4 + row*14
  local name, color, on = cfg.names[i], WIRES[i][2], cfg.on[i]
  fill(x, y, 18, 13, 0x0F0F0F)
  rect(x, y*2, 18, 1, color)
  local cx, top = x+8, y*2
  disc(x+2, top+4, 1, on and 0x66FF40 or 0x660000)       -- voyant
  disc(cx, top+9, 3, 0xC3C3C3) disc(cx, top+9, 2, 0x4B4B4B) -- écrou
  local knob = on and top+3 or top+13
  rect(cx, math.min(knob, top+9), 2, math.abs(knob - (top+9)) + 1, 0xFFFFFF) -- levier
  disc(cx, knob, 2, on and color or 0x787878)
  ctext(x, 18, y+8, name, 0xFFFFFF, 0x0F0F0F)
  ctext(x, 18, y+9, on and "MARCHE" or "ARRÊT", on and 0x66FF40 or 0x787878, 0x0F0F0F)
  buttons[#buttons+1] = {x=x, y=y, w=18, h=10, action=function()
    if pick then openName("room", i) else setRoom(i, not cfg.on[i]) end
  end}
  local t = timers[i]
  button(x+2, y+10, 14, 3, t and ("◔ "..clock(t.ends - computer.uptime())) or "MINUTEUR", t and 0xCC6D00 or 0x333340, 0xFFFFFF, function()
    if pick then openName("room", i) else openTimer(i) end
  end)
end

local function gauge(x, v, label, value, color)
  local cx, cy = x+14, 90
  v = math.max(0, math.min(1, v))
  for a=0,180,6 do
    local c, s = math.cos(math.rad(a)), math.sin(math.rad(a))
    for r=10,13 do pix(math.floor(cx - r*c + 0.5), math.floor(cy - r*s + 0.5), a <= 180*v and color or 0x333340) end
  end
  local c, s = math.cos(math.rad(180*v)), math.sin(math.rad(180*v))
  for r=0,9 do pix(math.floor(cx - r*c + 0.5), math.floor(cy - r*s + 0.5), 0xFF2400) end
  disc(cx, cy, 1, 0xC3C3C3)
  text(x+31, 41, label, color, 0x0F0F0F)
  text(x+31, 43, value, 0xFFFFFF, 0x0F0F0F)
end
local function energy()
  fill(2, 37, 156, 12, 0x0F0F0F)
  frame(2, 37, 156, 12, 0x969696, "ÉNERGIE — RÉACTEUR", 0xFFDB00)
  local r = reactor
  if not r then
    ctext(0, W, 42, "Aucun réacteur détecté", 0xC3C3C3, 0x0F0F0F)
    ctext(0, W, 44, "(les lumières et les minuteurs fonctionnent normalement)", 0x787878, 0x0F0F0F)
    return
  end
  local reserve = r.stored / math.max(1, r.capacity)
  local fuel = r.fuel / math.max(1, r.fuelMax)
  gauge(6, reserve, "RÉSERVE", math.floor(reserve*100+0.5).." %", 0x66FF40)
  gauge(58, fuel, "COMBUSTIBLE", math.floor(fuel*100+0.5).." %", 0xFFDB00)
  gauge(108, r.prod / math.max(1, r.best*1.25), "PRODUCTION", math.floor(r.prod+0.5).." RF/t", 0x00DBFF)
  ctext(0, W, 47, r.active and "● Réacteur en marche" or "● Réacteur à l'arrêt", r.active and 0x00FF80 or 0xFF4940, 0x0F0F0F)
end

local function desk()
  background()
  header(spaced("PUPITRE").."   —   "..spaced(unicode.upper(cfg.base)))
  local n = 0
  for i=1,16 do if cfg.on[i] then n = n+1 end end
  text(3, 1, "● "..n..(n > 1 and " pièces allumées" or " pièce allumée"), 0x66FF40, 0x0F0F0F)
  button(130, 0, 14, 3, "≡ MENU", 0x3349AA, 0xFFFFFF, function() window, pick = "menu", false end)
  for i=1,16 do switch(i) end
  button(8, 33, 30, 3, "☀ TOUT ALLUMER", 0xFFB600, 0x000000, function() pick = false setAll(true) end)
  button(44, 33, 30, 3, "☾ TOUT ÉTEINDRE", 0x333380, 0xFFFFFF, function() pick = false setAll(false) end)
  button(80, 33, 34, 3, "⚙ TEST DES FILS", 0x662480, 0xFFFFFF, function() view, pick, testSel, testAuto = "test", false, nil, false end)
  button(120, 33, 32, 3, pick and "✖ ANNULER" or "✎ NOMMER UNE PIÈCE", pick and 0x990000 or 0x009240, 0xFFFFFF, function() pick = not pick end)
  if pick then ctext(0, W, 3, " Cliquez sur l'interrupteur à nommer ", 0x000000, 0x00DBFF) end
  energy()
end

---------------------------------------------------------------- test des fils
local function step(d)
  testAuto = false
  testSel = ((testSel or (d > 0 and 0 or 1)) - 1 + d) % 16 + 1
end
local function test()
  background()
  header(spaced("TEST DES FILS"))
  button(146, 0, 12, 3, "◄ RETOUR", 0x4B4B4B, 0xFFFFFF, function() view, testSel, testAuto = "pupitre", nil, false end)
  ctext(0, W, 4, " Cliquez sur une couleur : seul ce fil reçoit le signal. Regardez quelle lampe s'allume. ", 0xFFFFFF, 0x0F0F0F)
  for i=1,16 do
    local x, y = 4 + ((i-1)%4)*39, 6 + ((i-1)//4)*7
    local sel = testSel == i
    local bg = sel and 0x664900 or 0x0F0F0F
    fill(x, y, 35, 6, bg)
    fill(x, y, 7, 6, WIRES[i][2])
    text(x+9, y+1, unicode.upper(WIRES[i][1]), i == 16 and 0x969696 or WIRES[i][2], bg)
    text(x+9, y+2, cfg.names[i], 0xC3C3C3, bg)
    text(x+9, y+4, sel and "▶ EN TEST" or "TESTER", sel and 0xFFDB00 or 0x00DBFF, bg)
    buttons[#buttons+1] = {x=x, y=y, w=35, h=6, action=function() testSel, testAuto = i, false end}
  end
  local edge = testSel and WIRES[testSel][2] or 0x969696
  fill(4, 35, 152, 6, 0x0F0F0F)
  frame(4, 35, 152, 6, edge, "FIL EN TEST", edge)
  if testSel then
    text(8, 37, unicode.upper(WIRES[testSel][1]).."  —  "..cfg.names[testSel].."  —  signal envoyé", 0xFFFFFF, 0x0F0F0F)
    button(120, 36, 32, 4, "✎ NOMMER CE FIL", 0x009240, 0xFFFFFF, function() testAuto = false openName("room", testSel) end)
  else
    text(8, 37, "Aucun fil en test", 0x969696, 0x0F0F0F)
  end
  button(14, 43, 30, 3, "◄ COULEUR AVANT", 0x4B4B4B, 0xFFFFFF, function() step(-1) end)
  button(50, 43, 30, 3, "COULEUR APRÈS ►", 0x4B4B4B, 0xFFFFFF, function() step(1) end)
  button(86, 43, 30, 3, "▶ DÉFILEMENT AUTO", testAuto and 0x9949C0 or 0x662480, 0xFFFFFF, function()
    testAuto, testSel, testNext = true, testSel or 1, computer.uptime() + 2
  end)
  button(122, 43, 26, 3, "■ ARRÊTER", 0x990000, 0xFFFFFF, function() testSel, testAuto = nil, false end)
end

---------------------------------------------------------------- page de bienvenue

local function draw()
  buttons = {}
  if view == "test" then test() else desk() end
  if window == "nom" then nameWindow()
  elseif window == "menu" then menuWindow()
  elseif window == "minuteur" then timerWindow() end
  if redstoneError then ctext(0, W, 3, " "..redstoneError.." ", 0xFFFFFF, 0x990000) end
  flush()
end

---------------------------------------------------------------- boucle principale
if gpu.maxResolution() < W then
  io.stderr:write("Il faut une carte graphique et un écran de niveau 3.\n")
  return
end
local oldW, oldH = gpu.getResolution()
gpu.setResolution(W, H)
load()
do local f = io.open(SAVE, "r") if f then f:close() else cfg.base = require("misterart_reglages").lire().base end end
fill(0, 0, W, H, 0)

local function tick()
  local now = computer.uptime()
  for i,t in pairs(timers) do
    if now >= t.ends then
      cfg.on[i] = (t.action == "on")
      timers[i] = nil
      save()
      computer.beep(880, 0.15)
    end
  end
  if testAuto and view == "test" and now >= testNext then
    testSel, testNext = testSel % 16 + 1, now + 2
  end
end

local lastRead = -10
local vueListe = nil
local function suivreListe()                  -- un autre ordinateur a changé la liste commune
  local reseau = package.loaded.misterart_reseau
  local v = reseau and reseau.version and reseau.version.eclairage
  if v == vueListe then return end
  vueListe = v
  local avant = {}
  for i=1,16 do avant[i] = cfg.on[i] end
  load()
  for i=1,16 do if cfg.on[i] ~= avant[i] then timers[i] = nil end end
end
local function main()
  while running do
    suivreListe()
    if computer.uptime() - lastRead >= 1 then lastRead = computer.uptime() readReactor() end
    local reseau = package.loaded.misterart_reseau
    if reseau and reseau.lumiere then            -- ordre du Centre de contrôle
      for i,on in pairs(reseau.lumiere) do setRoom(i, on) end
      reseau.lumiere = nil
    end
    tick()
    apply()
    draw()
    local e = require("misterart_lib").pull(0.25)
    suivreListe()
    if e[1] == "touch" then
      local x, y = e[3]-1, e[4]-1
      for _,b in ipairs(buttons) do
        if x >= b.x and x < b.x+b.w and y >= b.y and y < b.y+b.h then b.action() break end
      end
    elseif e[1] == "key_down" and window == "nom" then
      if e[3] == 13 then validName()
      elseif e[3] == 8 then input.text = unicode.sub(input.text, 1, unicode.len(input.text)-1)
      else typeChar(e[3]) end
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
  end
end

local reseau = package.loaded.misterart_reseau
if reseau then reseau.lumiere, reseau.eclairageOuvert = nil, true end
local ok, err = xpcall(main, debug.traceback)
if reseau then reseau.eclairageOuvert = false end
gpu.setBackground(0x000000)
gpu.setForeground(0xFFFFFF)
gpu.setResolution(oldW, oldH)
require("term").clear()
if not ok then io.stderr:write(tostring(err).."\n") end
--@@FIN
--@@FICHIER /usr/misterart/arc.lua
-- Misterart OS : créé par LeMisterart et IA Claude
--[[
Pupitre des lampes arc (Galacticraft), pour OpenComputers + Project Red
Les lampes arc sont INVERSÉES : signal redstone = lampe éteinte.
Il faut : GPU et écran de niveau 3, une carte redstone de niveau 2
(ou un bloc Redstone I/O) reliée à un câble groupé.
Facultatif : un réacteur Extreme Reactors (port ordinateur + adaptateur).
]]--
local component = require("component")
local computer = require("computer")
local event = require("event")
local unicode = require("unicode")
local serialization = require("serialization")

local SAVE = "/etc/arc.cfg"
local W, H = 160, 50
local gpu = component.gpu

---------------------------------------------------------------- dessin (mémoire d'écran, sans scintillement)
local C, F, B = {}, {}, {}      -- caractère, couleur du texte, couleur du fond
local oC, oF, oB = {}, {}, {}   -- ce qui est déjà affiché
local function cell(x, y, ch, fg, bg)
  if x < 0 or x >= W or y < 0 or y >= H then return end
  local i = y*W + x
  C[i], F[i], B[i] = ch, fg, bg
end
local function fill(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do cell(xx, yy, " ", 0xFFFFFF, color) end end
end
local function text(x, y, s, fg, bg)
  for i=1,unicode.len(s) do
    local xx = x+i-1
    if xx >= 0 and xx < W and y >= 0 and y < H then
      cell(xx, y, unicode.sub(s,i,i), fg or 0xFFFFFF, bg or B[y*W+xx] or 0)
    end
  end
end
local function ctext(x, w, y, s, fg, bg) text(x + math.floor((w-unicode.len(s))/2), y, s, fg, bg) end
-- pixel carré : un demi-caractère (160 x 100)
local function pix(x, y, color)
  x, y = math.floor(x), math.floor(y)
  if x < 0 or x >= W or y < 0 or y >= H*2 then return end
  local row = math.floor(y/2)
  local i = row*W + x
  local top, bottom
  if C[i] == "▀" then top, bottom = F[i], B[i] else top, bottom = B[i] or 0, B[i] or 0 end
  if y % 2 == 0 then top = color else bottom = color end
  if top == bottom then C[i], F[i], B[i] = " ", 0xFFFFFF, top
  else C[i], F[i], B[i] = "▀", top, bottom end
end
local function rect(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do pix(xx, yy, color) end end
end
local function frame(x, y, w, h, color, title, titleColor)
  local bg = B[y*W+x] or 0
  for xx=x+1,x+w-2 do text(xx, y, "─", color) text(xx, y+h-1, "─", color) end
  for yy=y+1,y+h-2 do text(x, yy, "│", color) text(x+w-1, yy, "│", color) end
  text(x, y, "┌", color) text(x+w-1, y, "┐", color)
  text(x, y+h-1, "└", color) text(x+w-1, y+h-1, "┘", color)
  if title then text(x+2, y, " "..title.." ", titleColor or color, bg) end
end
local vuReprise = nil
local function flush()
  local V = package.loaded.misterart_securite
  if V then
    if V.cachee then return end                        -- application réduite : rien à l'écran
    if V.reprise ~= vuReprise then vuReprise = V.reprise oC, oF, oB = {}, {}, {} end
  end
  local i = 0
  for y=0,H-1 do
    local x = 0
    while x < W do
      i = y*W + x
      if C[i] ~= oC[i] or F[i] ~= oF[i] or B[i] ~= oB[i] then
        local fg, bg, run, n = F[i], B[i], {}, 0
        while x+n < W do
          local j = i+n
          if B[j] ~= bg or (F[j] ~= fg and C[j] ~= " ") then break end
          if C[j] == oC[j] and F[j] == oF[j] and B[j] == oB[j] then break end
          run[#run+1] = C[j]
          oC[j], oF[j], oB[j] = C[j], F[j], B[j]
          n = n+1
        end
        gpu.setForeground(fg) gpu.setBackground(bg)
        gpu.set(x+1, y+1, table.concat(run))
        x = x+n
      else
        x = x+1
      end
    end
  end
end

---------------------------------------------------------------- boutons
local buttons = {}
local function button(x, y, w, h, label, bg, fg, action)
  fill(x, y, w, h, bg)
  ctext(x, w, y + math.floor(h/2), label, fg or 0xFFFFFF, bg)
  if action then buttons[#buttons+1] = {x=x, y=y, w=w, h=h, action=action} end
end

---------------------------------------------------------------- couleurs des fils (ordre du câble groupé 0..15)
local WIRES = {{"Blanc",0xFFFFFF},{"Orange",0xFF9200},{"Magenta",0xFF00C0},{"Bleu clair",0x66B6FF},
  {"Jaune",0xFFDB00},{"Vert clair",0x66FF40},{"Rose",0xFF92C0},{"Gris",0x787878},
  {"Gris clair",0xC3C3C3},{"Cyan",0x00DBDB},{"Violet",0x9949C0},{"Bleu",0x3349FF},
  {"Marron",0x996D40},{"Vert",0x009200},{"Rouge",0xFF2400},{"Noir",0x4B4B4B}}

---------------------------------------------------------------- réglages enregistrés
local cfg = {base="MA BASE", names={}, on={}}
for i=1,16 do cfg.names[i] = "Lampe "..i cfg.on[i] = true end   -- sans signal, une lampe arc est allumée
local function load()
  local f = io.open(SAVE, "r")
  if not f then return end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" then
    if type(t.base) == "string" then cfg.base = t.base end
    for i=1,16 do
      if t.names and type(t.names[i]) == "string" then cfg.names[i] = t.names[i] end
      cfg.on[i] = not (t.on and t.on[i] == false)
    end
  end
end
local function save()
  local reseau = package.loaded.misterart_reseau
  if reseau and reseau.ecrireLampes then reseau.ecrireLampes("arc", cfg) return end   -- liste commune
  local f = io.open(SAVE, "w")
  if f then f:write(serialization.serialize(cfg)) f:close() end
end

---------------------------------------------------------------- état
local running, view = true, "pupitre"     -- accueil, pupitre, test
local opened = computer.uptime()
local window, input, pick = nil, nil, false -- fenêtre ouverte, saisie, choix d'une pièce
local timers, setting = {}, nil             -- minuteurs en cours, réglage en préparation
local testSel, testAuto, testNext = nil, false, 0
local sent = nil                            -- dernier signal envoyé
local redstoneError = nil
local reactor = nil

---------------------------------------------------------------- redstone
local function apply()
  local values, sig = {}, {}
  for i=1,16 do
    local on
    if view == "test" then on = (testSel == i) else on = cfg.on[i] end
    values[i-1] = on and 0 or 255   -- INVERSÉ : le signal éteint la lampe
    sig[i] = on and "1" or "0"
  end
  sig = table.concat(sig)
  if sig == sent then return end
  if not component.isAvailable("redstone") then redstoneError = "Carte redstone non détectée" return end
  local rs = component.redstone
  if not rs.setBundledOutput then redstoneError = "Il faut une carte redstone de NIVEAU 2" return end
  local reglages = require("misterart_reglages")
  local ok = reglages.envoyer(rs, reglages.lire().faces.arc, values)
  if ok then sent, redstoneError = sig, nil else redstoneError = "Impossible d'envoyer le signal redstone" end
end

local function setRoom(i, on)
  cfg.on[i] = on
  timers[i] = nil   -- une action à la main annule le minuteur
  save()
end
local function setAll(on)
  for i=1,16 do cfg.on[i] = on timers[i] = nil end
  save()
end

---------------------------------------------------------------- réacteur
local function readReactor()
  if not component.isAvailable("br_reactor") then reactor = nil return end
  local br = component.br_reactor
  local function get(name, default)
    if not br[name] then return default end
    local ok, v = pcall(br[name])
    if ok and v ~= nil then return v end
    return default
  end
  local best = reactor and reactor.best or 1
  local prod = get("getEnergyProducedLastTick", 0)
  reactor = {stored=get("getEnergyStored", 0), capacity=get("getEnergyCapacity", 10000000),
    fuel=get("getFuelAmount", 0), fuelMax=get("getFuelAmountMax", 1), prod=prod,
    active=get("getActive", false), best=math.max(best, prod)}
end

---------------------------------------------------------------- outils
local function clock(s)
  s = math.max(0, math.ceil(s))
  return string.format("%02d:%02d", s//60, s%60)
end
local function disc(cx, cy, r, color)
  for y=-r,r do
    local w = math.floor(math.sqrt(r*r - y*y + r*0.8))
    rect(cx-w, cy+y, 2*w+1, 1, color)
  end
end
local function spaced(s)
  local t = {}
  for i=1,unicode.len(s) do t[#t+1] = unicode.sub(s,i,i) end
  return table.concat(t, " ")
end
local function stripes(y, h)          -- bandes de chantier (en pixels carrés)
  for x=0,W-1 do for yy=y,y+h-1 do pix(x, yy, ((x+yy)//3)%2 == 0 and 0xFFB600 or 0x0F0F0F) end end
end
local function background() fill(0, 0, W, H, 0x2D2D2D) end
local function header(title)
  stripes(0, 2)
  fill(0, 1, W, 3, 0x0F0F0F)
  ctext(0, W, 2, title, 0xFFB600, 0x0F0F0F)
end
local function needle(cx, cy, v, color)     -- jauge à aiguille
  v = math.max(0, math.min(1, v))
  for a=0,180,5 do
    local c, s = math.cos(math.rad(a)), math.sin(math.rad(a))
    for r=10,12 do pix(math.floor(cx - r*c + 0.5), math.floor(cy - r*s + 0.5), a <= 180*v and color or 0x333340) end
  end
  local c, s = math.cos(math.pi*v), math.sin(math.pi*v)
  for r=0,8 do pix(math.floor(cx - r*c + 0.5), math.floor(cy - r*s + 0.5), 0xFF2400) end
  disc(cx, cy, 1, 0xC3C3C3)
end

---------------------------------------------------------------- fenêtres
local function openName(kind, i)
  pick = false
  window = "nom"
  input = {kind=kind, i=i, text=(kind == "base") and cfg.base or cfg.names[i]}
  if kind == "room" and input.text == "Lampe "..i then input.text = "" end
end
local function validName()
  local s = input.text:gsub("^%s+", ""):gsub("%s+$", "")
  if s ~= "" then
    if input.kind == "base" then cfg.base = s else cfg.names[input.i] = s end
    save()
  end
  window, input = nil, nil
end
local function limit() return input.kind == "base" and 24 or 16 end
local function typeChar(code)
  if code >= 32 and code ~= 127 and unicode.len(input.text) < limit() then
    input.text = input.text..unicode.char(code)
  end
end
local function panel(x, y, w, h, edge)
  buttons = {}   -- seuls les boutons de la fenêtre restent actifs
  fill(x, y, w, h, edge)
  fill(x+1, y+1, w-2, h-2, 0x0F0F0F)
end

local function nameWindow()
  panel(44, 14, 72, 19, 0x00DBFF)
  ctext(44, 72, 17, input.kind == "base" and "NOMMER LA BASE" or "ÉTIQUETER LA LAMPE", 0x00DBFF, 0x0F0F0F)
  if input.kind == "room" then ctext(44, 72, 19, "Fil "..WIRES[input.i][1]:lower(), WIRES[input.i][2], 0x0F0F0F) end
  fill(58, 21, 44, 3, 0x2D2D40)
  text(61, 22, input.text..((computer.uptime()%1 < 0.6) and "_" or " "), 0xFFFFFF, 0x2D2D40)
  ctext(44, 72, 25, "Tapez au clavier puis Entrée ("..limit().." lettres maximum)", 0xC3C3C3, 0x0F0F0F)
  button(56, 27, 22, 3, "✔ VALIDER", 0x009240, 0xFFFFFF, validName)
  button(82, 27, 22, 3, "✖ ANNULER", 0x990000, 0xFFFFFF, function() window, input = nil, nil end)
end

local function menuWindow()
  panel(108, 3, 50, 17, 0x00DBFF)
  ctext(108, 50, 5, "MENU", 0x00DBFF, 0x0F0F0F)
  button(114, 7, 38, 3, "✎ NOMMER LA BASE", 0x009240, 0xFFFFFF, function() openName("base") end)
  button(114, 11, 38, 3, "✎ ÉTIQUETER UNE LAMPE", 0x3349AA, 0xFFFFFF, function() window, pick = nil, true end)
  button(114, 15, 38, 3, "✖ FERMER", 0x4B4B4B, 0xFFFFFF, function() window = nil end)
end

local function openTimer(i)
  window = "minuteur"
  local t = timers[i]
  setting = {i=i, minutes=t and t.minutes or 10, action=t and t.action or "off"}
end
local function timerWindow()
  local s, i = setting, setting.i
  panel(40, 10, 80, 28, 0xFFDB00)
  ctext(40, 80, 13, "MINUTEUR  —  "..cfg.names[i], 0xFFDB00, 0x0F0F0F)
  ctext(40, 80, 15, "Fil "..WIRES[i][1]:lower(), WIRES[i][2], 0x0F0F0F)
  if timers[i] then ctext(40, 80, 17, "En cours : "..clock(timers[i].ends - computer.uptime()), 0xFF9200, 0x0F0F0F)
  else ctext(40, 80, 17, "Choisissez une durée :", 0xC3C3C3, 0x0F0F0F) end
  for n,m in ipairs({1,5,10,30}) do
    button(46+(n-1)*18, 19, 15, 3, m.." min", s.minutes == m and 0xCC6D00 or 0x333340, 0xFFFFFF, function() s.minutes = m end)
  end
  button(58, 23, 6, 3, "-", 0x4B4B4B, 0xFFFFFF, function() s.minutes = math.max(1, s.minutes-1) end)
  ctext(64, 32, 24, s.minutes..(s.minutes > 1 and " minutes" or " minute"), 0xFFFFFF, 0x0F0F0F)
  button(96, 23, 6, 3, "+", 0x4B4B4B, 0xFFFFFF, function() s.minutes = math.min(180, s.minutes+1) end)
  text(52, 28, "À la fin :", 0x00DBFF, 0x0F0F0F)
  button(66, 27, 18, 3, "ÉTEINDRE", s.action == "off" and 0x3349AA or 0x333340, 0xFFFFFF, function() s.action = "off" end)
  button(86, 27, 18, 3, "ALLUMER", s.action == "on" and 0x3349AA or 0x333340, 0xFFFFFF, function() s.action = "on" end)
  button(46, 33, 30, 3, "▶ DÉMARRER", 0x009240, 0xFFFFFF, function()
    cfg.on[i] = (s.action == "off")   -- on part de l'état contraire
    save()
    timers[i] = {ends=computer.uptime() + s.minutes*60, action=s.action, minutes=s.minutes}
    window = nil
  end)
  button(79, 33, 20, 3, "■ ANNULER", 0x990000, 0xFFFFFF, function() timers[i] = nil window = nil end)
  button(102, 33, 13, 3, "FERMER", 0x4B4B4B, 0xFFFFFF, function() window = nil end)
end

---------------------------------------------------------------- pupitre
local function cabinet(i)
  local x, y = 1 + ((i-1)%8)*20, 10 + ((i-1)//8)*28     -- y en pixels carrés
  local color, on = WIRES[i][2], cfg.on[i]
  rect(x, y, 18, 27, 0x787878) rect(x, y, 18, 1, 0xA5A5A5) rect(x, y+26, 18, 1, 0x4B4B4B)
  for _,p in ipairs({{1,2},{16,2},{1,24},{16,24}}) do pix(x+p[1], y+p[2], 0x2D2D2D) end
  rect(x+2, y+1, 14, 6, 0x1E1E1E) rect(x+3, y+2, 12, 4, color)
  ctext(x, 18, (y+2)//2, string.format("U-%02d", i), (i == 12 or i == 16) and 0xFFFFFF or 0x000000, color)
  disc(x+4, y+10, 2, on and 0x66FF40 or 0x003300) disc(x+4, y+10, 1, on and 0xCCFFBF or 0x005500)   -- voyant vert
  disc(x+9, y+10, 2, on and 0x4B0000 or 0xFF2400) disc(x+9, y+10, 1, on and 0x660000 or 0xFF9280)   -- voyant rouge
  rect(x+12, y+9, 4, 3, 0x1E1E1E) rect(x+13, y+10, 2, 1, 0xFFB600)
  -- disjoncteur
  rect(x+4, y+13, 10, 8, 0x1E1E1E) rect(x+5, y+13, 8, 8, 0xE1E1D2)
  rect(x+7, y+14, 4, 6, 0x2D2D2D)
  local hy = on and y+13 or y+17
  rect(x+6, hy, 6, 4, 0x0F0F0F)
  rect(x+6, on and hy or hy+3, 6, 1, 0x5A5A5A)
  rect(x+7, on and hy+2 or hy+1, 4, 1, on and 0x009240 or 0xCC2400)
  text(x+2, (y+14)//2, "I", on and 0x66FF40 or 0x3C3C3C)
  text(x+15, (y+18)//2, "O", on and 0x3C3C3C or 0xFF4940)
  -- étiquette et minuteur
  local row = (y+22)//2
  fill(x+1, row, 16, 2, 0xE1E1E1)
  ctext(x, 18, row, cfg.names[i], 0x0F0F0F, 0xE1E1E1)
  local t = timers[i]
  ctext(x, 18, row+1, t and ("◔ "..clock(t.ends - computer.uptime())) or "minuteur", t and 0xCC4900 or 0x003392, 0xE1E1E1)
  buttons[#buttons+1] = {x=x, y=y//2, w=18, h=row+1 - y//2, action=function()
    if pick then openName("room", i) else setRoom(i, not cfg.on[i]) end
  end}
  buttons[#buttons+1] = {x=x, y=row+1, w=18, h=1, action=function()
    if pick then openName("room", i) else openTimer(i) end
  end}
end

local function energy()
  rect(2, 80, 156, 16, 0x0F0F0F)
  text(5, 41, "GÉNÉRATRICE", 0xFFB600, 0x0F0F0F)
  local rc = reactor
  if not rc then
    ctext(0, W, 43, "Aucun réacteur détecté", 0xC3C3C3, 0x0F0F0F)
    ctext(0, W, 45, "(les lampes et les minuteurs fonctionnent normalement)", 0x787878, 0x0F0F0F)
    return
  end
  local reserve = rc.stored / math.max(1, rc.capacity)
  local fuel = rc.fuel / math.max(1, rc.fuelMax)
  local list = {{"RÉSERVE", reserve, math.floor(reserve*100+0.5).." %", 0x66FF40},
    {"COMBUSTIBLE", fuel, math.floor(fuel*100+0.5).." %", 0xFFB600},
    {"PRODUCTION", rc.prod / math.max(1, rc.best*1.25), math.floor(rc.prod+0.5).." RF/t", 0x00DBFF}}
  for j,g in ipairs(list) do
    local cx = 30 + (j-1)*48
    needle(cx, 94, g[2], g[4])
    text(cx+16, 43, g[1], g[4], 0x0F0F0F)
    text(cx+16, 45, g[3], 0xFFFFFF, 0x0F0F0F)
  end
  text(5, 46, rc.active and "● En marche" or "● Arrêtée", rc.active and 0x00FF80 or 0xFF4940, 0x0F0F0F)
end

local function desk()
  background()
  local title = "▮ "..unicode.upper(cfg.base).." — LAMPES ARC ✎ ▮"
  header(title)
  buttons[#buttons+1] = {x=(W-unicode.len(title))//2, y=1, w=unicode.len(title), h=3, action=function() pick = false openName("base") end}
  local n = 0
  for i=1,16 do if cfg.on[i] then n = n+1 end end
  text(3, 2, "SOUS TENSION : "..n.."/16", 0x66FF40, 0x0F0F0F)
  button(130, 1, 14, 3, "≡ MENU", 0x4B4B4B, 0xFFFFFF, function() window, pick = "menu", false end)
  for i=1,16 do cabinet(i) end
  rect(0, 68, W, 2, 0x4B4B4B)
  button(4, 36, 36, 3, "☀ TOUT ENCLENCHER", 0xFFB600, 0x000000, function() pick = false setAll(true) end)
  button(43, 36, 36, 3, "☾ TOUT COUPER", 0x990000, 0xFFFFFF, function() pick = false setAll(false) end)
  button(82, 36, 36, 3, "⚙ TEST DES CIRCUITS", 0x4B4B4B, 0xFFFFFF, function() view, pick, testSel, testAuto = "test", false, nil, false end)
  button(121, 36, 36, 3, pick and "✖ ANNULER" or "✎ ÉTIQUETER", pick and 0x990000 or 0x4B4B4B, 0xFFFFFF, function() pick = not pick end)
  if pick then ctext(0, W, 4, " Cliquez sur l'armoire à étiqueter ", 0x000000, 0xFFB600) end
  energy()
end

---------------------------------------------------------------- test des fils
local function step(d)
  testAuto = false
  testSel = ((testSel or (d > 0 and 0 or 1)) - 1 + d) % 16 + 1
end
local function test()
  background()
  header("▮ TEST DES CIRCUITS — LAMPES ARC ▮")
  button(146, 1, 12, 3, "◄ RETOUR", 0x4B4B4B, 0xFFFFFF, function() view, testSel, testAuto = "pupitre", nil, false end)
  ctext(0, W, 4, " Cliquez sur une couleur : seule la lampe de ce fil s'allume. Regardez laquelle. ", 0xFFFFFF, 0x0F0F0F)
  for i=1,16 do
    local x, y = 4 + ((i-1)%4)*39, 6 + ((i-1)//4)*7
    local sel = testSel == i
    local bg = sel and 0x664900 or 0x0F0F0F
    fill(x, y, 35, 6, bg)
    fill(x, y, 7, 6, WIRES[i][2])
    text(x+9, y+1, unicode.upper(WIRES[i][1]), (i == 16 or i == 8) and 0xC3C3C3 or WIRES[i][2], bg)
    text(x+9, y+2, cfg.names[i], 0xC3C3C3, bg)
    text(x+9, y+4, sel and "▶ EN TEST" or "TESTER", sel and 0xFFDB00 or 0x00DBFF, bg)
    buttons[#buttons+1] = {x=x, y=y, w=35, h=6, action=function() testSel, testAuto = i, false end}
  end
  local edge = testSel and WIRES[testSel][2] or 0x969696
  fill(4, 35, 152, 6, 0x0F0F0F)
  frame(4, 35, 152, 6, edge, "CIRCUIT EN TEST", edge)
  if testSel then
    text(8, 37, unicode.upper(WIRES[testSel][1]).."  —  "..cfg.names[testSel].."  —  lampe allumée", 0xFFFFFF, 0x0F0F0F)
    button(120, 36, 32, 4, "✎ ÉTIQUETER", 0x009240, 0xFFFFFF, function() testAuto = false openName("room", testSel) end)
  else
    text(8, 37, "Aucun circuit en test", 0x969696, 0x0F0F0F)
  end
  button(14, 43, 30, 3, "◄ COULEUR AVANT", 0x4B4B4B, 0xFFFFFF, function() step(-1) end)
  button(50, 43, 30, 3, "COULEUR APRÈS ►", 0x4B4B4B, 0xFFFFFF, function() step(1) end)
  button(86, 43, 30, 3, "▶ DÉFILEMENT AUTO", testAuto and 0x9949C0 or 0x662480, 0xFFFFFF, function()
    testAuto, testSel, testNext = true, testSel or 1, computer.uptime() + 2
  end)
  button(122, 43, 26, 3, "■ ARRÊTER", 0x990000, 0xFFFFFF, function() testSel, testAuto = nil, false end)
end


local function draw()
  buttons = {}
  if view == "test" then test() else desk() end
  if window == "nom" then nameWindow()
  elseif window == "menu" then menuWindow()
  elseif window == "minuteur" then timerWindow() end
  if redstoneError then ctext(0, W, 4, " "..redstoneError.." ", 0xFFFFFF, 0x990000) end
  flush()
end

---------------------------------------------------------------- boucle principale
if gpu.maxResolution() < W then
  io.stderr:write("Il faut une carte graphique et un écran de niveau 3.\n")
  return
end
local oldW, oldH = gpu.getResolution()
gpu.setResolution(W, H)
load()
do local f = io.open(SAVE, "r") if f then f:close() else cfg.base = require("misterart_reglages").lire().base end end
fill(0, 0, W, H, 0)

local function tick()
  local now = computer.uptime()
  for i,t in pairs(timers) do
    if now >= t.ends then
      cfg.on[i] = (t.action == "on")
      timers[i] = nil
      save()
      computer.beep(880, 0.15)
    end
  end
  if testAuto and view == "test" and now >= testNext then
    testSel, testNext = testSel % 16 + 1, now + 2
  end
end

local lastRead = -10
local vueListe = nil
local function suivreListe()                  -- un autre ordinateur a changé la liste commune
  local reseau = package.loaded.misterart_reseau
  local v = reseau and reseau.version and reseau.version.arc
  if v == vueListe then return end
  vueListe = v
  local avant = {}
  for i=1,16 do avant[i] = cfg.on[i] end
  load()
  for i=1,16 do if cfg.on[i] ~= avant[i] then timers[i] = nil end end
end
local function main()
  while running do
    suivreListe()
    if computer.uptime() - lastRead >= 1 then lastRead = computer.uptime() readReactor() end
    local reseau = package.loaded.misterart_reseau
    if reseau and reseau.arc then                -- ordre du Centre de contrôle
      for i,on in pairs(reseau.arc) do setRoom(i, on) end
      reseau.arc = nil
    end
    tick()
    apply()
    draw()
    local e = require("misterart_lib").pull(0.25)
    suivreListe()
    if e[1] == "touch" then
      local x, y = e[3]-1, e[4]-1
      for _,b in ipairs(buttons) do
        if x >= b.x and x < b.x+b.w and y >= b.y and y < b.y+b.h then b.action() break end
      end
    elseif e[1] == "key_down" and window == "nom" then
      if e[3] == 13 then validName()
      elseif e[3] == 8 then input.text = unicode.sub(input.text, 1, unicode.len(input.text)-1)
      else typeChar(e[3]) end
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
  end
end

local reseau = package.loaded.misterart_reseau
if reseau then reseau.arc, reseau.arcOuvert = nil, true end
local ok, err = xpcall(main, debug.traceback)
if reseau then reseau.arcOuvert = false end
gpu.setBackground(0x000000)
gpu.setForeground(0xFFFFFF)
gpu.setResolution(oldW, oldH)
require("term").clear()
if not ok then io.stderr:write(tostring(err).."\n") end
--@@FIN
--@@FICHIER /usr/misterart/reacteur.lua
-- Misterart OS : créé par LeMisterart et IA Claude
--[[
Interface de réacteur (Extreme Reactors, sans turbine) pour OpenComputers
Il faut : GPU et écran de niveau 3, et un Adaptateur relié au "Reactor Computer Port".
]]--
local component = require("component")
local computer = require("computer")
local event = require("event")
local unicode = require("unicode")
local serialization = require("serialization")

local CONFIG = "/etc/reacteur.cfg"
local W, H = 160, 50
local gpu = component.gpu

---------------------------------------------------------------- réglages enregistrés
local cfg = {name="Réacteur 1", style=1, mode="man", low=30, high=90, alarmFuel=20, alarmEnergy=15, limit=false, autoRods=false, ejectAt=10}
local function loadConfig()
  local f = io.open(CONFIG, "r")
  if not f then return end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" then for k,v in pairs(t) do cfg[k] = v end end
end
local function saveConfig()
  local f = io.open(CONFIG, "w")
  if f then f:write(serialization.serialize(cfg)) f:close() end
end

---------------------------------------------------------------- dessin (mémoire d'écran, sans scintillement)
local C, F, B = {}, {}, {}      -- caractère, couleur du texte, couleur du fond
local oC, oF, oB = {}, {}, {}   -- ce qui est déjà affiché
local function cell(x, y, ch, fg, bg)
  if x < 0 or x >= W or y < 0 or y >= H then return end
  local i = y*W + x
  C[i], F[i], B[i] = ch, fg, bg
end
local function fill(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do cell(xx, yy, " ", 0xFFFFFF, color) end end
end
local function text(x, y, s, fg, bg)
  for i=1,unicode.len(s) do
    local xx = x+i-1
    if xx >= 0 and xx < W and y >= 0 and y < H then
      cell(xx, y, unicode.sub(s,i,i), fg or 0xFFFFFF, bg or B[y*W+xx] or 0)
    end
  end
end
local function ctext(x, w, y, s, fg, bg) text(x + math.floor((w-unicode.len(s))/2), y, s, fg, bg) end
-- pixel carré : un demi-caractère (160 x 100)
local function pix(x, y, color)
  x, y = math.floor(x), math.floor(y)
  if x < 0 or x >= W or y < 0 or y >= H*2 then return end
  local row = math.floor(y/2)
  local i = row*W + x
  local top, bottom
  if C[i] == "▀" then top, bottom = F[i], B[i] else top, bottom = B[i] or 0, B[i] or 0 end
  if y % 2 == 0 then top = color else bottom = color end
  if top == bottom then C[i], F[i], B[i] = " ", 0xFFFFFF, top
  else C[i], F[i], B[i] = "▀", top, bottom end
end
local function rect(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do pix(xx, yy, color) end end
end
local function frame(x, y, w, h, color, title, titleColor)
  local bg = B[y*W+x] or 0
  for xx=x+1,x+w-2 do text(xx, y, "─", color) text(xx, y+h-1, "─", color) end
  for yy=y+1,y+h-2 do text(x, yy, "│", color) text(x+w-1, yy, "│", color) end
  text(x, y, "┌", color) text(x+w-1, y, "┐", color)
  text(x, y+h-1, "└", color) text(x+w-1, y+h-1, "┘", color)
  if title then text(x+2, y, " "..title.." ", titleColor or color, bg) end
end
local vuReprise = nil
local function flush()
  local V = package.loaded.misterart_securite
  if V then
    if V.cachee then return end                        -- application réduite : rien à l'écran
    if V.reprise ~= vuReprise then vuReprise = V.reprise oC, oF, oB = {}, {}, {} end
  end
  local i = 0
  for y=0,H-1 do
    local x = 0
    while x < W do
      i = y*W + x
      if C[i] ~= oC[i] or F[i] ~= oF[i] or B[i] ~= oB[i] then
        local fg, bg, run, n = F[i], B[i], {}, 0
        while x+n < W do
          local j = i+n
          if B[j] ~= bg or (F[j] ~= fg and C[j] ~= " ") then break end
          if C[j] == oC[j] and F[j] == oF[j] and B[j] == oB[j] then break end
          run[#run+1] = C[j]
          oC[j], oF[j], oB[j] = C[j], F[j], B[j]
          n = n+1
        end
        gpu.setForeground(fg) gpu.setBackground(bg)
        gpu.set(x+1, y+1, table.concat(run))
        x = x+n
      else
        x = x+1
      end
    end
  end
end

local DIGITS = {["0"]="111101101101111",["1"]="010110010010111",["2"]="111001111100111",["3"]="111001111001111",
  ["4"]="101101111001001",["5"]="111100111001111",["6"]="111100111101111",["7"]="111001001001001",
  ["8"]="111101111101111",["9"]="111101111001111",["%"]="101001010100101",["K"]="101101110101101",
  ["M"]="101111111101101",["."]="000000000000010",["-"]="000000111000000"}
local function big(x, y, s, color, k)
  for n=1,#s do
    local g = DIGITS[s:sub(n,n)]
    if g then
      for i=0,14 do
        if g:sub(i+1,i+1) == "1" then rect(x+(i%3)*k, y+math.floor(i/3)*k, k, k, color) end
      end
    end
    x = x + 4*k
  end
end

---------------------------------------------------------------- boutons
local buttons = {}
local function button(x, y, w, h, label, bg, fg, action)
  fill(x, y, w, h, bg)
  ctext(x, w, y + math.floor(h/2), label, fg or 0xFFFFFF, bg)
  if action then buttons[#buttons+1] = {x=x, y=y, w=w, h=h, action=action} end
end

---------------------------------------------------------------- réacteur
local reactor, problem = nil, "Recherche du réacteur..."
local data = {active=false, stored=0, capacity=1, produced=0, fuel=0, fuelMax=1, waste=0, consumed=0, core=0, casing=0, rods={}, count=0}
local average, maxSeen = 0, 1

local function call(name, ...)
  local ok, result = pcall(reactor[name], ...)
  if ok then return result end
  return nil
end

local function readReactor()
  reactor = component.isAvailable("br_reactor") and component.br_reactor or nil
  if not reactor then problem = "Réacteur non détecté : vérifiez l'adaptateur et le câble" return false end
  if call("getMultiblockAssembled") == false then problem = "Le réacteur est mal assemblé" return false end
  if call("isActivelyCooled") then problem = "Réacteur à turbine : pas encore pris en charge" return false end
  local active = call("getActive")
  if active == nil then problem = "Le réacteur ne répond pas" return false end
  data.active = active
  data.stored = call("getEnergyStored") or 0
  data.capacity = math.max(1, call("getEnergyCapacity") or 10000000)
  data.produced = call("getEnergyProducedLastTick") or 0
  data.fuel = call("getFuelAmount") or 0
  data.fuelMax = math.max(1, call("getFuelAmountMax") or 1)
  data.waste = call("getWasteAmount") or 0
  data.consumed = call("getFuelConsumedLastTick") or 0
  data.core = call("getFuelTemperature") or 0
  data.casing = call("getCasingTemperature") or 0
  data.count = call("getNumberOfControlRods") or 0
  for i=1,data.count do data.rods[i] = call("getControlRodLevel", i-1) or 0 end
  average = average*0.7 + data.produced*0.3
  maxSeen = math.max(maxSeen, data.produced)
  problem = nil
  return true
end

local function percent(a, b) return math.max(0, math.min(100, 100*a/b)) end
local function energyPct() return percent(data.stored, data.capacity) end
local function fuelPct() return percent(data.fuel, data.fuelMax) end
local function wastePct() return percent(data.waste, data.fuelMax) end
local function rodAverage()
  if data.count == 0 then return 0 end
  local s = 0
  for i=1,data.count do s = s + data.rods[i] end
  return s/data.count
end

local function setActive(v) if reactor and data.active ~= v then call("setActive", v) data.active = v end end
-- total = somme des enfoncements de toutes les barres (réglage fin)
local function setRodTotal(total)
  local n = data.count
  if n == 0 then return end
  total = math.max(0, math.min(100*n, math.floor(total + 0.5)))
  local base, extra = math.floor(total/n), total % n
  for i=1,n do
    local level = base + (i <= extra and 1 or 0)
    if data.rods[i] ~= level then call("setControlRodLevel", i-1, level) data.rods[i] = level end
  end
end

---------------------------------------------------------------- régulation (auto et limite manuelle)
local lastAdjust, pulse, integral, lastTime = 0, false, 0, 0
local function resetLimiter() pulse, integral, lastAdjust = false, 0, computer.uptime() end

local function regulate()
  local now = computer.uptime()
  local dt = math.min(1, now - lastTime)
  lastTime = now
  if cfg.mode == "auto" then
    local p = energyPct()
    if p < cfg.low then setActive(true) elseif p > cfg.high then setActive(false) end
    return
  end
  if not cfg.limit or not cfg.wanted or data.count == 0 then return end
  local target = cfg.limit
  if pulse then
    -- allumage en alternance : la moyenne suit la limite
    integral = math.max(-target*20, math.min(target*20, integral + (target - data.produced)*dt))
    setActive(integral > 0)
    return
  end
  setActive(true)
  if now - lastAdjust < 2 then return end
  lastAdjust = now
  local steps = 100*data.count
  local power = steps - rodAverage()*data.count   -- puissance actuelle en crans
  if average > target*1.03 and power <= 1 then pulse, integral = true, 0 return end
  if average >= target*0.97 and average <= target*1.03 then return end
  local ratio = average > 0 and target/average or 2
  ratio = math.max(0.5, math.min(1.6, ratio))
  local wanted = math.floor(power*ratio + 0.5)
  if wanted == power then wanted = power + (average < target and 1 or -1) end
  wanted = math.max(1, math.min(steps, wanted))
  setRodTotal(steps - wanted)
end

---------------------------------------------------------------- actions
local running, confirmWaste, muted, naming, showSettings = true, 0, false, nil, false
local dirty = true

local function setMode(m)
  if cfg.mode == m then return end
  cfg.mode = m
  resetLimiter()
  if m == "auto" then
    if cfg.autoRods then setRodTotal(cfg.autoRods*data.count) end
  else
    cfg.wanted = data.active
  end
  saveConfig()
end
local function switch(v)
  cfg.wanted = v
  resetLimiter()
  setActive(v)
  saveConfig()
end
local function rodsBy(delta)
  cfg.limit = false
  resetLimiter()
  setRodTotal((math.floor(rodAverage()+0.5) + delta)*data.count)
  saveConfig()
end
local function limitBy(delta)
  local current = cfg.limit or math.floor((data.produced > 0 and data.produced or average)+0.5)
  cfg.limit = math.max(1, math.floor(current + delta))
  if cfg.wanted == nil then cfg.wanted = data.active end
  resetLimiter()
  lastAdjust = 0
  saveConfig()
end
local function noLimit()
  cfg.limit = false
  resetLimiter()
  setRodTotal(0)
  if cfg.wanted then setActive(true) end
  saveConfig()
end
local function change(key, delta, min, max)
  cfg[key] = math.max(min, math.min(max, cfg[key] + delta))
  if key == "low" and cfg.low >= cfg.high then cfg.high = cfg.low + 5 end
  if key == "high" and cfg.high <= cfg.low then cfg.low = cfg.high - 5 end
  saveConfig()
end
local function autoRodsBy(delta)
  cfg.autoRods = math.max(0, math.min(99, (cfg.autoRods or 0) + delta))
  if cfg.mode == "auto" then setRodTotal(cfg.autoRods*data.count) end
  saveConfig()
end
local function ejectWaste()
  if computer.uptime() < confirmWaste then call("doEjectWaste") confirmWaste = 0
  else confirmWaste = computer.uptime() + 5 end
end
local function wasteLabel(normal)
  if computer.uptime() < confirmWaste then return "CLIQUEZ POUR CONFIRMER" end
  return cfg.mode == "auto" and "ÉJECTER (AUTO : OUI)" or normal
end
-- éjection des déchets : automatique en mode auto, au bouton en mode manuel ; au plus un essai toutes les 10 secondes
local lastEject = 0
local function autoEject()
  if cfg.mode ~= "auto" or wastePct() < cfg.ejectAt or computer.uptime() - lastEject < 10 then return end
  lastEject = computer.uptime()
  call("doEjectWaste")
end
local function nextStyle() cfg.style = 3 - cfg.style saveConfig() end
local function rename() naming = cfg.name end
local function quit() running = false end
local function settings() showSettings = not showSettings end

---------------------------------------------------------------- textes
local function thousands(n)
  local s = tostring(math.floor(n + 0.5))
  local k
  repeat s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1 %2") until k == 0
  return s
end
local function short(n)
  n = math.floor(n + 0.5)
  if n < 10000 then return tostring(n) end
  if n < 1000000 then return math.floor(n/1000).."K" end
  if n < 10000000 then return string.format("%.1fM", math.floor(n/100000)/10) end
  return math.floor(n/1000000).."M"
end
local function pct(v) return math.floor(v + 0.5).." %" end

---------------------------------------------------------------- alertes
local function alarms() return energyPct() < cfg.alarmEnergy, fuelPct() < cfg.alarmFuel end
local lastBeep = 0
local function sound()
  local e, f = alarms()
  if not e and not f then muted, lastBeep = false, 0 return end
  if muted or computer.uptime() - lastBeep < 10 then return end
  lastBeep = computer.uptime()
  if f then for _=1,2 do computer.beep(300, 0.2) end end
  if e then for _=1,3 do computer.beep(1200, 0.1) end end
end
local function blink() return computer.uptime() % 1.2 < 0.8 end
local function battery(x, y, color, bg)
  rect(x, y, 22, 14, color) rect(x+22, y+4, 3, 6, color) rect(x+2, y+2, 18, 10, bg) rect(x+3, y+3, 2, 8, color)
end
local function ingot(x, y)
  for i=0,9 do rect(x+9-i, y+i, 8+2*i, 1, i < 3 and 0xFFFF80 or 0xFFB600) end
end
local function muteButton(x, y, w, h, bg)
  local e, f = alarms()
  if e or f then button(x, y, w, h, muted and "SON COUPÉ" or "COUPER LE SON", bg, 0xFFFFFF, function() muted = not muted end) end
end

---------------------------------------------------------------- style 1 : centrale nucléaire
local Y, G = 0xFFDB00, 0x969696
local function gauge(cx, cy, value, label, valueText)
  for a=0,180,3 do
    local t = a/180
    local color = t < 0.6 and 0x00DB00 or (t < 0.8 and 0xFFB600 or 0xFF2400)
    for r=13,15 do pix(math.floor(cx - r*math.cos(math.rad(a)) + 0.5), math.floor(cy - r*math.sin(math.rad(a)) + 0.5), color) end
  end
  local a = math.rad(180*math.max(0, math.min(1, value)))
  for r=0,11 do pix(math.floor(cx - r*math.cos(a) + 0.5), math.floor(cy - r*math.sin(a) + 0.5), 0xFFFFFF) end
  rect(cx-1, cy-1, 3, 3, Y)
  local row = math.floor((cy+4)/2)
  ctext(cx-16, 32, row, valueText, 0xFFFFFF)
  ctext(cx-16, 32, row+1, label, Y)
end

local function styleNuclear()
  local man = cfg.mode == "man"
  local lowE, lowF = alarms()
  if package.loaded.misterart_securite then package.loaded.misterart_securite.placer({x=90, y=1}) end
  fill(0, 0, W, H, 0x0F0F0F)
  for x=0,W-1 do
    for _,yy in ipairs({0,1,98,99}) do pix(x, yy, math.floor((x+yy)/4) % 2 == 0 and Y or 0x000000) end
  end
  button(15, 2, 12, 1, "RÉGLAGES", 0x4B4B4B, 0xFFFFFF, settings)
  if lowE or lowF then
    local msg = (lowE and lowF) and "ÉNERGIE BASSE · YELLORIUM BAS" or (lowE and "ÉNERGIE BASSE" or "YELLORIUM BAS")
    button(30, 2, 56, 1, "!  "..msg.."  !", blink() and 0xFF2400 or 0x660000, 0xFFFFFF)
  else
    button(40, 2, 48, 1, "CENTRALE NUCLÉAIRE — "..unicode.upper(cfg.name), Y, 0x000000)
  end
  button(101, 2, 12, 1, "NOM", 0x4B4B4B, 0xFFFFFF, rename)
  muteButton(118, 2, 20, 1, 0x4B4B4B)
  button(140, 2, 18, 1, "STYLE ►", 0x0092C0, 0xFFFFFF, nextStyle)

  -- cuve et barres
  frame(2, 4, 56, 36, G, "CŒUR DU RÉACTEUR", Y)
  for x=12,47 do
    for y=14,75 do
      local edge = x == 12 or x == 13 or x >= 46 or y <= 15 or y >= 74
      pix(x, y, edge and G or ((x+y)%7 ~= 0 and 0x006D40 or 0x009240))
    end
  end
  local shown = math.max(1, math.min(4, data.count))
  for i=1,shown do
    local x = 17 + (i-1)*7
    local level = data.count > 4 and rodAverage() or (data.rods[i] or 0)
    local depth = math.floor(58*level/100 + 0.5)
    rect(x, 16, 5, 58, 0x333333)
    rect(x+1, 16, 3, depth, 0xC3C3C3)
    rect(x+1, 16+depth, 3, 58-depth, data.active and 0x66FF40 or 0x4B4B4B)
    rect(x, 10, 5, 4, G)
  end
  ctext(2, 56, 39, " Barres insérées : "..pct(rodAverage()).." ("..data.count..") ", 0xFFFFFF, 0x333333)

  frame(60, 4, 68, 36, G, "INSTRUMENTS", Y)
  gauge(77, 28, data.core/2000, "TEMP. CŒUR", thousands(data.core).." °C")
  gauge(111, 28, data.casing/2000, "TEMP. PAROI", thousands(data.casing).." °C")
  gauge(77, 57, energyPct()/100, "ÉNERGIE STOCKÉE", pct(energyPct()))
  gauge(111, 57, average/maxSeen, "PRODUCTION", thousands(average).." RF/t")
  ctext(60, 68, 36, data.active and "● RÉACTEUR EN MARCHE" or "○ RÉACTEUR ARRÊTÉ", data.active and 0x00FF00 or 0xFF6D00)
  ctext(60, 68, 37, "Combustible consommé : "..string.format("%.3f", data.consumed).." mB/t", G)

  frame(130, 4, 28, 36, G, "RÉSERVES", Y)
  for _,g in ipairs({{134, fuelPct(), lowF and 0xFF9200 or 0xFFDB00, "COMB."}, {148, wastePct(), 0x9949C0, "DÉCH."}}) do
    local x, v = g[1], g[2]
    rect(x, 14, 8, 54, 0x333333)
    local h = math.floor(54*v/100 + 0.5)
    rect(x, 68-h, 8, h, g[3])
    text(x, 35, g[4], g[3])
    text(x, 37, pct(v), 0xFFFFFF)
  end

  -- alertes clignotantes sur le cœur
  if lowE or lowF then
    local show = blink()   -- seuls les dessins clignotent
    fill(3, 5, 54, 33, 0x0F0F0F)
    if lowE then
      frame(5, 6, 50, 15, 0xFF2400, "ALERTE")
      if show then battery(17, 16, 0xFF2400, 0x0F0F0F) end
      ctext(5, 50, 18, "ÉNERGIE BASSE : "..pct(energyPct()), 0xFFFFFF)
    end
    if lowF then
      frame(5, 22, 50, 15, 0xFF9200, "ALERTE")
      if show then ingot(21, 50) end
      ctext(5, 50, 34, "YELLORIUM BAS : "..pct(fuelPct()), 0xFFFFFF)
    end
  end

  -- pupitre
  frame(2, 41, 156, 8, Y, "PUPITRE DE COMMANDE")
  local off, dim = 0x333333, 0x696969
  button(6, 42, 18, 3, "■ MARCHE", man and 0x00B600 or off, man and 0x000000 or dim, man and function() switch(true) end or nil)
  button(26, 42, 18, 3, "■ ARRÊT", man and 0xCC0000 or off, man and 0xFFFFFF or dim, man and function() switch(false) end or nil)
  button(50, 42, 22, 3, (man and "○" or "●").." AUTOMATIQUE", man and 0x4B4B4B or Y, man and 0xFFFFFF or 0x000000, function() setMode("auto") end)
  button(74, 42, 18, 3, (man and "●" or "○").." MANUEL", man and Y or 0x4B4B4B, man and 0x000000 or 0xFFFFFF, function() setMode("man") end)
  button(126, 42, 28, 3, wasteLabel("ÉJECTER LES DÉCHETS"), 0x662480, 0xFFFFFF, ejectWaste)
  if man then
    text(96, 43, "BARRES", Y)
    button(104, 42, 9, 3, "- 5 %", 0x4B4B4B, 0xFFFFFF, function() rodsBy(-5) end)
    button(115, 42, 9, 3, "+ 5 %", 0x4B4B4B, 0xFFFFFF, function() rodsBy(5) end)
    text(7, 46, "LIMITE DE PRODUCTION", Y)
    for _,b in ipairs({{32,"-1000",-1000},{42,"-100",-100},{52,"-1",-1},{98,"+1",1},{108,"+100",100},{118,"+1000",1000}}) do
      button(b[1], 45, 8, 3, b[2], 0x4B4B4B, 0xFFFFFF, function() limitBy(b[3]) end)
    end
    local label = cfg.limit and (thousands(cfg.limit).." RF/t  =  "..thousands(cfg.limit*20).." RF/s"..(pulse and "  (alterné)" or "")) or "Aucune limite"
    button(62, 45, 34, 3, label, 0x000000, 0x66FF40)
    button(130, 45, 24, 3, "SANS LIMITE", 0x0092C0, 0xFFFFFF, noLimit)
  else
    text(8, 46, "SEUILS", Y)
    button(16, 45, 6, 3, "-", 0x4B4B4B, 0xFFFFFF, function() change("low", -5, 0, 90) end)
    button(23, 45, 6, 3, "+", 0x4B4B4B, 0xFFFFFF, function() change("low", 5, 0, 90) end)
    text(30, 46, "bas", 0xC3C3C3)
    ctext(34, 90, 46, "Le réacteur démarre sous "..cfg.low.." % de réserve et s'arrête à "..cfg.high.." %", 0xC3C3C3)
    text(126, 46, "haut", 0xC3C3C3)
    button(131, 45, 6, 3, "-", 0x4B4B4B, 0xFFFFFF, function() change("high", -5, 10, 100) end)
    button(138, 45, 6, 3, "+", 0x4B4B4B, 0xFFFFFF, function() change("high", 5, 10, 100) end)
  end
end

---------------------------------------------------------------- style 2 : tableau de bord clair
local history, lastSample = {}, 0
local function sample()
  if computer.uptime() - lastSample < 3 then return end
  lastSample = computer.uptime()
  history[#history+1] = {energyPct(), average}
  if #history > 100 then table.remove(history, 1) end
end

local function tile(x, title, value, sub, color)
  fill(x, 4, 37, 11, color)
  text(x+2, 5, title, 0xFFFFFF)
  big(x+2, 14, value, 0xFFFFFF, 2)
  text(x+2, 13, sub, 0xFFFFFF)
end

local function styleDashboard()
  local man = cfg.mode == "man"
  local lowE, lowF = alarms()
  local K, GR = 0x1E1E1E, 0x787878
  fill(0, 0, W, H, 0xE1E1E1)
  fill(0, 0, W, 3, 0x332480)
  if package.loaded.misterart_securite then package.loaded.misterart_securite.placer({x=36, y=0}) end
  text(2, 1, unicode.sub(unicode.upper(cfg.name), 1, 14).." · TABLEAU DE BORD")
  muteButton(58, 0, 19, 3, 0xCC2400)
  button(80, 0, 13, 3, "NOM", 0x6649C0, 0xFFFFFF, rename)
  button(96, 0, 18, 3, "STYLE ►", 0x0092C0, 0xFFFFFF, nextStyle)
  button(118, 0, 18, 3, "AUTO", man and 0x4B4B80 or 0x00B680, 0xFFFFFF, function() setMode("auto") end)
  button(137, 0, 20, 3, "MANUEL", man and 0xFF9200 or 0x4B4B80, man and 0x000000 or 0xFFFFFF, function() setMode("man") end)

  local flash = blink()
  tile(3, lowE and "! ÉNERGIE BASSE" or "ÉNERGIE STOCKÉE", math.floor(energyPct()+0.5).."%", thousands(data.stored).." RF",
    lowE and (flash and 0xFF2400 or 0x990000) or 0x0092C0)
  tile(42, "PRODUCTION", short(average), thousands(average).." RF par tick", 0x339240)
  tile(81, "TEMPÉRATURE CŒUR", short(data.core), "degrés Celsius", 0xFF6D00)
  tile(120, lowF and "! YELLORIUM BAS" or "COMBUSTIBLE", math.floor(fuelPct()+0.5).."%", "déchets : "..pct(wastePct()),
    lowF and (flash and 0xFF9200 or 0x994900) or 0x9949C0)

  fill(3, 16, 115, 22, 0xFFFFFF)
  if lowE or lowF then
      if lowE then
        frame(5, 17, 53, 20, 0xFF2400)
        if flash then battery(20, 39, 0xFF2400, 0xFFFFFF) end
        ctext(5, 53, 31, "ÉNERGIE BASSE", 0xFF2400)
        ctext(5, 53, 33, "Le réacteur ne suit pas la demande", K)
      end
      if lowF then
        frame(62, 17, 54, 20, 0xFF9200)
        if flash then ingot(79, 42) end
        ctext(62, 54, 31, "YELLORIUM BAS", 0xCC4900)
        ctext(62, 54, 33, "Ajoutez du combustible", K)
      end
  else
    text(6, 17, "ÉNERGIE STOCKÉE", 0x0092C0)
    text(26, 17, "PRODUCTION", 0x339240)
    text(96, 17, "5 dernières minutes", GR)
    for g=0,3 do for x=6,114 do text(x, 20+g*5, "─", 0xC3C3C3) end end
    local top = 1
    for _,h in ipairs(history) do top = math.max(top, h[2]) end
    local previous = {}
    for n,h in ipairs(history) do
      local x = math.floor(8 + (n-1)*106/99)
      local ys = {math.floor(72 - h[1]/100*32), math.floor(72 - h[2]/top*30)}
      for s,color in ipairs({0x0092C0, 0x339240}) do
        local from = previous[s] or ys[s]
        for yy=math.min(from, ys[s]), math.max(from, ys[s])+1 do pix(x, yy, color) pix(x+1, yy, color) end
        previous[s] = ys[s]
      end
    end
  end

  fill(120, 16, 37, 22, 0xFFFFFF)
  text(123, 17, "BARRES DE CONTRÔLE ("..data.count..")", K)
  local shown = math.min(4, data.count)
  for i=1,shown do
    local x = 124 + (i-1)*8
    local level = data.count > 4 and rodAverage() or data.rods[i]
    fill(x, 19, 4, 14, 0xC3C3C3)
    fill(x, 19, 4, math.floor(14*level/100 + 0.5), 0x332480)
    text(x, 34, math.floor(level+0.5).."%", K)
  end
  button(123, 35, 15, 2, "- 5 %", man and 0x4B4B80 or 0xC3C3C3, 0xFFFFFF, man and function() rodsBy(-5) end or nil)
  button(139, 35, 15, 2, "+ 5 %", man and 0x4B4B80 or 0xC3C3C3, 0xFFFFFF, man and function() rodsBy(5) end or nil)

  local off, dim = 0xC3C3C3, GR
  button(3, 40, 36, 3, "▲ ALLUMER", man and 0x00B600 or off, man and 0xFFFFFF or dim, man and function() switch(true) end or nil)
  button(42, 40, 36, 3, "▼ ÉTEINDRE", man and 0xCC2400 or off, man and 0xFFFFFF or dim, man and function() switch(false) end or nil)
  button(81, 40, 36, 3, wasteLabel("ÉJECTER LES DÉCHETS"), 0x9949C0, 0xFFFFFF, ejectWaste)
  button(120, 40, 37, 3, "RÉGLAGES", 0xFF9200, K, settings)

  fill(3, 44, 154, 6, 0xFFFFFF)
  local state = data.active and "● Réacteur en marche" or "○ Réacteur arrêté"
  local stateColor = data.active and 0x009200 or 0xCC4900
  if man then
    text(6, 46, "LIMITE DE PRODUCTION", 0x332480)
    text(6, 47, state, stateColor)
    for _,b in ipairs({{32,"-1000",-1000},{42,"-100",-100},{52,"-1",-1},{98,"+1",1},{108,"+100",100},{118,"+1000",1000}}) do
      button(b[1], 45, 8, 3, b[2], 0x4B4B80, 0xFFFFFF, function() limitBy(b[3]) end)
    end
    local label = cfg.limit and (thousands(cfg.limit).." RF/t  =  "..thousands(cfg.limit*20).." RF/s"..(pulse and "  (alterné)" or "")) or "Aucune limite"
    button(62, 45, 34, 3, label, K, 0x66FF40)
    button(130, 45, 24, 3, "SANS LIMITE", 0x0092C0, 0xFFFFFF, noLimit)
  else
    text(6, 45, state, stateColor)
    text(6, 47, "Mode automatique : démarrage sous "..cfg.low.." %, arrêt à "..cfg.high.." %", GR)
    text(118, 45, "Température paroi : "..thousands(data.casing).." °C", K)
  end
end

---------------------------------------------------------------- fenêtres
local function settingsWindow()
  buttons = {}
  fill(36, 6, 88, 39, 0x1E1E1E)
  frame(36, 6, 88, 39, Y, "RÉGLAGES")
  local rows = {
    {"Mode auto : démarrer sous", cfg.low.." %", function(d) change("low", d*5, 0, 90) end},
    {"Mode auto : arrêter à", cfg.high.." %", function(d) change("high", d*5, 10, 100) end},
    {"Mode auto : barres insérées à", (cfg.autoRods or 0).." %", function(d) autoRodsBy(d*5) end},
    {"Alerte yellorium sous", cfg.alarmFuel.." %", function(d) change("alarmFuel", d*5, 0, 90) end},
    {"Alerte énergie sous", cfg.alarmEnergy.." %", function(d) change("alarmEnergy", d*5, 0, 90) end},
  }
  for i,r in ipairs(rows) do
    local y = 4 + i*4
    text(42, y+1, r[1], 0xFFFFFF)
    button(82, y, 8, 3, "-", 0x4B4B4B, 0xFFFFFF, function() r[3](-1) end)
    ctext(91, 12, y+1, r[2], 0x66FF40)
    button(104, y, 8, 3, "+", 0x4B4B4B, 0xFFFFFF, function() r[3](1) end)
  end
  text(42, 29, "Déchets : éjection automatique en mode AUTO,", 0xC3C3C3)
  text(42, 30, "avec le bouton en mode MANUEL", 0xC3C3C3)
  text(42, 33, "Mode auto : éjecter les déchets à", 0xFFFFFF)
  button(82, 32, 8, 3, "-", 0x4B4B4B, 0xFFFFFF, function() change("ejectAt", -1, 1, 90) end)
  ctext(91, 12, 33, cfg.ejectAt.." %", 0x66FF40)
  button(104, 32, 8, 3, "+", 0x4B4B4B, 0xFFFFFF, function() change("ejectAt", 1, 1, 90) end)
  button(68, 39, 24, 3, "FERMER", 0x0092C0, 0xFFFFFF, settings)
end

local function nameWindow()
  buttons = {}
  fill(44, 19, 72, 11, 0x1E1E1E)
  frame(44, 19, 72, 11, Y, "NOM DU RÉACTEUR")
  ctext(44, 72, 21, "Tapez le nom puis appuyez sur Entrée (24 lettres au plus)", 0xC3C3C3)
  fill(66, 23, 28, 1, 0x000000)
  text(67, 23, naming.."_", 0x66FF40, 0x000000)
  button(52, 25, 24, 3, "VALIDER", 0x009240, 0xFFFFFF, function() if naming ~= "" then cfg.name = naming saveConfig() end naming = nil end)
  button(84, 25, 24, 3, "ANNULER", 0x990000, 0xFFFFFF, function() naming = nil end)
end

local function draw()
  buttons = {}
  if problem then
    fill(0, 0, W, H, 0x0F0F0F)
    ctext(0, W, 22, problem, 0xFFDB00)
    ctext(0, W, 24, "Nouvel essai automatique...", 0x969696)
  else
    if cfg.style == 2 then styleDashboard() else styleNuclear() end
    if showSettings then settingsWindow() end
    if naming then nameWindow() end
  end
  flush()
end

---------------------------------------------------------------- boucle principale
if gpu.maxResolution() < W then
  io.stderr:write("Il faut une carte graphique et un écran de niveau 3.\n")
  return
end
local oldW, oldH = gpu.getResolution()
gpu.setResolution(W, H)
loadConfig()
fill(0, 0, W, H, 0)

local function onTouch(x, y)
  x, y = x-1, y-1
  for _,b in ipairs(buttons) do
    if x >= b.x and x < b.x+b.w and y >= b.y and y < b.y+b.h then
      b.action()
      return
    end
  end
end

local function onKey(char, code)
  if not naming then return end
  if code == 28 then
    if naming ~= "" then cfg.name = naming saveConfig() end
    naming = nil
  elseif code == 14 then
    naming = unicode.sub(naming, 1, unicode.len(naming)-1)
  elseif char and char >= 32 and char ~= 127 and unicode.len(naming) < 24 then
    naming = naming..unicode.char(char)
  end
end

local lastRead = 0
local function main()
  local reseau = package.loaded.misterart_reseau
  if reseau then reseau.ordre = nil end
  while running do
    if reseau and reseau.ordre ~= nil then          -- ordre du Centre de contrôle
      local marche = reseau.ordre
      reseau.ordre = nil
      setMode("man") switch(marche) draw()
    end
    if computer.uptime() - lastRead >= 0.25 then
      lastRead = computer.uptime()
      if readReactor() then
        if not cfg.autoRods then cfg.autoRods = math.min(99, math.floor(rodAverage()+0.5)) saveConfig() end
        regulate()
        autoEject()
        sample()
        sound()
      end
      draw()
    end
    local e = require("misterart_lib").pull(0.25)
    if e[1] == "touch" then onTouch(e[3], e[4]) draw()
    elseif e[1] == "key_down" then onKey(e[3], e[4]) if naming then draw() end
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
  end
end

local ok, err = xpcall(main, debug.traceback)
gpu.setBackground(0x000000)
gpu.setForeground(0xFFFFFF)
gpu.setResolution(oldW, oldH)
require("term").clear()
if not ok then io.stderr:write(tostring(err).."\n") end
--@@FIN
--@@FICHIER /usr/misterart/labo.lua
-- Misterart OS : créé par LeMisterart et IA Claude
--[[
Bio-laboratoire de graines (AgriCraft) pour OpenComputers
Il faut : GPU et écran de niveau 3, et un Adaptateur relié au
"Computer Controlled Seed Analyzer".
]]--
local component = require("component")
local computer = require("computer")
local event = require("event")
local unicode = require("unicode")
local serialization = require("serialization")

local SAVE = "/etc/labo.cfg"
local W, H = 160, 50
local gpu = component.gpu
local G = require("misterart_graines")

---------------------------------------------------------------- dessin (mémoire d'écran, sans scintillement)
local C, F, B = {}, {}, {}      -- caractère, couleur du texte, couleur du fond
local oC, oF, oB = {}, {}, {}   -- ce qui est déjà affiché
local function cell(x, y, ch, fg, bg)
  if x < 0 or x >= W or y < 0 or y >= H then return end
  local i = y*W + x
  C[i], F[i], B[i] = ch, fg, bg
end
local function fill(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do cell(xx, yy, " ", 0xFFFFFF, color) end end
end
local function text(x, y, s, fg, bg)
  for i=1,unicode.len(s) do
    local xx = x+i-1
    if xx >= 0 and xx < W and y >= 0 and y < H then
      cell(xx, y, unicode.sub(s,i,i), fg or 0xFFFFFF, bg or B[y*W+xx] or 0)
    end
  end
end
local function ctext(x, w, y, s, fg, bg) text(x + math.floor((w-unicode.len(s))/2), y, s, fg, bg) end
-- pixel carré : un demi-caractère (160 x 100)
local function pix(x, y, color)
  x, y = math.floor(x), math.floor(y)
  if x < 0 or x >= W or y < 0 or y >= H*2 then return end
  local row = math.floor(y/2)
  local i = row*W + x
  local top, bottom
  if C[i] == "▀" then top, bottom = F[i], B[i] else top, bottom = B[i] or 0, B[i] or 0 end
  if y % 2 == 0 then top = color else bottom = color end
  if top == bottom then C[i], F[i], B[i] = " ", 0xFFFFFF, top
  else C[i], F[i], B[i] = "▀", top, bottom end
end
local function rect(x, y, w, h, color)
  for yy=y,y+h-1 do for xx=x,x+w-1 do pix(xx, yy, color) end end
end
local function frame(x, y, w, h, color, title, titleColor)
  local bg = B[y*W+x] or 0
  for xx=x+1,x+w-2 do text(xx, y, "─", color) text(xx, y+h-1, "─", color) end
  for yy=y+1,y+h-2 do text(x, yy, "│", color) text(x+w-1, yy, "│", color) end
  text(x, y, "┌", color) text(x+w-1, y, "┐", color)
  text(x, y+h-1, "└", color) text(x+w-1, y+h-1, "┘", color)
  if title then text(x+2, y, " "..title.." ", titleColor or color, bg) end
end
local vuReprise = nil
local function flush()
  local V = package.loaded.misterart_securite
  if V then
    if V.cachee then return end                        -- application réduite : rien à l'écran
    if V.reprise ~= vuReprise then vuReprise = V.reprise oC, oF, oB = {}, {}, {} end
  end
  local i = 0
  for y=0,H-1 do
    local x = 0
    while x < W do
      i = y*W + x
      if C[i] ~= oC[i] or F[i] ~= oF[i] or B[i] ~= oB[i] then
        local fg, bg, run, n = F[i], B[i], {}, 0
        while x+n < W do
          local j = i+n
          if B[j] ~= bg or (F[j] ~= fg and C[j] ~= " ") then break end
          if C[j] == oC[j] and F[j] == oF[j] and B[j] == oB[j] then break end
          run[#run+1] = C[j]
          oC[j], oF[j], oB[j] = C[j], F[j], B[j]
          n = n+1
        end
        gpu.setForeground(fg) gpu.setBackground(bg)
        gpu.set(x+1, y+1, table.concat(run))
        x = x+n
      else
        x = x+1
      end
    end
  end
end

---------------------------------------------------------------- boutons
local buttons = {}
local function button(x, y, w, h, label, bg, fg, action)
  fill(x, y, w, h, bg)
  ctext(x, w, y + math.floor(h/2), label, fg or 0xFFFFFF, bg)
  if action then buttons[#buttons+1] = {x=x, y=y, w=w, h=h, action=action} end
end

---------------------------------------------------------------- herbier enregistré
local records = {}
local function load()
  local f = io.open(SAVE, "r")
  if not f then return end
  local ok, t = pcall(serialization.unserialize, f:read("*a"))
  f:close()
  if ok and type(t) == "table" then records = t end
end
local function save()
  local f = io.open(SAVE, "w")
  if f then f:write(serialization.serialize(records)) f:close() end
end
local function count()
  local n = 0
  for _ in pairs(records) do n = n+1 end
  return n
end
local function plantName(seed)
  local s = seed
  for _,p in ipairs({"^Graines de ", "^Graine de ", "^Graines d'", "^Graine d'", "^Graines ", "^Graine ", " Seeds$", " Seed$"}) do s = s:gsub(p, "") end
  return s
end
local function upper(s)
  s = unicode.upper(s)
  for a,b in pairs({["é"]="É",["è"]="È",["ê"]="Ê",["à"]="À",["â"]="Â",["î"]="Î",["ô"]="Ô",["ç"]="Ç"}) do s = s:gsub(a,b) end
  return s
end
local function cut(s, n) if unicode.len(s) > n then return unicode.sub(s,1,n) end return s end

---------------------------------------------------------------- rareté
local function rarity(total)
  if total >= 30 then return "LÉGENDAIRE", 0xFFDB00, 0x332400 end
  if total >= 20 then return "ÉPIQUE", 0x9949C0, 0x0F0F2D end
  if total >= 12 then return "RARE", 0x0092FF, 0x0F0F2D end
  return "COMMUNE", 0x787878, 0x0F0F2D
end
local function stars(total)
  local n = math.floor(total/6)
  return string.rep("★", n)..string.rep("☆", 5-n)
end

---------------------------------------------------------------- dessins des plantes (cx = milieu, base = sol)
local GREEN, LEAF = 0x339240, 0x99DB40
local function disc(cx, cy, rx, ry, color)
  for y=-ry,ry do
    local w = math.floor(rx*math.sqrt(1-(y/(ry+0.5))^2) + 0.5)
    rect(cx-w, cy+y, 2*w+1, 1, color)
  end
end
local DRAW = {}
function DRAW.ble(cx, base, k)
  local h = k == 1 and 10 or 14*k
  rect(cx, base-h, 1, h, GREEN)
  for i=0,3*k-1 do
    local y = base-h + i*3
    rect(cx-3, y, 3, 2, 0xFFDB00) rect(cx+1, y, 3, 2, 0xFFDB00) pix(cx-1, y+1, LEAF) pix(cx+1, y+1, LEAF)
  end
  rect(cx, base-h-2, 1, 2, 0xFFDB00)
end
function DRAW.carotte(cx, base, k)
  for i=0,6*k-1 do local w = math.floor((6*k-i)/2) rect(cx-w, base-6*k+i, 2*w+1, 1, i%3==0 and 0xCC4900 or 0xFF9200) end
  for i=0,4*k do pix(cx, base-6*k-i, GREEN) pix(cx-math.floor(i/2)-1, base-6*k-i, LEAF) pix(cx+math.floor(i/2)+1, base-6*k-i, LEAF) end
end
function DRAW.patate(cx, base, k)
  disc(cx, base-3*k, 6*k, 3*k, 0xCC9240)
  for _,p in ipairs({{-3,-1},{2,0},{0,-2},{4,-1}}) do rect(cx+p[1]*k, base-3*k+p[2]*k, k, 1, 0x664900) end
  rect(cx, base-9*k, 1, 3*k, GREEN) disc(cx-2*k, base-9*k, 2*k, k, LEAF) disc(cx+2*k, base-10*k, 2*k, k, GREEN)
end
function DRAW.citrouille(cx, base, k)
  disc(cx, base-4*k, 7*k, 4*k, 0xFF6D00)
  for _,d in ipairs({-4,0,4}) do rect(cx+d*k, base-7*k, 1, 6*k, 0xCC4900) end
  rect(cx-k+1, base-10*k, k, 2*k, GREEN)
end
function DRAW.melon(cx, base, k)
  disc(cx, base-4*k, 7*k, 4*k, 0x66B640)
  for _,d in ipairs({-5,-2,1,4}) do rect(cx+d*k, base-7*k, k, 6*k, 0x006D00) end
  rect(cx, base-10*k, 1, 2*k, GREEN)
end
function DRAW.betterave(cx, base, k)
  disc(cx, base-4*k, 4*k, 3*k, 0x990040) rect(cx, base-k, 1, k, 0x990040)
  for _,d in ipairs({-3,0,3}) do
    for i=0,4*k do pix(cx+math.floor(d*i/4), base-7*k-i, 0xCC0040) end
    disc(cx+d*k, base-11*k, 2*k-1, k, GREEN)
  end
end
function DRAW.canne(cx, base, k)
  for _,d in ipairs({-3,0,3}) do
    local h = (d == 0 and 14 or 11)*k
    rect(cx+d*k, base-h, 2, h, LEAF)
    for y=base-h+3,base-1,4 do rect(cx+d*k, y, 2, 1, GREEN) end
    for i=0,3 do pix(cx+d*k-i, base-h+i, GREEN) pix(cx+d*k+1+i, base-h+i, GREEN) end
  end
end
function DRAW.fleur(cx, base, k)
  rect(cx, base-9*k, 1, 9*k, GREEN) disc(cx-2*k, base-4*k, 2*k, k, LEAF) disc(cx+2*k, base-6*k, 2*k, k, LEAF)
  for _,p in ipairs({{0,-3},{-3,0},{3,0},{0,3}}) do disc(cx+p[1]*k, base-11*k+p[2]*k//2, 2*k, k, 0xFF49C0) end
  disc(cx, base-11*k, k, k, 0xFFDB00)
end
local KEYS = {{"blé","ble"},{"wheat","ble"},{"carot","carotte"},{"carrot","carotte"},{"pomme de terre","patate"},{"patate","patate"},{"potato","patate"},
  {"citrouille","citrouille"},{"pumpkin","citrouille"},{"melon","melon"},{"pastèque","melon"},{"betterave","betterave"},{"beetroot","betterave"},
  {"canne","canne"},{"sugar","canne"}}
local function drawPlant(name, cx, base, k)
  local img = G.images[G.nom(name)]
  if img then                                          -- vraie image du mod HarvestCraft
    local w, h = #img.p[1], #img.p
    local x0, y0 = cx - math.floor(w*k/2), base - h*k
    for y=1,h do
      for x=1,w do
        local ch = img.p[y]:sub(x,x)
        if ch ~= "." then
          local i = ch:byte()
          i = i >= 97 and i-96 or i >= 65 and i-38 or i+5   -- a-z, A-Z, 0-9
          rect(x0+(x-1)*k, y0+(y-1)*k, k, k, img.c[i])
        end
      end
    end
    return
  end
  local low = name:lower()
  for _,e in ipairs(KEYS) do if low:find(e[1], 1, true) then DRAW[e[2]](cx, base, k) return end end
  DRAW.fleur(cx, base, k)
end

---------------------------------------------------------------- analyseur
local function call(name)
  if not component.isAvailable("agricraft_peripheral") then return nil end
  local result = {pcall(component.agricraft_peripheral[name])}
  if not result[1] then return nil end
  return table.unpack(result, 2)
end
local function seedName()
  local s = call("getSpecimen")
  if type(s) ~= "string" or s == "" or s == "Air" or s:find("air.name", 1, true) then return nil end
  return s
end

local state, view = "attente", "labo"   -- attente, analyse, resultat, echec
local seed, stats, key, started, page, newRecord = nil, {0,0,0}, nil, 0, 1, false
local lastAsk = 0

local function total() return stats[1]+stats[2]+stats[3] end
local function fanfare()
  for _,n in ipairs({{523,0.12},{659,0.12},{784,0.12},{1047,0.35},{784,0.12},{1047,0.5}}) do computer.beep(n[1], n[2]) end
end
local function finish()
  local g, r, f = call("getSpecimenStats")
  stats = {tonumber(g) or 0, tonumber(r) or 0, tonumber(f) or 0}
  state = "resultat"
  key = seed.."|"..stats[1].."|"..stats[2].."|"..stats[3]
  local name = plantName(seed)
  local old = records[name]
  newRecord = not old or total() > old.total
  if newRecord then records[name] = {total=total(), g=stats[1], r=stats[2], f=stats[3]} save() end
  if total() >= 30 then fanfare() else computer.beep(880, 0.1) computer.beep(1320, 0.15) end
end
local function watch()
  local s = seedName()
  if not s then state, seed, key = "attente", nil, nil return end
  local analyzed = call("isAnalyzed")
  local now = computer.uptime()
  if state == "analyse" then
    if s ~= seed then state = "attente" return end
    if analyzed and now - started >= 4 then finish()
    elseif not analyzed and now - lastAsk >= 3 then lastAsk = now call("analyze")
    end
    if state == "analyse" and now - started > 30 then state = "echec" end
    return
  end
  if state == "resultat" and analyzed then
    local g, r, f = call("getSpecimenStats")
    if key == s.."|"..tostring(math.floor(g or 0)).."|"..tostring(math.floor(r or 0)).."|"..tostring(math.floor(f or 0)) then return end
  end
  if state == "echec" and s == seed and not analyzed then return end
  seed, state, started, lastAsk = s, "analyse", now, now
  if not analyzed then call("analyze") end
  computer.beep(600, 0.08)
end

---------------------------------------------------------------- éléments d'écran
local running = true
local function dots()
  fill(0, 0, W, H, 0x000000)
  for x=0,W-1,8 do for y=8,99,8 do pix(x, y, 0x1E1E2D) end end
end
local function header(title, color)
  fill(0, 0, W, 3, 0x0F2440)
  ctext(0, W, 1, title, color)
  text(3, 1, "● LABO OUVERT", 0x00FF80)
end
local function helix(x0, y0, h, phase, lit)
  local rungs = {0xFF4940, 0xFFDB00, 0x00DBFF}
  for y=0,h-1 do
    local a = y/7 + phase
    local d = math.floor(9*math.sin(a) + 0.5)
    local x1, x2 = x0+d, x0-d
    local on = y < lit
    if y % 4 == 0 then
      for x=math.min(x1,x2)+2, math.max(x1,x2)-2 do pix(x, y0+y, on and rungs[(y//4)%3+1] or 0x333340) end
    end
    local front = math.cos(a) > 0
    rect(x1, y0+y, 2, 1, on and (front and 0x00FF80 or 0x006D40) or 0x4B4B4B)
    rect(x2-1, y0+y, 2, 1, on and (front and 0x662480 or 0xCC92FF) or 0x4B4B4B)
  end
end
local function card(x, y, w, h, edge, bg)
  fill(x, y, w, h, edge)
  fill(x+2, y+1, w-4, h-2, bg)
end
local function herbButton(x, y, w)
  button(x, y, w, 3, "HERBIER ("..count()..")", 0x6649C0, 0xFFFFFF, function() view, page = "herbier", 1 end)
end

---------------------------------------------------------------- écrans
local function waiting()
  local t = computer.uptime()
  dots()
  header("B I O - L A B O R A T O I R E", 0x99FFFF)
  helix(26, 10, 76, t*1.5, 76)
  helix(134, 10, 76, t*1.5+2, 76)
  frame(52, 6, 56, 32, 0x00DBFF, "CHAMBRE D'ANALYSE")
  rect(62, 70, 36, 3, 0x787878)
  ctext(52, 56, 18, "Déposez une graine dans l'analyseur", t % 2 < 1.3 and 0xFFFFFF or 0x00DBFF)
  if not component.isAvailable("agricraft_peripheral") then
    ctext(0, W, 40, "Analyseur non détecté : vérifiez l'adaptateur et le câble", 0xFF4940)
  end
  herbButton(66, 44, 28)
end

local function analysing()
  local t = computer.uptime()
  local progress = math.min(0.99, (t-started)/5)
  dots()
  header("B I O - L A B O R A T O I R E", 0x99FFFF)
  local lit = math.floor(76*progress)
  helix(26, 10, 76, t*4, lit)
  helix(134, 10, 76, t*4+2, lit)
  rect(8, 10+lit, 37, 1, 0x00FFFF) rect(116, 10+lit, 37, 1, 0x00FFFF)
  frame(52, 6, 56, 32, 0x00DBFF, "CHAMBRE D'ANALYSE")
  drawPlant(seed, 80, 70, 3)
  local beam = 16 + math.floor((math.sin(t*3)+1)*26)
  for x=56,103,2 do pix(x, beam, 0x00FFFF) end
  rect(62, 70, 36, 3, 0x787878)
  ctext(0, W, 40, "SÉQUENÇAGE DE L'ADN EN COURS...", 0x00FFFF)
  fill(40, 42, 80, 2, 0x1E1E2D)
  fill(40, 42, math.floor(80*progress), 2, 0x00DBFF)
  ctext(0, W, 45, G.nom(seed).."  ·  "..math.floor(100*progress).." %", 0xFFFFFF)
end

local function result()
  local t = computer.uptime()
  local label, color, bg = rarity(total())
  local perfect = total() >= 30
  dots()
  if perfect then
    local colors = {0xFF4940,0xFFDB00,0x00DBFF,0x00FF80,0xFF49C0}
    for i=1,170 do
      local x = (i*97) % 160
      local y = 8 + math.floor((i*53 + t*(12 + i%5*4)) % 78)
      rect(x, y, 1, 1 + i%2, colors[i%5+1])
    end
    header("✦  S P É C I M E N   P A R F A I T  ✦", 0xFFDB00)
  else
    header("B I O - L A B O R A T O I R E", 0x99FFFF)
  end
  card(6, 5, 46, 38, color, bg)
  ctext(6, 46, 7, upper(cut(G.nom(plantName(seed)), 40)), 0xFFFFFF, bg)
  if perfect then
    for a=0,359,18 do
      for r=17,23 do pix(29+math.floor(r*math.cos(math.rad(a)+t)+0.5), 40+math.floor(r*math.sin(math.rad(a)+t)+0.5), 0x996D00) end
    end
  end
  drawPlant(seed, 29, 66, 3)
  rect(16, 67, 27, 4, perfect and 0x996D00 or 0x664900)
  ctext(6, 46, 37, stars(total()), 0xFFDB00, bg)
  ctext(6, 46, 39, " "..label.." ", 0x000000, color)
  fill(58, 6, 62, 36, 0x0F0F2D)
  text(62, 8, "GÉNOME", perfect and 0xFFDB00 or 0x99FFFF, 0x0F0F2D)
  local names, colors = {"CROISSANCE","RENDEMENT","FORCE"}, {0x00DB80, 0xFFDB00, 0xFF4940}
  for i=1,3 do
    local y = 3 + i*9
    local c = perfect and 0xFFDB00 or colors[i]
    text(62, y, names[i], c, 0x0F0F2D)
    text(104, y, string.format("%2d / 10", stats[i]), 0xFFFFFF, 0x0F0F2D)
    for k=1,10 do fill(57+k*5, y+2, 4, 3, k <= stats[i] and c or 0x333340) end
  end
  text(62, 38, "Note totale : "..total().." / 30"..(newRecord and "   NOUVEAU RECORD !" or ""), newRecord and 0xFFDB00 or 0xC3C3C3, 0x0F0F2D)
  helix(141, 12, 70, t*1.5, 70)
  button(58, 44, 30, 3, "▲ NOUVELLE GRAINE", 0x009240, 0xFFFFFF, function() state, key = "attente", nil end)
  herbButton(92, 44, 28)
end

local function failed()
  dots()
  header("B I O - L A B O R A T O I R E", 0x99FFFF)
  ctext(0, W, 20, "L'analyse n'a pas abouti.", 0xFF4940)
  ctext(0, W, 22, "Retirez la graine, puis remettez-la.", 0xFFFFFF)
  button(66, 30, 28, 3, "RÉESSAYER", 0x009240, 0xFFFFFF, function() state = "attente" end)
  herbButton(66, 44, 28)
end

local function herbarium()
  dots()
  header("H E R B I E R   D E   C O L L E C T I O N", 0xCC92FF)
  local names = {}
  for n in pairs(records) do names[#names+1] = n end
  table.sort(names, function(a, b) return G.nom(a) < G.nom(b) end)
  local pages = math.max(1, math.ceil(#names/8))
  page = math.max(1, math.min(page, pages))
  for i=0,7 do
    local n = names[(page-1)*8 + i + 1]
    local x, y = 4 + (i%4)*39, 6 + (i//4)*19
    if n then
      local r = records[n]
      local _, color = rarity(r.total)
      card(x, y, 36, 17, color, 0x0F0F2D)
      ctext(x, 36, y+2, upper(cut(G.nom(n), 30)), 0xFFFFFF, 0x0F0F2D)
      drawPlant(n, x+18, (y+11)*2, 1)
      ctext(x, 36, y+12, stars(r.total), 0xFFDB00, 0x0F0F2D)
      ctext(x, 36, y+14, "record "..r.total.."/30  ("..r.g.."/"..r.r.."/"..r.f..")", 0xC3C3C3, 0x0F0F2D)
    else
      card(x, y, 36, 17, 0x333340, 0x0F0F2D)
      ctext(x, 36, y+2, "???", 0xFFFFFF, 0x0F0F2D)
      ctext(x, 36, y+8, "À DÉCOUVRIR", 0x787878, 0x0F0F2D)
    end
  end
  button(66, 44, 28, 3, "◄ RETOUR", 0x4B4B4B, 0xFFFFFF, function() view = "labo" end)
  if pages > 1 then
    button(30, 44, 20, 3, "◄ PAGE", 0x333340, 0xFFFFFF, function() page = page-1 end)
    button(110, 44, 20, 3, "PAGE ►", 0x333340, 0xFFFFFF, function() page = page+1 end)
    ctext(0, W, 48, "Page "..page.." / "..pages, 0x787878)
  end
end

local function draw()
  buttons = {}
  if view == "herbier" then herbarium()
  elseif state == "analyse" then analysing()
  elseif state == "resultat" then result()
  elseif state == "echec" then failed()
  else waiting() end
  flush()
end

---------------------------------------------------------------- boucle principale
if gpu.maxResolution() < W then
  io.stderr:write("Il faut une carte graphique et un écran de niveau 3.\n")
  return
end
local oldW, oldH = gpu.getResolution()
gpu.setResolution(W, H)
load()
fill(0, 0, W, H, 0)

local lastWatch = 0
local function main()
  while running do
    if computer.uptime() - lastWatch >= 0.5 then
      lastWatch = computer.uptime()
      watch()
    end
    local reseau = package.loaded.misterart_reseau
    if reseau then                               -- pour le Centre de contrôle
      reseau.labo = {state=state, seed=state ~= "attente" and seed or nil, stats=stats,
        pct=state == "analyse" and math.floor(100*math.min(0.99, (computer.uptime()-started)/5)) or nil}
    end
    draw()
    local e = require("misterart_lib").pull(0.2)
    if e[1] == "touch" then
      local x, y = e[3]-1, e[4]-1
      for _,b in ipairs(buttons) do
        if x >= b.x and x < b.x+b.w and y >= b.y and y < b.y+b.h then b.action() break end
      end
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
  end
end

local ok, err = xpcall(main, debug.traceback)
if package.loaded.misterart_reseau then package.loaded.misterart_reseau.labo = nil end
gpu.setBackground(0x000000)
gpu.setForeground(0xFFFFFF)
gpu.setResolution(oldW, oldH)
require("term").clear()
if not ok then io.stderr:write(tostring(err).."\n") end
--@@FIN
--@@FICHIER /usr/misterart/compresseur.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Chaufferie : compresseur d'air PneumaticCraft (Misterart OS)
local component = require("component")
local computer = require("computer")
local serialization = require("serialization")
local L = require("misterart_lib")

local CONFIG = "/etc/compresseur.cfg"
local MAXI = 4.9                       -- coupure de sécurité (les tubes cèdent au-delà de 5 bar)
local cfg = {auto=true, arret=4.5, relance=3.5, volume=0, alarme=true, seuil=40, chaleur=100}
do
  local f = io.open(CONFIG, "r")
  if f then
    local ok, t = pcall(serialization.unserialize, f:read("*a")) f:close()
    if ok and type(t) == "table" then for k,v in pairs(t) do if type(v) == type(cfg[k]) then cfg[k] = v end end end
  end
end
local function sauver()
  local f = io.open(CONFIG, "w")
  if f then f:write(serialization.serialize(cfg)) f:close() end
end

local running, marche, pression, capteur, envoye = true, false, nil, nil, nil
local probleme = nil
local temperature = nil                 -- en °C
local vue = "compresseur"              -- ou "reservoir"
local fond, surchauffe = false, false
local saisie = nil                     -- volume en cours de frappe
local recents, histo, dernierPoint, dernierBip = {}, {}, -100, -100
local NB, PAS = 86, 300/86             -- historique : 5 minutes

local function niveau()                -- remplissage en %, 100 % = pression d'arrêt
  if not pression then return nil end
  return math.max(0, math.min(100, math.floor(100*pression/cfg.arret + 0.5)))
end

local function noter()                 -- garde les mesures pour la tendance et le graphique
  local t = computer.uptime()
  if not pression then recents = {} return end
  recents[#recents+1] = {t, pression}
  while #recents > 1 and t - recents[1][1] > 10 do table.remove(recents, 1) end
  if t - dernierPoint >= PAS then
    dernierPoint = t
    histo[#histo+1] = niveau()
    if #histo > NB then table.remove(histo, 1) end
  end
end

local function vitesse()               -- en bar par seconde
  local a, b = recents[1], recents[#recents]
  if not a or b[1] - a[1] < 2 then return 0 end
  return (b[2] - a[2])/(b[1] - a[1])
end

local function alarmer()
  local n = niveau()
  if cfg.alarme and n and n < cfg.seuil and computer.uptime() - dernierBip >= 10 then
    dernierBip = computer.uptime()
    computer.beep(600, 0.15) computer.beep(450, 0.25)
  end
end

local function chercher()              -- tout appareil relié par un Adaptateur qui donne une pression
  local autre, nom
  for adresse, genre in component.list() do
    local ok, m = pcall(component.methods, adresse)
    if ok and m and m.getPressure ~= nil then
      if genre:find("compressor") then return adresse, genre end
      autre, nom = adresse, genre
    end
  end
  return autre, nom
end

-- le signal sort sur les 6 faces et il est renvoyé toutes les 2 secondes
local dernierEnvoi = -100
local function sortie(on)
  if on == envoye and computer.uptime() - dernierEnvoi < 2 then return end
  if not component.isAvailable("redstone") then probleme = "Carte redstone non détectée" return end
  local ok, err = true, nil
  for side=0,5 do
    local reussi, e = pcall(component.redstone.setOutput, side, on and 15 or 0)
    if not reussi then ok, err = false, e end
  end
  if ok then envoye, dernierEnvoi, probleme = on, computer.uptime(), nil
  else probleme = "Signal redstone refusé : "..tostring(err) end
end

local function lire()
  local adresse, genre = chercher()
  capteur = genre
  pression, temperature = nil, nil
  if adresse then
    local ok, p = pcall(component.invoke, adresse, "getPressure")
    if ok and type(p) == "number" then pression = p end
    local ok2, t = pcall(component.invoke, adresse, "getTemperature")
    if ok2 and type(t) == "number" then temperature = t - 273.15 end   -- le mod compte en kelvins
  end
end

local function regler()
  if temperature and temperature >= cfg.chaleur then surchauffe = true
  elseif surchauffe and (not temperature or temperature < cfg.chaleur - 10) then surchauffe = false end
  if not pression then marche, fond = false, false       -- sans mesure, on coupe
  elseif pression >= MAXI then marche, fond = false, false
  elseif fond then
    marche = true
    if pression >= cfg.arret then marche, fond = false, false end
  elseif cfg.auto then
    if pression < cfg.relance then marche = true elseif pression >= cfg.arret then marche = false end
  end
  if surchauffe then marche, fond = false, false end
  sortie(marche)
end

local function demarrer() cfg.auto, fond = false, false sauver() marche = pression ~= nil and pression < MAXI end
local function arreter() cfg.auto, fond = false, false sauver() marche = false end
local function basculerAuto() cfg.auto, fond = not cfg.auto, false sauver() end

local function seuil(cle, d)
  cfg[cle] = math.floor((cfg[cle] + d)*10 + 0.5)/10
  cfg.arret = math.max(1, math.min(4.8, cfg.arret))
  cfg.relance = math.max(0.5, math.min(cfg.arret - 0.2, cfg.relance))
  sauver()
end

local function reacteur()
  if not component.isAvailable("br_reactor") then return "non relié", nil, nil end
  local br = component.br_reactor
  local function get(n) local ok, v = pcall(br[n]) if ok then return v end end
  local a, b = get("getEnergyStored"), get("getEnergyCapacity")
  return get("getActive") and "en marche" or "à l'arrêt",
    a and math.floor(100*a/math.max(1, b or 10000000) + 0.5), get("getEnergyProducedLastTick")
end

local BG, PANNEAU, CUIVRE, CREME = 0x2D1E0F, 0x1E1400, 0x996D40, 0xF0DBC0
local function fr(v) return (string.format("%.1f", v):gsub("%.", ",")) end
local function alerte()
  if not capteur then return "Aucune mesure : posez un Adaptateur contre le compresseur"
  elseif not pression then return "La pression ne peut pas être lue sur : "..capteur
  elseif probleme then return probleme
  elseif surchauffe then return "SÉCURITÉ : compresseur trop chaud, coupé (ajoutez des dissipateurs)"
  elseif pression >= MAXI then return "SÉCURITÉ : pression trop haute, compresseur coupé"
  elseif cfg.alarme and niveau() < cfg.seuil then return "ALARME : réservoir bas ("..niveau().." %)" end
end

local function litres(ml)
  local l = ml/1000
  if l < 10 then return fr(l).." L" end
  return math.floor(l + 0.5).." L"
end

local function volume(v)
  cfg.volume = math.max(0, math.min(990000, math.floor(v)))
  sauver()
end

local function validerSaisie()
  if saisie and saisie ~= "" then volume(tonumber(saisie) or cfg.volume) end
  saisie = nil
end

local function duree(sec)
  sec = math.floor(sec + 0.5)
  if sec < 60 then return "environ "..sec.." s" end
  if sec >= 5400 then return "plus d'une heure" end
  return string.format("environ %d min %02d", sec//60, sec%60)
end

local function dessinerReservoir()
  local PAN, JAUNE, EAU = PANNEAU, 0xF0DB80, 0x33B6FF
  local n = niveau()
  L.clear()
  L.fill(0, 0, 160, 50, BG)
  L.fill(0, 0, 160, 3, 0x664900)
  L.ctext(0, 160, 1, L.spaced("CHAUFFERIE — RÉSERVOIR"), JAUNE, 0x664900)
  L.button(2, 0, 20, 3, "◂ COMPRESSEUR", 0x996D00, 0xFFFFFF, function() validerSaisie() vue = "compresseur" end)

  -- cuve
  L.rect(14, 12, 24, 4, 0x996D00) L.rect(10, 14, 32, 2, 0x996D00)
  L.rect(8, 16, 36, 66, 0x996D00) L.rect(10, 82, 32, 2, 0x996D00) L.rect(14, 84, 24, 2, 0x996D00)
  L.rect(11, 18, 30, 62, 0x4B4B4B)
  local h = math.floor(62*(n or 0)/100 + 0.5)
  if h > 0 then L.rect(11, 80-h, 30, h, EAU) L.rect(11, 80-h, 30, 1, 0x99DBFF) end
  for k=0,4 do
    local y = 80 - math.floor(62*k/4 + 0.5)
    L.rect(45, math.min(79, y), 3, 1, CREME)
    L.text(49, math.min(39, y//2), (k*25).." %", CREME, BG)
  end
  if cfg.alarme then L.rect(11, math.min(79, 80 - math.floor(62*cfg.seuil/100 + 0.5)), 30, 1, 0xFF2400) end
  local legende = n and (n.." %"..(cfg.volume > 0 and "  ·  "..litres(pression*cfg.volume) or "  REMPLI")) or "-- %"
  L.fill(10, 44, 32, 3, PAN) L.ctext(10, 32, 45, legende, EAU, PAN)

  -- état
  L.fill(58, 6, 50, 17, PAN)
  L.ctext(58, 50, 7, "ÉTAT DU RÉSERVOIR", JAUNE, PAN)
  local v = vitesse()
  local tendance, couleur, reste = "= stable", 0xFFFFFF, "--"
  if v > 0.002 then tendance, couleur = "▲ en remplissage", 0x66FF40
  elseif v < -0.002 then tendance, couleur = "▼ se vide", 0xFF9200 end
  if pression and pression >= cfg.arret - 0.05 then reste = "réservoir plein"
  elseif pression and marche and v > 0.002 then reste = duree((cfg.arret - pression)/v) end
  local lignes = {
    {"Pression", pression and (fr(pression).." bar") or "--", 0xFFFFFF},
    {"Air stocké", cfg.volume == 0 and "volume à régler  ▸" or (pression and (litres(pression*cfg.volume).." sur "..litres(cfg.arret*cfg.volume)) or "--"), cfg.volume == 0 and 0xFF9200 or 0x66CCFF},
    {"Niveau", tendance, couleur},
    {"Plein dans", reste, 0xFFFFFF},
    {"Compresseur", marche and "● en marche" or "○ à l'arrêt", marche and 0x66FF40 or 0xFF9200},
    {"Température", temperature and (math.floor(temperature + 0.5).." °C") or "--", surchauffe and 0xFF2400 or 0xFFFFFF},
  }
  for i,l in ipairs(lignes) do
    L.text(61, 9 + i*2, l[1], 0xC3C3C3, PAN) L.text(80, 9 + i*2, l[2], l[3], PAN)
  end

  -- commandes
  L.button(112, 6, 21, 5, "▶ DÉMARRER", 0x009240, 0xFFFFFF, demarrer)
  L.button(135, 6, 21, 5, "■ ARRÊTER", 0x990000, 0xFFFFFF, arreter)
  L.button(112, 12, 44, 3, cfg.auto and "⚙ MODE AUTO : ACTIVÉ" or "⚙ MODE AUTO : COUPÉ", cfg.auto and 0x996D00 or 0x4B4B4B, 0xFFFFFF, basculerAuto)
  L.button(112, 16, 44, 3, fond and "▲ REMPLISSAGE À FOND EN COURS" or "▲ REMPLIR À FOND", fond and 0x009240 or 0x0066BF, 0xFFFFFF, function()
    fond = not fond and pression ~= nil and pression < cfg.arret
    if not fond then marche = false end
  end)
  L.button(112, 20, 44, 3, "♪ ALARME RÉSERVOIR BAS : "..(cfg.alarme and "OUI" or "NON"), cfg.alarme and 0x4B4B4B or 0x2D2D2D, 0xFFFFFF, function()
    cfg.alarme = not cfg.alarme dernierBip = -100 sauver()
  end)
  local function reglage(y, nom, val, moins, plus)
    L.text(113, y, nom, JAUNE, BG)
    L.button(134, y, 5, 1, "[-]", BG, JAUNE, moins)
    L.text(140, y, val, 0xFFFFFF, BG)
    L.button(150, y, 5, 1, "[+]", BG, JAUNE, plus)
  end
  reglage(24, "Volume réservoir", saisie and (saisie.."_") or (cfg.volume.." mL"),
    function() saisie = nil volume(cfg.volume - 1000) end, function() saisie = nil volume(cfg.volume + 1000) end)
  L.zone(140, 24, 9, 1, function() saisie = "" end)     -- clic sur le nombre : le taper au clavier
  if saisie then L.text(113, 23, "Tapez le volume puis Entrée", 0xFF9200, BG) end
  local function bas(d) cfg.seuil = math.max(5, math.min(90, cfg.seuil + d)) sauver() end
  reglage(26, "Alarme sous", cfg.seuil.." %", function() bas(-5) end, function() bas(5) end)
  local function chaud(d) cfg.chaleur = math.max(60, math.min(300, cfg.chaleur + d)) sauver() end
  reglage(28, "Coupure chaleur", cfg.chaleur.." °C", function() chaud(-10) end, function() chaud(10) end)

  -- historique
  L.fill(58, 29, 98, 17, PAN)
  L.text(61, 30, "HISTORIQUE  (5 dernières minutes)", JAUNE, PAN)
  L.text(61, 32, "100 %", 0x969696, PAN) L.text(61, 38, "50 %", 0x969696, PAN) L.text(61, 43, "0 %", 0x969696, PAN)
  for i,val in ipairs(histo) do
    local x, hh = 153 - #histo + i, math.floor(val*23/100 + 0.5)
    if hh > 0 then L.rect(x, 88-hh, 1, hh, 0x0049BF) L.rect(x, 88-hh, 1, 1, EAU) end
  end
  if cfg.alarme then
    for x=68,153,3 do L.pix(x, 88 - math.floor(cfg.seuil*23/100 + 0.5), 0xFF2400) end
    L.text(61, 45, "- - -  seuil d'alarme", 0xFF9200, PAN)
  end

  local msg = alerte()
  if msg then L.fill(30, 46, 100, 3, 0x990000) L.ctext(30, 100, 47, msg, 0xFFFFFF, 0x990000)
  else L.ctext(0, 160, 47, "Niveau calculé avec la pression (100 % = "..fr(cfg.arret).." bar)  ·  "..(package.loaded.misterart_reseau and "La surveillance continue après fermeture (×)" or "Fermer (×) arrête le compresseur").."", 0xC3C3C3, BG) end
end

local function dessiner()
  L.clear()
  L.fill(0, 0, 160, 50, BG)
  L.fill(0, 0, 160, 3, 0x664900)
  L.ctext(0, 160, 1, L.spaced("CHAUFFERIE — COMPRESSEUR"), 0xF0DB80, 0x664900)
  L.button(2, 0, 20, 3, "◉ RÉSERVOIR ▸", 0x0066BF, 0xFFFFFF, function() vue = "reservoir" end)
  for _,y in ipairs({10, 88}) do
    L.rect(0, y, 160, 1, 0xCC9240) L.rect(0, y+1, 160, 2, CUIVRE)
    for x=8,159,19 do L.rect(x, y-1, 3, 5, 0x664900) end
  end
  -- manomètre
  local cx, cy = 41, 50
  L.disc(cx, cy, 36, 0x996D00) L.disc(cx, cy, 34, 0xCC9200) L.disc(cx, cy, 32, CREME)
  local function angle(v) return math.rad(225 - 270*math.max(0, math.min(7, v))/7) end
  for i=0,540 do
    local v = i*7/540
    local col = v < cfg.arret and 0x009240 or (v < MAXI and 0xFFB600 or 0xCC2400)
    local a = angle(v)
    for r=27,30 do L.pix(cx + r*math.cos(a) + 0.5, cy - r*math.sin(a) + 0.5, col) end
  end
  for v=0,7 do
    local a = angle(v)
    L.text(math.floor(cx + 22*math.cos(a) + 0.5), math.floor((cy - 22*math.sin(a))/2), tostring(v), 0x1E1E1E)
  end
  if pression then
    local a = angle(pression)
    for r=0,26 do
      local x, y = cx + r*math.cos(a) + 0.5, cy - r*math.sin(a) + 0.5
      L.pix(x, y, 0xFF2400) L.pix(x+1, y, 0xFF2400)
    end
  end
  L.disc(cx, cy, 3, 0x969696)
  L.ctext(cx-12, 24, 29, pression and (fr(pression).." bar") or "-- bar", 0x1E1E1E, CREME)
  L.ctext(cx-12, 24, 31, "PRESSION", 0x664900, CREME)

  L.fill(92, 9, 62, 10, PANNEAU)
  L.ctext(92, 62, 10, "COMPRESSEUR", 0xF0DB80, PANNEAU)
  L.ctext(92, 62, 13, marche and "● EN MARCHE" or "○ À L'ARRÊT", marche and 0x66FF40 or 0xFF9200, PANNEAU)
  L.ctext(92, 62, 16, cfg.auto and "MODE : AUTOMATIQUE" or "MODE : MANUEL", 0xC3C3C3, PANNEAU)
  L.button(92, 21, 30, 5, "▶ DÉMARRER", 0x009240, 0xFFFFFF, demarrer)
  L.button(124, 21, 30, 5, "■ ARRÊTER", 0x990000, 0xFFFFFF, arreter)
  L.button(92, 27, 62, 3, cfg.auto and "⚙ MODE AUTO : ACTIVÉ" or "⚙ MODE AUTO : COUPÉ", cfg.auto and 0x996D00 or 0x4B4B4B, 0xFFFFFF, basculerAuto)
  for i,v in ipairs({{"Arrêt à", "arret"}, {"Relance à", "relance"}}) do
    local y = 30 + i*2
    L.text(93, y, v[1], 0xF0DB80, BG)
    L.button(105, y, 5, 1, "[-]", BG, 0xF0DB80, function() seuil(v[2], -0.1) end)
    L.ctext(110, 11, y, fr(cfg[v[2]]).." bar", 0xFFFFFF, BG)
    L.button(121, y, 5, 1, "[+]", BG, 0xF0DB80, function() seuil(v[2], 0.1) end)
  end
  local etat, pct, prod = reacteur()
  L.fill(92, 37, 62, 6, PANNEAU)
  L.text(95, 38, "RÉACTEUR  ● "..etat, 0xF0DB80, PANNEAU)
  L.text(95, 40, "Réserve "..(pct and pct.." %" or "--").."    "..(prod and math.floor(prod).." RF/t" or ""), 0xFFFFFF, PANNEAU)

  -- thermomètre (0 à 100 °C)
  L.text(79, 9, "TEMP.", 0xF0DB80, BG)
  L.rect(80, 22, 8, 54, 0x996D00) L.rect(81, 23, 6, 52, CREME)
  L.disc(83, 78, 6, 0x996D00) L.disc(83, 78, 4, temperature and 0xFF2400 or 0x787878)
  if temperature then
    local h = math.floor(50*math.max(0, math.min(100, temperature))/100 + 0.5)
    L.rect(82, 74-h, 4, h+2, 0xFF2400)
  end
  for k=0,4 do L.rect(88, 74-k*12, 2, 1, CREME) end
  L.ctext(77, 14, 43, temperature and (math.floor(temperature + 0.5).." °C") or "-- °C", 0xFFFFFF, BG)

  local msg = alerte()
  if msg then L.fill(30, 46, 100, 3, 0x990000) L.ctext(30, 100, 47, msg, 0xFFFFFF, 0x990000)
  else L.ctext(0, 160, 47, "Mesure : "..capteur.."   ·   "..(package.loaded.misterart_reseau and "La surveillance continue après fermeture (×)" or "Fermer (×) arrête le compresseur").."", 0xC3C3C3, BG) end
end

-- avec la carte réseau, la surveillance continue en arrière-plan après « Quitter »
local reseau = package.loaded.misterart_reseau
if not require("component").isAvailable("modem") then reseau = nil end

local function ordre()                       -- ordre venu du Centre de contrôle
  local a = reseau and reseau.compresseur
  if not a then return end
  reseau.compresseur = nil
  if a == "marche" then demarrer()
  elseif a == "arret" then arreter()
  elseif a == "auto" then basculerAuto()
  elseif a == "fond" then fond = not fond and pression ~= nil and pression < cfg.arret end
end

local function partager()
  if reseau and reseau.comp then
    reseau.comp.marche, reseau.comp.fond, reseau.comp.surchauffe = marche, fond, surchauffe
  end
end

local function main()
  L.invalidate()
  local reprise = package.loaded.misterart_securite and package.loaded.misterart_securite.reprise
  while running do
    local secu = package.loaded.misterart_securite
    if secu and secu.reprise ~= reprise then reprise = secu.reprise L.invalidate() end
    lire()
    ordre()
    regler()
    partager()
    noter()
    alarmer()
    if vue == "reservoir" then dessinerReservoir() else dessiner() end
    L.flush()
    local e = L.pull(0.25)
    if e[1] == "touch" then L.click(e[3], e[4]) regler()
    elseif e[1] == "key_down" and saisie then
      if e[3] >= 48 and e[3] <= 57 then if #saisie < 6 then saisie = saisie..string.char(e[3]) end
      elseif e[4] == 14 then saisie = saisie:sub(1, -2)
      elseif e[3] == 13 then validerSaisie() end
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
  end
end
if reseau and reseau.comp then
  reseau.compresseur, reseau.compOuvert = nil, true
  marche, fond, surchauffe = reseau.comp.marche, reseau.comp.fond, reseau.comp.surchauffe
end
local ok, err = xpcall(main, debug.traceback)
if reseau then reseau.compOuvert = false end
if not reseau or not ok then
  envoye = nil
  sortie(false)                        -- jamais de compresseur sans surveillance
end
require("component").gpu.setBackground(0x000000)
require("term").clear()
if not ok then error(err, 0) end
--@@FIN
--@@FICHIER /usr/misterart/central.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Centre de contrôle : l'ordinateur central de la base (Misterart OS)
-- Chaque ordinateur de machine envoie son état par la carte sans fil.
local component = require("component")
local computer = require("computer")
local unicode = require("unicode")
local serialization = require("serialization")
local L = require("misterart_lib")
local icone = require("misterart_icones")
local base = require("misterart_base")
local S = require("misterart_reglages")
local G = require("misterart_graines")

local gpu = component.gpu
local PORT, PORT_ETAT, MARQUE = 4210, 4211, "MOS1"
local DELAI = 10                     -- secondes sans nouvelles avant « Pas de réponse »
local FOND, NAVY, GR, CLAIR, FONCE = 0x006D80, 0x000080, 0xC3C3C3, 0xD2D2D2, 0x787878
local BLANC, NOIR, SELECTION = 0xFFFFFF, 0x000000, 0xCCDBFF
local COULEURS = {ok=0x009240, arret=0x996D00, eteint=0x787878, alerte=0x990000}
local MACHINES = {
  {id="porte", nom="Porte des étoiles"}, {id="reacteur", nom="Réacteur"}, {id="compresseur", nom="Compresseur"},
  {id="eclairage", nom="Éclairage"}, {id="arc", nom="Lampes arc"}, {id="labo", nom="Laboratoire"}, {id="hub", nom="Hub d'E2PZ"},
}
local parId = {}
for i,m in ipairs(MACHINES) do parId[m.id] = i end

local recu = {}                      -- dernier état reçu, par machine
local vue, choix, running, note = "tableau", 1, true, nil

local modem = component.isAvailable("modem") and component.modem or nil
local sansFil = modem and modem.isWireless()
if modem then
  modem.open(PORT)
  modem.open(PORT_ETAT)
  if sansFil then modem.setStrength(400) end
end

local function texte(v, n)
  if type(v) ~= "string" and type(v) ~= "number" then return nil end
  return unicode.sub((tostring(v):gsub("%c", " ")), 1, n)
end

-- on ne garde que ce qui est attendu : un message mal formé ne doit rien casser
local function recevoir(e)
  if (e[4] ~= PORT_ETAT and e[4] ~= PORT) or e[6] ~= MARQUE or e[7] ~= "etat" or not parId[e[8]] or type(e[9]) ~= "string" then return end
  local ok, t = pcall(serialization.unserialize, e[9])
  if not ok or type(t) ~= "table" then return end
  local d = {adresse=e[3], t=computer.uptime(), etat=texte(t.etat, 24) or "Connecté",
             niveau=COULEURS[t.niveau] and t.niveau or "ok", info=texte(t.info, 40), actions={}, valeurs={}}
  if type(t.actions) == "table" then
    for i=1,3 do
      local a = t.actions[i]
      if type(a) == "table" and texte(a[1], 1) and texte(a[2], 1) then d.actions[#d.actions+1] = {texte(a[1], 18), texte(a[2], 30)} end
    end
  end
  if type(t.valeurs) == "table" then
    for i=1,5 do
      local v = t.valeurs[i]
      if type(v) == "table" and texte(v.nom, 1) then
        local p = type(v.part) == "number" and v.part == v.part and math.max(0, math.min(1, v.part)) or nil
        d.valeurs[#d.valeurs+1] = {nom=texte(v.nom, 40), texte=texte(v.texte, 20) or "", part=p}
      end
    end
  end
  if e[8] == "labo" and type(t.eau) == "table" and type(t.eau.pct) == "number" then
    d.eau = {pct=math.max(0, math.min(100, math.floor(t.eau.pct))), pompe=t.eau.pompe == true}
  end
  if (e[8] == "eclairage" or e[8] == "arc") and type(t.pieces) == "table" then
    d.pieces = {}
    for i=1,16 do
      local p = type(t.pieces[i]) == "table" and t.pieces[i] or {}
      d.pieces[i] = {nom=texte(p.nom, 18) or "Pièce "..i, on=p.on == true}
    end
  end
  if e[8] == "compresseur" and type(t.comp) == "table" then
    local c, v = t.comp, {}
    for _,k in ipairs({"pression", "temperature", "volume", "arret", "relance", "maxi"}) do
      local n = c[k]
      if type(n) == "number" and n == n and n > -1e7 and n < 1e7 then v[k] = n end
    end
    v.auto, v.fond = c.auto == true, c.fond == true
    if v.pression and v.volume and v.arret and v.arret > 0 and v.relance and v.maxi then d.comp = v end
  end
  if e[8] == "labo" and type(t.labo) == "table" then
    local function note(v) return type(v) == "number" and v == v and math.max(0, math.min(10, math.floor(v))) or 0 end
    local l = t.labo
    local o = {graine=G.nom(texte(l.graine, 40)), records={},
      pct=type(l.pct) == "number" and l.pct == l.pct and math.max(0, math.min(100, math.floor(l.pct))) or nil}
    if type(l.stats) == "table" then o.stats = {note(l.stats[1]), note(l.stats[2]), note(l.stats[3])} end
    if type(l.records) == "table" then
      for i=1,5 do
        local r = l.records[i]
        if type(r) == "table" and texte(r.nom, 1) then
          o.records[#o.records+1] = {nom=G.nom(texte(r.nom, 30)), g=note(r.g), r=note(r.r), f=note(r.f)}
        end
      end
    end
    if d.info and d.info == texte(l.graine, 40) then d.info = o.graine end   -- nom en français
    d.labo = o
  end
  d.pct = type(t.pct) == "number" and t.pct or nil
  recu[e[8]] = d
end

local function etat(id)
  local d = recu[id]
  if not d then return "Pas encore relié", COULEURS.eteint, nil end
  if computer.uptime() - d.t > DELAI then return "Pas de réponse", COULEURS.alerte, nil end
  return d.etat, COULEURS[d.niveau], d
end

local function ordre(id, action)
  local d = recu[id]
  if not modem or not d then return end
  modem.send(d.adresse, PORT, MARQUE, "ordre", id, action[2])
  note = "Ordre envoyé : "..action[1]
end

local function relief(x, y, w, h, c, label, action, encre)
  L.fill(x, y, w, h, c)
  for xx=x,x+w-1 do L.cell(xx, y+h-1, "▁", FONCE, c) end
  for yy=y,y+h-1 do L.cell(x, yy, "▏", BLANC, c) L.cell(x+w-1, yy, "▕", FONCE, c) end
  if label then L.ctext(x, w, y + h//2, label, encre or NOIR, c) end
  if action then L.zone(x, y, w, h, action) end
end

local function voir(i) vue, choix, note = "detail", i, nil end

local function tableau()
  local seuil = S.lire().seuil
  for i=1,#MACHINES+1 do
    local m = MACHINES[i]
    local x, y = 2 + ((i-1)%4)*39, 6 + ((i-1)//4)*18
    relief(x, y, 38, 17, CLAIR)
    if not m then                                  -- la case « Ordinateurs »
      local tous = base.ordinateurs()
      icone.petite("central", x+2, y+1, CLAIR)
      L.text(x+15, y+2, "Ordinateurs", NOIR, CLAIR)
      L.text(x+15, y+4, (#tous+1).." connu"..(#tous > 0 and "s" or ""), NAVY, CLAIR)
      relief(x+7, y+13, 24, 3, GR, "Voir la liste", function() vue, note = "liste", nil end)
    else
      local nom, couleur, d = etat(m.id)
      icone.petite(m.id == "hub" and "e2pz" or m.id, x+2, y+1, CLAIR)
      L.text(x+15, y+2, m.nom, NOIR, CLAIR)
      L.text(x+15, y+4, unicode.sub("● "..nom, 1, 22), couleur, CLAIR)
      L.fill(x+2, y+8, 34, 3, BLANC)
      local s = d and d.labo and d.labo.stats
      L.ctext(x+2, 34, s and y+8 or y+9, unicode.sub(d and d.info or "—", 1, 34), NOIR, BLANC)
      if s then L.ctext(x+2, 34, y+10, "Croissance "..s[1].."  Gain "..s[2].."  Force "..s[3], NAVY, BLANC) end
      if m.id == "labo" and d and d.eau then
        local faible = d.eau.pct < 5
        L.fill(x+2, y+11, 34, 1, BLANC)
        local n = math.floor(34*d.eau.pct/100 + 0.5)
        if n > 0 then L.fill(x+2, y+11, n, 1, faible and 0x990000 or 0x006DFF) end
        L.ctext(x, 38, y+12, "Eau : "..d.eau.pct.." %"..(d.eau.pompe and "  ● pompe" or ""), faible and 0x990000 or NOIR, CLAIR)
      end
      if m.id == "hub" and d and d.pct then
        local faible = d.pct < seuil
        L.fill(x+2, y+11, 34, 1, BLANC)
        local n = math.floor(34*math.max(0, math.min(100, d.pct))/100 + 0.5)
        if n > 0 then L.fill(x+2, y+11, n, 1, faible and 0x990000 or 0x009240) end
        if faible then L.ctext(x, 38, y+12, "FAIBLE !", 0x990000, CLAIR) end
      end
      local a = d and d.actions[1]
      if d and d.pieces and d.actions[2] then
        local b = d.actions[2]
        relief(x+1, y+13, 13, 3, GR, a[1], function() ordre(m.id, a) end)
        relief(x+14, y+13, 14, 3, GR, b[1], function() ordre(m.id, b) end)
        relief(x+28, y+13, 9, 3, GR, "Détails", function() voir(i) end)
      else
        if a then relief(x+2, y+13, 17, 3, GR, a[1], function() ordre(m.id, a) end) end
        relief(x+20, y+13, 16, 3, GR, "Détails", function() voir(i) end)
      end
    end
  end
end

---------------------------------------------------------------- liste des ordinateurs
local NOMS_M = {porte="Porte", reacteur="Réacteur", compresseur="Compresseur", eclairage="Éclairage",
  arc="Lampes arc", labo="Laboratoire", hub="Hub d'E2PZ"}
local aOublier = nil                         -- ordinateur en attente de confirmation
local function fenetreOubli()
  if not aOublier then return end
  local p = aOublier
  L.clear()
  relief(44, 13, 72, 18, GR)
  L.fill(45, 13, 70, 2, NAVY)
  L.text(47, 13, "Oublier un ordinateur", BLANC, NAVY)
  L.ctext(44, 72, 18, "Es-tu sûr de vouloir oublier cet ordinateur ?", NOIR, GR)
  L.ctext(44, 72, 20, "« "..p.nom.." »", NAVY, GR)
  L.ctext(44, 72, 22, "Il reviendra tout seul dès qu'il sera rallumé.", 0x4B4B4B, GR)
  relief(52, 25, 24, 3, CLAIR, "Oui, l'oublier", function() base.oublier(p.adresse) aOublier = nil end)
  relief(84, 25, 24, 3, 0xFFF0A0, "Non", function() aOublier = nil end)
end

local function ordinateurs()
  L.fill(8, 4, 144, 39, BLANC)
  L.fill(8, 4, 144, 1, GR)
  L.text(12, 4, "NOM DE L'ORDINATEUR", NOIR, GR)
  L.text(50, 4, "MACHINE RELIÉE", NOIR, GR)
  L.text(94, 4, "ÉTAT", NOIR, GR)
  L.text(12, 6, unicode.sub(base.nom(), 1, 30), NOIR, BLANC)
  L.text(50, 6, "—", NOIR, BLANC)
  L.text(94, 6, "● Cet ordinateur", NAVY, BLANC)
  local tous, enLigne = base.ordinateurs(), 0
  for i,p in ipairs(tous) do
    if p.enLigne then enLigne = enLigne + 1 end
    if i <= 11 then
      local y = 6 + i*3
      local m = {}
      for _,id in ipairs(p.machines) do m[#m+1] = NOMS_M[id] or id end
      L.text(12, y, p.nom, NOIR, BLANC)
      L.text(50, y, unicode.sub(#m > 0 and table.concat(m, ", ") or "—", 1, 42), NOIR, BLANC)
      L.text(94, y, p.enLigne and "● Connecté" or "● Pas de réponse", p.enLigne and COULEURS.ok or COULEURS.alerte, BLANC)
      if p.enLigne then
        relief(122, y-1, 22, 3, GR, "♪ Sonner", function() base.sonner(p.adresse) note = "Sonnerie envoyée à "..p.nom end)
      else
        relief(122, y-1, 11, 3, GR, "Allumer", function() base.reveiller(p.adresse) note = "Allumage envoyé à "..p.nom end)
        relief(134, y-1, 10, 3, GR, "Oublier", function() aOublier = p end)
      end
    end
  end
  relief(8, 43, 30, 3, CLAIR, "◄ Retour au tableau", function() vue, note = "tableau", nil end)
  L.text(42, 44, (#tous+1).." ordinateur(s), "..enLigne.." en ligne en plus de celui-ci", NOIR, GR)
end

---------------------------------------------------------------- « Je pars »
local choixTemps = nil                       -- {min, sec} pendant le réglage, "compte" pendant le départ
local function fenetreDepart()
  local reste = base.restant()
  if choixTemps == "compte" and not reste then choixTemps = nil note = "Départ fait : lumières et compresseur coupés" end
  if not choixTemps then return end
  L.clear()
  relief(43, 9, 74, 33, GR)
  L.fill(44, 9, 72, 2, NAVY)
  if choixTemps == "compte" then
    L.text(46, 9, "Départ en cours", BLANC, NAVY)
    L.ctext(43, 74, 15, "Extinction dans", NOIR, GR)
    L.fill(60, 18, 40, 7, NOIR)
    L.ctext(60, 40, 21, string.format("%02d : %02d", reste//60, reste%60), 0x33FF66, NOIR)
    L.ctext(43, 74, 28, "Éclairage, lampes arc, compresseur", 0x4B4B4B, GR)
    L.ctext(43, 74, 30, "(porte et réacteur non touchés)", 0x4B4B4B, GR)
    relief(60, 34, 40, 3, CLAIR, "Annuler le départ", function() base.annulerDepart() choixTemps = nil end)
    return
  end
  local c = choixTemps
  L.text(46, 9, "Je pars : choisis le temps", BLANC, NAVY)
  L.ctext(43, 74, 13, "Coupure des lumières dans :", NOIR, GR)
  for _,v in ipairs({{"min", 52, "minutes", 59, 1}, {"sec", 96, "secondes", 55, 5}}) do
    local cle, x = v[1], v[2]
    relief(x, 17, 12, 3, CLAIR, "▲", function() c[cle] = c[cle] >= v[4] and 0 or c[cle] + v[5] end)
    L.fill(x, 21, 12, 3, BLANC)
    L.ctext(x, 12, 22, string.format("%02d", c[cle]), NOIR, BLANC)
    L.ctext(x, 12, 25, v[3], NOIR, GR)
    relief(x, 27, 12, 3, CLAIR, "▼", function() c[cle] = c[cle] <= 0 and v[4] or c[cle] - v[5] end)
  end
  L.ctext(43, 74, 22, ":", NOIR, GR)
  relief(52, 34, 26, 3, 0xFFF0A0, "► Démarrer", function()
    base.partir(c.min*60 + c.sec)
    choixTemps = base.restant() and "compte" or nil
    note = "Départ"
  end)
  relief(82, 34, 26, 3, CLAIR, "Annuler", function() choixTemps = nil end)
end

-- couleurs des fils, dans l'ordre du câble groupé
local FILS = {{"blanc",0xFFFFFF},{"orange",0xFF9200},{"magenta",0xFF00C0},{"bleu clair",0x66B6FF},
  {"jaune",0xFFDB00},{"vert clair",0x66FF40},{"rose",0xFF92C0},{"gris",0x787878},
  {"gris clair",0xE6E6E6},{"cyan",0x00DBDB},{"violet",0x9949C0},{"bleu",0x3349FF},
  {"marron",0x996D40},{"vert",0x009200},{"rouge",0xFF2400},{"noir",0x4B4B4B}}

local function pieces(d)
  L.text(71, 10, "Clique sur une pièce pour l'allumer ou l'éteindre", NOIR, CLAIR)
  for i,p in ipairs(d.pieces) do
    local x, y = 55 + ((i-1)%4)*25, 13 + ((i-1)//4)*6
    local fond = p.on and 0xFFF0A0 or GR
    relief(x, y, 24, 5, fond, nil, function()
      ordre("eclairage", {p.nom, (p.on and "off:" or "on:")..i})
    end)
    L.fill(x+1, y, 22, 1, FILS[i][2])
    L.ctext(x, 24, y+1, p.nom, NOIR, fond)
    L.ctext(x, 24, y+2, p.on and "● ALLUMÉE" or "éteinte", p.on and 0x006D00 or FONCE, fond)
    L.ctext(x, 24, y+3, "fil "..FILS[i][1], 0x4B4B4B, fond)
  end
  local a, b = d.actions[1], d.actions[2]
  if a then relief(55, 38, 49, 3, GR, "☀ TOUT ALLUMER", function() ordre("eclairage", a) end) end
  if b then relief(105, 38, 49, 3, GR, "☾ TOUT ÉTEINDRE", function() ordre("eclairage", b) end) end
end

-- lampes arc : style « centrale » avec disjoncteurs, pour ne pas les confondre avec l'éclairage
local NUIT, NOIRCI, JAUNE = 0x2D2D2D, 0x141414, 0xFFDB00

local function disjoncteurs(d)
  L.fill(52, 4, 105, 39, NUIT)
  for x=52,156 do
    local c = ((x-52)//2) % 2 == 0 and JAUNE or NOIRCI
    L.fill(x, 4, 1, 1, c) L.fill(x, 42, 1, 1, c)
  end
  icone.petite("arc", 56, 5, NUIT)
  L.text(71, 6, "LAMPES ARC", JAUNE, NUIT)
  L.text(71, 9, "Clique sur un disjoncteur pour allumer ou éteindre", CLAIR, NUIT)
  for i,p in ipairs(d.pieces) do
    local x, y = 55 + ((i-1)%4)*25, 13 + ((i-1)//4)*6
    L.fill(x, y, 24, 5, NOIRCI)
    L.fill(x+1, y, 2, 5, FILS[i][2])
    L.ctext(x+3, 15, y+1, unicode.sub(p.nom, 1, 15), BLANC, NOIRCI)
    L.ctext(x+3, 15, y+2, "fil "..FILS[i][1], 0xA5A5A5, NOIRCI)
    L.ctext(x+3, 15, y+3, p.on and "● ALLUMÉE" or "COUPÉE", p.on and 0x66FF40 or 0xFF4940, NOIRCI)
    L.fill(x+18, y, 5, 5, 0x4B4B4B)
    local ky, c = p.on and y or y+3, p.on and 0xE6E6E6 or 0xCC2400
    L.fill(x+18, ky, 5, 2, c)
    L.text(x+20, p.on and ky or ky+1, p.on and "I" or "O", p.on and NOIR or BLANC, c)
    L.zone(x, y, 24, 5, function() ordre("arc", {p.nom, (p.on and "off:" or "on:")..i}) end)
  end
  local a, b = d.actions[1], d.actions[2]
  if a then relief(55, 38, 49, 3, 0x009240, "TOUT ALLUMER", function() ordre("arc", a) end, BLANC) end
  if b then relief(105, 38, 49, 3, 0x990000, "TOUT ÉTEINDRE", function() ordre("arc", b) end, BLANC) end
end

-- compresseur : style « chaufferie en laiton »
local BRUN, SOMBRE, CUIVRE, CREME = 0x2D1E0F, 0x1E1400, 0x996D40, 0xF0DBC0

local function virgule(v) return (string.format("%.1f", v):gsub("%.", ",")) end
local function milliers(n)
  local s = tostring(math.floor(n + 0.5))
  return (s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

local function chaufferie(d, couleur, nom)
  local c = d.comp
  L.fill(52, 4, 105, 39, CUIVRE)
  L.fill(53, 5, 103, 37, BRUN)
  icone.petite("compresseur", 56, 5, BRUN)
  L.text(71, 6, "CHAUFFERIE — COMPRESSEUR", 0xFFC85A, BRUN)
  L.text(71, 8, "● "..nom.."  —  "..(c.fond and "remplissage à fond" or c.auto and "mode automatique" or "mode manuel"),
    d.niveau == "alerte" and 0xFF4940 or d.niveau == "ok" and 0x66FF40 or 0xFFB600, BRUN)
  local niveau = math.max(0, math.min(1, c.pression/c.arret))
  local reserve = math.floor(100*niveau + 0.5).." %"
  if c.volume > 0 then reserve = reserve.."  —  "..milliers(c.pression*c.volume).." mL" end
  local barres = {
    {"Pression", virgule(c.pression).." bar", c.pression/5, 0x009240},
    {"Température", c.temperature and math.floor(c.temperature + 0.5).." °C" or "-- °C", (c.temperature or 0)/300, 0xFF9200},
    {"Réservoir", reserve, niveau, 0x66B6FF},
  }
  for i,b in ipairs(barres) do
    local y = 12 + (i-1)*7
    L.fill(55, y, 99, 6, SOMBRE)
    L.text(57, y+1, b[1], CREME, SOMBRE)
    L.text(152 - unicode.len(b[2]), y+1, b[2], BLANC, SOMBRE)
    L.fill(57, y+3, 95, 2, 0x4B4B4B)
    local n = math.floor(95*math.max(0, math.min(1, b[3])) + 0.5)
    if n > 0 then L.fill(57, y+3, n, 2, b[4]) end
  end
  L.text(57, 34, "Arrêt à "..virgule(c.arret).." bar  ·  relance à "..virgule(c.relance).." bar  ·  sécurité "..virgule(c.maxi).." bar", CREME, BRUN)
  local function bouton(x, label, fond, code, texteOrdre)
    relief(x, 36, 24, 4, fond, label, function() ordre("compresseur", {texteOrdre, code}) end, BLANC)
  end
  bouton(55, "DÉMARRER", 0x009240, "marche", "Démarrer")
  bouton(80, "ARRÊTER", 0x990000, "arret", "Arrêter")
  bouton(105, "MODE AUTO : "..(c.auto and "OUI" or "NON"), c.auto and 0x996D00 or 0x4B4B4B, "auto", "Mode auto")
  bouton(130, c.fond and "STOP REMPLIR" or "REMPLIR À FOND", 0x3349AA, "fond", "Remplir à fond")
end

-- laboratoire : on regarde seulement, rien ne se commande d'ici
local function labo(d)
  local l = d.labo
  L.fill(55, 11, 99, 17, BLANC)
  L.text(57, 12, "GRAINE EN COURS", FONCE, BLANC)
  if d.eau then
    L.text(110, 12, "Eau : "..d.eau.pct.." %"..(d.eau.pompe and "  ● pompe en marche" or ""), d.eau.pct < 5 and 0x990000 or NAVY, BLANC)
  end
  L.text(57, 14, l.graine or "Aucune graine dans l'analyseur", NOIR, BLANC)
  if l.pct then
    L.text(57, 18, "Analyse : "..l.pct.." %", NAVY, BLANC)
    L.fill(57, 20, 95, 2, GR)
    local n = math.floor(95*l.pct/100 + 0.5)
    if n > 0 then L.fill(57, 20, n, 2, NAVY) end
  elseif l.stats then
    for i,v in ipairs({{"Croissance", 0x009240}, {"Gain", 0x996D00}, {"Force", 0x990000}}) do
      local y = 14 + i*3
      L.text(57, y, v[1], NOIR, BLANC)
      for k=1,10 do L.fill(72 + k*6, y, 5, 2, k <= l.stats[i] and v[2] or GR) end
      L.text(145, y, l.stats[i].." / 10", NOIR, BLANC)
    end
  end
  L.fill(55, 29, 99, 12, BLANC)
  L.text(57, 29, "MEILLEURS RECORDS", FONCE, BLANC)
  L.text(110, 29, "Croissance", FONCE, BLANC) L.text(128, 29, "Gain", FONCE, BLANC) L.text(140, 29, "Force", FONCE, BLANC)
  if #l.records == 0 then L.text(57, 32, "Aucun record pour le moment", NOIR, BLANC) end
  for i,r in ipairs(l.records) do
    local y = 29 + i*2
    L.text(57, y, r.nom, NOIR, BLANC)
    L.text(114, y, tostring(r.g), NOIR, BLANC) L.text(129, y, tostring(r.r), NOIR, BLANC) L.text(142, y, tostring(r.f), NOIR, BLANC)
  end
end

local function detail()
  L.fill(3, 4, 46, 42, BLANC)
  for i,m in ipairs(MACHINES) do
    local y = 4 + (i-1)*6
    local fond = i == choix and SELECTION or BLANC
    local nom, couleur = etat(m.id)
    L.fill(4, y, 44, 6, fond)
    icone.petite(m.id == "hub" and "e2pz" or m.id, 5, y, fond)
    L.text(20, y+1, m.nom, NOIR, fond)
    L.text(20, y+3, "● "..nom, couleur, fond)
    L.zone(4, y, 44, 6, function() choix, note = i, nil end)
  end
  local m = MACHINES[choix]
  local nom, couleur, d = etat(m.id)
  relief(52, 4, 105, 39, CLAIR)
  icone.petite(m.id == "hub" and "e2pz" or m.id, 56, 5, CLAIR)
  L.text(71, 6, m.nom, NOIR, CLAIR)
  L.text(71, 8, "● "..nom, couleur, CLAIR)
  if d and d.labo then
    labo(d)
  elseif d and d.comp then
    chaufferie(d, couleur, nom)
  elseif d and d.pieces and m.id == "arc" then
    disjoncteurs(d)
  elseif d and d.pieces then
    pieces(d)
  elseif d then
    for i,v in ipairs(d.valeurs) do
      local y = 12 + (i-1)*5
      L.text(57, y, v.nom, NOIR, CLAIR)
      L.text(152 - unicode.len(v.texte), y, v.texte, NOIR, CLAIR)
      if v.part then
        L.fill(57, y+1, 95, 2, BLANC)
        local n = math.floor(95*v.part + 0.5)
        if n > 0 then L.fill(57, y+1, n, 2, couleur) end
      end
    end
    for i,a in ipairs(d.actions) do
      relief(57 + (i-1)*26, 38, 23, 3, GR, a[1], function() ordre(m.id, a) end)
    end
  else
    L.ctext(52, 105, 20, "Cet ordinateur n'envoie rien pour le moment.", NOIR, CLAIR)
    L.ctext(52, 105, 22, "Vérifiez qu'il est allumé, avec sa carte sans fil.", FONCE, CLAIR)
  end
  relief(137, 5, 17, 3, GR, "◄ Retour", function() vue, note = "tableau", nil end)
end

---------------------------------------------------------------- mise à jour de toute la base
local reseau = require("misterart_reseau")
local securite = require("misterart_securite")
local maj = nil                      -- nil, ou {etape="confirmer"} / {etape="suivi", lignes=…}
local TEXTES = {
  attente={"En attente", COULEURS.eteint}, porte={"Attend la porte au repos", 0x996D00},
  telecharge={"Téléchargement…", NAVY}, redemarre={"Redémarre…", NAVY}, ajour={"À jour", COULEURS.ok},
  echec={"Échec : rien changé", COULEURS.alerte}, internet={"Pas de carte Internet", COULEURS.alerte},
  muet={"Pas de réponse", COULEURS.alerte},
}

local function lancerMaj()
  maj = {etape="suivi", lignes={}}
  for _,m in ipairs(MACHINES) do
    if (m.id ~= "labo" and m.id ~= "hub") or recu[m.id] then
      maj.lignes[#maj.lignes+1] = {id=m.id, nom=m.nom, statut="attente", t=computer.uptime()}
    end
  end
  reseau.diffuserMaj()
end

local function recevoirMaj(e)
  if not maj or not maj.lignes or e[4] ~= PORT or e[6] ~= MARQUE or e[7] ~= "majetat" or type(e[8]) ~= "string" then return end
  local ok, ids = pcall(serialization.unserialize, e[8])
  if not ok or type(ids) ~= "table" then return end
  local statut = e[9] == "attente" and "porte" or e[9]
  if not TEXTES[statut] then return end
  for _,l in ipairs(maj.lignes) do
    for _,id in pairs(ids) do
      if l.id == id and l.statut ~= "ajour" then l.statut, l.t = statut, computer.uptime() end
    end
  end
end

-- sans nouvelles : 15 s pour répondre, 3 minutes pour redémarrer
local function vieillir()
  local limites = {attente=15, porte=15, telecharge=120, redemarre=180}
  for _,l in ipairs(maj.lignes) do
    if limites[l.statut] and computer.uptime() - l.t > limites[l.statut] then l.statut = "muet" end
  end
end

local function fenetreMaj()
  L.clear()                                       -- rien ne répond derrière la fenêtre
  local function cadre(y, h)
    L.fill(33, y+1, 100, h, 0x2D2D2D)
    relief(31, y, 100, h, GR)
    L.fill(32, y, 98, 2, NAVY)
    L.text(34, y, "Mise à jour du système", BLANC, NAVY)
  end
  if maj.etape == "confirmer" then
    cadre(13, 22)
    L.ctext(31, 100, 18, "Mettre à jour tous les ordinateurs de la base ?", NOIR, GR)
    L.ctext(31, 100, 21, "Chaque PC télécharge la nouvelle version et redémarre.", NOIR, GR)
    L.ctext(31, 100, 23, "Le compresseur sera coupé. Le PC de la porte attend le repos.", NOIR, GR)
    L.ctext(31, 100, 25, "Le PC central se met à jour en dernier.", NOIR, GR)
    relief(48, 29, 28, 3, CLAIR, "Mettre à jour", lancerMaj)
    relief(86, 29, 28, 3, CLAIR, "Annuler", function() maj = nil end)
    return
  end
  vieillir()
  cadre(5, 40)
  local ajour, fini, probleme = 0, true, nil
  for i,l in ipairs(maj.lignes) do
    local y = 8 + (i-1)*3
    local s = TEXTES[l.statut]
    L.fill(34, y, 94, 3, BLANC)
    L.text(38, y+1, l.nom, NOIR, BLANC)
    L.text(88, y+1, "● "..s[1], s[2], BLANC)
    if l.statut == "ajour" then ajour = ajour + 1 end
    if l.statut == "attente" or l.statut == "porte" or l.statut == "telecharge" or l.statut == "redemarre" then fini = false
    elseif l.statut ~= "ajour" then probleme = l end
  end
  local y = 8 + #maj.lignes*3
  L.fill(34, y, 94, 3, BLANC)
  L.text(38, y+1, "PC central", NOIR, BLANC)
  L.text(88, y+1, "● "..(fini and "Prêt" or "En dernier"), COULEURS.eteint, BLANC)
  local total = #maj.lignes + 1
  L.fill(34, y+4, 94, 1, BLANC)
  if ajour > 0 then L.fill(34, y+4, math.floor(94*ajour/total), 1, NAVY) end
  L.ctext(31, 100, y+6, probleme and probleme.nom.." : vérifie que son PC est allumé, avec Misterart OS ouvert."
    or ajour.." ordinateur(s) sur "..total.." à jour", NOIR, GR)
  if fini then
    if probleme then relief(40, 41, 24, 3, CLAIR, "Réessayer", lancerMaj) end
    relief(68, 41, 34, 3, CLAIR, "Mettre à jour le central", function()
      maj = nil
      securite.maj, securite.majApres = "local", 0
    end)
    relief(106, 41, 18, 3, CLAIR, "Fermer", function() maj = nil end)
  else
    relief(70, 41, 22, 3, CLAIR, "Fermer", function() maj = nil end)
  end
end

local function dessiner()
  L.clear()
  L.fill(0, 0, 160, 50, FOND)
  L.fill(0, 2, 160, 45, GR)
  L.fill(0, 0, 160, 3, NAVY)
  L.text(3, 0, "Centre de contrôle — MA BASE", BLANC, NAVY)
  -- « — » et « × » sont dessinés par misterart_securite
  if base.parti() then
    L.button(126, 0, 22, 3, "◄ Je rentre", 0xFFF0A0, NOIR, function() base.rentrer() note = "Tout est rallumé" end)
  else
    L.button(126, 0, 22, 3, "Je pars ►", 0xFFF0A0, NOIR, function() choixTemps = base.restant() and "compte" or {min=1, sec=0} end)
  end
  if vue == "liste" then ordinateurs()
  elseif vue == "tableau" then
    tableau()
    relief(55, 43, 50, 3, GR, "↻  Mise à jour du système", function() maj = {etape="confirmer"} end, NAVY)
  else detail() end
  local n = 0
  for _,m in ipairs(MACHINES) do if select(3, etat(m.id)) then n = n + 1 end end
  L.fill(0, 47, 160, 3, GR)
  for x=0,159 do L.cell(x, 47, "▔", BLANC, GR) end
  local bas = n.." machine(s) connectée(s) sur "..#MACHINES
  if not modem then bas = "Carte sans fil non détectée : ajoutez-la dans le boîtier"
  elseif not sansFil then bas = "Cette carte réseau n'est pas sans fil : "..bas end
  L.text(3, 48, bas, modem and NOIR or COULEURS.alerte, GR)
  if note then L.text(157 - unicode.len(note), 48, note, NAVY, GR) end
  if maj then fenetreMaj() end
  fenetreDepart()
  fenetreOubli()
  L.flush()
end

if gpu.maxResolution() < 160 then
  io.stderr:write("Il faut une carte graphique et un écran de niveau 3.\n")
  return
end
local ancienL, ancienH = gpu.getResolution()
gpu.setResolution(160, 50)
L.invalidate()

local ok, err = xpcall(function()
  while running do
    dessiner()
    local e = L.pull(choixTemps == "compte" and 0.5 or 1)
    if e[1] == "modem_message" then recevoir(e) recevoirMaj(e)
    elseif e[1] == "touch" then L.click(e[3], e[4])
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
  end
end, debug.traceback)
L.clear()
gpu.setBackground(0x000000)
gpu.setForeground(0xFFFFFF)
gpu.setResolution(ancienL, ancienH)
require("term").clear()
if not ok then io.stderr:write(tostring(err).."\n") end
--@@FIN
--@@FICHIER /usr/misterart/e2pz_app.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Application E2PZ : la centrale des Anciens (hub, les trois E2PZ, consommation).
local component = require("component")
local computer = require("computer")
local unicode = require("unicode")
local L = require("misterart_lib")
local M = require("misterart_e2pz")
local gpu = component.gpu

local NOIR, BLANC, GRIS, BLEU, VERT = 0x000000, 0xFFFFFF, 0x969696, 0x66B6FF, 0x66FF40
local running = true
local dessins = require("misterart_e2pz_dessins")
local courbe, dernierPoint = {}, -10

local function milliers(n)
  local s = tostring(math.floor(n + 0.5))
  return (s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end
local function energie(n)
  if n >= 1e9 then return milliers(math.floor(n/1e9)).." milliards RF" end
  return milliers(n).." RF"
end
local function image(liste, ox, oy)
  for _,r in ipairs(liste) do
    local x = ox + r[1]
    for h in r[5]:gmatch("%x%x") do
      local n = tonumber(h, 16)
      L.cell(x, oy + r[2], n == 0 and " " or unicode.char(0x2800 + n), r[3], r[4])
      x = x + 1
    end
  end
end
local function cadre(x, y, w, h, titre)
  for xx=x+1,x+w-2 do L.cell(xx, y, "─", BLEU, NOIR) L.cell(xx, y+h-1, "─", BLEU, NOIR) end
  for yy=y+1,y+h-2 do L.cell(x, yy, "│", BLEU, NOIR) L.cell(x+w-1, yy, "│", BLEU, NOIR) end
  L.cell(x, y, "┌", BLEU, NOIR) L.cell(x+w-1, y, "┐", BLEU, NOIR)
  L.cell(x, y+h-1, "└", BLEU, NOIR) L.cell(x+w-1, y+h-1, "┘", BLEU, NOIR)
  L.text(x+3, y, " "..titre.." ", NOIR, BLEU)
end

local function dessiner()
  local e = M.lire()
  local conso = M.mesurer(e)
  if computer.uptime() - dernierPoint >= 1.5 then
    dernierPoint = computer.uptime()
    courbe[#courbe+1] = conso or 0
    while #courbe > 40 do table.remove(courbe, 1) end
  end
  L.clear()
  L.fill(0, 0, 160, 50, NOIR)
  L.fill(0, 0, 160, 3, 0x662400)
  L.ctext(0, 160, 1, "E 2 P Z   —   C E N T R A L E   D E S   A N C I E N S", 0xFFDB00, 0x662400)
  cadre(1, 4, 66, 24, e and e.taille == 1 and "LE SLOT" or "LE HUB")
  cadre(68, 4, 91, 24, e and e.taille == 1 and "L'E2PZ" or "LES TROIS E2PZ")
  cadre(1, 29, 66, 15, "ÉNERGIE")
  cadre(68, 29, 91, 15, "CONSOMMATION DE LA DERNIÈRE MINUTE")
  if not e then
    L.ctext(1, 66, 16, component.isAvailable("debug") and "Recherche du hub… reste près de lui (1 à 2 minutes)" or "En attente des chiffres du PC du HUB…", 0xFFB600, NOIR)
    if component.isAvailable("debug") then M.chercher(6) end
  else
    if e.taille == 3 then
      image(e.engage and dessins.hubOn or dessins.hubOff, 9, 6)
      for k=1,3 do
        if not e.present[k] then image(dessins[(e.engage and "trouOn" or "trouOff")..k], 9, 6) end
      end
    end
    local centres = e.taille == 1 and {113} or {84, 113, 142}
    for i,c in ipairs(centres) do
      if e.present[i] then image(e.engage and dessins.cristalOn or dessins.cristalOff, c-7, 9) end
      local s = "E2PZ "..i.." : "..(not e.present[i] and "vide" or e.pct[i] and (e.pct[i].." %") or "-- %")
      L.ctext(c-12, 24, 24, s, e.pct[i] and VERT or GRIS, NOIR)
      L.fill(c-10, 25, 20, 1, 0x2D2D2D)
      local n = e.pct[i] and math.floor(e.pct[i]/5 + 0.5) or 0
      if n > 0 then L.fill(c-10, 25, n, 1, VERT) end
    end
    local function ligne(y, titre, valeur, c)
      L.text(5, y, titre, GRIS, NOIR) L.text(33, y, valeur, c or BLANC, NOIR)
    end
    ligne(32, "Énergie totale", e.total and energie(e.total) or e.mouvement and "en mouvement…" or "illisible (désengagés)")
    ligne(36, "Consommation instantanée", e.total and (conso and (milliers(conso).." RF/t") or "mesure…") or "--")
    local autonomie = "--"
    if e.total and conso then
      autonomie = conso > 0 and ("environ "..milliers(e.total/conso/20/3600).." heures de jeu") or "rien ne consomme"
    end
    ligne(40, "Autonomie à ce rythme", autonomie)
  end
  local maxi = 1
  for _,v in ipairs(courbe) do maxi = math.max(maxi, v) end
  for i,v in ipairs(courbe) do
    local x = 72 + (40 - #courbe + i - 1)*2
    local h = v > 0 and math.max(1, math.floor(v/maxi*18 + 0.5)) or 0
    for k=0,h-1 do L.cell(x, 40 - k//2, k%2 == 0 and "▄" or "█", 0xFF9200, NOIR) end
  end
  L.text(72, 41, "il y a 1 min", GRIS, NOIR) L.text(141, 41, "maintenant", GRIS, NOIR)
  L.text(72, 30, "maximum : "..milliers(maxi > 1 and maxi or 0).." RF/t", GRIS, NOIR)
  if e and not e.mouvement then
    L.button(30, 45, 40, 3, e.engage and "Désengager les E2PZ" or "Engager les E2PZ",
      e.engage and 0x990000 or 0x009200, BLANC, function() M.basculer() end)
  end
  L.ctext(0, 160, 49, "Créé et développé par LeMisterart assisté par IA Claude", 0x787878, NOIR)
  L.flush()
end

if gpu.maxResolution() < 160 then
  io.stderr:write("Il faut une carte graphique et un écran de niveau 3.\n")
  return
end
local ancienL, ancienH = gpu.getResolution()
gpu.setResolution(160, 50)
L.invalidate()
local ok, err = xpcall(function()
  while running do
    dessiner()
    local e = L.pull(0.5)
    if e[1] == "touch" then L.click(e[3], e[4])
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
  end
end, debug.traceback)
gpu.setBackground(NOIR)
gpu.setForeground(BLANC)
gpu.setResolution(ancienL, ancienH)
require("term").clear()
if not ok then error(err, 0) end
--@@FIN
--@@FICHIER /usr/misterart/reservoir_app.lua
-- Misterart OS : créé par LeMisterart et IA Claude
-- Application « Réservoir eau » : niveau du réservoir et pompe.
local component = require("component")
local computer = require("computer")
local unicode = require("unicode")
local L = require("misterart_lib")
local R = require("misterart_reservoir")
local gpu = component.gpu

local NOIR, BLANC, GRIS, CLAIR, VERT = 0x000000, 0xFFFFFF, 0x969696, 0xC3C3C3, 0x66FF40
local running, message = true, nil
local attente, joueur = nil, nil

local function milliers(n)
  local s = tostring(math.floor(n + 0.5))
  return (s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end
local function grand(s) return (s:gsub("[%z\1-\127\194-\244][\128-\191]*", "%0 "):gsub(" $", "")) end

-- si un seul écran en plus n'a pas encore de rôle, il montre le réservoir
local function proposerEcran()
  pcall(function()
    local S = require("misterart_reglages")
    local autres = require("misterart_ecrans").autres()
    local cfg = S.lire()
    if #autres == 1 and not next(cfg.ecrans) then cfg.ecrans[autres[1]] = "reservoir" S.ecrire(cfg) end
  end)
end

local function jauge(e)
  L.fill(8, 7, 40, 30, 0x787878)
  L.fill(10, 8, 36, 28, 0x0F0F2D)
  local n = e and math.floor(28*e.pct/100 + 0.5) or 0
  if n > 0 then L.fill(10, 36-n, 36, n, 0x006DFF) end
  local ys = 35 - math.floor(28*R.cfg.bas/100)
  for x=10,45 do L.cell(x, ys, "─", 0xFF4940, ys >= 36-n and 0x006DFF or 0x0F0F2D) end
  L.ctext(10, 36, 15, grand(e and (math.floor(e.pct + 0.5).." %") or "-- %"), BLANC, 15 >= 36-n and 0x006DFF or 0x0F0F2D)
  if e then
    L.ctext(0, 56, 38, milliers(e.mb).." / "..milliers(e.max).." mB", CLAIR, NOIR)
    L.ctext(0, 56, 40, e.blocs.." blocs  •  "..e.etages.." étage"..(e.etages > 1 and "s" or ""), GRIS, NOIR)
  elseif R.configure() then L.ctext(0, 56, 38, "Lecture du réservoir…", CLAIR, NOIR)
  else L.ctext(0, 56, 38, "Clique sur CHERCHER, puis va près du réservoir.", 0xFFB600, NOIR) end
end

local function pompe()
  L.fill(60, 7, 92, 30, 0x1E1E2D)
  L.ctext(60, 92, 8, "L A   P O M P E", 0x99FFFF, 0x1E1E2D)
  L.ctext(60, 92, 11, R.pompe and "● En marche" or "● À l'arrêt", R.pompe and VERT or CLAIR, 0x1E1E2D)
  L.button(76, 13, 60, 3, "MODE AUTO : "..(R.auto and "OUI" or "NON"), R.auto and 0x009240 or 0x4B4B4B, BLANC, function() R.automatique() end)
  L.button(76, 17, 29, 3, "MARCHE", 0x3349AA, BLANC, function() R.manuel(true) end)
  L.button(107, 17, 29, 3, "ARRÊT", 0x662400, BLANC, function() R.manuel(false) end)
  for i,v in ipairs({{"Démarre sous", "bas"}, {"S'arrête à", "haut"}}) do
    local y = 17 + i*6
    L.text(76, y, v[1], CLAIR, 0x1E1E2D)
    L.button(76, y+1, 8, 3, "◄", 0x4B4B4B, BLANC, function() R.seuil(v[2], -5) end)
    L.ctext(84, 44, y+2, R.cfg[v[2]].." %", BLANC, 0x1E1E2D)
    L.button(128, y+1, 8, 3, "►", 0x4B4B4B, BLANC, function() R.seuil(v[2], 5) end)
  end
  L.ctext(60, 92, 35, "MARCHE ou ARRÊT coupe le mode AUTO", GRIS, 0x1E1E2D)
end

local function dessiner()
  L.clear()
  L.fill(0, 0, 160, 50, NOIR)
  L.fill(0, 0, 160, 3, 0x0F2440)
  L.ctext(0, 160, 1, "R É S E R V O I R   E A U", 0x99FFFF, 0x0F2440)
  local e = R.etat
  jauge(e)
  pompe()
  if e and e.pct < 5 then L.ctext(0, 160, 5, " ALERTE : le réservoir se vide ! ", BLANC, 0x990000) end
  if attente then
    local reste = math.max(0, math.ceil(attente - computer.uptime()))
    L.fill(30, 18, 100, 9, 0x996D00)
    L.ctext(30, 100, 20, "VA PRÈS DU RÉSERVOIR  (dessous ou à côté)", BLANC, 0x996D00)
    L.ctext(30, 100, 22, "Recherche dans "..reste.." secondes, puis un bip", BLANC, 0x996D00)
    L.button(66, 24, 28, 1, "Annuler", 0xC3C3C3, NOIR, function() attente = nil end)
  end
  if message then L.ctext(0, 160, 43, message, 0xFFB600, NOIR) end
  L.button(40, 45, 36, 3, "CHERCHER", 0x009240, BLANC, function()
    if not R.carte() then message = "Carte de débogueur absente." return end
    message, attente = nil, computer.uptime() + 30
  end)
  L.button(84, 45, 36, 3, "◄ RETOUR", 0x6649C0, BLANC, function() running = false end)
  L.ctext(0, 160, 49, "Créé et développé par LeMisterart assisté par IA Claude", 0x787878, NOIR)
  L.flush()
end

local function chercher()
  attente = nil
  local dernier = 0
  local ok, n = R.chercher(joueur, function(texte)
    if computer.uptime() - dernier >= 0.5 then
      dernier = computer.uptime()
      L.fill(30, 18, 100, 9, 0x006D80)
      L.ctext(30, 100, 22, texte, BLANC, 0x006D80)
      L.flush()
      L.pull(0)
    end
  end)
  computer.beep(ok and 1000 or 300, 0.5)
  if ok then message = "Réservoir trouvé : "..n.." blocs. Le niveau s'affiche dans un instant." proposerEcran()
  else message = n end
end

if gpu.maxResolution() < 160 then
  io.stderr:write("Il faut une carte graphique et un écran de niveau 3.\n")
  return
end
local ancienL, ancienH = gpu.getResolution()
gpu.setResolution(160, 50)
L.invalidate()
local ok, err = xpcall(function()
  while running do
    dessiner()
    local e = L.pull(0.5)
    if e[1] == "touch" then joueur = e[6] L.click(e[3], e[4])
    elseif e[1] == "interrupted" or e[1] == "misterart_fermer" then running = false end
    if attente and computer.uptime() >= attente then chercher() end
  end
end, debug.traceback)
gpu.setBackground(NOIR)
gpu.setForeground(BLANC)
gpu.setResolution(ancienL, ancienH)
require("term").clear()
if not ok then error(err, 0) end
--@@FIN
--@@FICHIER /ags/SG_Dialer_SGC.lua
--[[
Created By: Augur ShicKla
Special Thanks To: TRC & matousss

Version Misterart OS : modifications (interface, verrouillage...)
par LeMisterart et IA Claude.
v0.8.16

System Requirements:
Tier 3.5 Memory
Tier 3 GPU
Tier 3 Screen
]]--

local Version = "0.8.16"
local component = require("component")
local computer = require("computer")
local event = require("event")
local os = require("os")
local term = require("term")
local thread = require("thread")
local serialization = require("serialization")
local unicode = require("unicode")
local filesystem = require("filesystem")
local sides = require("sides")
local shell = require("shell")
-- Deux ordinateurs, une porte : chacun garde son écran et son clavier ----------
Ecran = {}
function Ecran.autre(adresse)            -- clic venu de l'écran de l'autre ordinateur ?
  return adresse ~= nil and adresse ~= component.gpu.getScreen()
end
-- la liste des claviers est lente à demander : on la garde 30 secondes
local claviersGardes = {}
local function claviers(ecran)
  local c, t = claviersGardes[ecran], require("computer").uptime()
  if not c or t - c.t > 30 then
    local ok, liste = pcall(require("component").invoke, ecran, "getKeyboards")
    if not ok or not liste then return nil end
    c = {t=t, liste=liste}
    claviersGardes[ecran] = c
  end
  return c.liste
end
function Ecran.autreClavier(clavier)     -- touche venue du clavier de l'autre ordinateur ?
  local n = 0
  for _ in component.list("screen") do n = n + 1 end
  if n < 2 or clavier == nil then return false end
  for _,k in ipairs(claviers(component.gpu.getScreen()) or {}) do
    if k == clavier then return false end
  end
  return true
end
do
  local liste = {}
  for a in component.list("screen") do liste[#liste+1] = a end
  table.sort(liste)
  if #liste > 1 then
    local g, choisi = component.gpu, nil
    local f = io.open("ecran.cfg", "r")
    if f then
      local a = f:read("*a") f:close()
      for _,b in ipairs(liste) do if a == b then choisi = a end end
    end
    if not choisi then
      for i,a in ipairs(liste) do
        g.bind(a)
        local w, h = g.maxResolution()
        g.setResolution(w, h)
        g.setBackground(0x000000) g.fill(1, 1, w, h, " ") g.setForeground(0xFFFFFF)
        g.set(3, 3, "ÉCRAN "..i)
        g.set(3, 5, "Touchez l'écran de CET ordinateur")
        g.set(3, 6, "(celui qui est à côté de lui)")
      end
      local fin = computer.uptime() + 120
      while not choisi and computer.uptime() < fin do
        local e, a = event.pull(1)
        if e == "touch" then
          for _,b in ipairs(liste) do if a == b then choisi = a end end
        end
      end
      if choisi then
        local s = io.open("ecran.cfg", "w")
        if s then s:write(choisi) s:close() end
      end
    end
    if choisi then
      g.bind(choisi)
      g.setResolution(g.maxResolution())
      g.fill(1, 1, 160, 50, " ")
    end
  end
end
local screen = component.proxy(component.gpu.getScreen())
-- Les traits de cadre dessines en blanc prennent la couleur du theme
Theme = {frame=0x3399FF, ring=0xA5A5A5}
-- Réduite dans la barre (ajout LeMisterart et IA Claude) : la porte travaille sans dessiner
local vraiGpu = component.gpu
local DESSINS = {set=true, fill=true, copy=true, setForeground=true, setBackground=true}
local function muet() end
local realGpu = setmetatable({}, {__index=function(_, k)
  if DESSINS[k] and _G.misterartPorteCachee then return muet end
  return vraiGpu[k]
end})
local foreground = 0xFFFFFF
local gpu = setmetatable({}, {__index=realGpu})
function gpu.setForeground(color)
  foreground = color
  return realGpu.setForeground(color)
end
local BoxPattern = "\226[\148\149][\128-\191]" -- caracteres de cadre
function gpu.set(x, y, text, vertical)
  if foreground ~= 0xFFFFFF or not text:find(BoxPattern) then
    return realGpu.set(x, y, text, vertical)
  end
  local offset, run, runIsBox = 0, "", nil
  local function flush()
    if run == "" then return end
    realGpu.setForeground(runIsBox and Theme.frame or 0xFFFFFF)
    if vertical then realGpu.set(x, y+offset, run, true) else realGpu.set(x+offset, y, run) end
    offset = offset + unicode.len(run)
    run = ""
  end
  for char in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local isBox = char:find(BoxPattern) ~= nil
    if isBox ~= runIsBox then flush() runIsBox = isBox end
    run = run..char
  end
  flush()
  realGpu.setForeground(foreground)
end
function gpu.fill(x, y, w, h, char)
  if foreground == 0xFFFFFF and char:find(BoxPattern) then
    realGpu.setForeground(Theme.frame)
    realGpu.fill(x, y, w, h, char)
    return realGpu.setForeground(foreground)
  end
  return realGpu.fill(x, y, w, h, char)
end
local modem = {}

-- Checking System Requirements are Met --------------------------------------------
if gpu.maxResolution() ~= 160 then
  io.stderr:write("Carte graphique et ecran de niveau 3 requis")
  os.exit(1)
end
if computer.totalMemory() < 1048576 then
  io.stderr:write("Memoire insuffisante. Ajoutez de la memoire.")
  os.exit(1)
end
if not component.isAvailable("stargate") then
  io.stderr:write("Aucune porte des etoiles reliee.")
  os.exit(1)
end
NumberOfGates = 0
for k,v in component.list() do
  if v == "stargate" then NumberOfGates = NumberOfGates+1 end
end
if NumberOfGates > 1 then
  io.stderr:write("Plusieurs portes reliees a cet ordinateur.")
  os.exit(1)
end
-- End of Checking System Requirements ---------------------------------------------

-- Checking to see if AGS properly closed last time --------------------------------
if _G.agsProperlyClosed ~= nil and _G.agsProperlyClosed == false then
  io.stderr:write("AGS a ete mal ferme : redemarrez l'ordinateur.")
  os.exit(1)
end
_G.agsProperlyClosed = false
-- End of Checking to see if AGS properly closed last time -------------------------

-- Declarations --------------------------------------------------------------------
local sg = component.stargate

local GlyphsMW = {"Andromeda","Aquarius","Aries","Auriga","Bootes","Cancer","Canis Minor","Capricornus","Centaurus","Cetus","Corona Australis","Crater","Equuleus","Eridanus","Gemini","Hydra","Leo","Leo Minor","Libra","Lynx","Microscopium","Monoceros","Norma","Orion","Pegasus","Perseus","Pisces","Piscis Austrinus","Sagittarius","Scorpius","Sculptor","Scutum","Serpens Caput","Sextans","Taurus","Triangulum","Virgo"}
local GlyphsPG = {"Aaxel","Abrin","Acjesis","Aldeni","Alura","Amiwill","Arami","Avoniv","Baselai","Bydo","Ca Po","Danami","Dawnre","Ecrumig","Elenami","Gilltin","Hacemill","Hamlinto","Illume","Laylox","Lenchan","Olavii","Once El","Poco Re","Ramnon","Recktic","Robandus","Roehi","Salma","Sandovi","Setas","Sibbron","Tahnan","Zamilloz","Zeo"}

GateType = ""
GateTypeName = ""
ConnectionErrorString = "Erreur de communication avec la porte. Déconnectez puis reconnectez.\nSi le problème persiste, vérifiez que AUNIS 1.9.6 ou plus est installé et remplacez le bloc de base de la porte."
-- Seuil (en %) sous lequel la batterie vide clignote au centre de la porte
LowEnergyPercent = 10
local DatabaseFile = "gateEntries.ff"
local DatabaseFileBackup = "gateEntries.bak"
local configFile = "dialer.cfg"
gateEntries = {}
historyEntries = {}
AddressBuffer = {}
local keyCombo = {}
buttons = {}
ActiveButtons = {}
gateName = ""
addAddressMode = false
local GoodAddress = false
adrEntryType = ""
ComputerDialingInterlocked = false
local ComputerDialingWithDHD = false
editGateEntryMode = false
manualAdrEntryMode = false
isDirectDialing = false
AbortingDialing = false
WasCanceled = false
wasTerminated = false
MainLoop = true
HadNoError = true
ErrorMessage = nil
OutgoingWormhole = false
DialingInterlocked = false
DebugMode = false
RootDrive = nil
DialedAddress = {}
IncomingWormhole = false
GateStatusString, GateStatusBool = nil
local UNGateResetting = false
local DHD_AdrEntryMode = false
local freeMemoryPercent = ""
local infoExtensionMode = nil
local IrisType = nil
local IrisMetaType = nil
local DatabaseWriteTimer = nil
local IrisSettings = {IDC = nil, AutoCloseIris = true, ModemIDCPort = nil}
local IDC = nil
-- AUTO : bouclier actif au repos et sur appel entrant, coupé quand notre vortex est ouvert
IrisSettings.regler = function(ferme)
  pcall(function()
    local etat = sg.getIrisState()
    if (ferme and etat == "OPENED") or (not ferme and etat == "CLOSED") then sg.toggleIris() end
  end)
end
local ModemIDCPort = nil
local IrisDurability = ""
local OutgoingIDC = nil
local ChildThread = {}
local HasModem = false
local AdminList = {}
local User = ""
local AdminOnlySettings = {Quit = true, AddEntry = true, EditEntry = true, History = true, ToggleIris = true, AdminCanForceDialDHD = false}
local MiscSettings = {HideLocalAddr = false, dialWithDHD = false, LudicrousSpeed = false}
local HasRedstone = false
local RS_Settings = {ExhaustVentSide="north", ChevronEngagedSide="top", WormholeOpenSide="bottom", GateIsActiveSide="east"}
local AdminDialed = false
local ForceDialDHD = false
local DialingPaused = false
local WormholeConnected = false
-- End of Declarations -------------------------------------------------------------

-- Pre-Initialization --------------------------------------------------------------
if sg.getGateType() == "MILKYWAY" then
  GateType = "MW"
  GateTypeName = "Milky Way"
  if not pcall(function() sg.getEnergyRequiredToDial({GlyphsMW[1]}) end) then
    io.stderr:write("MW: "..ConnectionErrorString)
    os.exit(1)
  end
elseif sg.getGateType() == "UNIVERSE" then
  GateType = "UN"
  GateTypeName = "Universe"
  if not pcall(function() sg.getEnergyRequiredToDial({"G1"}) end) then
    io.stderr:write("UN: "..ConnectionErrorString)
    os.exit(1)
  end
elseif sg.getGateType() == "PEGASUS" then
  GateType = "PG"
  GateTypeName = "Pegasus"
  if not pcall(function() sg.getEnergyRequiredToDial({GlyphsPG[1]}) end) then
    io.stderr:write("PG: "..ConnectionErrorString)
    os.exit(1)
  end
else
  io.stderr:write("Gate Type Not Recognized")
  os.exit(1)
end

if GateType == "MW" then
  Theme = {frame=0x994900, ring=0xA5A5A5}
elseif GateType == "PG" then
  Theme = {frame=0x66B6FF, ring=0x6692C0}
elseif GateType == "UN" then
  Theme = {frame=0x969696, ring=0x5A5A5A}
end

for k,v in filesystem.mounts() do -- Searches for the filesystem that holds root and assigns it to the RootDrive variable
  if v == "/" then
    RootDrive = k
  end
end

if component.isAvailable("modem") then
  HasModem = true
  modem = component.modem
end

if component.isAvailable("redstone") then
  HasRedstone = true
  redstone = component.redstone
  for i=0,5,1 do
    redstone.setOutput(i, 0)
  end
end
-- End of Pre-Initialization -------------------------------------------------------

-- Config File IO ------------------------------------------------------------------
local function readConfig()
  local file = io.open("dialer.cfg", "r")
  if file == nil then return end
  file:close()
  if not pcall(function() dofile("dialer.cfg") end) then
    io.stderr:write("Failed to load config file!\n")
  end
end

function IrisConfig(options)
  if type(options.IDC) == "number" and options.IDC >= 0 and options.IDC < 1e9 and math.floor(options.IDC) == options.IDC then
    IDC = options.IDC
  elseif options.IDC == nil then
    io.stderr:write("No IDC Provided\n")
  else
    io.stderr:write("IDC in config file is invalid\n")
  end
  
  if type(options.AutoCloseIris) == "boolean" then
    IrisSettings.AutoCloseIris = options.AutoCloseIris
  else
    io.stderr:write("AutoCloseIris in config file is invalid\n")
  end
  
  if type(options.NetworkPort) == "number" and options.NetworkPort > 0 and options.NetworkPort <= 65535 and math.floor(options.NetworkPort) == options.NetworkPort then
    ModemIDCPort = options.NetworkPort
    if HasModem then modem.open(ModemIDCPort) end
  elseif options.NetworkPort == nil then
    io.stderr:write("No IDC Network Port Provided\n")
  else
    io.stderr:write("IDC Network Port in config file is invalid\n")
  end  
  
  IrisConfig = nil
end

function AdminAccess(options)
  if type(options.Quit) == "boolean" then AdminOnlySettings.Quit = options.Quit end
  if type(options.AddEntry) == "boolean" then AdminOnlySettings.AddEntry = options.AddEntry end
  if type(options.EditEntry) == "boolean" then AdminOnlySettings.EditEntry = options.EditEntry end
  if type(options.History) == "boolean" then AdminOnlySettings.History = options.History end
  if type(options.ToggleIris) == "boolean" then AdminOnlySettings.ToggleIris = options.ToggleIris end
  if type(options.AdminCanForceDialDHD) == "boolean" then AdminOnlySettings.AdminCanForceDialDHD = options.AdminCanForceDialDHD end
  AdminAccess = nil
end

function OtherSettings(options)
  if type(options.HideLocalAddr) == "boolean" then MiscSettings.HideLocalAddr = options.HideLocalAddr end
  if type(options.dialWithDHD) == "boolean" then MiscSettings.dialWithDHD = options.dialWithDHD end
  if type(options.LudicrousSpeed) == "boolean" then MiscSettings.LudicrousSpeed = options.LudicrousSpeed end
  OtherSettings = nil
end

function RedstoneSettings(options)
  if type(options.ExhaustVentSide) == "string" then RS_Settings.ExhaustVentSide = options.ExhaustVentSide end
  if type(options.ChevronEngagedSide) == "string" then RS_Settings.ChevronEngagedSide = options.ChevronEngagedSide end
  if type(options.WormholeOpenSide) == "string" then RS_Settings.WormholeOpenSide = options.WormholeOpenSide end
  if type(options.GateIsActiveSide) == "string" then RS_Settings.GateIsActiveSide = options.GateIsActiveSide end
  RedstoneSettings = nil
end

local function tableFormatter(tbl)
  local bufString = serialization.serialize(tbl)
  bufString = bufString:gsub("{","{\n  ")
  bufString = bufString:gsub(",}","}")
  bufString = bufString:gsub(",",",\n  ")
  bufString = bufString:gsub("}","\n}\n\n")
  return bufString
end

local function writeConfig()
  local file = io.open("dialer.cfg", "w")
  file:write("-- Do not edit this file directly unless you know what you are doing.\n\n")
  file:write("IrisConfig{\n  IDC="..tostring(IDC)..",\n  AutoCloseIris="..tostring(IrisSettings.AutoCloseIris)..",\n  NetworkPort="..tostring(ModemIDCPort).."\n}\n\n")
  file:write("AdminAccess"..tableFormatter(AdminOnlySettings))
  file:write("OtherSettings"..tableFormatter(MiscSettings))
  file:write("RedstoneSettings"..tableFormatter(RS_Settings))
  file:close()
end

readConfig()
writeConfig()
-- Config File IO End --------------------------------------------------------------

-- AdminList File IO ---------------------------------------------------------------
local function readAdminList()
  if filesystem.exists(shell.getWorkingDirectory().."/adminList.txt") then
    for line in io.lines("adminList.txt") do
      table.insert(AdminList, line)
    end
  else
    file = io.open("adminList.txt", "w")
    file:close()
  end
end

readAdminList()
-- AdminList File IO End -----------------------------------------------------------

-- Button Object -------------------------------------------------------------------
local Button = {}
Button.__index = Button
function Button.new(xPos, yPos, width, height, label, func, border)
  local self = setmetatable({}, Button)
  if xPos < 1 or xPos > term.window.width then xPos = 1 end
  if yPos < 1 or yPos > term.window.height then yPos = 1 end
  if (width-2) < unicode.len(label) then width = unicode.len(label)+2 end
  if height < 3 then height = 3 end
  if border == nil then
    self.border = true
  else
    self.border = border
  end
  self.xPos = xPos
  self.yPos = yPos
  self.width = width
  self.height = height
  self.label = label
  self.func = func
  self.visible = false
  self.disabled = false
  return self
end

function Button.display(self, x, y)
  table.insert(ActiveButtons, 1, self)
  if (self.width-2) < unicode.len(self.label) then self.width = unicode.len(self.label)+2 end
  if x ~= nil and y ~= nil then
    self.xPos = x
    self.yPos = y
  end
  if self.border then
    gpu.fill(self.xPos+1, self.yPos, self.width-2, 1, "─")
    gpu.fill(self.xPos+1, self.yPos+self.height-1, self.width-2, 1, "─")
    gpu.fill(self.xPos, self.yPos+1, 1, self.height-2, "│")
    gpu.fill(self.xPos+self.width-1, self.yPos+1, 1, self.height-2, "│")
    gpu.set(self.xPos, self.yPos, "┌")
    gpu.set(self.xPos+self.width-1, self.yPos, "┐")
    gpu.set(self.xPos, self.yPos+self.height-1, "└")
    gpu.set(self.xPos+self.width-1, self.yPos+self.height-1, "┘")
  end
  gpu.set(self.xPos+1, self.yPos+1, self.label)
  self.visible = true
end

function Button.hide(self)
  self.visible = false
  for i,v in ipairs(ActiveButtons) do
    if v == self then table.remove(ActiveButtons, i) end
  end
  if self.border then
    gpu.fill(self.xPos, self.yPos, self.width, self.height, " ")
  else
    gpu.fill(self.xPos+1, self.yPos+1, self.width-2, 1, " ")
  end
end

function Button.disable(self, bool)
  if bool == nil then
    self.disabled = false
  else
    self.disabled = bool
  end
  if self.disabled then gpu.setForeground(0x0F0F0F) end
  if self.visible then self:display() end
  gpu.setForeground(0xFFFFFF)
end

function Button.touch(self, x, y)
  local wasTouched = false
  if self.visible and not self.disabled then  
    if self.border then
      if x >= self.xPos and x <= (self.xPos+self.width-1) and y >= self.yPos and y <= (self.yPos+self.height-1) then wasTouched = true end
    else
      if x >= self.xPos+1 and x <= (self.xPos+self.width-2) and y >= self.yPos+1 and y <= (self.yPos+self.height-2) then wasTouched = true end
    end
  end
  if wasTouched then
    gpu.setBackground(0x878787)
    gpu.set(self.xPos+1, self.yPos+1, self.label)
    gpu.setBackground(0x000000)
    if self.visible then gpu.set(self.xPos+1, self.yPos+1, self.label) end
    self.func()
  end
  return wasTouched
end

function Button.forceTouch(self)
  self:touch(self.xPos+1, self.yPos+1)
end
-- End of Button Object ------------------------------------------------------------

-- Check Box Object ----------------------------------------------------------------
local CheckBox = {}
CheckBox.__index = CheckBox
function CheckBox.new(xPos, yPos, tbl, tblKey, func)
  local self = setmetatable({}, CheckBox)
  self.xPos = xPos
  self.yPos = yPos
  self.tbl = tbl
  self.tblKey = tblKey
  self.visible = false
  self.disabled = false
  self.isChecked = self.tbl[self.tblKey]
  self.func = func
  return self
end

function CheckBox.display(self, isChecked, x, y)
  table.insert(ActiveButtons, 1, self)
  if isChecked ~= nil then
    self.isChecked = isChecked
  end  
  if x ~= nil and y ~= nil then
    self.xPos = x
    self.yPos = y
  end
  gpu.set(self.xPos, self.yPos, "[ ]")
  if self.isChecked then
    gpu.setForeground(0x00FF00)
    gpu.set(self.xPos+1, self.yPos, "X")
    gpu.setForeground(0xFFFFFF)
  end
  self.visible = true
end

function CheckBox.hide(self)
  self.visible = false
  for i,v in ipairs(ActiveButtons) do
    if v == self then table.remove(ActiveButtons, i) end
  end
  gpu.fill(self.xPos, self.yPos, 3, 1, " ")
end

function CheckBox.disable(self, bool)
  if bool == nil then
    self.disabled = false
  else
    self.disabled = bool
  end
  if self.disabled then gpu.setForeground(0x0F0F0F) end
  if self.visible then self:display() end
  gpu.setForeground(0xFFFFFF)
end

function CheckBox.touch(self, x, y)
  local wasTouched = false
  if self.visible and not self.disabled and x >= self.xPos and x < (self.xPos+3) and y == self.yPos then
    wasTouched = true
  end
  if wasTouched then
    if self.isChecked then
      self.isChecked = false
    elseif not self.isChecked then
      self.isChecked = true
    end
    self.tbl[self.tblKey] = self.isChecked
    self.func()
    self:display()
  end
  return wasTouched
end
-- End Check Box Object ------------------------------------------------------------

-- Special Functions ---------------------------------------------------------------
local function alert(msg, lvl)
  if lvl == nil or lvl < 0 then lvl = 3 end
  if type(msg) ~= "string" then error("alert() requires a string") end
  if ChildThread.AlertThread ~= nil then ChildThread.AlertThread:kill() end
  if lvl >= 0 then
    ChildThread.AlertThread = thread.create(function()
        gpu.setForeground(0x000000)
        if lvl == 0 or lvl == 1 then
          gpu.setBackground(0x00FF00)
          if lvl == 1 then computer.beep(1000) end
        elseif lvl == 2 then
          computer.beep()
          gpu.setBackground(0xFFFF00)
        elseif lvl == 3 then
          computer.beep(450, 0.5)
          gpu.setForeground(0xFFFFFF)
          gpu.setBackground(0xFF0000)
        end
        gpu.fill(1, 1, term.window.width, 1, " ")
        gpu.fill(1, term.window.height, term.window.width, 1, " ")
        gpu.set ((term.window.width/2)-(unicode.len(msg)/2), 1, msg)
        gpu.setForeground(0xFFFFFF)
        gpu.setBackground(0x000000)
        os.sleep(10)
        gpu.setForeground(0xFFFFFF)
        gpu.setBackground(0x000000)
        gpu.fill(1, 1, term.window.width, 1, " ")
        gpu.fill(1, term.window.height, term.window.width, 1, " ")
    end)
  else
    gpu.fill(1, 1, term.window.width, 1, " ")
    gpu.fill(1, term.window.height, term.window.width, 1, " ")
  end
end

local function checkGlyph(glyph, adrType)
  local isGood = false
  local fixedGlyph = "Unknown"
  local glyphsTbl = {}
  if adrType == "UN" then
    for i=1,36,1 do
      if string.lower(glyph) == "g"..i or string.lower(glyph) == "glyph "..i or string.lower(glyph) == "glyph"..i then
        fixedGlyph = "Glyph "..i
        isGood = true
        break
      end
    end
  else
    if adrType == "MW" then
      glyphsTbl = GlyphsMW
      if glyph == "PointofOrigin" or glyph == "Point of Origin" or glyph == "Origin" then
        fixedGlyph = "Point of Origin"
        isGood = true
        return isGood, fixedGlyph 
      end
    elseif adrType == "PG" then
      glyphsTbl = GlyphsPG
      if glyph == "Subido" then
        fixedGlyph = "Subido"
        isGood = true
        return isGood, fixedGlyph 
      end
    end
    for i,v in ipairs(glyphsTbl) do
      if string.lower(string.gsub(glyph,"%s+","")) == string.lower(string.gsub(v,"%s+","")) then
        fixedGlyph = v
        isGood = true
        break
      end
    end
  end
  return isGood, fixedGlyph  
end

function GateEntry(ge)
  if ge.gateAddress.UN ~= nil and #ge.gateAddress.UN ~= 0 then
    for i,v in ipairs(ge.gateAddress.UN) do
      _,ge.gateAddress.UN[i] = checkGlyph(v, "UN")
    end
  end
  if ge.fave == nil then ge.fave = false end
  table.insert(gateEntries, ge)
end

function HistoryEntry(ge)
  if ge.gateAddress.UN ~= nil and #ge.gateAddress.UN ~= 0 then
    for i,v in ipairs(ge.gateAddress.UN) do
      _,ge.gateAddress.UN[i] = checkGlyph(v, "UN")
    end
  end
  table.insert(historyEntries, ge)
end

local function initialLoadAddressFile()
  local file = io.open(DatabaseFile, "r")
  if file == nil then
    file = io.open(DatabaseFile, "w")
  end
  file:close()
  gateEntries = {}
  historyEntries = {}
  dofile(DatabaseFile)
  if #gateEntries > 0 then
      file, msg = io.open(DatabaseFileBackup, "w")
      for i,v in ipairs(gateEntries) do
        file:write("GateEntry"..serialization.serialize(v).."\n")
      end
      file:write("\n")
      for i,v in ipairs(historyEntries) do
        file:write("HistoryEntry"..serialization.serialize(v).."\n")
      end
      file:close()  
  else
    file = io.open(DatabaseFileBackup, "r")
    if file ~= nil then
      file:close()
      dofile(DatabaseFileBackup)
    end  
  end
end

local function readAddressFile()
  local file = io.open(DatabaseFile, "r")
  if file == nil then
    file = io.open(DatabaseFile, "w")
  end
  file:close()
  gateEntries = {}
  historyEntries = {}
  dofile(DatabaseFile)
end

local function writeToDatabase()
  if Carnet then pcall(Carnet.publier) end
  local status, value = pcall(function() return ChildThread.databaseWrite:status() end)
  if status == true then
    while ChildThread.databaseWrite:status() ~= "dead" do end
  end
  ChildThread.databaseWrite = thread.create(function()
    local file, msg = io.open(DatabaseFile, "w")
    for i,v in ipairs(gateEntries) do
      file:write("GateEntry"..serialization.serialize(v).."\n")
    end
    file:write("\n")
    for i,v in ipairs(historyEntries) do
      file:write("HistoryEntry"..serialization.serialize(v).."\n")
    end
    file:close()
    readAddressFile()
  end)

  -- if DatabaseWriteTimer ~= nil then
    -- event.cancel(DatabaseWriteTimer)
    -- DatabaseWriteTimer = nil
  -- end
  -- DatabaseWriteTimer = event.timer(5, function()
    -- -- alert("Database Saved", 1) -- For Debug
    -- local file, msg = io.open(DatabaseFile, "w")
    -- for i,v in ipairs(gateEntries) do
      -- file:write("GateEntry"..serialization.serialize(v).."\n")
    -- end
    -- file:write("\n")
    -- for i,v in ipairs(historyEntries) do
      -- file:write("HistoryEntry"..serialization.serialize(v).."\n")
    -- end
    -- file:close()
    -- readAddressFile()
    -- DatabaseWriteTimer = nil
  -- end)
  GateEntriesWindow.update() 
end

local function runPlugin()
  if io.open("plugin.lua", "r") == nil then
    return
  end
  
  ChildThread.pluginThread = thread.create(function()
    local status, err = xpcall(function()
      dofile("plugin.lua")
    end, debug.traceback)
    if err ~= nil then
      ErrorMessage = "Error in Plugin \n"..err
    end
    HadNoError = status
  end)
end

local function addressToString(tbl)
  local str = "["
  for i,v in ipairs(tbl) do
    str = str..v
    if #tbl ~= i then str = str.." - " end
  end
  str = str.."]"
  return str
end

local function clearDisplay()
  for k in pairs(buttons) do buttons[k]:hide() end
  gateRingDisplay.isActive = false
  gpu.fill(46, 39, 83, 5, " ")
  gpu.fill(41, 2, 120-(2*glyphListWindow.width), 39, " ")
  gpu.fill(43, 2, 118-(2*glyphListWindow.width), 39, " ") -- sans rogner le bouton Bouclier
end

function entriesDuplicateCheck(adr, entriesTable, adrType, pos)
  local hasDuplicate = false
  local duplicateNames = {}
  local entriesBuffer = {}
  local glyph = ""
  if #entriesTable ~= 0 then
    if pos > 6 then
      hasDuplicate = true
      for i,v in ipairs(entriesTable) do table.insert(duplicateNames, v.name) end
    else
      for i,v in ipairs(entriesTable) do
        if v.gateAddress[adrType] ~= nil and #v.gateAddress[adrType] ~= 0 then
          _,glyph = checkGlyph(adr[pos], adrType)
          if glyph == v.gateAddress[adrType][pos] then
            table.insert(entriesBuffer, v)
          end
        end
      end
      pos = pos + 1
      hasDuplicate, duplicateNames = entriesDuplicateCheck(adr, entriesBuffer, adrType, pos)
    end
  end
  return hasDuplicate, duplicateNames
end

function parseAddressString(adrStr, adrType)
  local adrBuf = {}
  if type(adrStr) == "string" then
    for w in string.gmatch(string.gsub(adrStr, "%s", ""), "%w+") do
      table.insert(adrBuf, w)
    end
    if #adrBuf > 0 then
      for i,v in ipairs(adrBuf) do
        _,adrBuf[i] = checkGlyph(v, adrType)
      end
    end
  end
  return adrBuf
end

local function userInput(x, y, maxLength, touchExits, timeoutEnabled)
  local threadStates = {}
  for _,v in pairs(ChildThread) do
    threadStates[v] = v:status()
    v:suspend()
  end
  local success = true
  local inputString = ""
  local strLength = 0
  if maxLength == nil or maxLength == 0 then maxLength = 32 end
  term.setCursor(x, y)
  term.setCursorBlink(true)
  gpu.setBackground(0x878787)
  gpu.fill(x, y, maxLength, 1, " ")
  gpu.setBackground(0x000000)
  local timeoutTimer = 0
  if timeoutEnabled then
    timeoutTimer = event.timer(10, function()
      alert("Temps de saisie dépassé", 1)
      computer.pushSignal("touch", nil, 0, 0, 0, "FakePlayer")
    end)
  end
  while true do
    -- term.setCursorBlink(true)
    local e, address, arg1, arg2, arg3 = term.pull()
    if (e == "touch" and Ecran.autre(address)) or (e == "key_down" and Ecran.autreClavier(address)) then e = nil end
    if e == "touch" and touchExits then
      success = false
      break
    end
    if e == "key_down" then
      if arg2 ~= 28 and arg2 ~= 14 and arg1 ~= 0 and strLength < maxLength then -- Not Enter, Backspace, or Other
        inputString = inputString..unicode.char(arg1)
      elseif arg2 == 14 then -- Backspace Key
        inputString = unicode.wtrunc(inputString, strLength)
      elseif arg2 == 28 then -- Enter Key
        break
      end
      strLength = unicode.len(inputString)
      gpu.setBackground(0x878787)
      gpu.fill(x, y, maxLength, 1, " ")
      gpu.set(x, y, inputString)
      gpu.setBackground(0x000000)
      term.setCursor(x+strLength, y)
    end
    -- if WasCanceled then
      -- WasCanceled = false
      -- inputString = ""
      -- break
    -- end
  end
  event.cancel(timeoutTimer)
  -- gpu.setBackground(0x000000)
  -- term.setCursorBlink(false)
  -- gpu.fill(x, y, maxLength, 1, " ")
  for k,v in pairs(threadStates) do
    if v == "running" then k:resume() end
  end
  -- alert("Input Closed", 1) -- For Debug
  return inputString, success
end

function updateHistory()
  if #DialedAddress < 6 then return end
  local adrName = "INCONNUE"
  local address = {}
  local timeString = os.date("%H:%M %d/%m", getRealTime())..""
  for i,v in ipairs(DialedAddress) do
    if i < #DialedAddress then
      table.insert(address, v)
    end
  end
  local inDatabase, duplicateNames = entriesDuplicateCheck(address, gateEntries, GateType, 1)
  if inDatabase then
    adrName = duplicateNames[1]
  end
  table.insert(historyEntries, 1, {name=adrName, gateAddress={[GateType]=address}, t=getRealTime(), AdminOnly=AdminDialed})
  while #historyEntries > 50 do
    table.remove(historyEntries)
  end
  GateEntriesWindow.range.botH = 1
  GateEntriesWindow.range.topH = GateEntriesWindow.range.height
  writeToDatabase()
  AdminDialed = false
end

function getRealTime()
  local tmpFile = io.open("/tmp/.time", "w")
  tmpFile:write()
  tmpFile:close()
  return math.floor(filesystem.lastModified("/tmp/.time") / 1000)
end

local function isAuthorized(name, isEnabled)
  local authorized = false
  if type(isEnabled) ~= "boolean" then isEnabled = true end
  if isEnabled then 
    if #AdminList == 0 then
      authorized = true
    else
      for _,v in ipairs(AdminList) do
        if string.lower(v) == string.lower(name) then
          authorized = true
          break
        end
      end
    end
  else
    authorized = true
  end
  if not authorized then alert("ACCÈS REFUSÉ", 2) end
  return authorized
end
-- End of Special Functions --------------------------------------------------------

-- Info Center ---------------------------------------------------------------------
-- Petite batterie facon telephone (5 caracteres) suivie du pourcentage
local function drawBattery(x, y, percent)
  local color = 0x00FF00
  if percent < LowEnergyPercent then color = 0xFF0000 elseif percent <= 50 then color = 0xFFFF00 end
  local level = math.ceil(math.min(percent, 100) / 100 * 7) -- 7 colonnes de points a remplir
  local bits = {{1,2,4,64},{8,16,32,128}}
  local cells = ""
  for cell=0,4 do
    local mask = 0
    for dx=0,1 do
      local col = cell*2 + dx
      for row=0,3 do
        local on
        if col == 9 then on = row == 1 or row == 2       -- borne
        elseif col == 0 or col == 8 then on = true       -- cotes
        else on = row == 0 or row == 3 or col <= level end
        if on then mask = mask + bits[dx+1][row+1] end
      end
    end
    cells = cells..unicode.char(0x2800 + mask)
  end
  gpu.setForeground(color)
  gpu.set(x, y, cells)
  gpu.setForeground(0xFFFFFF)
  gpu.set(x+6, y, percent.."%")
end

local function displaySystemStatus()
  local xPos = 2
  local yPos = 45
  local energyStored = 0
  local energyMax = 0
  local capCount = 0
  local irisState = nil
  if gateRingDisplay and gateRingDisplay.status then gateRingDisplay.status() end
  local status, err = pcall(function()
    energyStored = sg.getEnergyStored()
    energyMax = sg.getMaxEnergyStored()
    capCount = sg.getCapacitorsInstalled()  
  end)
  if status == false then
    ErrorMessage = "Stargate Has Been Disconnected"
    HadNoError = false
  end
  pcall(function() 
    irisState = sg.getIrisState()
  end)
  if gateRingDisplay and gateRingDisplay.battery then
    gateRingDisplay.battery(energyMax > 0 and energyStored/energyMax*100 < LowEnergyPercent)
  end
  -- local freeMemory = computer.freeMemory()
  -- local totalComputerMemory = computer.totalMemory()
  gpu.set(17, term.window.height-6, "╡")
  gpu.set(29, term.window.height-6, "╞")
  gpu.setForeground(0x000000)
  if GateStatusString == "open" then
    gpu.setBackground(0xFFFF00)
    gpu.set(18, term.window.height-6, "  OUVERTE  ")
  else
    gpu.setBackground(0x00FF00)
    gpu.set(18, term.window.height-6, "  FERMÉE   ")
  end
  gpu.setForeground(0xFFFFFF)
  gpu.setBackground(0x000000)
  gpu.set(30, term.window.height-6, "═════════════")
  if IrisType ~= nil and IrisType ~= "NULL" then
    if IrisType == "SHIELD" then
      gpu.set(30, term.window.height-6, "╡░░░░░░░░░░╞")
      if irisState == "OPENED" then
        if GateStatusString == "open" and GateStatusBool == false then
          gpu.setForeground(0x000000)
          gpu.setBackground(0xFFFF00)
        end
        gpu.set(31, term.window.height-6, "BOUCL. OFF")
      elseif irisState == "CLOSED" then
        gpu.set(31, term.window.height-6, "BOUCL. ON ")
      end
    else
      gpu.set(30, term.window.height-6, "╡░░░░░░░░░░░╞")
      if irisState == "OPENED" then
        if GateStatusString == "open" and GateStatusBool == false then
          gpu.setForeground(0x000000)
          gpu.setBackground(0xFFFF00)
        end
        gpu.set(31, term.window.height-6, "IRIS OUVERT")
      elseif irisState == "CLOSED" then
        gpu.set(31, term.window.height-6, "IRIS FERMÉ ")
      end
    end
    gpu.setForeground(0xFFFFFF)
    gpu.setBackground(0x000000)
  end
  gpu.fill(xPos, yPos, 44, 4, " ")
  local percent = 0
  if energyMax > 0 then percent = math.floor((energyStored/energyMax)*100) end
  local energyText = "Énergie : "..energyStored.."/"..energyMax.." RF"
  if unicode.len(energyText) > 31 then energyText = energyStored.."/"..energyMax.." RF" end
  gpu.set(xPos+1, yPos, energyText)
  drawBattery(xPos+2+unicode.len(energyText), yPos, percent)
  gpu.set(xPos+1, yPos+1, "Condensateurs installés : "..capCount.."/3")
  -- gpu.set(xPos+1, yPos+3, "Computer Memory Remaining: "..math.floor((freeMemory/totalComputerMemory)*100).."%")
  gpu.set(xPos+1, yPos+3, "Mémoire libre : "..freeMemoryPercent)
  if IrisType ~= nil and IrisType ~= "NULL" then
    gpu.set(xPos+1, yPos+2, "Résistance de l'iris : "..IrisDurability)
  end
end

local infoExtensionSwitch = function() end

local function displayLocalAddress()
  gpu.set(48, 45, "Voie lactée")
  gpu.set(48, 46, "Universe")
  gpu.set(48, 47, "Pégase")
  if MiscSettings.HideLocalAddr then
    gpu.setForeground(0xFF0000)
    gpu.set(60, 45, "MASQUÉ")
    gpu.set(60, 46, "MASQUÉ")
    gpu.set(60, 47, "MASQUÉ")
    gpu.setForeground(0xFFFFFF)
  else
    gpu.set(60, 45, addressToString(localMWAddress))
    gpu.set(60, 46, addressToString(localUNAddress))
    gpu.set(60, 47, addressToString(localPGAddress))
  end
end

local ConfigPage = {}
ConfigPage.timer = 0
ConfigPage.autoIrisCheckBox = CheckBox.new(64, 46, IrisSettings, "AutoCloseIris", writeConfig)

ConfigPage.changeIDCButton = Button.new(65, 46, 0, 0, "         ", function()
  ConfigPage.changeIDCButton:hide()
  event.cancel(ConfigPage.timer) -- la page reste ouverte pendant la saisie
  local newIDC, successful = userInput(66, 47, 9, true) -- sans limite de temps
  if successful then
    if newIDC == "" then
      alert("Code effacé", 2)
      IDC = nil
      writeConfig()
    else
      newIDC = tonumber(newIDC)
      if type(newIDC) == "number" and newIDC >= 0 and newIDC < 1e9 and math.floor(newIDC) == newIDC then
        alert("Code modifié", 1)
        IDC = newIDC
        writeConfig()
      else
        alert("Code non valide", 2)
      end
    end
  end
  if infoExtensionMode == "CONFIG" then ConfigPage.show() end
end, false)

ConfigPage.changePortButton = Button.new(65, 47, 0, 0, "     ", function()
  ConfigPage.changePortButton:hide()
  local newPort, successful = userInput(66, 48, 5, true) -- sans limite de temps
  if successful then
    if newPort == "" then
      alert("Port réseau fermé", 2)
      if ModemIDCPort ~= nil then modem.close(ModemIDCPort) end
      ModemIDCPort = nil
      writeConfig()
    else
      newPort = tonumber(newPort)
      if type(newPort) == "number" and newPort > 0 and newPort <= 65535 and math.floor(newPort) == newPort then
        alert("Port réseau modifié", 1)
        if ModemIDCPort ~= nil then modem.close(ModemIDCPort) end
        ModemIDCPort = newPort
        modem.open(ModemIDCPort)
        writeConfig()
      else
        alert("Numéro de port non valide", 2)
      end
    end
  end
  if infoExtensionMode == "CONFIG" then ConfigPage.show() end
end, false)

ConfigPage.adminOffset = 75
ConfigPage.adminQuitCheckBox = CheckBox.new(ConfigPage.adminOffset+15, 46, AdminOnlySettings, "Quit", writeConfig)
ConfigPage.adminAddEntryCheckBox = CheckBox.new(ConfigPage.adminOffset+21, 47, AdminOnlySettings, "AddEntry", writeConfig)
ConfigPage.adminEditEntryCheckBox = CheckBox.new(ConfigPage.adminOffset+18, 48, AdminOnlySettings, "EditEntry", writeConfig)
ConfigPage.adminHistoryCheckBox = CheckBox.new(ConfigPage.adminOffset+43, 46, AdminOnlySettings, "History", writeConfig)
ConfigPage.adminToggleIrisCheckBox = CheckBox.new(ConfigPage.adminOffset+39, 47, AdminOnlySettings, "ToggleIris", writeConfig)

ConfigPage.otherOffset = 121
ConfigPage.hideLocalAddrCheckBox = CheckBox.new(ConfigPage.otherOffset+23, 46, MiscSettings, "HideLocalAddr", writeConfig)
ConfigPage.dialWithDHDCheckBox = CheckBox.new(ConfigPage.otherOffset+18, 47, MiscSettings, "dialWithDHD", writeConfig)

function ConfigPage.show()
  -- REGLAGES-OUVERTS : la page des reglages ne se ferme plus toute seule
  ConfigPage.autoIrisCheckBox:display()
  gpu.set(47, 45, "╭Iris / Bouclier────────────")
  gpu.fill(47, 46, 1, 3, "│")
  gpu.set(48, 46, "Fermeture auto. [ ]")
  ConfigPage.changeIDCButton:display()
  if IrisSettings.AutoCloseIris == true then
    gpu.setForeground(0x00FF00)
    gpu.set(65, 46, "X")
    gpu.setForeground(0xFFFFFF)
  end
  gpu.set(48, 47, "Code d'accès :")
  gpu.setBackground(0x878787)
  gpu.set(66, 47, "         ")
  if IDC ~= nil then gpu.set(66, 47, tostring(IDC)) end
  gpu.setBackground(0x000000)
  gpu.set(48,48, "Port réseau :")
  if HasModem then
    ConfigPage.changePortButton:display()
    gpu.setBackground(0x878787)
    gpu.set(66, 48, "     ")
    if ModemIDCPort ~= nil then gpu.set(66, 48, tostring(ModemIDCPort)) end
    gpu.setBackground(0x000000)
  else
    gpu.set(66, 48, "Absente")
  end
  gpu.fill(ConfigPage.adminOffset, 46, 1, 3, "│")
  gpu.set(ConfigPage.adminOffset, 45, "┬Réservé aux administrateurs─────────────────────────╮")
  if #AdminList > 0 then
    gpu.set(ConfigPage.adminOffset+1, 46, "Quitter :     [ ]")
    ConfigPage.adminQuitCheckBox:display()
    gpu.set(ConfigPage.adminOffset+1, 47, "Ajouter une adresse:[ ]")
    ConfigPage.adminAddEntryCheckBox:display()
    gpu.set(ConfigPage.adminOffset+1, 48, "Modifier adresse:[ ]")
    ConfigPage.adminEditEntryCheckBox:display()
    gpu.set(ConfigPage.adminOffset+26, 46, "Voir historique: [ ]")
    ConfigPage.adminHistoryCheckBox:display()
    gpu.set(ConfigPage.adminOffset+26, 47, "Iris/boucl.: [ ]")
    ConfigPage.adminToggleIrisCheckBox:display()
  else
    gpu.setForeground(0xFFFF00)
    gpu.set(ConfigPage.adminOffset+5, 47, "La liste des administrateurs est vide")
    gpu.setForeground(0xFFFFFF)
  end
  gpu.fill(ConfigPage.otherOffset, 46, 1, 3, "│")
  gpu.set(ConfigPage.otherOffset, 45, "┬Autres réglages──────────────────────╮")
  gpu.set(ConfigPage.otherOffset+1, 46, "Masquer les adresses: [ ]")
  ConfigPage.hideLocalAddrCheckBox:display()
  if component.isAvailable("dhd") then
    gpu.set(ConfigPage.otherOffset+1, 47, "Composer au DHD: [ ]")
    ConfigPage.dialWithDHDCheckBox:display()
  end
  gpu.fill(ConfigPage.otherOffset+38, 46, 1, 3, "│")
end

function ConfigPage.hide()
  event.cancel(ConfigPage.timer)
  ConfigPage.autoIrisCheckBox:hide()
  ConfigPage.changeIDCButton:hide()
  ConfigPage.changePortButton:hide()
  
  ConfigPage.adminQuitCheckBox:hide()
  ConfigPage.adminAddEntryCheckBox:hide()
  ConfigPage.adminEditEntryCheckBox:hide()
  ConfigPage.adminHistoryCheckBox:hide()
  ConfigPage.adminToggleIrisCheckBox:hide()
  
  ConfigPage.hideLocalAddrCheckBox:hide()
  ConfigPage.dialWithDHDCheckBox:hide()
end

function infoExtensionSwitch(mode)
  if DebugMode then
    gpu.set(47, 44, "╡Adresses de cette porte╞═══╡Réglages╞═╡Debug╞")
  else
    gpu.set(47, 44, "╡Adresses de cette porte╞═══╡Réglages╞════════")
  end
  gpu.fill(47, 45, 113, 4, " ")
  ChildThread.debugWindowThread:suspend()
  if infoExtensionMode == "CONFIG" then ConfigPage.hide() end
  if mode == "ADDRESS" then
    gpu.setBackground(0x878787)
    gpu.set(48, 44, "Adresses de cette porte")
    gpu.setBackground(0x000000)
    displayLocalAddress()
    infoExtensionMode = "ADDRESS"
  elseif mode == "CONFIG" then
    gpu.setBackground(0x878787)
    gpu.set(76, 44, "Réglages")
    gpu.setBackground(0x000000)
    infoExtensionMode = "CONFIG"
    ConfigPage.show()
  elseif mode == "DEBUG" then
    gpu.setBackground(0x878787)
    gpu.set(87, 44, "Debug")
    gpu.setBackground(0x000000)
    infoExtensionMode = "DEBUG"
    ChildThread.debugWindowThread:resume()
  end
end

local addressButton = Button.new(47, 43, 0, 0, "Adresses de cette porte", function() infoExtensionSwitch("ADDRESS") end, false)
local configButton = Button.new(75, 43, 0, 0, "Réglages", function() 
  if isAuthorized(User) then
    infoExtensionSwitch("CONFIG")
  end
end, false)
local debugButton = Button.new(86, 43, 0, 0, "Debug", function() infoExtensionSwitch("DEBUG") end, false)

local function toggleDebugMode()
    if not DebugMode then
      alert("MODE DIAGNOSTIC ACTIVÉ", 1)
      DebugMode = true
      debugButton:display()
      infoExtensionSwitch("DEBUG")
      ChildThread.debugWindowThread:resume()
    elseif DebugMode then
      debugButton:hide()
      gpu.set(86, 44, "═══════")
      alert("MODE DIAGNOSTIC DÉSACTIVÉ", 1)
      DebugMode = false
      ChildThread.debugWindowThread:suspend()
      if infoExtensionMode == "DEBUG" then infoExtensionSwitch("ADDRESS") end
      gpu.fill(150, 43, 10, 1, " ")
    end 
end

local function displayInfoCenter()
  gpu.setBackground(0x000000)
  gpu.fill(1, term.window.height-6, term.window.width, 1, "═")
  gpu.fill(1, term.window.height-5, 1, 4, "║")
  gpu.fill(46, term.window.height-5, 1, 4, "║")
  gpu.fill(term.window.width, term.window.height-5, 1, 4, "║")
  gpu.fill(1, term.window.height-1, term.window.width, 1, "═")
  gpu.set(1, term.window.height-6, "╔╡Système╞")
  gpu.set(46, term.window.height-6, "╦")
  gpu.set(47, term.window.height-6, "╡Adresses de cette porte╞")
  gpu.set(term.window.width, term.window.height-6, "╗")
  gpu.set(1, term.window.height-1, "╚")
  gpu.set(46, term.window.height-1, "╩")
  gpu.set(term.window.width, term.window.height-1, "╝")
  addressButton:display()
  configButton:display()
  infoExtensionSwitch("ADDRESS")
end

ChildThread.statusThread = thread.create(function()
  local status, err = xpcall(function()
    while HadNoError do
      _G.misterartCompose = ComputerDialingInterlocked or nil
      -- pendant une composition, on interroge la porte le moins possible : chaque question
      -- bloque l'ordinateur et retarde la réponse « chevron enclenché »
      if ComputerDialingInterlocked and GateType == "UN" then
        gateRingDisplay.animate()
        os.sleep(0.05)
      elseif ComputerDialingInterlocked then
        gateRingDisplay.status()
        os.sleep(0.8)
      elseif GateType == "UN" and (DialingInterlocked or GateStatusString == "dialing") then
        displaySystemStatus()
        os.sleep(0.05)
      else
        -- au repos : la porte est interrogée calmement, sinon les clics attendent plusieurs secondes
        if computer.uptime() - (dernierEtat or 0) >= 1.5 then
          dernierEtat = computer.uptime()
          displaySystemStatus()
        else
          gateRingDisplay.status()
        end
        os.sleep(0.4)
      end
    end
  end, debug.traceback)
  if err ~= nil then ErrorMessage = err end
  HadNoError = status
end)

ChildThread.debugWindowThread = thread.create(function() -- For Debug
  local status, err = xpcall(function()
    while HadNoError do
      local used = RootDrive.spaceUsed()
      local total = RootDrive.spaceTotal()
      local dialedAddress = nil
      pcall(function() dialedAddress = sg.dialedAddress end)
      if DebugMode then
        gpu.fill(48, 45, 110, 4, " ")
        -- gpu.set(48, 45, "DHD_AdrEntryMode: "..tostring(DHD_AdrEntryMode))
        gpu.set(48, 45, "ComputerDialingWithDHD: "..tostring(ComputerDialingWithDHD))
        gpu.set(48, 46, "DialingInterlocked: "..tostring(DialingInterlocked))
        gpu.set(48, 47, "ComputerDialingInterlocked: "..tostring(ComputerDialingInterlocked))
        -- gpu.set(48, 47, "adrEntryType: "..tostring(adrEntryType))
        gpu.set(84, 46, "dialerAdrEntryMode: "..tostring(dialerAdrEntryMode))
        gpu.set(84, 45, "glyphListWindow.locked: "..tostring(glyphListWindow.locked))
        gpu.set(48, 48, tostring(dialedAddress))
        gpu.set(84, 47, "Gate Status: "..tostring(GateStatusString).." | "..tostring(GateStatusBool))
        -- gpu.set(84, 47, "WasCanceled: "..tostring(WasCanceled))
        -- gpu.set(120, 45, "Drive Usage: "..used.."/"..total.." "..math.floor((used/total)*100).."%")
        -- gpu.set(120, 45, "Index: "..tostring(GateEntriesWindow.selectedIndex))
        -- gpu.set(120, 45, "UNGateResetting: "..tostring(UNGateResetting))
        gpu.set(120, 45, "manualAdrEntryMode: "..tostring(manualAdrEntryMode))
        gpu.set(120, 46, "editGateEntryMode: "..tostring(editGateEntryMode))
        gpu.set(120, 47, "OutgoingWormhole: "..tostring(OutgoingWormhole))
        -- gpu.set(120, 47, "addAddressMode: "..tostring(addAddressMode))
        -- gpu.set(120, 47, "DatabaseWriteTimer ID: "..tostring(DatabaseWriteTimer))
        -- gpu.set(120, 46, "IrisState: "..tostring(sg.getIrisState()))
        -- gpu.set(120, 47, "IrisType: "..tostring(IrisType))
        -- gpu.set(120, 46, "AdminOnlyQuit: "..tostring(AdminOnlySettings["Quit"]))
        -- gpu.set(120, 47, "MainLoop: "..tostring(MainLoop))
      end
      os.sleep(0.1)
    end
  end, debug.traceback)
  if err ~= nil then ErrorMessage = err end
  HadNoError = status
end)
-- End of Info Center --------------------------------------------------------------


-- Gate Entries Window -------------------------------------------------------------
GateEntriesWindow = {}
function GateEntriesWindow.set()
  local self = GateEntriesWindow
  self.xPos = 2
  self.yPos = 3
  self.width = 37
  self.height = 37
  gpu.fill(1, 2, 40, 39, " ")
  self.entries = {}
  self.range = {}
  self.range.bot = 1
  self.range.height = 37
  self.range.top = self.range.height
  self.range.botH = 1
  self.range.topH = self.range.height
  self.scrollingTimer = nil
  self.locked = false
  if GateType == "MW" then self.localAddress = localMWAddress
  elseif GateType == "UN" then self.localAddress = localUNAddress
  elseif GateType == "PG" then self.localAddress = localPGAddress
  end
  self.mode = "database"
  gpu.set(1, 2,  "╔╡Adresses╞═══════════════╡Historique╞╗")
  gpu.set(1, 40, "╚═════════════════════════════════════╝")
  gpu.fill(1, 3, 1, 37, "║")
  gpu.fill(39, 3, 1, 37, "║")
  self.scrollUpButton = Button.new(3, 39, 0, 0, "↑Haut↑", function()
    GateEntriesWindow.increment(-1)
  end, false)
  self.scrollDnButton = Button.new(30, 39, 0, 0, "↓ Bas↓", function()
    GateEntriesWindow.increment(1)
  end, false)
  self.clearHistoryButton = Button.new(13, 39, 0, 0, "Tout effacer", function()
    historyEntries = {}
    writeToDatabase()
    -- GateEntriesWindow.clearHistoryButton:hide()
  end, false)
  self.update()
end

function GateEntriesWindow.increment(inc)
  local self = GateEntriesWindow
  if self.scrollingTimer == nil then
    self.scrollingTimer = event.timer(0.05, function() self.scrollingTimer = nil end)
    if self.mode == "database" then
      if (self.range.top + inc) > #gateEntries or (self.range.bot + inc) < 1 then
        return
      else
        self.range.bot = self.range.bot + inc
        self.range.top = self.range.top + inc
        self.display()
      end
    elseif self.mode == "history" then
      if (self.range.topH + inc) > #historyEntries or (self.range.botH + inc) < 1 then
        return
      else
        self.range.botH = self.range.botH + inc
        self.range.topH = self.range.topH + inc
        self.display()
      end
    end
  end
end

function GateEntriesWindow.update()
  local self = GateEntriesWindow
  local strBuf = ""
  local dialable = true
  self.entryStrings = {}
  self.canDial = {}
  gpu.setBackground(0x878787)
  if self.mode == "database" then
    gpu.set(3, 2,  "Adresses")
    gpu.setBackground(0x000000)
    gpu.set(28, 2,  "Historique")
    self.loadedEntries = gateEntries
    self.clearHistoryButton:hide()
    gpu.set(13, 40, "══════════════")
  elseif self.mode == "history" then
    gpu.set(28, 2,  "Historique")
    gpu.setBackground(0x000000)
    gpu.set(3, 2,  "Adresses")
    self.loadedEntries = historyEntries
    if #historyEntries > 0 then
      self.clearHistoryButton:display()
      gpu.set(13, 40, "╡░░░░░░░░░░░░╞")
      self.clearHistoryButton:display()
    else
      self.clearHistoryButton:hide()
      gpu.set(13, 40, "══════════════")
    end
  end
  for i,v in ipairs(self.loadedEntries) do
    strBuf = v.name
    if self.mode == "database" then
      if entriesDuplicateCheck(self.localAddress, {v}, GateType, 1) then
        -- strBuf = strBuf.." [This Stargate]"
        strBuf = "[Cette porte] "..strBuf
        dialable = false
      elseif v.gateAddress[GateType] ~= nil and #v.gateAddress[GateType] ~= 0 then
        -- strBuf = strBuf.." ("..(#v.gateAddress[GateType]+1).." Glyphs)"
        dialable = true
      else
        strBuf = strBuf.." [Vide "..GateType.."]"
        dialable = false
      end
    end
    if self.mode == "database" then
      while unicode.len(strBuf) < self.width-8 do
        strBuf = strBuf.." "
      end
    end
    if unicode.len(strBuf) > self.width-6 then strBuf = unicode.wtrunc(strBuf, self.width-7) end -- Truncate String to not go past border
    if self.mode == "history" and v.t ~= nil then
      if v.gateAddress[GateType] ~= nil and #v.gateAddress[GateType] > 0 then
        dialable = true
      else
        dialable = false
      end
      while unicode.len(strBuf) < 23 do
        strBuf = strBuf.." "
      end
      strBuf = strBuf.." "..os.date("%d/%m %H:%M", v.t)
    end
    table.insert(self.entryStrings, strBuf)
    table.insert(self.canDial, dialable)
  end
  if #self.entryStrings > self.range.height then
    gpu.set(3, 40, "╡░░░░░░╞")
    gpu.set(30, 40, "╡░░░░░░╞")
    self.scrollUpButton:display()
    self.scrollDnButton:display()
  else
    self.scrollUpButton:hide()
    self.scrollDnButton:hide()
    gpu.set(3, 40, "════════")
    gpu.set(30, 40, "════════")
  end
  self.display()
end

function GateEntriesWindow.display()
  local self = GateEntriesWindow
  if #gateEntries == 0 then alert("ATTENTION : AUCUNE ADRESSE ENREGISTRÉE", 2) end
  gpu.fill(2, 3, 37, 37, " ")
  self.currentIndices = {}
  local displayCount = 0
  local top
  local bot
  if self.mode == "database" then
    top = self.range.top
    bot = self.range.bot
  elseif self.mode == "history" then
    top = self.range.topH
    bot = self.range.botH
  end
  for i,v in ipairs(self.entryStrings) do
    if i >= bot and i <= top then
      displayCount = displayCount + 1
      self.currentIndices[displayCount] = i
      -- gpu.set(3, 2+displayCount, tostring(i)) -- Display Number
      if i == self.selectedIndex then 
        gpu.setBackground(0x878787)
      end
      -- gpu.set(7, 2+displayCount, v) -- Old Position
      if self.canDial[i] == false then
        gpu.setForeground(0xB4B4B4)
      end
      gpu.set(3, 2+displayCount, v)
      gpu.setBackground(0x000000)
      if self.mode == "database" then
        if gateEntries[i].fave ~= nil and gateEntries[i].fave == true then
          gpu.setForeground(0xFFFF00)
        else
          gpu.setForeground(0xB4B4B4)
        end
        gpu.set(37, 2+displayCount, "*")
        if i == 1 or gateEntries[i].fave ~= gateEntries[i-1].fave then
          gpu.setForeground(0x0F0F0F)
        else
          gpu.setForeground(0xFFFFFF)
        end
        gpu.set(33, 2+displayCount, "⇧ ") -- Move Up Arrow
        if i == #self.entryStrings or gateEntries[i].fave ~= gateEntries[i+1].fave then
          gpu.setForeground(0x0F0F0F)
        else
          gpu.setForeground(0xFFFFFF)
        end
        gpu.set(35, 2+displayCount, "⇩ ") -- Move Down Arrow
      end
      gpu.setForeground(0xFFFFFF)
    end
  end
  if bot <= 1 then
    self.scrollUpButton:disable(true)
  else
    self.scrollUpButton:disable(false)
  end
  if top >= #self.entryStrings then
    self.scrollDnButton:disable(true)
  else
    self.scrollDnButton:disable(false)
  end

  -- gpu.fill(1, 42, 23, 1, "░") -- For Debug
  -- gpu.set(1, 42, tostring(gateEntries[self.selectedIndex])) -- For Debug
end

function GateEntriesWindow.addressInfo()
  local self = GateEntriesWindow
  if gateRingDisplay.isActive == false then return end
  gpu.fill(42,5,35,2," ")
  if self.selectedIndex ~= nil and self.selectedIndex > 1 then
    local gateEntry = nil
    if self.mode == "database" then
      gateEntry = gateEntries[self.selectedIndex]
    elseif self.mode == "history" then
      gateEntry = historyEntries[self.selectedIndex]
    end
    local gateAddress = gateEntry.gateAddress[GateType]
    if gateAddress ~= nil and #gateAddress > 0 then
      local requirement = sg.getEnergyRequiredToDial(table.unpack(gateAddress))
      if type(requirement) == "table" then
        local storedEnergy = sg.getEnergyStored()
        local operatingTicks = (storedEnergy - requirement.open) / requirement.keepAlive
        local operatingSeconds = math.floor(operatingTicks / 20)
        gpu.set(42, 5, "Ouverture :       ")
        if requirement.canOpen == false then
          gpu.setForeground(0xFF0000) -- Red
        elseif operatingSeconds < 10 then
          gpu.setForeground(0xFFFF00) -- Yellow
        else
          gpu.setForeground(0x00FF00) -- Green
        end
        gpu.set(60, 5, requirement.open.." RF")
        gpu.setForeground(0xFFFFFF) -- White
        gpu.set(42, 6, "Maintien :        ")
        if operatingSeconds < 2 then
          gpu.setForeground(0xFF0000) -- Red
        elseif operatingSeconds < 5 then
          gpu.setForeground(0xFF6D00) -- Orange
        elseif operatingSeconds < 10 then
          gpu.setForeground(0xFFFF00) -- Yellow
        else
          gpu.setForeground(0x00FF00) -- Green
        end
        gpu.set(60, 6 , requirement.keepAlive.." RF/t")
        gpu.setForeground(0xFFFFFF) -- White
      else
        gpu.setForeground(0xFF0000) -- Red
        gpu.set(42, 5, "Aucune porte à cette adresse")
        gpu.setForeground(0xFFFFFF) -- White
      end
    end
  end
end

function GateEntriesWindow.touch(x, y)
  local self = GateEntriesWindow
  if x >= self.xPos and x <= 38 and y >= self.yPos and y <= 40 then
    if not ComputerDialingInterlocked and not addAddressMode and not editGateEntryMode then
      self.selectedIndex = self.currentIndices[y - 2]
      if self.selectedIndex == nil then self.selectedIndex = 0 end
      if (x == 33 or x== 35 or x == 37) and self.mode == "database" then
        self.changePosition(x, y)
      end
      self.addressInfo()
      self.display()
      updateButtons()
      if self.selectedIndex ~= 0 then
        local gateEntry = nil
        if self.mode == "database" then
          gateEntry = gateEntries[self.selectedIndex]
        else
          gateEntry = historyEntries[self.selectedIndex]
        end
        if gateEntry == nil then return end
        if not gateEntry.AdminOnly or #AdminList == 0 then
          glyphListWindow.insertAddress(gateEntry.gateAddress[GateType])
        else
          glyphListWindow.selectedGlyphs = {}
          glyphListWindow.display()
        end
      end
    end
  elseif ((x >= 3 and x <= 10) or (x >= 28 and x <= 37)) and y == 2 then
    if x >= 3 and x <= 10 then
      self.mode = "database"
    elseif x >= 28 and x <= 37 and isAuthorized(User, AdminOnlySettings.History) then
      self.mode = "history"
    end
    self.selectedIndex = 0
    self.addressInfo()
    updateButtons()
    self.update()
  end
end

function GateEntriesWindow.changePosition(x, y)
  local self = GateEntriesWindow
  local wasInserted = false
  -- clic sur une ligne vide : rien a deplacer (provoquait une erreur et figeait l'ecran)
  local current = gateEntries[self.selectedIndex]
  if current == nil then return end
  if x == 33 and gateEntries[self.selectedIndex-1] == nil then return end
  if x == 35 and gateEntries[self.selectedIndex+1] == nil then return end
  if x == 33 then
    if self.selectedIndex == 1 or gateEntries[self.selectedIndex].fave ~= gateEntries[self.selectedIndex-1].fave then
      return
    else
      -- alert("Going Up", 1) -- For Debug
      local entryBuf = table.remove(gateEntries, self.selectedIndex)
      table.insert(gateEntries, self.selectedIndex-1, entryBuf)
      self.selectedIndex = self.selectedIndex-1
      wasInserted = true
    end
  elseif x == 35 then
    if self.selectedIndex == #self.entryStrings or gateEntries[self.selectedIndex].fave ~= gateEntries[self.selectedIndex+1].fave then
      return
    else
      -- alert("Going Down", 1) -- For Debug
      gpu.set(x, y, "⇩") -- Move Down Arrow
      local entryBuf = table.remove(gateEntries, self.selectedIndex)
      table.insert(gateEntries, self.selectedIndex+1, entryBuf)
      self.selectedIndex = self.selectedIndex+1
      wasInserted = true
    end  
  elseif x == 37 then
    local entryBuf = table.remove(gateEntries, self.selectedIndex)
    if entryBuf.fave == nil or entryBuf.fave == false then
      entryBuf.fave = true
    else
      entryBuf.fave = false
    end
    for i,v in ipairs(gateEntries) do
      if v.fave == nil or v.fave == false then
        table.insert(gateEntries, i, entryBuf)
        self.selectedIndex = i
        wasInserted = true
        break
      end
    end
    if not wasInserted then
      table.insert(gateEntries, entryBuf)
      self.selectedIndex = #gateEntries
      wasInserted = true
    end
  end
  if wasInserted then
    self.update()
    writeToDatabase()
  end
end
-- End of Gate Entries Window ------------------------------------------------------

-- Glyph List Window ---------------------------------------------------------------
glyphListWindow = {xPos=term.window.width, yPos=2, width=0, height=0, locked=false}
function glyphListWindow.initialize(glyphType)
  local self = glyphListWindow
  self.glyphType = glyphType
  self.glyphs = nil
  self.selectedGlyphs = {}
  if glyphType == "MW" then
    self.glyphs = GlyphsMW
  elseif glyphType == "UN" then
    self.glyphs = {}
    for i=1,36,1 do
      if i ~= 17 then table.insert(self.glyphs, "Glyph "..i) end
    end
  elseif glyphType == "PG" then
    self.glyphs = GlyphsPG
  end
  gpu.fill(self.xPos-self.width, self.yPos, 2*self.width, term.window.height-8, " ")
  self.width = 1
  self.xPos = term.window.width
  for i,v in ipairs(self.glyphs) do
    if unicode.len(v)+2 > self.width then self.width = unicode.len(v)+2 end
  end
  if self.width < 12 then self.width = 12 end
  if self.xPos+self.width-1 > term.window.width then self.xPos = term.window.width-self.width+1 end
  self.glyphsHeight = #self.glyphs
  self.height = 4+self.glyphsHeight
  buttons.glyphResetButton.xPos = self.xPos-self.width
  gpu.set(self.xPos, self.yPos+1, "╓")
  gpu.fill(self.xPos+1, self.yPos+1, self.width-2, 1, "─")
  gpu.set(self.xPos+self.width-1, self.yPos+1, "╖")
  gpu.set(self.xPos, self.yPos+2, "╠")
  gpu.fill(self.xPos+1, self.yPos+2, self.width-2, 1, "═")
  gpu.set(self.xPos+self.width-1, self.yPos+2, "╣")
  gpu.fill(self.xPos, self.yPos+3, 1, self.glyphsHeight, "║")
  gpu.fill(self.xPos+self.width-1, self.yPos+3, 1, self.glyphsHeight, "║")
  gpu.set(self.xPos, self.yPos+3+self.glyphsHeight, "╚")
  gpu.fill(self.xPos+1, self.yPos+3+self.glyphsHeight, self.width-2, 1, "═")
  gpu.set(self.xPos+self.width-1, self.yPos+3+self.glyphsHeight, "╝")
  gpu.set(self.xPos, self.yPos+3, "║")
  self.display()
end

-- Reduit le dessin d'un symbole a 12 x 3 caracteres (24 x 12 points)
local smallCache = {}
function smallGlyph(name, rotate, cw, ch, source)
  cw, ch = cw or 12, ch or 3
  local W, H = cw*2, ch*4
  local art = source or (GlyphImages and GlyphImages[name])
  if not art then return nil end
  local id = art..cw.."x"..ch
  if smallCache[id] then return smallCache[id] end
  local bits = {{1,2,4,64},{8,16,32,128}}
  local points = {}
  local row = 0
  for line in art:gmatch("[^\r\n]+") do
    local col = 0
    for char in line:gmatch("[^\128-\191][\128-\191]*") do -- sans la bibliotheque utf8
      local b1, b2, b3 = string.byte(char, 1, 3)
      local v = 0
      if b1 == 226 and b3 then v = (b2-128)*64 + (b3-128) - 2048 end
      if v > 0 and v < 256 then
        for dx=0,1 do
          for dy=0,3 do
            if math.floor(v / bits[dx+1][dy+1]) % 2 == 1 then
              table.insert(points, {col*2+dx, row*4+dy})
            end
          end
        end
      end
      col = col + 1
    end
    row = row + 1
  end
  if #points == 0 then return nil end
  if rotate then -- symboles Universe couches : le haut passe a gauche
    for _,p in ipairs(points) do p[1], p[2] = p[2], -p[1] end
  end
  local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
  for _,p in ipairs(points) do
    x1, y1 = math.min(x1, p[1]), math.min(y1, p[2])
    x2, y2 = math.max(x2, p[1]), math.max(y2, p[2])
  end
  local sw, sh = x2-x1+1, y2-y1+1
  local scale = math.min(W/sw, H/sh)
  local w = math.max(1, math.floor(sw*scale+0.5))
  local h = math.max(1, math.floor(sh*scale+0.5))
  local ox, oy = math.floor((W-w)/2), math.floor((H-h)/2)
  local cover = {}
  for _,p in ipairs(points) do -- surface couverte par chaque point reduit
    local ax, bx = (p[1]-x1)*w/sw, (p[1]-x1+1)*w/sw
    local ay, by = (p[2]-y1)*h/sh, (p[2]-y1+1)*h/sh
    for ty=math.floor(ay), math.min(h-1, math.floor(by)) do
      for tx=math.floor(ax), math.min(w-1, math.floor(bx)) do
        local area = math.max(0, math.min(bx, tx+1)-math.max(ax, tx)) * math.max(0, math.min(by, ty+1)-math.max(ay, ty))
        local key = (ty+oy)*W + tx+ox
        cover[key] = (cover[key] or 0) + area
      end
    end
  end
  local lines = {}
  for cy=0,ch-1 do
    local text = ""
    for cx=0,cw-1 do
      local mask = 0
      for dx=0,1 do
        for dy=0,3 do
          if (cover[(cy*4+dy)*W + cx*2+dx] or 0) >= 0.29 then mask = mask + bits[dx+1][dy+1] end
        end
      end
      text = text..unicode.char(0x2800 + mask)
    end
    lines[cy+1] = text
  end
  smallCache[id] = lines
  return lines
end

function glyphListWindow.display()
  local self = glyphListWindow
  local oStr = ""
  if self.glyphType == "MW" then
    oStr = "Origine"
  elseif self.glyphType == "UN" then
    oStr = "Glyph 17"
  elseif self.glyphType == "PG" then
    oStr = "Subido"
  end
  local yOffset = self.yPos + 2
  local xOffset = self.xPos-self.width
  local resetButton = buttons.glyphResetButton
  resetButton.xPos = math.floor(self.xPos-9-resetButton.width/2)
  gpu.fill(self.xPos+1, yOffset+1, self.width-2, self.glyphsHeight, " ")
  gpu.fill(xOffset+1, 7, self.width-2, 8, " ")
  for i,v in ipairs(self.selectedGlyphs) do
    if v == -1 then gpu.setBackground(0x878787) end
  end
  gpu.set(self.xPos+(self.width/2-unicode.len(oStr)/2), self.yPos+1, oStr)
  gpu.setBackground(0x000000)
  for i,v in ipairs(self.glyphs) do
    for i2,v2 in ipairs(self.selectedGlyphs) do
      if i == v2 then gpu.setBackground(0x878787) end
    end
    if v == "Orion" or v == "Urion" then v = "Orion" end
    gpu.set(self.xPos+(self.width/2-unicode.len(v)/2), yOffset+i, tostring(v))
    gpu.setBackground(0x000000)
  end
  if #self.selectedGlyphs > 0 then
    if not self.locked then
      resetButton:display()
    end
    gpu.setForeground(0xFFFFFF)
  else
    resetButton:hide()
    gpu.setForeground(0x0F0F0F)
  end
  -- Cases "DESTINATION" : une colonne de 9 cases avec le dessin des symboles
  local x = self.xPos - 16
  gpu.fill(x-4, 2, 20, 37, " ")
  for i=1,9 do
    local top = 2 + (i-1)*4
    gpu.setForeground(Theme.frame)
    gpu.set(x, top, (i == 1 and "╭" or "├")..string.rep("─", 12)..(i == 1 and "╮" or "┤"))
    gpu.fill(x, top+1, 1, 3, "│")
    gpu.fill(x+13, top+1, 1, 3, "│")
    gpu.setForeground(0xFFFFFF)
    gpu.set(x-3, top+2, string.format("%2d", i))
    local v = self.selectedGlyphs[i]
    if v ~= nil then
      local name = self.glyphs[v]
      local color = GateType == "UN" and 0xFFFFC0 or (GateType == "PG" and 0x0092FF or 0xFF4900)
      if v == -1 then
        name = oStr == "Origine" and "Point of Origin" or oStr
        if #self.selectedGlyphs < 7 or i < #self.selectedGlyphs then color = 0xFF0000 end
      end
      if v == -2 then
        gpu.setForeground(0xFF0000)
        gpu.set(x+3, top+2, "Inconnu")
      elseif name ~= nil then
        gpu.setForeground(color)
        local lines = smallGlyph(name, self.glyphType == "UN")
        if lines then
          for j,line in ipairs(lines) do gpu.set(x+1, top+j, line) end
        else
          gpu.set(x+2, top+2, unicode.wtrunc(name, 11))
        end
      end
      gpu.setForeground(0xFFFFFF)
    end
  end
  gpu.setForeground(Theme.frame)
  gpu.set(x, 38, "╰"..string.rep("─", 12).."╯")
  gpu.setForeground(0xFFFFFF)
end

function glyphListWindow.touch(x,y)
  local self = glyphListWindow
  if not ComputerDialingInterlocked and not dialerAdrEntryMode and not self.locked then
    if x > self.xPos and x < self.xPos+self.width-1 and y > self.yPos and y < self.yPos+self.height-1 then
      local selection = y-self.yPos-2
      local newSelection = true
      for i,v in ipairs(self.selectedGlyphs) do
        if selection == v then newSelection = false end
      end
      if newSelection and #self.selectedGlyphs < 9 then
        if selection > 0 and #self.selectedGlyphs < 8 then
          table.insert(self.selectedGlyphs, selection)
        end
        self.display()
        if selection == -1 then
          AddressBuffer = {}
          local glyph = ""
          for i,v in ipairs(self.selectedGlyphs) do
            if v ~= -1 then
              glyph = self.glyphs[v]
              if self.glyphType == "UN" then _,glyph = checkGlyph(glyph, "UN") end
              table.insert(AddressBuffer, glyph)
            end
          end
          if #AddressBuffer >= 6 then
            if addAddressMode then
              GoodAddress = true
              -- manualAdrEntryMode = false
              -- completeAddressEntry(self.glyphType)
            else
              directDial()
            end
            self.display()
          elseif #AddressBuffer < 6 then
            AddressBuffer = {}
            self.display()
            alert("ADRESSE TROP COURTE", 2)
          end
        end
      end
    end
  end
end

function glyphListWindow.insertGlyph(glyph)
  if IncomingWormhole then return end
  if GateType == "UN" and glyph:sub(1, 5) ~= "Glyph" then
    glyph = string.gsub(glyph, "G", "Glyph ")
  end
  if glyph == "Glyph 17" or glyph == "Point of Origin" or glyph == "Subido" then table.insert(glyphListWindow.selectedGlyphs, -1) end
  if glyph == "Unknown" then table.insert(glyphListWindow.selectedGlyphs, -2) end
  for i2,v2 in ipairs(glyphListWindow.glyphs) do
    if glyph == v2 then table.insert(glyphListWindow.selectedGlyphs, i2) end
  end
  glyphListWindow.display()
end

function glyphListWindow.insertAddress(address)
  glyphListWindow.selectedGlyphs = {}
  if type(address) == "table" and #address > 0 then
    for i,glyph in ipairs(address) do
      if GateType == "UN" and glyph:sub(1, 5) ~= "Glyph" then
        glyph = string.gsub(glyph, "G", "Glyph ")
      end
      if glyph == "Glyph 17" or glyph == "Point of Origin" or glyph == "Subido" then table.insert(glyphListWindow.selectedGlyphs, -1) end
      if glyph == "Unknown" then table.insert(glyphListWindow.selectedGlyphs, -2) end
      for i2,v2 in ipairs(glyphListWindow.glyphs) do
        if glyph == v2 then table.insert(glyphListWindow.selectedGlyphs, i2) end
      end
    end
  end
  glyphListWindow.display()
end

function glyphListWindow.showAddress()
  DialedAddress = parseAddressString(sg.dialedAddress, GateType)
  if #DialedAddress ~= #glyphListWindow.selectedGlyphs then
  -- if #DialedAddress > #glyphListWindow.selectedGlyphs then
    glyphListWindow.selectedGlyphs = {}
    for i,v in ipairs(DialedAddress) do
      glyphListWindow.insertGlyph(v)
    end
  end
  -- local str = ""
  -- for i,v in ipairs(glyphListWindow.selectedGlyphs) do
    -- str = str.."  "..tostring(v)
  -- end
  -- alert(str, 2)
end

function glyphListWindow.reset()
  local self = glyphListWindow
  self.selectedGlyphs = {}
  buttons.glyphResetButton:hide()
  self.display()
  if not editGateEntryMode then
    GateEntriesWindow.selectedIndex = 0
  end
  GateEntriesWindow.display()
  updateButtons()
end
-- End of Glyph List Window -------------------------------------------------------------

-- Direct Dialing -----------------------------------------------------------------------
function directDial()
  local glyph = ""
  if not isDirectDialing then isDirectDialing = true end
  local directEntry = {name="Composition directe", gateAddress={}}
  directEntry.gateAddress[GateType] = AddressBuffer
  if #AddressBuffer < 6 then
    alert("ADRESSE SAISIE TROP COURTE", 2)
  else
    dialAddress(directEntry, 0)
  end
  isDirectDialing = false
end
-- End of Direct Dialing ----------------------------------------------------------------

-- Address Dialing ----------------------------------------------------------------------
function dialAddress(gateEntry, num)
  if gateEntry == nil then
    alert("AUCUNE ADRESSE SÉLECTIONNÉE", 2)
    return
  end
  if sg.getGateStatus() == "open" then
    alert("IMPOSSIBLE : LA PORTE EST DÉJÀ OUVERTE", 2)
    return
  end
  if sg.getGateStatus() ~= "idle" or sg.dialedAddress ~= "[]" then
    alert("IMPOSSIBLE : LA PORTE EST OCCUPÉE", 2)
    return
  end
  local localAddress = nil
  if GateType == "MW" then localAddress = localMWAddress
  elseif GateType == "UN" then localAddress = localUNAddress
  elseif GateType == "PG" then localAddress = localPGAddress
  end
  if gateEntry.gateAddress[GateType] == nil or #gateEntry.gateAddress[GateType] == 0 then
    alert("IMPOSSIBLE : ADRESSE NON RENSEIGNÉE", 2)
    return
  end
  AddressBuffer = {}
  for i,v in ipairs(gateEntry.gateAddress[GateType]) do table.insert(AddressBuffer, v) end
  -- local requirement, msg = sg.getEnergyRequiredToDial(AddressBuffer) -- Broken in Lua 5.3
  local requirement, msg = sg.getEnergyRequiredToDial(table.unpack(AddressBuffer)) -- Temp Workaround
  if type(requirement) == "string" then
    if requirement == "address_malformed" then
      if entriesDuplicateCheck(localAddress, {gateEntry}, GateType, 1) then
        alert("UNE PORTE NE PEUT PAS S'APPELER ELLE-MÊME", 2)
      else
        alert("AUCUNE PORTE À CETTE ADRESSE", 2)
      end
    end
    return
  elseif type(requirement) == "table" then
    if requirement.canOpen == false then
      alert("ÉNERGIE INSUFFISANTE : "..tostring(requirement.open).." RF REQUIS", 2)
      return
    end
  else
    alert(tostring("\""..msg.."\" : réponse de getEnergyRequiredToDial()"), 3)
    return
  end
  -- Smart Dialing --
  if #AddressBuffer > 6 then
    local shorterAdr = {}
    for i=1,6 do table.insert(shorterAdr, AddressBuffer[i]) end
    for i=7,8 do
      requirement, msg = sg.getEnergyRequiredToDial(table.unpack(shorterAdr))
      if type(requirement) == "table" then
        alert("COMPOSITION OPTIMISÉE", 1)
        break
      else
        table.insert(shorterAdr, AddressBuffer[i])
      end
    end
    AddressBuffer = {}
    for i,v in ipairs(shorterAdr) do table.insert(AddressBuffer, v) end
  end
  -- End of Smart Dialing --
  if GateType == "MW" then
    table.insert(AddressBuffer,"Point of Origin")
  elseif GateType == "UN" then
    table.insert(AddressBuffer,"Glyph 17")
  elseif GateType == "PG" then
    table.insert(AddressBuffer,"Subido")
  end 
  if gateEntry.IDC ~= nil then
    OutgoingIDC = gateEntry.IDC
  end
  -- Preparing to Dial --
  clearDisplay()
  HelpButton:disable(true)
  gateRingDisplay.draw()
  glyphListWindow.reset()
  buttons.abortDialingButton:disable(false)
  buttons.abortDialingButton:display()
  ComputerDialingInterlocked = true
  AbortingDialing = false
  glyphListWindow.locked = true
  DialingPaused = false
  ChildThread.computerDialing = thread.create(dialNext, 0)
  -- dialNext(0)
end

function dialNext(dialed)
  while DialingPaused do os.sleep(0.05) end
  if not AbortingDialing then
    -- dialAddressWindow.display(gateEntry) --Deprecated?!
    local glyph = AddressBuffer[dialed + 1]
    -- dialAddressWindow.glyph = glyph --Deprecated?!
    if component.isAvailable("dhd") and GateType ~= "UN" and (MiscSettings.dialWithDHD or ForceDialDHD) then
      ComputerDialingWithDHD = true
    end
    glyphListWindow.insertGlyph(glyph)
    if (dialed+1) < 7 then
      gateRingDisplay.traces(dialed+1, 1)
    elseif (dialed+1) == #AddressBuffer then
      gateRingDisplay.traces(7, 1)
      buttons.abortDialingButton:disable(true)
    else
      gateRingDisplay.traces(dialed+2, 1)
    end
    if dialed == 0 or ComputerDialingWithDHD then -- and GateType ~= "PG") then
      gateRingDisplay.glyphImage(glyph)
    else
      event.timer(0.5, function() gateRingDisplay.glyphImage(glyph) end)
    end
    if ComputerDialingWithDHD then
      local _,result,msg = component.dhd.pressButton(glyph)
      if result ~= "dhd_pressed" then
        if result == "dhd_not_connected" then
          computer.pushSignal("stargate_failed","",true,result)
        else
          component.dhd.pressBRB()
        end
        os.exit() -- Only the thread exits, AGS continues to run.
      end
      if GateType == "PG" or not MiscSettings.LudicrousSpeed then
        os.sleep(0.05)
        while sg.getGateStatus() == "dialing" do os.sleep() end
      end
      if (dialed + 1) == #AddressBuffer then
        local _,result,msg = component.dhd.pressBRB()
        if result == "dhd_engage" then
          os.sleep(1)
          gateRingDisplay.eventHorizon(true)
        end
      else
        gateRingDisplay.dialedChevrons(dialed+1, true)
        dialNext(dialed+1)
      end
    else
      sg.engageSymbol(glyph)
    end
  end
end

function finishDialing()
  if ComputerDialingInterlocked then
    ComputerDialingInterlocked = false
    ComputerDialingWithDHD = false
    ForceDialDHD = false
    isDirectDialing = false
    gpu.fill(41, 2, 38, 5, " ")
    mainInterface("noClear")
  end
end

local function IncomingWormholeAbortDialing()
  pcall(function() ChildThread.computerDialing:kill() end)
  finishDialing()
end

local function directAbortDialing()
  if ChildThread.computerDialing ~= nil then ChildThread.computerDialing:kill() end
  local abortResult = ""
  while abortResult ~= "stargate_aborting" do
    _,abortResult = sg.abortDialing()
  end
  -- sg.abortDialing()
  -- if AbortingDialing then
    -- if GateType == "UN" then
      -- alert("ANNULATION... PATIENTEZ", 2)
      -- while sg.getGateStatus() == "dialing_computer" do os.sleep() end
    -- end
    -- alert("COMPOSITION ANNULÉE", 2)
  -- end
  
  if GateType ~= "UN" then
    gateRingDisplay.glyphImage()
    gateRingDisplay.reset()
    if DialingInterlocked then DialingInterlocked = false end
    finishDialing()
    glyphListWindow.locked = false
    glyphListWindow.display()
    AbortingDialing = false
  end
  alert("COMPOSITION ANNULÉE", 2)
end

function abortDialing()
  if DialingPaused then
    alert("Impossible d'annuler pendant la pause",2)
    return
  end
  AbortingDialing = true
  buttons.abortDialingButton:disable(true)
  -- if sg.abortDialing ~= nil and GateType ~= "UN" then 
  if sg.abortDialing ~= nil then
    directAbortDialing()
  else
    alert("ANNULATION... PATIENTEZ", 2)
    while sg.getGateStatus() ~= "idle" do os.sleep() end
    alert("COMPOSITION ANNULÉE", 2)
    sg.engageGate()
    while sg.getGateStatus() == "failing" do os.sleep() end
    ComputerDialingInterlocked = false
    AbortingDialing = false
    gpu.fill(41, 2, 38, 5, " ")
    mainInterface("noClear")
  end
end
-- End Address Dialing -------------------------------------------------------------

-- Address Entry -------------------------------------------------------------------
local AddressEntry = {}
AddressEntry.entryAccepted = nil
AddressEntry.yesButton = Button.new(92, 8, 0, 0, "Oui", function() AddressEntry.entryAccepted = true end)
AddressEntry.noButton = Button.new(98, 8, 0, 0, "Non", function() AddressEntry.entryAccepted = false end)

local function addNewGateEntry()
  table.insert(gateEntries, {name="Nouvelle porte",gateAddress={MW={},PG={},UN={}},fave=false})
  GateEntriesWindow.selectedIndex = #gateEntries
  writeToDatabase()
  editGateEntry(GateEntriesWindow.selectedIndex)
  alert("Saisissez le nom de la nouvelle porte", 1)
  buttons.renameButton:forceTouch()
end

local function completeAddressEntry(adrType)
  clearDisplay()
  buttons.cancelButton:display()
  glyphListWindow.locked = true
  local index = nil
  local addressName = ""
  local isDuplicate, duplicateNames = entriesDuplicateCheck(AddressBuffer, gateEntries, adrType, 1)
  if editGateEntryMode then index = GateEntriesWindow.selectedIndex end
  if index ~= nil and index > 0 then addressName = gateEntries[index].name end
  for i,v in ipairs(duplicateNames) do
    if v == addressName then table.remove(duplicateNames, i) end
  end
  if #duplicateNames == 0 then isDuplicate = false end
  if isDuplicate then
    alert("ATTENTION",2)
    gpu.set(42, 6, "Cette adresse existe peut-être déjà sous les noms :")
    term.setCursor(42, 7)
    for i,v in ipairs(duplicateNames) do
      io.write("'"..v.."'")
      if i ~= #duplicateNames then io.write(", ") end
    end
    gpu.set(42, 9, "Voulez-vous quand même l'enregistrer ?")
    term.setCursor(104, 8)
    AddressEntry.yesButton:display()
    AddressEntry.noButton:display()
    AddressEntry.entryAccepted = nil
    while AddressEntry.entryAccepted == nil and not WasCanceled do
      os.sleep(0.05)
    end
    AddressEntry.yesButton:hide()
    AddressEntry.noButton:hide()
    if not AddressEntry.entryAccepted then
      alert("SAISIE ANNULÉE", 1)
    end
  else
    AddressEntry.entryAccepted = true
  end
  if AddressEntry.entryAccepted then
    gateEntries[index].gateAddress[adrType] = {}
    for i,v in ipairs(AddressBuffer) do table.insert(gateEntries[index].gateAddress[adrType], v) end
    writeToDatabase()
    alert("ADRESSE MISE À JOUR", 1)
  end
  glyphListWindow.locked = false
  addAddressMode = false
  manualAdrEntryMode = false
  editGateEntry(index)
end

local function manualAddressEntry()
  manualAdrEntryMode = true
  GoodAddress = false
  glyphListWindow.locked = false
  clearDisplay()
  buttons.cancelButton:display()
  if glyphListWindow.glyphType ~= adrEntryType then
    glyphListWindow.initialize(adrEntryType)
  else
    glyphListWindow.display()
  end
  local oStr = ""
  if glyphListWindow.glyphType == "MW" then
    oStr = "Origine"
  elseif glyphListWindow.glyphType == "UN" then
    oStr = "Glyph 17"
  elseif glyphListWindow.glyphType == "PG" then
    oStr = "Subido"
  end
  gpu.set(42, 6, "Saisissez l'adresse avec les symboles à droite, puis '"..oStr.."'.")
  while not GoodAddress and manualAdrEntryMode and not WasCanceled do 
    os.sleep(0.05)
  end
  if GoodAddress then
    completeAddressEntry(adrEntryType)
  end
  manualAdrEntryMode = false
  glyphListWindow.initialize(GateType)
end

local function addressEntry(adrType)
  addAddressMode = true;
  adrEntryType = adrType
  AddressBuffer = {}
  clearDisplay()
  buttons.cancelButton:display()
  if adrType ~= GateType then
    -- manualAddressEntry()
    ChildThread.manualAddressEntry = thread.create(manualAddressEntry)
    return
  end
  gpu.set(42, 6, "Choisissez comment saisir l'adresse.")
  buttons.manualEntryButton:display()
  if GateType == "MW" or GateType == "PG" then
    buttons.dhdEntryButton:display()
  elseif GateType == "UN" then
    buttons.dialerEntryButton:display()
  end
end

local function dhdAddressEntry()
  DHD_AdrEntryMode = true
  GoodAddress = false
  WasCanceled = false -- Redundant?
  clearDisplay()
  buttons.cancelButton:display()
  glyphListWindow.reset()
  gpu.set(42, 6, "Composez au DHD les symboles de l'adresse, sans le point d'origine.")
  if GateType == "MW" then
    gpu.set(42, 7, "Puis appuyez sur le gros bouton rouge.")
  elseif GateType == "PG" then
    gpu.set(42, 7, "Puis appuyez sur le gros bouton bleu.")
  end
  while DHD_AdrEntryMode and not WasCanceled and not GoodAddress do
    os.sleep(0.05)
  end
  if GoodAddress then
    AddressBuffer = {}
    local glyph = ""
    for i,v in ipairs(glyphListWindow.selectedGlyphs) do
      if v ~= -1 then
        glyph = glyphListWindow.glyphs[v]
        if GateType == "UN" then _,glyph = checkGlyph(glyph, "UN") end
        table.insert(AddressBuffer, glyph)
      end
    end
    completeAddressEntry(GateType)
  end
  addAddressMode = false
  DHD_AdrEntryMode = false
end

local function dialerAddressEntry()
  local allGood = true
  local dialing = false
  clearDisplay()
  glyphListWindow.reset()
  buttons.cancelButton:display()
  dialerAdrEntryMode = true
  gpu.fill(41, 6, 91, 10, " ")
  gpu.set(42, 6, "Composez avec la télécommande Universe. L'adresse sera lue à l'ouverture.")
  gpu.setForeground(0xFFFF00)
  gpu.set(42, 7, "Attention : la porte va s'ouvrir et consommer de l'énergie.")
  gpu.set(42, 8, "Elle se refermera après la lecture de l'adresse.")
  gpu.setForeground(0xFFFFFF)
  gpu.set(42, 9, "Commencez la composition ou cliquez sur Retour.")
  while dialerAdrEntryMode do
    os.sleep(0.05)
    if WasCanceled then
      allGood = false
      WasCanceled = false
      dialerAdrEntryMode = false
    end
    if not dialing and sg.getGateStatus() == "dialing" then dialing = true end
    if dialing and not UNGateResetting then
      alert("PATIENTEZ", 0)
      if sg.getGateStatus() == "idle" then
        alert("COMPOSITION INTERROMPUE", 2)
        dialing = false
        -- allGood = false
        -- dialerAdrEntryMode = false
      elseif sg.getGateStatus() == "open" then -- (Backup check of Opening Event)
        event.timer(1, function() sg.disengageGate() end, 3)
        dialerAdrEntryMode = false
      end
    end
  end
  if allGood then
    AddressBuffer = {}
    for i,v in ipairs(glyphListWindow.selectedGlyphs) do
      if v ~= -1 then
        glyph = glyphListWindow.glyphs[v]
        table.insert(AddressBuffer, glyph)
      end
    end
    alert("ADRESSE ENREGISTRÉE", 1)
    completeAddressEntry("UN")
    addAddressMode = false
  end
  dialerAdrEntryMode = false
end
-- End of Address Entry ------------------------------------------------------------

-- Edit Gate Entry -----------------------------------------------------------------
local GateEntryEdit = {}
GateEntryEdit.adminCheckBox = CheckBox.new(109, 6, {}, "NotUsed", function()
  local gateEntry = gateEntries[GateEntriesWindow.selectedIndex]
  if #AdminList == 0 then
    alert("Cette option demande une liste d'administrateurs", 2)
  elseif isAuthorized(User) then
    gateEntry.AdminOnly = (not gateEntry.AdminOnly)
    writeToDatabase()
  end
  GateEntryEdit.adminCheckBox.isChecked = (gateEntry.AdminOnly)
end)
buttons.GEE_adminCheckBox = GateEntryEdit.adminCheckBox

-- Point d'origine dessine dans les encadres vides (Ajouter / Modifier)
local originArt = {}
function originGlyph(kind)
  local names = {MW="Point of Origin", UN="Glyph 17", PG="Subido"}
  if originArt[kind] == nil then
    local keep = GlyphImages
    local ok = pcall(dofile, "glyphs"..kind..".ff")
    originArt[kind] = ok and GlyphImages and GlyphImages[names[kind]] or false
    GlyphImages = keep
  end
  if not originArt[kind] then return nil end
  return smallGlyph(names[kind], false, 14, 7, originArt[kind])
end

local function drawOrigin(x, kind, color)
  gpu.fill(x, 10, 16, 8, " ")
  local lines = originGlyph(kind)
  if not lines then return end
  gpu.setForeground(color)
  for j,line in ipairs(lines) do gpu.set(x+1, 10+j-1, line) end
  gpu.setForeground(0xFFFFFF)
end

function editGateEntry(index)
  local gateEntry = gateEntries[index]
  -- if gateEntry == nil then
    -- alert("SÉLECTIONNEZ UNE ADRESSE À MODIFIER", 2)
    -- mainInterface()
    -- return
  -- end
  editGateEntryMode = true
  clearDisplay()
  HelpButton:disable(true)
  buttons.cancelButton:display()
  buttons.renameButton:display()
  buttons.changeEntryIDCButton:display()
  buttons.deleteButton:display()
  if type(gateEntry.AdminOnly) ~= "boolean" then gateEntry.AdminOnly = false end
  GateEntryEdit.adminCheckBox:display(gateEntry.AdminOnly)
  glyphListWindow.display()
  glyphListWindow.locked = true
  if gateEntry.gateAddress.MW == nil then gateEntry.gateAddress["MW"] = {} end
  if gateEntry.gateAddress.UN == nil then gateEntry.gateAddress["UN"] = {} end
  if gateEntry.gateAddress.PG == nil then gateEntry.gateAddress["PG"] = {} end
  gpu.set(42, 6, "Nom :")
  gpu.set(73, 6, "Code:")
  gpu.set(91, 6, "Réservé aux admins")
  gpu.setBackground(0x878787)
  gpu.fill(48, 6, 21, 1, " ")
  gpu.fill(78, 6, 9, 1, " ")
  gpu.set(48, 6, gateEntry.name)
  if gateEntry.IDC ~= nil then gpu.set(78, 6, tostring(gateEntry.IDC)) end
  gpu.setBackground(0x000000)
  gpu.set(41, 7, "┌────────────────┐  ┌────────────────┐  ┌────────────────┐")
  gpu.set(41, 8, "│                │  │                │  │                │")
  gpu.set(41, 9, "├────────────────┤  ├────────────────┤  ├────────────────┤")
  buttons.addressEntry_MW_Button.border = false
  buttons.addressEntry_UN_Button.border = false
  buttons.addressEntry_PG_Button.border = false
  buttons.addressEntry_MW_Button:display(44, 7)
  buttons.addressEntry_UN_Button:display(65, 7)
  buttons.addressEntry_PG_Button:display(85, 7)
  gpu.fill(41, 10, 1, 8, "│")
  gpu.fill(58, 10, 1, 8, "│")
  gpu.fill(61, 10, 1, 8, "│")
  gpu.fill(78, 10, 1, 8, "│")
  gpu.fill(81, 10, 1, 8, "│")
  gpu.fill(98, 10, 1, 8, "│")
  gpu.set(41, 18, "└────────────────┘  └────────────────┘  └────────────────┘")
  -- gpu.set(49, 19, "To change an address click on its name.")
  gpu.set(42, 19, "Pour changer le nom ou le code, cliquez sur le champ.")
  gpu.set(42, 20, "Pour changer une adresse, cliquez sur son titre.")
  for i,v in ipairs(gateEntry.gateAddress.MW) do
    gpu.set(41+(9-math.floor(unicode.len(v)/2)), 9+i, v)
  end
  for i,v in ipairs(gateEntry.gateAddress.UN) do
    gpu.set(61+(9-math.ceil(unicode.len(v)/2)), 9+i, v)
  end
  for i,v in ipairs(gateEntry.gateAddress.PG) do
    gpu.set(81+(8-math.floor(unicode.len(v)/2)), 9+i, v)
  end
  if #gateEntry.gateAddress.MW == 0 then drawOrigin(42, "MW", 0xFF4900) end
  if #gateEntry.gateAddress.UN == 0 then drawOrigin(62, "UN", 0xFFFFC0) end
  if #gateEntry.gateAddress.PG == 0 then drawOrigin(82, "PG", 0x0092FF) end
end

local function renameGateEntry(index)
  buttons.deleteButton:disable(true)
  local oldName = gateEntries[index].name
  local newName, successful = userInput(48, 6, 21, true)
  if successful then
    if newName ~= "" then
      gateEntries[index].name = newName
      alert("\""..oldName.."\" RENOMMÉE EN \""..gateEntries[index].name.."\"", 1)
      writeToDatabase()
    end
  end
  buttons.deleteButton:disable(false)
  if editGateEntryMode then
    gpu.setBackground(0x878787)
    gpu.fill(48, 6, 21, 1, " ")
    gpu.set(48, 6, gateEntries[index].name)
    gpu.setBackground(0x000000)
  end
end

local function changeEntryIDC(index)
  buttons.deleteButton:disable(true)
  local newIDC, successful = userInput(78, 6, 9, true)
  if successful then
    if newIDC == "" then
      alert("Code effacé", 2)
      gateEntries[index].IDC = nil
      writeToDatabase()
    else
      newIDC = tonumber(newIDC)
      if type(newIDC) == "number" and newIDC >= 0 and newIDC < 1e9 and math.floor(newIDC) == newIDC then
        alert("Code modifié", 1)
        gateEntries[index].IDC = newIDC
        writeToDatabase()
      else
        alert("Code non valide", 2)
      end
    end
  end
  buttons.deleteButton:disable(false)
  if editGateEntryMode then
    gpu.setBackground(0x878787)
    gpu.fill(78, 6, 9, 1, " ")
    if gateEntries[index].IDC ~= nil then gpu.set(78, 6, tostring(gateEntries[index].IDC)) end
    gpu.setBackground(0x000000)
  end
end

local function deleteGateEntry(value)
  buttons.renameButton:disable(true)
  if value == 0 then
    gpu.set(44, 23, "┬─────┬")
    gpu.set(44, 24, "│     │")
    gpu.set(44, 25, "├─────┤")
    gpu.set(44, 26, "│     │")
    gpu.set(44, 27, "└─────┘")
    buttons.deleteYesButton:display()
    buttons.deleteNoButton:display()
  elseif value == 1 then
    local index = GateEntriesWindow.selectedIndex
    alert("ADRESSE '"..gateEntries[index].name.."' SUPPRIMÉE", 1)
    table.remove(gateEntries, index)
    writeToDatabase()
    glyphListWindow.locked = false
    editGateEntryMode = false
    buttons.renameButton:disable(false)
    mainInterface()
  elseif value == -1 then
    gpu.fill(44, 23, 7, 5, " ")
    gpu.set(44, 23, "───────")
    buttons.deleteYesButton:hide()
    buttons.deleteNoButton:hide()
    -- alert("DELETE CANCELED", 1) -- For Debug
    buttons.renameButton:disable(false)
  end
end
-- End Edit Gate Entry -------------------------------------------------------------

-- Gate Ring Display ---------------------------------------------------------------
gateRingDisplay = {}
function gateRingDisplay.initialize()
  local self = gateRingDisplay
  self.isActive = false
  if sg.getGateStatus() == "open" then
    self.eventHorizonState = true
  else
    self.eventHorizonState = false
  end
  self.chevronStates = {}
  self.traceStates = {}
  self.engagedChevronCount = 0
  if GateStatusBool == false then
    for i=1,9 do table.insert(self.chevronStates, true) end
  else
    for i=1,9 do table.insert(self.chevronStates, false) end
  end
  for i=1,9 do table.insert(self.traceStates, 0) end
  self.build() -- Dessine la porte SG-1 en memoire
  if GateType == "MW" then
    dofile("glyphsMW.ff") -- Loads MW Glyph Images
  elseif GateType == "UN" then
    dofile("glyphsUN.ff") -- Loads UN Glyph Images
  elseif GateType == "PG" then
    dofile("glyphsPG.ff") -- Loads UN Glyph Images
  end
  if GateType == "MW" then
    self.offColor = 0x662400
    -- self.offColor = 0x662400
    self.onColor = 0xFF4900
    self.ringColor = 0x5A5A5A
    -- self.ringColor = 0x696969
    -- self.ringColor = 0x4B4B4B
    self.horizonColor = 0x006DFF
  elseif GateType == "UN" then
    self.offColor = 0xA5A5A5
    self.onColor = 0xFFFFFF
    self.ringColor = 0x1E1E1E
    self.horizonColor = 0x787878
  elseif GateType == "PG" then
    -- self.offColor = 0x4B4B4B
    self.offColor = 0x000040
    self.onColor = 0x0092FF
    -- self.ringColor = 0x5A5A5A
    self.ringColor = 0x4B4B4B
    -- self.ringColor = 0x696969
    self.horizonColor = 0x006DFF
  else
    self.offColor = 0xA5A5A5
    self.onColor = 0xFFFFFF
    self.ringColor = 0x1E1E1E
    self.horizonColor = 0x787878
  end
end

-- Porte SG-1 ----------------------------------------------------------------------
-- Chaque caractere "braille" contient 2x4 points, ce qui permet un dessin fin.
local CX, CY = 159, 90 -- centre de la porte, en points
local ChevronAngles = {[7]=0, [1]=40, [2]=80, [3]=120, [8]=160, [9]=200, [4]=240, [5]=280, [6]=320}
local DotBits = {{1,2,4,64},{8,16,32,128}}

function gateRingDisplay.build()
  local self = gateRingDisplay
  self.protection, self.protectionKind = {}, nil
  self.closed = nil
  if GateType == "UN" then return self.buildUniverse() end
  self.ringCells = {}
  self.chevCells = {{},{},{},{},{},{},{},{},{}}
  self.horizonRows = {}
  local dirs = {}
  for num,a in pairs(ChevronAngles) do
    dirs[num] = {math.sin(math.rad(a)), -math.cos(math.rad(a))}
  end
  local function isRing(r, ang)
    if math.abs(r-60) < 0.8 or math.abs(r-42) < 0.7 then return "blue" end
    if math.abs(r-53) < 0.6 or math.abs(r-47) < 0.6 then return "white" end
    if r > 47 and r < 53 then -- 36 separations de symboles
      local d = math.abs(((ang + 5) % 10) - 5)
      if math.rad(d)*r < 0.6 then return "white" end
    end
  end
  for row=7,39 do
    for col=48,113 do
      local ring, blue, white = 0, false, false
      local chev, outline, full = nil, 0, 0
      for dx=0,1 do
        for dy=0,3 do
          local x = (col-1)*2 + dx + 0.5 - CX
          local y = (row-1)*4 + dy + 0.5 - CY
          local r = math.sqrt(x*x + y*y)
          local bit = DotBits[dx+1][dy+1]
          local inChevron = false
          if r > 40 and r < 70 then
            for num,d in pairs(dirs) do
              local u = x*d[1] + y*d[2]           -- vers l'exterieur
              local v = math.abs(x*d[2] - y*d[1]) -- sur le cote
              local w = 2 + (u-48)*0.5
              if u >= 48 and u <= 63 and v <= w then
                inChevron = true
                chev = num
                full = full + bit
                if v > w-1.6 or u > 61.5 then outline = outline + bit end
              end
            end
          end
          if not inChevron then
            local atan2 = math.atan2 or math.atan -- Lua 5.2 ou 5.3
            local kind = isRing(r, math.deg(atan2(x, -y)))
            if kind then
              ring = ring + bit
              if kind == "blue" then blue = true else white = true end
            end
          end
        end
      end
      if chev then
        table.insert(self.chevCells[chev], {col, row, ring+outline, ring+full})
      elseif ring > 0 then
        local color = Theme.ring
        if blue and not white then color = GateType == "MW" and 0x994900 or Theme.frame end
        table.insert(self.ringCells, {col, row, ring, color})
      end
    end
  end
  -- Interieur de la porte (vortex), ligne par ligne
  for row=13,33 do
    local first, last = nil, nil
    for col=60,101 do
      local x = (col-1)*2 + 1 - CX
      local y = (row-1)*4 + 2 - CY
      if x*x + y*y <= 39*39 then
        if not first then first = col end
        last = col
      end
    end
    if first then table.insert(self.horizonRows, {first, row, last-first+1}) end
  end
end

-- Redessine les bords de la porte effaces par l'affichage d'un symbole
function gateRingDisplay.restoreRing()
  local self = gateRingDisplay
  if not self.isActive then return end
  for _,c in ipairs(self.ringCells) do
    if c[1] >= 64 and c[1] <= 95 and c[2] >= 14 and c[2] <= 31 then
      gpu.setForeground(self.red and 0xCC0000 or c[4])
      gpu.set(c[1], c[2], unicode.char(0x2800 + c[3]))
    end
  end
  gpu.setForeground(0xFFFFFF)
end

function gateRingDisplay.centerDot()
  local self = gateRingDisplay
  if not self.isActive or self.eventHorizonState or self.closed or self.batteryShown then return end
  if self.dotOff then return end
  gpu.setForeground(0xFF0000)
  gpu.set(79, 22, "⢀⣾")
  gpu.set(81, 22, "⡀")
  gpu.set(79, 23, "⠈⢿")
  gpu.set(81, 23, "⠁")
  gpu.setForeground(0xFFFFFF)
end

function gateRingDisplay.draw()
  local self = gateRingDisplay
  self.isActive = true
  self.lastStatus = nil
  self.drawRingCells()
  if GateType == "UN" then
    for n=1,36 do self.setSlot(n, self.lit[n]) end
  end
  self.eventHorizon()
  if GateType == "UN" then glyphListWindow.display() end
  gpu.setForeground(0xFFFFFF)
end

-- Porte Universe : 36 alveoles et 9 petits chevrons
function gateRingDisplay.buildUniverse()
  local self = gateRingDisplay
  self.ringCells, self.horizonRows, self.slotCells = {}, {}, {}
  self.chevCells = {{},{},{},{},{},{},{},{},{}}
  self.lit, self.done, self.pos, self.queueKey = {}, 0, 1, ""
  for n=1,36 do self.slotCells[n] = {} end
  local atan2 = math.atan2 or math.atan
  local bars = { {59.3, 4.6, 12}, {56.1, 3.9, 10}, {53, 3, 8} } -- rayon, debut, fin
  for row=7,39 do
    for col=48,113 do
      local ring, chev, light, gold = 0, nil, 0, 0
      local slot, slotOut, slotFull = nil, 0, 0
      for dx=0,1 do
        for dy=0,3 do
          local x = (col-1)*2 + dx + 0.5 - CX
          local y = (row-1)*4 + dy + 0.5 - CY
          local r = math.sqrt(x*x + y*y)
          local bit = DotBits[dx+1][dy+1]
          local used = false
          for num,a in pairs(ChevronAngles) do
            local sx, sy = math.sin(math.rad(a)), -math.cos(math.rad(a))
            local u, v = x*sx + y*sy, math.abs(x*sy - y*sx)
            if u > 0 then
              local inLight = (u >= 50.5 and u <= 61.5 and v <= (u-50.5)*0.42 + 0.4)
              for _,b in ipairs(bars) do
                if math.abs(r-b[1]) < 1 and v >= b[2] and v <= b[3]*0.92 then inLight = true end
              end
              if inLight then
                used, chev, light = true, num, light + bit
              elseif u >= 47.5 and u < 50.5 and v < 1.8 then
                used, chev, gold = true, num, gold + bit
              end
            end
          end
          if not used then
            local angle = math.deg(atan2(x, -y)) % 360
            local n = math.floor(angle/10) + 1
            local side = math.rad(angle - (n-1)*10 - 5)*r
            local oval = ((r-46)/5.2)^2 + (side/3)^2
            if oval <= 1 then
              slot = slot or n
              slotFull = slotFull + bit
              if oval > 0.45 then slotOut = slotOut + bit end
            elseif math.abs(r-61.5) < 0.6 or math.abs(r-39.9) < 0.6 then
              ring = ring + bit
            end
          end
        end
      end
      if chev and light > 0 then
        table.insert(self.chevCells[chev], {col, row, light+gold, light+gold, 0xFFFFC0, 0x696969})
      elseif slot then
        table.insert(self.slotCells[slot], {col, row, slotOut, slotFull})
      elseif chev then
        table.insert(self.chevCells[chev], {col, row, gold, gold, 0xCC9200, 0x332400})
      elseif ring > 0 then
        table.insert(self.ringCells, {col, row, ring, Theme.frame})
      end
    end
  end
  for row=13,33 do
    local first, last = nil, nil
    for col=60,101 do
      local x = (col-1)*2 + 1 - CX
      local y = (row-1)*4 + 2 - CY
      if x*x + y*y <= 37*37 then
        first = first or col
        last = col
      end
    end
    if first then table.insert(self.horizonRows, {first, row, last-first+1}) end
  end
end

function gateRingDisplay.setSlot(n, lit)
  local self = gateRingDisplay
  if not self.isActive then return end
  if self.red then
    gpu.setForeground(lit and 0xFF0000 or 0x660000)
  else
    gpu.setForeground(lit and 0xFFFFFF or Theme.ring)
  end
  for _,c in ipairs(self.slotCells[n]) do
    gpu.set(c[1], c[2], unicode.char(0x2800 + (lit and c[4] or c[3])))
  end
  gpu.setForeground(0xFFFFFF)
end

-- La lumiere parcourt l'anneau jusqu'au symbole compose, qui reste allume
function gateRingDisplay.animate()
  local self = gateRingDisplay
  if GateType ~= "UN" or not self.isActive then return end
  local active = ComputerDialingInterlocked or DialingInterlocked or GateStatusString == "dialing" or GateStatusString == "open"
  local queue = {}
  if active then
    for _,v in ipairs(glyphListWindow.selectedGlyphs) do
      local n = nil
      if v == -1 then n = 17 elseif v > 0 then n = tonumber(tostring(glyphListWindow.glyphs[v]):match("%d+")) end
      if n then table.insert(queue, n) end
    end
  end
  if #queue < self.done or (#queue == 0 and self.queueKey ~= "") then
    for n=1,36 do self.setSlot(n, false) end
    self.lit, self.done, self.queueKey = {}, 0, ""
  end
  if self.done >= #queue then return end
  self.queueKey = "en cours"
  local target = queue[self.done+1]
  if self.pos ~= target then
    if not self.lit[self.pos] then self.setSlot(self.pos, false) end
    local forward = (target - self.pos) % 36
    self.pos = (self.pos - 1 + (forward <= 18 and 1 or -1)) % 36 + 1
  end
  self.setSlot(self.pos, true)
  if self.pos == target then
    self.lit[target] = true
    self.done = self.done + 1
  end
end

-- Iris (lames en spirale) ou bouclier (champ d'energie) au centre de la porte
function gateRingDisplay.buildProtection(kind)
  local self = gateRingDisplay
  local atan2 = math.atan2 or math.atan
  local radius = 40
  if GateType == "UN" then radius = 38 end
  local cells = {}
  for row=13,33 do
    for col=60,101 do
      local mask, counts = 0, {}
      for dx=0,1 do
        for dy=0,3 do
          local x = (col-1)*2 + dx + 0.5 - CX
          local y = (row-1)*4 + dy + 0.5 - CY
          local r = math.sqrt(x*x + y*y)
          local color = nil
          local checker = (math.floor(x+200) + math.floor(y+200)) % 2 == 0
          if r <= radius then
            if kind == "SHIELD" then
              local h = math.sin(x*0.45) + math.sin((x*0.5+y*0.87)*0.45) + math.sin((x*0.5-y*0.87)*0.45)
              local edge, bright, base = 0x99DBFF, 0x66B6FF, 0x0040C0
              if GateType == "UN" then edge, bright, base = 0xFFFFFF, 0xD2D2D2, 0x5A5A5A end
              if r > radius-2 then color = edge
              elseif h > 1.2 then color = bright
              elseif checker then color = base end
            else
              local swirl = (math.deg(atan2(x, -y)) + r*1.7) % 18
              if r < 2.5 then color = 0xFF0000
              elseif r < 5 or r > radius-1.5 or swirl < 3.2 then color = 0xD2D2D2
              elseif checker then color = 0x666D80 end
            end
          end
          if color then
            mask = mask + DotBits[dx+1][dy+1]
            counts[color] = (counts[color] or 0) + 1
          end
        end
      end
      if mask > 0 then
        local best, most = nil, 0
        for color,n in pairs(counts) do
          if n > most or color == 0xFF0000 then best, most = color, (color == 0xFF0000 and 99 or n) end
        end
        table.insert(cells, {col, row, mask, best})
      end
    end
  end
  return cells
end

function gateRingDisplay.drawRingCells()
  for _,c in ipairs(gateRingDisplay.ringCells) do
    gpu.setForeground(gateRingDisplay.red and 0xCC0000 or c[4])
    gpu.set(c[1], c[2], unicode.char(0x2800 + c[3]))
  end
  gpu.setForeground(0xFFFFFF)
end

function gateRingDisplay.redraw()
  local self = gateRingDisplay
  self.drawRingCells()
  if GateType == "UN" then
    for n=1,36 do self.setSlot(n, self.lit[n]) end
  end
  for i=1,9 do self.setChevron(i, self.chevronStates[i]) end
end

-- Surveille l'iris, fait clignoter l'alerte et garde les bons chevrons allumes
function gateRingDisplay.watch()
  local self = gateRingDisplay
  if not self.isActive then return end
  local closed = false
  if IrisType ~= nil and IrisType ~= "NULL" then
    local ok, state = pcall(function() return sg.getIrisState() end)
    closed = ok and state == "CLOSED"
  end
  if closed ~= self.closed then
    local wasClosed = self.closed
    self.closed = closed
    if wasClosed then
      for _,c in ipairs(self.protection) do gpu.set(c[1], c[2], " ") end
    end
    if closed or wasClosed then
      self.eventHorizon()
      if wasClosed then self.drawRingCells() end
    end
  end

  -- Vortex venant de l'exterieur : la porte passe au rouge
  local red = self.incoming or IncomingWormhole or (GateStatusString == "open" and GateStatusBool == false)
  red = red and true or false
  if red ~= (self.red or false) then
    self.red = red
    self.redraw()
  end

  -- Vortex ouvert : autant de chevrons allumes que de symboles, haut compris
  if GateStatusString ~= "open" then self.closing = false end
  if GateStatusString == "open" and not self.closing and not UNGateResetting then
    local count = self.incomingSize
    if GateStatusBool == true then
      local ok, address = pcall(function() return parseAddressString(sg.dialedAddress, GateType) end)
      count = ok and #address or 0
      if count < 7 then count = #DialedAddress end
    end
    local wanted = {7}
    if count and count >= 7 and count <= 9 then
      wanted = {1,2,3,4,5,6,7}
      if count >= 8 then table.insert(wanted, 8) end
      if count >= 9 then table.insert(wanted, 9) end
    end
    for _,n in ipairs(wanted) do
      if not self.chevronStates[n] then self.setChevron(n, true) end
    end
  end
end

-- Batterie vide qui clignote au centre de la porte quand l'energie est faible
local BX, BY, BW, BH = 69, 19, 24, 7

local batteryCells = nil
local function buildBattery()
  local cells = {}
  local bits = {{1,2,4,64},{8,16,32,128}}
  for row=0,BH-1 do
    for col=0,BW-1 do
      local mask = 0
      for dx=0,1 do
        for dy=0,3 do
          local x, y = col*2+dx, row*4+dy
          local body = x >= 1 and x <= 42 and y >= 2 and y <= 25
          local inside = x >= 4 and x <= 39 and y >= 5 and y <= 22
          local nub = x >= 43 and x <= 46 and y >= 9 and y <= 18
          local bar = x >= 6 and x <= 9 and y >= 7 and y <= 20 -- reste d'energie
          if (body and not inside) or nub or bar then mask = mask + bits[dx+1][dy+1] end
        end
      end
      if mask > 0 then table.insert(cells, {BX+col, BY+row, mask}) end
    end
  end
  return cells
end

local function insideBattery(c) return c[1] >= BX and c[1] < BX+BW and c[2] >= BY and c[2] < BY+BH end

function gateRingDisplay.clearBattery()
  local self = gateRingDisplay
  if not self.batteryShown then return end
  self.batteryShown = false
  if not self.isActive then return end
  gpu.setBackground((self.eventHorizonState and not self.closed) and self.horizonColor or 0x000000)
  gpu.fill(BX, BY, BW, BH, " ")
  gpu.setBackground(0x000000)
  if self.closed then
    for _,c in ipairs(self.protection) do
      if insideBattery(c) then
        gpu.setForeground(c[4])
        gpu.set(c[1], c[2], unicode.char(0x2800 + c[3]))
      end
    end
    gpu.setForeground(0xFFFFFF)
  else
    self.centerDot()
  end
end

function gateRingDisplay.battery(low)
  local self = gateRingDisplay
  if not self.isActive then self.batteryShown = false return end
  local open = GateStatusString == "open"
  local dialing = not open and (ComputerDialingInterlocked or DialingInterlocked or GateStatusString == "dialing")
  if not dialing and not open then
    -- un symbole compose au DHD reste affiche : on ne le recouvre pas
    local ok, address = pcall(function() return sg.dialedAddress end)
    dialing = ok and address ~= nil and address ~= "[]"
  end
  if dialing then
    self.clearBattery()
    return
  end
  if not low or computer.uptime() % 1.2 >= 0.7 then
    self.clearBattery()
    return
  end
  if not batteryCells then batteryCells = buildBattery() end
  local open = self.eventHorizonState and not self.closed
  gpu.setBackground(open and self.horizonColor or 0x000000)
  gpu.fill(BX, BY, BW, BH, " ")
  gpu.setForeground(open and 0xFFFFFF or 0xFF0000)
  for _,c in ipairs(batteryCells) do gpu.set(c[1], c[2], unicode.char(0x2800 + c[3])) end
  gpu.setForeground(0xFFFFFF)
  gpu.setBackground(0x000000)
  self.batteryShown = true
end

-- Grandes lettres (3 x 5 pixels) pour l'etat de la porte
local Font = {
  A={"010","101","111","101","101"}, C={"111","100","100","100","111"},
  E={"111","100","110","100","111"}, I={"111","010","010","010","111"},
  M={"101","111","111","101","101"}, N={"110","101","101","101","101"},
  O={"111","101","101","101","111"}, P={"111","101","111","100","100"},
  R={"110","101","110","101","101"}, S={"111","100","111","001","111"},
  T={"111","010","010","010","010"}, U={"101","101","101","101","111"},
  V={"101","101","101","101","010"}, X={"101","101","010","101","101"},
}

local function bigText(y, text)
  local width = -1
  for n=1,#text do width = width + (text:sub(n,n) == " " and 2 or 4) end
  local x = 81 - math.floor(width/2)
  if width > 59 then x = 47 end
  for n=1,#text do
    local letter = Font[text:sub(n,n)]
    if letter then
      for row=0,2 do
        for col=1,3 do
          local top = letter[row*2+1] and letter[row*2+1]:sub(col,col) == "1"
          local bottom = letter[row*2+2] and letter[row*2+2]:sub(col,col) == "1"
          local char = " "
          if top and bottom then char = "█" elseif top then char = "▀" elseif bottom then char = "▄" end
          gpu.set(x + col-1, y+row, char)
        end
      end
    end
    x = x + (text:sub(n,n) == " " and 2 or 4)
  end
end

function gateRingDisplay.status()
  local self = gateRingDisplay
  if not self.isActive then return end
  self.watch()
  self.animate()
  -- le point rouge clignote au repos
  local off = computer.uptime() % 1.2 >= 0.7
  if off ~= self.dotOff then
    self.dotOff = off
    local ok, address = pcall(function() return sg.dialedAddress end)
    local idle = not self.eventHorizonState and not self.closed and not self.batteryShown and not ComputerDialingInterlocked
      and not DialingInterlocked and GateStatusString ~= "dialing" and GateStatusString ~= "open" and (not ok or address == nil or address == "[]")
    if idle then
      if off then gpu.fill(79, 22, 3, 2, " ") else self.centerDot() end
    end
  end
  local text, color = "AU REPOS", 0xFFFFFF
  if self.red then
    text, color = "ACTIVATION EXTERIEURE", 0xFF0000
  elseif GateStatusString == "open" then
    text, color = "VORTEX OUVERT", 0x00FF00
  elseif ComputerDialingInterlocked or GateStatusString == "dialing" then
    text, color = "COMPOSITION", 0xFFFF00
  end
  if text == self.lastStatus then return end
  self.lastStatus = text
  gpu.setBackground(0x000000)
  local left, size = 51, 61
  if #text > 15 then left, size = 46, 83 end
  gpu.fill(46, 39, 83, 5, " ")
  gpu.setForeground(self.red and 0xFF0000 or (GateType == "UN" and 0xFFFFFF or Theme.frame))
  gpu.set(left, 39, "╭"..string.rep("─", size-2).."╮")
  gpu.fill(left, 40, 1, 3, "│")
  gpu.fill(left+size-1, 40, 1, 3, "│")
  gpu.set(left, 43, "╰"..string.rep("─", size-2).."╯")
  gpu.setForeground(color)
  bigText(40, text)
  gpu.setForeground(0xFFFFFF)
end

function gateRingDisplay.glyphImage(glyphName, isEngaged)
  local self = gateRingDisplay
  if self.closed then return end
  self.batteryShown = false
  local xPos = 0
  local yPos = 0
  if GateType == "MW" or GateType == "PG" then
    xPos = 64
    yPos = 15
    gpu.fill(xPos, yPos, 32, 16, " ")
  elseif GateType == "UN" then
    xPos = 77
    yPos = 14
    gpu.fill(xPos, yPos, 6, 18, " ")
  end
  if (glyphName == nil and isEngaged == nil) or glyphName == "Unknown" then
    self.restoreRing()
    self.centerDot()
    return
  end
  if IncomingWormhole then return end
  if isEngaged then
    gpu.setForeground(self.onColor)
  else
    gpu.setForeground(self.offColor)
  end
  if glyphName ~= nil or glyphName ~= "" then
    local glyphImage = GlyphImages[glyphName]
    for line in glyphImage:gmatch("[^\r\n]+") do
      gpu.set(xPos, yPos, line)
      yPos = yPos + 1
    end
  end
  self.restoreRing()
  gpu.setForeground(0xFFFFFF)
end

function gateRingDisplay.traces(num, state)
  local self = gateRingDisplay
  if num ~= nil and num > 0 then self.traceStates[num] = state end
end

function gateRingDisplay.reset()
  local self = gateRingDisplay
  self.engagedChevronCount = 0
  for i,v in ipairs(self.chevronStates) do self.chevronStates[i] = false end
  for i,v in ipairs(self.traceStates) do self.traceStates[i] = 0 end
  if self.isActive then
    for i,v in ipairs(self.chevronStates) do self.setChevron(i, v) end
    for i,v in ipairs(self.traceStates) do self.traces(i, v) end
  end
end

function gateRingDisplay.eventHorizon(isOpen)
  local self = gateRingDisplay
  if isOpen == nil then isOpen = self.eventHorizonState end
  if isOpen then
    self.eventHorizonState = true
  else
    self.eventHorizonState = false
  end
  if self.isActive then
    if isOpen then gpu.setBackground(self.horizonColor) else gpu.setBackground(0x000000) end
    if self.closed then
      gpu.setBackground(0x000000)
      local kind = IrisType == "SHIELD" and "SHIELD" or "IRIS"
      if self.protectionKind ~= kind then
        self.protection, self.protectionKind = self.buildProtection(kind), kind
      end
      self.drawRingCells()
      for _,c in ipairs(self.protection) do
        gpu.setForeground(c[4])
        gpu.set(c[1], c[2], unicode.char(0x2800 + c[3]))
      end
      gpu.setForeground(0xFFFFFF)
    else
      for _,r in ipairs(self.horizonRows) do gpu.fill(r[1], r[2], r[3], 1, " ") end
      gpu.setBackground(0x000000)
      self.centerDot()
    end
    for i,v in ipairs(self.chevronStates) do self.setChevron(i, v) end
  end
end

function gateRingDisplay.setChevron(num, isEngaged)
  local self = gateRingDisplay
  local stateColor = nil
  self.chevronStates[num] = isEngaged
  
  if num == 7 and HasRedstone then
    if self.chevronStates[7] and not UNGateResetting then
      redstone.setOutput(sides[RS_Settings.WormholeOpenSide], 15)
    -- else
      -- redstone.setOutput(sides[RS_Settings.WormholeOpenSide], 0)
    end
  end

  if not self.isActive then return end
  if isEngaged then
    stateColor = self.onColor
  else
    stateColor = Theme.ring
  end
  gpu.setBackground(0x000000)
  gpu.setForeground(stateColor)
  for _,c in ipairs(self.chevCells[num]) do
    local mask = c[3]
    if isEngaged then mask = c[4] end
    if c[5] then gpu.setForeground(isEngaged and c[5] or c[6]) end
    if self.red then gpu.setForeground(isEngaged and 0xFF0000 or 0x660000) end
    gpu.set(c[1], c[2], unicode.char(0x2800 + mask))
  end
  gpu.setForeground(0xFFFFFF)
end

function gateRingDisplay.dialedChevrons(count, hideImage)
  -- if IncomingWormhole then return end
  local self = gateRingDisplay
  if count == 0 then engagedChevronCount = 0 end
  if count <= self.engagedChevronCount then return end

  if HasRedstone and not UNGateResetting then
    redstone.setOutput(sides[RS_Settings.ChevronEngagedSide], 15)
    if DialingInterlocked then
      event.timer(0.25, function() redstone.setOutput(sides[RS_Settings.ChevronEngagedSide], 0) end)
    end
  end

  -- computer.beep() -- For debug
  local glyphName = DialedAddress[count]
  if glyphName == "" then 
    if GateType == "MW" then
      glyphName = "Point of Origin"
    elseif GateType == "PG" then
      glyphName = "Subido"
    end
  end
  if editGateEntryMode and not addAddressMode then hideImage = true end
  if not hideImage then self.glyphImage(glyphName, true) end
  if count < 7 then
    self.setChevron(count, true)
    self.traces(count, 2)
  else
    if glyphName == "Point of Origin" or glyphName == "Glyph 17" or glyphName == "Subido" then
      self.setChevron(7, true)
      self.traces(7, 2)
    else
      self.setChevron(count+1, true)
      self.traces(count+1, 2)
    end
  end
  self.engagedChevronCount = self.engagedChevronCount + 1
end

function gateRingDisplay.UNreset()
  if UNGateResetting then
    return
  end
  UNGateResetting = true
  -- while true do
    -- os.sleep()
    -- local status = sg.getGateStatus()
    -- if status == "dialing" or status == "failing" then break end
  -- end
  local self = gateRingDisplay
  alert("RÉINITIALISATION DE LA PORTE", 1)
  local sequence = {[1]=7,[2]=1,[3]=2,[4]=3,[5]=8,[6]=9,[7]=4,[8]=5,[9]=6}
  local pos = 1
  while UNGateResetting do
    local status,_ = sg.getGateStatus()
    if pos > 9 then pos = 1 end
    self.setChevron(sequence[pos], true)
    os.sleep()
    self.setChevron(sequence[pos], false)
    pos = pos + 1
  end
  self.setChevron(sequence[pos], false)
  alert("PORTE RÉINITIALISÉE", 1)
end
-- End of Gate Ring Display --------------------------------------------------------

-- Alerte lumineuse et page d'accueil (ajouts) --------
Alerte = {actif=true, rythme=2, couleur=14, bips=false, allume=false, test=0, fenetre=false}
Alerte.couleurs = {"BLANC","ORANGE","MAGENTA","BLEU CLAIR","JAUNE","VERT CLAIR","ROSE","GRIS",
  "GRIS CLAIR","CYAN","VIOLET","BLEU","MARRON","VERT","ROUGE","NOIR"}
Alerte.rythmes = {{"RAPIDE",0.1},{"NORMAL",0.25},{"LENT",0.7}}

function Alerte.charger()
  local f = io.open("alerte.cfg", "r")
  if not f then return end
  local a, r, c, b = f:read("*a"):match("(%d+) (%d+) (%d+) (%d+)")
  f:close()
  if a then
    Alerte.actif, Alerte.bips = a == "1", b == "1"
    Alerte.rythme = math.max(1, math.min(3, tonumber(r)))
    Alerte.couleur = math.max(0, math.min(15, tonumber(c)))
  end
end

function Alerte.sauver()
  local f = io.open("alerte.cfg", "w")
  if not f then return false end
  f:write((Alerte.actif and 1 or 0).." "..Alerte.rythme.." "..Alerte.couleur.." "..(Alerte.bips and 1 or 0))
  f:close()
  return true
end

function Alerte.disponible()
  return HasRedstone and redstone.setBundledOutput ~= nil
end

function Alerte.sortie(valeur)
  if not Alerte.disponible() then return end
  local reglages = require("misterart_reglages")
  Alerte.face = Alerte.face or reglages.lire().faces.alerte
  reglages.envoyer(redstone, Alerte.face, {[Alerte.couleur] = valeur})
end

function Alerte.eteindre()
  if Alerte.allume then Alerte.sortie(0) Alerte.allume = false end
end

-- Appelee en permanence : clignote seulement si le vortex vient de l'exterieur
function Alerte.maj()
  local maintenant = computer.uptime()
  local exterieur = gateRingDisplay.incoming or IncomingWormhole
    or (GateStatusString == "open" and GateStatusBool == false)
  local veut = false
  if (Alerte.actif and exterieur) or maintenant < Alerte.test then
    veut = math.floor(maintenant / Alerte.rythmes[Alerte.rythme][2]) % 2 == 0
  end
  if veut ~= Alerte.allume then
    Alerte.allume = veut
    Alerte.sortie(veut and 255 or 0)
    if veut and Alerte.bips then computer.beep(880, 0.05) end
  end
end

function Alerte.dessiner()
  local r = Alerte.rythmes[Alerte.rythme][1]
  gpu.fill(41, 2, 80, 30, " ")
  gpu.set(41, 4, "╔"..string.rep("═", 78).."╗")
  gpu.set(41, 28, "╚"..string.rep("═", 78).."╝")
  gpu.fill(41, 5, 1, 23, "║")
  gpu.fill(120, 5, 1, 23, "║")
  gpu.set(68, 6, "R É G L A G E   D E   L ' A L E R T E")
  gpu.set(46, 8, "Lumière clignotante lors d'une activation extérieure uniquement.")
  gpu.set(46, 11, "Alerte :")
  gpu.set(46, 14, "Rythme :")
  gpu.set(46, 17, "Couleur du fil :")
  gpu.set(46, 20, "Bips sonores :")
  local function choix(nom, y, texte, action)
    if buttons[nom] then buttons[nom]:hide() end
    buttons[nom] = Button.new(66, y, 16, 3, texte, action)
    buttons[nom]:display()
  end
  choix("alerteActif", 10, Alerte.actif and "ACTIVÉE" or "COUPÉE", function()
    Alerte.actif = not Alerte.actif Alerte.dessiner() end)
  choix("alerteRythme", 13, r, function()
    Alerte.rythme = Alerte.rythme % 3 + 1 Alerte.dessiner() end)
  choix("alerteCouleur", 16, Alerte.couleurs[Alerte.couleur+1], function()
    Alerte.eteindre() Alerte.couleur = (Alerte.couleur + 1) % 16 Alerte.dessiner() end)
  if buttons.alertePrec then buttons.alertePrec:hide() end
  buttons.alertePrec = Button.new(84, 16, 3, 3, "◄", function()
    Alerte.eteindre() Alerte.couleur = (Alerte.couleur - 1) % 16 Alerte.dessiner() end)
  buttons.alertePrec:display()
  if buttons.alerteSuiv then buttons.alerteSuiv:hide() end
  buttons.alerteSuiv = Button.new(89, 16, 3, 3, "►", function()
    Alerte.eteindre() Alerte.couleur = (Alerte.couleur + 1) % 16 Alerte.dessiner() end)
  buttons.alerteSuiv:display()
  choix("alerteBips", 19, Alerte.bips and "OUI" or "NON", function()
    Alerte.bips = not Alerte.bips Alerte.dessiner() end)
  if not Alerte.disponible() then
    gpu.set(46, 23, "Attention : il faut une carte redstone de niveau 2 pour les lumières.")
  end
  if buttons.alerteTest then buttons.alerteTest:hide() end
  buttons.alerteTest = Button.new(46, 24, 0, 3, "▶ TESTER L'ALERTE", function()
    Alerte.test = computer.uptime() + 5 end)
  buttons.alerteTest:display()
  if buttons.alerteOk then buttons.alerteOk:hide() end
  buttons.alerteOk = Button.new(98, 24, 0, 3, "✔ ENREGISTRER", function()
    Alerte.test = 0
    local ok = Alerte.sauver()
    mainInterface()
    alert(ok and "RÉGLAGE ENREGISTRÉ" or "ENREGISTREMENT IMPOSSIBLE", ok and 1 or 2)
  end)
  buttons.alerteOk:display()
end

function Alerte.ouvrir()
  clearDisplay()
  if HelpWindow.visible then HelpWindow.visible = false end
  Alerte.fenetre = true
  Alerte.dessiner()
end

-- Fenêtre des E2PZ (ajout LeMisterart et IA Claude) --------------------------
E2pz = {ouvert=false}

function E2pz.fermer()
  if not E2pz.ouvert then return end
  E2pz.ouvert = false
  if E2pz.minuterie then event.cancel(E2pz.minuterie) E2pz.minuterie = nil end
  for _,nom in ipairs({"e2pzBasculer", "e2pzFermer"}) do
    if buttons[nom] then buttons[nom]:hide() buttons[nom] = nil end
  end
  package.loaded.misterart_e2pz_dessins = nil     -- rend la mémoire
end

function E2pz.dessiner(etat)
  local M = require("misterart_e2pz")
  for _,nom in ipairs({"e2pzBasculer", "e2pzFermer"}) do
    if buttons[nom] then buttons[nom]:hide() end
  end
  E2pz.signature = M.signature(etat)
  M.dessiner(gpu, etat)
  M.mesurer(etat)
  M.consommation(gpu, etat)
  local function bouton(nom, x, largeur, texte, fond, action)
    local reste = largeur - 2 - unicode.len(texte)
    local label = string.rep(" ", reste//2)..texte..string.rep(" ", reste - reste//2)
    gpu.setBackground(fond) gpu.fill(x, 37, largeur, 3, " ")
    buttons[nom] = Button.new(x, 37, largeur, 3, label, action, false)
    buttons[nom]:display()
    gpu.setBackground(0x000000)
  end
  if etat and not etat.mouvement then
    bouton("e2pzBasculer", 64, 34, etat.engage and "Désengager les E2PZ" or "Engager les E2PZ",
      etat.engage and 0x990000 or 0x009200, function() M.basculer() end)
  end
  bouton("e2pzFermer", 105, 13, "Fermer", 0x2D2D2D, function() mainInterface() end)
end

function E2pz.suivre()                   -- toutes les demi-secondes
  if not E2pz.ouvert then return end
  local secu = package.loaded.misterart_securite
  if secu and secu.mode then return end  -- fenêtre du mot de passe affichée
  local M = require("misterart_e2pz")
  local etat = M.lire()
  if M.signature(etat) ~= E2pz.signature then E2pz.dessiner(etat)
  else M.mesurer(etat) M.consommation(gpu, etat) end
end

function E2pz.ouvrir()
  clearDisplay()
  if HelpWindow.visible then HelpWindow.visible = false end
  Alerte.fenetre = true                  -- une activation extérieure referme la fenêtre
  E2pz.ouvert = true
  E2pz.dessiner(require("misterart_e2pz").lire())
  E2pz.minuterie = event.timer(0.5, function() pcall(E2pz.suivre) end, math.huge)
end

-- Page d'accueil (image fixe, sans animation) --------------------------------
Accueil = {actif=false}

-- Fin des ajouts --------------------------------------------------------------

-- Carnet d'adresses partagé sur une disquette ----------------------------------
Carnet = {base={}}
local function texte(v)                  -- écriture toujours dans le même ordre
  if type(v) ~= "table" then return type(v)..":"..tostring(v) end
  local cles = {}
  for k in pairs(v) do cles[#cles+1] = k end
  table.sort(cles, function(a, b) return tostring(a) < tostring(b) end)
  local t = {}
  for _,k in ipairs(cles) do t[#t+1] = tostring(k).."="..texte(v[k]) end
  return "{"..table.concat(t, ",").."}"
end
local function textes(liste)
  local t = {}
  for i,v in ipairs(liste) do t[i] = texte(v) end
  return t
end
local function pareil(a, b) return table.concat(a, "\n") == table.concat(b, "\n") end

function Carnet.trouver()                -- la disquette (jamais le disque de l'ordinateur)
  local ok, chemin = pcall(function()
    local liste = {}
    for a in component.list("filesystem") do
      if a ~= computer.getBootAddress() and a ~= computer.tmpAddress() then
        local p = component.proxy(a)
        if not p.isReadOnly() and p.spaceTotal() <= 600*1024 then liste[#liste+1] = a end
      end
    end
    table.sort(liste)
    for _,a in ipairs(liste) do
      for proxy, point in filesystem.mounts() do
        if proxy.address == a then return (point:gsub("/$", "")) end
      end
    end
  end)
  Carnet.fichier = ok and chemin and (chemin.."/carnet_stargate.ff") or nil
end

local function lire()
  local f = Carnet.fichier and io.open(Carnet.fichier, "r")
  if not f then return nil end
  f:close()
  local garde = gateEntries
  gateEntries = {}
  local ok = pcall(dofile, Carnet.fichier)
  local lu = gateEntries
  gateEntries = garde
  if ok then return lu end
end

local function ecrire()
  local tmp = Carnet.fichier..".tmp"
  local f = io.open(tmp, "w")
  if not f then return end
  for _,v in ipairs(gateEntries) do f:write("GateEntry"..serialization.serialize(v).."\n") end
  f:close()
  filesystem.remove(Carnet.fichier)
  filesystem.rename(tmp, Carnet.fichier)
  Carnet.base = textes(gateEntries)
end

local function adopter(liste)            -- garde la même adresse sélectionnée
  local i = GateEntriesWindow.selectedIndex
  local choisie = i and gateEntries[i] and texte(gateEntries[i])
  gateEntries = liste
  if choisie then
    GateEntriesWindow.selectedIndex = 0
    for j,v in ipairs(liste) do
      if texte(v) == choisie then GateEntriesWindow.selectedIndex = j break end
    end
  end
end

function Carnet.ouvrir()                 -- au démarrage
  Carnet.trouver()
  if not Carnet.fichier then return end
  local commun = lire()
  if commun then
    local premiere = not filesystem.exists(shell.getWorkingDirectory().."/carnet_rejoint")
    local ajouts = 0
    if premiere then                     -- on n'oublie pas les adresses de cet ordinateur
      local connues = {}
      for _,v in ipairs(commun) do connues[texte({v.name, v.gateAddress})] = true end
      for _,v in ipairs(gateEntries) do
        if not connues[texte({v.name, v.gateAddress})] then
          commun[#commun+1] = v
          ajouts = ajouts + 1
        end
      end
    end
    gateEntries = commun
    Carnet.base = textes(commun)
    if ajouts > 0 then ecrire() end
  elseif not filesystem.exists(Carnet.fichier) then
    ecrire()
  else
    Carnet.fichier = nil                 -- carnet illisible : on n'y touche pas
    return
  end
  local m = io.open("carnet_rejoint", "w")
  if m then m:write("oui") m:close() end
end

function Carnet.publier()                -- avant chaque enregistrement
  if not Carnet.fichier then return end
  local moi = textes(gateEntries)
  if pareil(moi, Carnet.base) then return end   -- rien changé ici
  local commun = lire()
  if not commun or pareil(textes(commun), Carnet.base) then ecrire() return end
  -- les deux ont changé : on applique seulement mes changements au carnet
  local reste = {}
  for _,t in ipairs(moi) do reste[t] = (reste[t] or 0) + 1 end
  local retire = {}
  for _,t in ipairs(Carnet.base) do
    if (reste[t] or 0) > 0 then reste[t] = reste[t] - 1 else retire[t] = (retire[t] or 0) + 1 end
  end
  local ajouts = {}
  for i,t in ipairs(moi) do
    if (reste[t] or 0) > 0 then reste[t] = reste[t] - 1 ajouts[#ajouts+1] = gateEntries[i] end
  end
  local resultat, k = {}, 1
  for _,v in ipairs(commun) do
    local t = texte(v)
    if (retire[t] or 0) > 0 then
      retire[t] = retire[t] - 1
      if ajouts[k] then resultat[#resultat+1] = ajouts[k] k = k + 1 end
    else
      resultat[#resultat+1] = v
    end
  end
  for j=k,#ajouts do resultat[#resultat+1] = ajouts[j] end
  adopter(resultat)
  ecrire()
end

function Carnet.synchroniser()           -- toutes les 2 secondes
  if not Carnet.fichier or Accueil.actif or editGateEntryMode or addAddressMode
    or manualAdrEntryMode or dialerAdrEntryMode or ComputerDialingInterlocked then return end
  local commun = lire()
  if not commun or pareil(textes(commun), Carnet.base) then return end
  adopter(commun)
  Carnet.base = textes(commun)
  GateEntriesWindow.update()
end

-- Event Section -------------------------------------------------------------------
local EventListeners = {
  stargate_spin_chevron_engaged = event.listen("stargate_spin_chevron_engaged", function(_, _, caller, num, lock, glyph)
    if Accueil.actif then return end
    if not ComputerDialingWithDHD then
      if ComputerDialingInterlocked then
        if HasRedstone then
          redstone.setOutput(sides[RS_Settings.ChevronEngagedSide], 0)
          -- event.timer(0.5, function() redstone.setOutput(sides[RS_Settings.ChevronEngagedSide], 0) end)
        end
        
        if lock then
          alert("CHEVRON "..math.floor(num).." VERROUILLÉ", 1)
          if not AbortingDialing then sg.engageGate() end
          if not caller then os.sleep() end
        else
          if (num) < 7 then
          else
          end        
          if not caller then os.sleep() end
          if not AbortingDialing then 
            alert("CHEVRON "..math.floor(num).." ENCLENCHÉ", 0)
            dialNext(num)
          end
        end
      else
        -- os.sleep(0.1)
        local status, err = xpcall(glyphListWindow.showAddress, debug.traceback)
        if err ~= nil then ErrorMessage = err end
        HadNoError = status
        -- glyphListWindow.showAddress()
      end
    end
  end),
  
  stargate_dhd_chevron_engaged = event.listen("stargate_dhd_chevron_engaged", function(_, _, caller, num, lock, glyph)
    if Accueil.actif then return end
    if not ComputerDialingWithDHD then
      local status, err = xpcall(glyphListWindow.showAddress, debug.traceback)
      if err ~= nil then ErrorMessage = err end
      HadNoError = status
    end
  end),
  
  stargate_incoming_wormhole = event.listen("stargate_incoming_wormhole", function(_, _, caller, dialedAddressSize)
    AddressBuffer = {}

    if IncomingWormhole == false then
      IncomingWormhole = true
      gateRingDisplay.incomingSize = dialedAddressSize
      gateRingDisplay.incoming = true
      if Alerte.fenetre and not Accueil.actif then mainInterface() end
      if ComputerDialingInterlocked then
        IncomingWormholeAbortDialing()
      end
      if IrisSettings.AutoCloseIris == true then IrisSettings.regler(true) end
      if HasRedstone then
        redstone.setOutput(sides[RS_Settings.WormholeOpenSide], 15)
      end
      alert("ACTIVATION EXTÉRIEURE", 2)
      if gateRingDisplay.isActive then
        gateRingDisplay.glyphImage()
        gateRingDisplay.reset()
        for i=1,dialedAddressSize do gateRingDisplay.chevronStates[i] = true end
        for i,v in ipairs(gateRingDisplay.chevronStates) do 
          if i > 6 and i < dialedAddressSize then
            gateRingDisplay.setChevron(i+1, v)
          elseif i == dialedAddressSize then
           gateRingDisplay.setChevron(7, v)
          else
            gateRingDisplay.setChevron(i, v)
          end
          os.sleep(0.25)
        end
      end
      updateButtons()
      os.sleep(3)
      IncomingWormhole = false
    end
  end),

  stargate_open = event.listen("stargate_open", function(_, _, caller, isInitiating)
    if Accueil.actif then return end
    gateRingDisplay.closing = false
    local status, err = xpcall(function()
      WormholeConnected = true
      event.timer(0.05, function() gateRingDisplay.eventHorizon(true) end)
      -- gateRingDisplay.eventHorizon(true)
      if isInitiating then
        finishDialing()
        updateHistory()
      end
      if DialingInterlocked then DialingInterlocked = false end
      glyphListWindow.locked = false
      glyphListWindow.display()
      os.sleep(1)
    end, debug.traceback)
    if err ~= nil then ErrorMessage = err end
    HadNoError = status 
  end),
  
  stargate_wormhole_stabilized = event.listen("stargate_wormhole_stabilized", function(_, _, caller, isInitiating)
    local status, err = xpcall(function()
      -- if dialerAdrEntryMode then
        -- event.timer(0.5, function()
          -- sg.disengageGate()
          -- dialerAdrEntryMode = false
        -- end)
      -- end
      if isInitiating and IrisSettings.AutoCloseIris then IrisSettings.regler(false) end
      if isInitiating and OutgoingIDC ~= nil then
        event.timer(1.5, function()
          alert("Envoi du code",1)
          os.sleep(0.5)
          if OutgoingIDC then sg.sendIrisCode(tostring(math.floor(OutgoingIDC))) end -- le mod attend du texte
        end)
      end
    end, debug.traceback)
    if err ~= nil then ErrorMessage = err end
    HadNoError = status 
  end),

  stargate_close = event.listen("stargate_close", function(_, _, caller, reason)
    local status, err = xpcall(function()
      gateRingDisplay.incoming = false
      gateRingDisplay.closing = true
      if HasRedstone then
        redstone.setOutput(sides[RS_Settings.WormholeOpenSide], 0)
      end
      if Accueil.actif then return end

      if not addAddressMode then
        -- if glyphListWindow.selectedGlyphs[#glyphListWindow.selectedGlyphs] < 1 then
          -- table.remove(glyphListWindow.selectedGlyphs) -- Redundant?
        -- end
        glyphListWindow.locked = false
        glyphListWindow.display()
      end
      gateRingDisplay.reset()
      os.sleep(1.5)
      alert("VORTEX FERMÉ", 1)
      gateRingDisplay.eventHorizon(false)
    end, debug.traceback)
    if err ~= nil then ErrorMessage = err end
    HadNoError = status
  end),

  stargate_wormhole_closed_fully = event.listen("stargate_wormhole_closed_fully", function(_, _, caller, isInitiating)
    if IrisSettings.AutoCloseIris then IrisSettings.regler(true) end   -- MANUEL : on ne touche à rien
    OutgoingWormhole = false
    if GateType == "UN" then
      gateRingDisplay.UNreset()
    end
    updateButtons()
  end),

  stargate_failed = event.listen("stargate_failed", function(_, _, caller, reason)
    if Accueil.actif then return end
    gateRingDisplay.incoming = false
    if reason == nil then return end
    if not AbortingDialing and not DHD_AdrEntryMode and not ComputerDialingWithDHD then
      if reason == "address_malformed" then
        alert("CONNEXION IMPOSSIBLE", 3)
      elseif reason == "not_enough_power" then
        alert("ÉNERGIE INSUFFISANTE", 3)
      elseif reason == "aborted" then
        alert("ANNULÉ PAR LA TÉLÉCOMMANDE", 2)
      end
    end
    if GateType == "UN" and reason ~= "aborted" then
      gateRingDisplay.UNreset()
    end
    if ComputerDialingWithDHD then
      if reason == "address_malformed" then
        alert("ÉCHEC : VÉRIFIEZ LE CRISTAL DE SYMBOLES DU DHD", 3)
      elseif reason == "dhd_not_connected" then
        alert("LE DHD N'EST PAS RELIÉ À LA PORTE",3)
      end
    end
    if not editGateEntryMode then gateRingDisplay.glyphImage() end
    if DHD_AdrEntryMode then gateRingDisplay.glyphImage() end
    gateRingDisplay.reset()
    if DialingInterlocked then DialingInterlocked = false end
    finishDialing()
    if not dialerAdrEntryMode and not DHD_AdrEntryMode then
      glyphListWindow.locked = false
      glyphListWindow.display()
    end
    if DHD_AdrEntryMode and not GoodAddress and #glyphListWindow.selectedGlyphs > 0 then
      if #glyphListWindow.selectedGlyphs >= 6 then
        local allGood = true
        for i,v in ipairs(glyphListWindow.selectedGlyphs) do
          if v < 1 then
            allGood = false
            break
          end
        end
        GoodAddress = allGood
      end
      if not GoodAddress then
        alert("Adresse non valide", 2)
      end
    end
    if AbortingDialing then AbortingDialing = false end
  end),

  modem_message = event.listen("modem_message", function(_, _, sender, port, _, msg)
    if port == ModemIDCPort and tonumber(msg) ~= nil then
      local code = tonumber(msg)
      if IDC == code then
        if sg.getIrisState() == "CLOSED" then
          sg.toggleIris()
          modem.send(sender, ModemIDCPort, "Code OK !")
        else
          if IrisType == "SHIELD" then
            modem.send(sender, ModemIDCPort, "Bouclier inactif !")
          else
            modem.send(sender, ModemIDCPort, "Iris ouvert !")
          end
        end
      elseif IDC ~= code and sg.getIrisState() == "CLOSED" then
        modem.send(sender, ModemIDCPort, "Code faux !")
      end
    end
  end),
  
  received_code = event.listen("received_code", function(_, _, _, code)
    code = tonumber(code) or -1 -- le mod envoie le code en texte
    if IDC == code then
      if sg.getIrisState() == "CLOSED" then
        sg.toggleIris()
        sg.sendMessageToIncoming("Code OK !")
      else
        if IrisType == "SHIELD" then
          sg.sendMessageToIncoming("Bouclier inactif !")
        else
          sg.sendMessageToIncoming("Iris ouvert !")
        end
      end
    elseif IDC ~= code and sg.getIrisState() == "CLOSED" then
      sg.sendMessageToIncoming("Code faux !")
    end
  end),

  code_respond = event.listen("code_respond", function(_, _, caller, msg)
    msg = string.sub(msg, 1, -3)
    alert(msg, 2)
    OutgoingIDC = nil
  end),

  key_down = event.listen("key_down", function(_, keyboardAddress, chr, code, playerName)
    if _G.misterartPorteCachee then return end
    if Ecran.autreClavier(keyboardAddress) then return end
    User = playerName
    table.insert(keyCombo, code)
    if #keyCombo > 1 and (keyCombo[1] == 29 and keyCombo[2] == 16) and isAuthorized(User, AdminOnlySettings.Quit) then -- Ctrl+Q to Completely Exit
      if _G.agsKioskMode then _G.agsKioskMode = false end
      WasCanceled = true
      MainLoop = false
    end
    if Accueil.actif then return end
    if code == 201 then GateEntriesWindow.increment(-1) end -- PgUp
    if code == 209 then GateEntriesWindow.increment(1) end  -- PgDn
  end),

  key_up = event.listen("key_up", function(_, keyboardAddress, chr, code, playerName)
    if _G.misterartPorteCachee then return end
    if Ecran.autreClavier(keyboardAddress) then return end
    keyCombo = {}
    if Accueil.actif then return end
    if code == 59 and not HelpButton.disabled then -- Toggles the instructions if F1 is pressed then released
      HelpWindow.toggle()
    end
    if code == 88 then toggleDebugMode() end -- F12 to toggle debug
    if code == 62 and not screen.isTouchModeInverted() then
      alert("MODE ÉCRAN TACTILE ACTIVÉ", 1)
      screen.setTouchModeInverted(true)
    elseif code == 62 and screen.isTouchModeInverted() then
      alert("MODE ÉCRAN TACTILE DÉSACTIVÉ", 1)
      screen.setTouchModeInverted(false)
    end
    if code == 65 then -- F7 Key
      DialingPaused = not DialingPaused
      if DialingPaused then
        alert("Composition en pause", 2)
      elseif not DialingPaused then
        alert("Composition reprise", 2)
      end
    end
    if code == 66 and component.isAvailable("dhd") then component.dhd.pressBRB() end -- F8 Key For Debug
    User = ""
  end),

  touch = event.listen("touch", function(_, screenAddress, x, y, button, playerName)
    if _G.misterartPorteCachee then return end
    if Ecran.autre(screenAddress) then return end
    if Accueil.actif then return end
    local status, err = xpcall(function()
      User = playerName
      term.setCursor(0,0)
      if DebugMode then
        gpu.fill(150, 43, 10, 1, " ") -- For Debug
        gpu.set(150, 43, x..", "..y)  -- For Debug
      end
      if button == 0 then
        for i,v in ipairs(ActiveButtons) do
          if v:touch(x,y) then break end
        end
        glyphListWindow.touch(x, y)
        GateEntriesWindow.touch(x, y)
      end
      User = ""
    end, debug.traceback)
    if err ~= nil then ErrorMessage = err end
    HadNoError = status 
  end),

  scroll = event.listen("scroll", function(_, screenAddress, x, y, direction, playerName)
    if _G.misterartPorteCachee then return end
    if Ecran.autre(screenAddress) then return end
      if Accueil.actif then return end
      GateEntriesWindow.increment(direction*-1)
  end),

  -- component_unavailable = event.listen("component_unavailable", function(_, componentString)
    -- if componentString == "stargate" then
      -- alert(componentString, 3)
      -- error("Stargate Has Been Disconnected")
      -- ErrorMessage = "Stargate Has Been Disconnected"
      -- HadNoError = false
      -- while MainLoop do 
        -- MainLoop = false
      -- end
    -- end
  -- end),

  misterart_fermer = event.listen("misterart_fermer", function()   -- bouton « × » en haut à droite
    if not _G.misterartPorteCachee then QuitButton.func() end
  end),
  misterart_reprise = event.listen("misterart_reprise", function()   -- retour depuis la barre : tout redessiner
    gpu.setForeground(0xFFFFFF) gpu.setBackground(0x000000)
    gpu.fill(1, 1, 160, 50, " ")
    gpu.set(1, 2,  "╔╡Adresses╞═══════════════╡Historique╞╗")
    gpu.set(1, 40, "╚═════════════════════════════════════╝")
    gpu.fill(1, 3, 1, 37, "║")
    gpu.fill(39, 3, 1, 37, "║")
    GateEntriesWindow.update()
    HelpWindow.visible = false
    HelpButton:display()
    glyphListWindow.glyphType = nil          -- redessine aussi le cadre des symboles
    mainInterface()
    displayInfoCenter()
    CloseGateButton:display()
    displaySystemStatus()
    if IrisType ~= nil and IrisType ~= "NULL" then IrisToggleButton:display() IrisSettings.montrer() end
    if sg.dialedAddress ~= nil and sg.dialedAddress ~= "[]" then
      glyphListWindow.showAddress()
      for i in ipairs(DialedAddress) do gateRingDisplay.dialedChevrons(i, true) end
    end
  end),

  interruptedEvent = event.listen("interrupted", function()
    if _G.misterartPorteCachee then return end
    if isAuthorized(User, AdminOnlySettings.Quit) then
      wasTerminated = true
      MainLoop = false
    end
  end),
}
-- End of Event Section ------------------------------------------------------------

-- Buttons -------------------------------------------------------------------------
buttons.dialButton = Button.new(41, 2, 0, 3, "Composer", function()
  local gateEntry = nil
  if GateEntriesWindow.mode == "database" then
    gateEntry = gateEntries[GateEntriesWindow.selectedIndex]
  elseif GateEntriesWindow.mode == "history" then
    gateEntry = historyEntries[GateEntriesWindow.selectedIndex]
  end
  if AdminOnlySettings.AdminCanForceDialDHD and isAuthorized(User) and keyCombo[1] == 29 then
    ForceDialDHD = true
  end
  if not gateEntry.AdminOnly then
    dialAddress(gateEntry)
  elseif isAuthorized(User) then
    AdminDialed = (gateEntry.AdminOnly)
    dialAddress(gateEntry)
  end
end)
buttons.editButton = Button.new(64, 2, 0, 3, "Modifier", function()
  local gateEntry = gateEntries[GateEntriesWindow.selectedIndex]
  if gateEntry ~= nil then
    if isAuthorized(User, AdminOnlySettings.EditEntry) then
      if not gateEntry.AdminOnly then
        editGateEntry(GateEntriesWindow.selectedIndex)
      elseif isAuthorized(User) then
        editGateEntry(GateEntriesWindow.selectedIndex)
      end
    end
  else
    alert("SÉLECTIONNEZ UNE ADRESSE À MODIFIER", 2)
  end
end)
buttons.renameButton = Button.new(47, 5, 23, 3, "", function()
  renameGateEntry(GateEntriesWindow.selectedIndex)
end, false)
buttons.changeEntryIDCButton = Button.new(77, 5, 11, 3, "", function()
  changeEntryIDC(GateEntriesWindow.selectedIndex)
end, false)
buttons.deleteButton = Button.new(41, 21, 0, 3, "Supprimer", function() --56
  deleteGateEntry(0)
end)
buttons.deleteYesButton = Button.new(44, 23, 0, 3, " Oui ", function()
  deleteGateEntry(1)
end, false)
buttons.deleteNoButton = Button.new(44, 25, 0, 3, " Non ", function()
  deleteGateEntry(-1)
end, false)
buttons.addEntryButton = Button.new(52, 2, 0, 3, "Ajouter", function()
  if isAuthorized(User, AdminOnlySettings.AddEntry) then
    addNewGateEntry()
  end
end)
buttons.abortDialingButton = Button.new(41, 2, 0, 3, "Annuler", function()
  abortDialing()
end)
buttons.glyphResetButton = Button.new(term.window.width-36, 40, 0, 0, "Effacer", function()
  if GateStatusBool == nil and sg.dialedAddress ~= nil and sg.dialedAddress ~= "[]" then
    DHD_AdrEntryMode = true
    alert("REMISE À ZÉRO DES CHEVRONS", 2)
    if sg.abortDialing ~= nil and GateType ~= "UN" then
      directAbortDialing()
    else
      sg.engageGate()
    end
  end
  glyphListWindow.reset()
  for i,v in ipairs(gateRingDisplay.traceStates) do gateRingDisplay.traceStates[i] = 0 end
  if gateRingDisplay.isActive then
    for i,v in ipairs(gateRingDisplay.traceStates) do gateRingDisplay.traces(i, v) end
  end
end)
buttons.dhdEntryButton = Button.new(54, 7, 0, 0, "DHD", function()
  ChildThread.dhdAddressEntry = thread.create(dhdAddressEntry)
end)
buttons.dialerEntryButton = Button.new(54, 7, 0, 0, "Télécom.", function()
  ChildThread.dialerAddressEntry = thread.create(dialerAddressEntry)
end)
buttons.manualEntryButton = Button.new(42, 7, 0, 0, "Manuel", function()
  ChildThread.manualAddressEntry = thread.create(manualAddressEntry)
end)
buttons.addressEntry_MW_Button = Button.new(41, 9, 0, 0, "Voie lactée", function()
  addressEntry("MW")
end, false)
buttons.addressEntry_UN_Button = Button.new(41, 10, 0, 0, "Universe", function()
  addressEntry("UN")
end, false)
buttons.addressEntry_PG_Button = Button.new(41, 11, 0, 0, "Pégase", function()
  addressEntry("PG")
end, false)
buttons.cancelButton = Button.new(41, 2, 0, 0, "←Retour", function() -- Button.new(41, 2, 0, 0, "Cancel", function()
  glyphListWindow.locked = false
  WasCanceled = true
  manualAdrEntryMode = false
  glyphListWindow.initialize(GateType)
  if editGateEntryMode and addAddressMode then
    editGateEntry(GateEntriesWindow.selectedIndex)
  else
    editGateEntryMode = false
    mainInterface()
  end
  addAddressMode = false
  event.timer(0.5, function() WasCanceled = false end)
end)

QuitButton = Button.new(1, 41, 0, 3, "Quitter", function()
  if isAuthorized(User, AdminOnlySettings.Quit) then
    if _G.agsKioskMode then _G.agsKioskMode = false end
    WasCanceled = true
    MainLoop = false
  end
end)
HelpButton = Button.new(11, 41, 0, 0, "Aide", function()
  HelpWindow.toggle()
end)
CloseGateButton = Button.new(18, 41, 0, 3, "Fermer", function()
  local s,f = sg.disengageGate()
  if f == "stargate_failure_wrong_end" then
    alert("IMPOSSIBLE DE FERMER UN VORTEX ENTRANT", 2)
  elseif f == "stargate_failure_not_open" then
    alert("LA PORTE N'EST PAS OUVERTE", 1)
  end
end)
IrisToggleButton = Button.new(27, 41, 0, 0, " ", function()
  if isAuthorized(User, AdminOnlySettings.ToggleIris) then
    sg.toggleIris()
  end
end)
IrisSettings.bouton = Button.new(38, 41, 0, 0, "AUTO", function()
  if isAuthorized(User, AdminOnlySettings.ToggleIris) then
    IrisSettings.AutoCloseIris = not IrisSettings.AutoCloseIris
    writeConfig()
    IrisSettings.montrer()
  end
end)
-- IDCButton = Button.new(126, 41, 0, 0, "IDC", function()
  -- alert("Sending IDC: "..tostring(OutgoingIDC), 1)
  -- sg.sendIrisCode(OutgoingIDC)
-- end)


buttons.alertButton = Button.new(76, 2, 0, 0, "Alerte", function() Alerte.ouvrir() end)
buttons.e2pzButton = Button.new(100, 2, 0, 3, "E2PZ", function() E2pz.ouvrir() end)
buttons.lockButton = Button.new(86, 2, 0, 3, "Verrouiller", function()
  package.loaded.misterart_securite.verrouiller()
end)

IrisSettings.montrer = function()
  local b = IrisSettings.bouton
  if b.visible then b:hide() end
  b.label, b.width = IrisSettings.AutoCloseIris and "AUTO" or "MANUEL", 1
  gpu.setForeground(0x000000)
  gpu.setBackground(IrisSettings.AutoCloseIris and 0x00DB00 or 0xFFDB00)
  b:display()
  gpu.setForeground(0xFFFFFF)
  gpu.setBackground(0x000000)
end

function updateButtons()
  if Accueil.actif then return end
  if GateEntriesWindow.canDial[GateEntriesWindow.selectedIndex] == true and GateStatusString == "idle" then
    buttons.dialButton:disable(false)
    -- buttons.dialButton:display()
  else
    buttons.dialButton:disable(true)
    -- if sg.abortDialing ~= nil and DialingInterlocked then
      -- buttons.dialButton:hide()
      -- buttons.abortDialingButton:display()
    -- end
  end
  if GateEntriesWindow.mode == "database" then
    buttons.editButton:disable(false)
    buttons.addEntryButton:disable(false)
  elseif GateEntriesWindow.mode == "history" then
    buttons.editButton:disable(true)
    buttons.addEntryButton:disable(true)
  end
end
-- End of Buttons ------------------------------------------------------------------

-- Help Window ---------------------------------------------------------------------
HelpWindow = {visible=false}
function HelpWindow.toggle()
  local helpMessage = {
    "COMPOSER :",
    " Choisissez une adresse dans la liste de gauche puis cliquez sur",
    " 'Composer'. Vous pouvez aussi saisir l'adresse avec les symboles de droite",
    " et terminer par le symbole d'origine, en haut de la liste.",
    " ",
    "AJOUTER UNE ADRESSE :",
    " Cliquez sur 'Ajouter' puis suivez les consignes.",
    " ",
    "MODIFIER UNE ADRESSE :",
    " Sélectionnez-la puis cliquez sur 'Modifier' pour la renommer, la",
    " supprimer ou changer ses symboles.",
    " ",
    "TOUCHES :",
    " F4 : mode écran tactile",
    " F12 : informations de diagnostic",
    " Ctrl+Q : quitter le programme",
    " Ctrl+C : forcer la fermeture",
    " ",
    "Version : "..Version
  }
  local self = HelpWindow
  self.xPos = 41
  self.yPos = 5
  self.width = 80
  self.height = 2 + #helpMessage
  if self.visible then
    self.visible = false
    mainInterface()
  elseif not self.visible then
    self.visible = true
    if E2pz.ouvert then E2pz.fermer() clearDisplay() end
    gateRingDisplay.isActive = false
    gpu.fill(self.xPos, self.yPos, self.width, self.height, " ")
    gpu.set(self.xPos, self.yPos,               "╔══════════════════════════════════════════════════════════════════════════════╗")
    gpu.set(self.xPos, self.yPos+self.height-1, "╚══════════════════════════════════════════════════════════════════════════════╝")
    gpu.fill(self.xPos, self.yPos+1, 1, self.height-2, "║")
    gpu.fill(self.xPos+self.width-1, self.yPos+1, 1, self.height-2, "║")
    for i,line in ipairs(helpMessage) do
      gpu.set(self.xPos+1, self.yPos+i, line)
    end
  end
end
-- End of Help Window --------------------------------------------------------------


-- Display Main Interface ----------------------------------------------------------
function mainInterface(shouldClear)
  E2pz.fermer()
  if shouldClear == nil then 
    clearDisplay() 
    gateRingDisplay.draw()
  end
  if glyphListWindow.glyphType ~= GateType then glyphListWindow.initialize(GateType) end
  glyphListWindow.display()
  buttons.dialButton:display()
  buttons.editButton:display()
  buttons.addEntryButton:display()
  buttons.alertButton:display()
  if component.isAvailable("zpmhub") then buttons.e2pzButton:display() end
  local secu = package.loaded.misterart_securite
  if secu and secu.actif() then
    gpu.setForeground(Theme.frame)
    buttons.lockButton:display()
    gpu.setForeground(0xFFFFFF)
    secu.placer({x=85, y=1, texte=true, couleur=Theme.frame})
  end
  Alerte.fenetre = false
  updateButtons()
  if HelpButton.disabled then HelpButton:disable(false) end
end
-- End of Display Main Interface ---------------------------------------------------


-- Initialization ------------------------------------------------------------------
local status, err = xpcall(function()
  localMWAddress = sg.stargateAddress.MILKYWAY
  localUNAddress = sg.stargateAddress.UNIVERSE
  localPGAddress = sg.stargateAddress.PEGASUS
  term.clear()
  initialLoadAddressFile()
  pcall(Carnet.ouvrir)
  Alerte.charger()
  -- (écran de chargement : Misterart OS)
  term.setCursor(1, 1)
  GateEntriesWindow.set()

  ChildThread.debugWindowThread:suspend()
  HelpWindow.visible = false
  HelpButton:display()
  glyphListWindow.initialize(GateType)
  gateRingDisplay.initialize()
  gateRingDisplay.draw()
  if sg.dialedAddress ~= nil and sg.dialedAddress ~= "[]" then
    DialedAddress = parseAddressString(sg.dialedAddress, GateType)
    glyphListWindow.showAddress()
    for i in ipairs(DialedAddress) do gateRingDisplay.dialedChevrons(i, true) end
  end
  mainInterface()
  displayInfoCenter()
  CloseGateButton:display()
  if Carnet.fichier then
    alert("CARNET PARTAGÉ ACTIVÉ", 1)
    Carnet.minuterie = event.timer(2, function() pcall(Carnet.synchroniser) end, math.huge)
  end
  Alerte.minuterie = event.timer(0.05, function() pcall(Alerte.maj) end, math.huge)

  ChildThread.gateStatusThread = thread.create(function()
    while MainLoop and HadNoError do 
      local status, err = xpcall(function()
        GateStatusString = nil
        GateStatusBool = nil
        pcall(function() GateStatusString, GateStatusBool = sg.getGateStatus() end)
        if GateStatusBool ~= nil and GateStatusBool == true then
          OutgoingWormhole = true
          if CloseGateButton.disabled then
            CloseGateButton:disable(false)
          end
        elseif not CloseGateButton.disabled then
          CloseGateButton:disable(true)
        end
        if HasRedstone then
          if GateStatusString ~= "idle" or ComputerDialingInterlocked then
            redstone.setOutput(sides[RS_Settings.GateIsActiveSide], 15)
          else
            redstone.setOutput(sides[RS_Settings.GateIsActiveSide], 0)
          end
        end
        if GateStatusString == "dialing" and not UNGateResetting and not ComputerDialingWithDHD then --and not DialingInterlocked then
          DialingInterlocked = true
          if sg.dialedAddress == "[]" then
            glyphListWindow.reset()
          end
        end
        if DialingInterlocked or ComputerDialingInterlocked then
          if not UNGateResetting and not IncomingWormhole then
            DialedAddress = parseAddressString(sg.dialedAddress, GateType)
            gateRingDisplay.dialedChevrons(#DialedAddress)
            -- glyphListWindow.insertAddress(DialedAddress)
            if buttons.glyphResetButton.visible then buttons.glyphResetButton:hide() end
            if not glyphListWindow.locked then glyphListWindow.locked = true end
            if GateStatusString == "dialing" and GateType == "UN" then
              -- glyphListWindow.insertAddress(DialedAddress)
              glyphListWindow.showAddress()
            end
          end
        end
        if GateStatusString == "idle" and not ComputerDialingInterlocked then
          if UNGateResetting then
            UNGateResetting = false
            if HasRedstone and WormholeConnected then
              redstone.setOutput(sides[RS_Settings.ExhaustVentSide], 15)
              event.timer(3.5, function()
                redstone.setOutput(sides[RS_Settings.ExhaustVentSide], 0)
              end)
            end
          end
          WormholeConnected = false
          if DialingInterlocked then
            DialingInterlocked = false
          end
          if glyphListWindow.locked and not editGateEntryMode then
            glyphListWindow.locked = false
            -- glyphListWindow.display()
          end
          if #glyphListWindow.selectedGlyphs > 0 and not buttons.glyphResetButton.visible then
            buttons.glyphResetButton:display()
          end
        end
        if GateStatusString == "dialing" and ComputerDialingInterlocked and not ComputerDialingWithDHD and not AbortingDialing then abortDialing() end -- If DHD is used while the computer is dialing, abort dialing.
      end, debug.traceback)
      if err ~= nil then ErrorMessage = err end
      HadNoError = status
      if not ComputerDialingInterlocked then pcall(function() IrisType = sg.getIrisType() end) end
      if ComputerDialingInterlocked then             -- rien à changer pendant la composition
      elseif IrisType == nil or IrisType == "NULL" then
        IrisToggleButton:hide()
        IrisSettings.bouton:hide()
      else
        -- au démarrage, ou quand on repasse en AUTO : on met le bouclier dans le bon état
        if IrisSettings.AutoCloseIris ~= IrisSettings.vu and GateStatusString then
          if IrisSettings.AutoCloseIris then IrisSettings.regler(not (GateStatusString == "open" and GateStatusBool)) end
          IrisSettings.vu = IrisSettings.AutoCloseIris
        end
        if not IrisSettings.bouton.visible or IrisSettings.bouton.label ~= (IrisSettings.AutoCloseIris and "AUTO" or "MANUEL") then
          IrisSettings.montrer()
        end
        local labelString = nil
        if IrisType == "SHIELD" then
          labelString = "Bouclier"
          IrisDurability = "∞ Bouclier ∞"
        else
          labelString = "Iris"
          IrisDurability = sg.getIrisDurability()
        end
        if not IrisToggleButton.visible or labelString ~= IrisToggleButton.label then
          IrisToggleButton:hide()
          IrisToggleButton.label = labelString
          IrisToggleButton.width = 1
          IrisToggleButton:display()
        end
      end
      freeMemoryPercent = tostring(math.floor((computer.freeMemory()/computer.totalMemory())*100)).."%"
      os.sleep(0.5)   -- traite TOUS les signaux en attente (clics, réseau), pas un seul par tour
    end
  end)

  runPlugin()

  -- Main Loop just to keep AGS alive. --
  while MainLoop and HadNoError do
    os.sleep(0.2)
  end
  
end, debug.traceback)
if err ~= nil then ErrorMessage = err end
HadNoError = status
-- Initialization End --------------------------------------------------------------


-- Closing Procedures --------------------------------------------------------------
DialingPaused = false
writeToDatabase()
while ChildThread.databaseWrite:status() ~= "dead" do end
term.clear()

-- Clean up buttons
for k,v in pairs(buttons) do
  k = nil
end
buttons = nil

-- Turn off all redstone
if Alerte.minuterie then event.cancel(Alerte.minuterie) end
if E2pz.minuterie then event.cancel(E2pz.minuterie) end
if Carnet.minuterie then event.cancel(Carnet.minuterie) end
Alerte.eteindre()
if HasRedstone then
  for i=0,5,1 do
    redstone.setOutput(i, 0)
  end
end

-- Clean up functions and variables
GateEntry = nil
HistoryEntry = nil
editGateEntry = nil

-- Clean up threads
for k,v in pairs(ChildThread) do
  if (wasTerminated or not HadNoError) and v:status() == "dead" then
    print(k..": dead already")
  else
    v:kill()
    if wasTerminated or not HadNoError then print(k..": "..v:status()) end -- For Debug
  end
end
event.cancel(ConfigPage.timer)

-- Clean up event listeners
for k,v in pairs(EventListeners) do
  if wasTerminated or not HadNoError then print("Canceling Event Listener: "..k) end -- For Debug
  event.cancel(v)
end
if wasTerminated or not HadNoError then
  print("Dialer Program Terminated")
else
  print("Dialer Program Closed")
end

-- Close Modem port if it was open
if HasModem and ModemIDCPort ~= nil then modem.close(ModemIDCPort) end

-- If error happen report the error
if ErrorMessage ~= nil then io.stderr:write(tostring(ErrorMessage)) end

-- If touch screen was on, turn it off
screen.setTouchModeInverted(false)

-- If cursor blink was off, turn it on
if not term.getCursorBlink() then term.setCursorBlink(true) end

-- Set global flag indicating AGS completed closing procedures
_G.agsProperlyClosed = true

-- End of Closing Procedures -------------------------------------------------------


--@@FIN
]==]
