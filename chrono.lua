-- Misterart OS : chronomètre de la porte (test seul, ne modifie rien). LeMisterart et IA Claude
local component = require("component")
local computer = require("computer")
local event = require("event")

if not component.isAvailable("stargate") then print("Aucune porte reliée à ce PC.") return end
local sg = component.stargate
if sg.getGateStatus() ~= "idle" then print("La porte doit être au repos. Attends puis recommence.") return end

local type_ = tostring(sg.getGateType())
local listes = {
  MILKYWAY = {"Andromeda", "Aries", "Bootes"},
  UNIVERSE = {"Glyph 1", "Glyph 2", "Glyph 3"},
  PEGASUS  = {"Acjesis", "Lenchan", "Alura"},
}
local symboles = listes[type_]
if not symboles then print("Type de porte inconnu : "..type_) return end
-- les MÊMES symboles que la première adresse enregistrée sur cette porte
local cle = ({MILKYWAY="MW", UNIVERSE="UN", PEGASUS="PG"})[type_]
local trouvee
local f = loadfile("/ags/gateEntries.ff", "t", {
  GateEntry=function(e)
    local a = e.gateAddress and e.gateAddress[cle]
    if not trouvee and a and #a >= 6 then trouvee = {nom=e.name, a=a} end
  end,
  HistoryEntry=function() end})
if f then pcall(f) end
if trouvee then
  symboles = {}
  for i=1,6 do
    local g = trouvee.a[i]
    if cle == "UN" then g = g:gsub("^G(%d)", "Glyph %1") end
    symboles[i] = g
  end
  print("Adresse testée : "..tostring(trouvee.nom))
else print("Adresse enregistrée introuvable : symboles de test") end

print("Porte : "..type_.."  -  "..#symboles.." symboles, sans ouvrir la porte")
print("Regarde l'anneau !")

local total = computer.uptime()
for i, s in ipairs(symboles) do
  local t = computer.uptime()
  local ok, a, b = pcall(sg.engageSymbol, s)
  if not ok then print("Refusé : "..tostring(a)) break end
  local recu = event.pull(30, "stargate_spin_chevron_engaged")
  if not recu then print("Pas de réponse de la porte ("..tostring(a).." "..tostring(b)..")") break end
  print(string.format("Chevron %d (%s) : %.1f secondes", i, s, computer.uptime() - t))
end
print(string.format("TOTAL : %.1f secondes", computer.uptime() - total))
os.sleep(2)
pcall(sg.abortDialing)
print("Test terminé. Fais une capture (F2).")
