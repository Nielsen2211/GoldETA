-- GoldETA: maaler hvor meget guld du tjener i timen, og hvornaar du har raad til dit maal (fx mount).
-- Farm runs: start og stop en maaling, og se hvilke spots der giver mest.
-- Samme stil som LevelETA. Er LevelETA installeret, vises maalet ogsaa i LevelETA's vindue.
local ADDON = "GoldETA"
local NAME = "GoldETA"
local PATH = "Interface\\AddOns\\GoldETA\\"
local TEX = PATH .. "Textures\\"

-- one corner shape for every box in the ETA family: Round.tga cut in nine, so the corners keep their
-- shape at any size. round(parent, layer, r, g, b, a) covers the parent with a rounded box.
local function round(parent, layer, r, g, b, a, radius)
  local rad, parts = radius or 6, {}
  for i, c in ipairs({ { 0, .25, 0, .25 }, { .75, 1, 0, .25 }, { 0, .25, .75, 1 }, { .75, 1, .75, 1 },
                       { .25, .75, 0, .25 }, { .25, .75, .75, 1 }, { 0, .25, .25, .75 }, { .75, 1, .25, .75 }, { .25, .75, .25, .75 } }) do
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetTexture(TEX .. "Round"); t:SetTexCoord(c[1], c[2], c[3], c[4]); t:SetVertexColor(r, g, b, a or 1)
    parts[i] = t
  end
  local tl, tr, bl, br, top, bot, left, right, mid = unpack(parts)
  for i = 1, 4 do parts[i]:SetSize(rad, rad) end
  tl:SetPoint("TOPLEFT"); tr:SetPoint("TOPRIGHT"); bl:SetPoint("BOTTOMLEFT"); br:SetPoint("BOTTOMRIGHT")
  top:SetPoint("TOPLEFT", tl, "TOPRIGHT"); top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
  bot:SetPoint("TOPLEFT", bl, "TOPRIGHT"); bot:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
  left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT"); left:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
  right:SetPoint("TOPLEFT", tr, "BOTTOMLEFT"); right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
  mid:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT"); mid:SetPoint("BOTTOMRIGHT", br, "TOPLEFT")
  return parts
end
local LOGO = TEX .. "Logo"
local F_SEMI = PATH .. "Fonts\\Inter-SemiBold.ttf"
local F_BOLD = PATH .. "Fonts\\Inter-Bold.ttf"

local WINDOW = 7200     -- dit guld-tempo maales over de sidste 2 timers spilletid (samme som LevelETA's XP-tempo)
local SHORT = 900       -- "sidste 15 min"
local MIN_SPAN = 600    -- mindst 10 min data foer tempoet bruges
local MIN_ZONE = 600    -- en zone skal have mindst 10 min farmtid for at komme paa listen
local DB, ADB
-- en karakter paa kontoen: dens GUID. Navn og realm duer ikke: flere karakterer kan hedde det samme
-- (Xtream Aim, Xtream Shift ...), og realm-navnet kommer ikke altid med fra spillet
local function charKey()
  local g = UnitGUID and UnitGUID("player")
  if type(g) == "string" and g ~= "" and not (issecretvalue and issecretvalue(g)) then return g end
  return (GetRealmName and GetRealmName() or "") .. "-" .. (UnitName("player") or "")
end
-- navnet, med efternavn/realm naar spillet giver det, saa to "Xtream" kan skelnes
local function charFullName()
  local n = GetUnitName and GetUnitName("player", true)
  if type(n) ~= "string" or n == "" or (issecretvalue and issecretvalue(n)) then n = UnitName("player") end
  return n
end

-- ---------- sprog ----------
local LOC = {
  en = {
    daysFull = {"Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"},
    months = {"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"},
    todayW = "Today", tomorrowW = "Tomorrow", at = "%s %02d:%02d", hm = "%dh %02dm",
    perHr = "/hr", leftTo = "%s |cff8c94a3to %s|r", of = "of", session = "Session", ready = "%s ready", readyNow = "Ready now!",
    measuring = "Measuring...", notPace = "Not at this pace", last15 = "last 15 m", inBags = "in bags",
    before = "Ready %s before level %d", after = "%s after level %d", dayFmt = "%d days", oneDay = "1 day",
    goalHead = "%s goal", viaGold = "via GoldETA", goldReady = "Gold ready",
    sessHead = "This session", net = "Net", spotsHead = "Best farm spots", runsHead = "Farm log",
    logHead = "GoldETA farm log, best gold per hour first", logLine = "%d. %s: %s/hr  (%dx, %s, best run %s/hr)", logTip = "Save a run with the same name to add it to that farm.",
    avgAll = "Average per hour, all time", noSpots = "Farm 10 min in a zone to see it here", noRuns = "No farm runs yet",
    loot = "Looted coin", vendor = "Vendor", quest = "Quests", mail = "Mail and AH", trade = "Trade", otherIn = "Other income",
    repair = "Repairs", flight = "Flights", training = "Training", ahSpend = "Auction House", buy = "Vendor buys", otherOut = "Other spending",
    farm = "Farm", graph = "Graph", graphTitle = "Gold history", income = "Income", expenses = "Expenses", netW = "Net", cumulative = "Cumulative",
    todayNet = "Today", last7 = "Last 7 days", perDay = "Per day", noHist = "Fills up as you play", nowW = "Now",
    farming = "Farming %s", paused = "Paused %s", total = "Total", coin = "Looted coin",
    itemsV = "Items, vendor value", itemsA = "Items, AH value", kills = "Kills", topLoot = "Top loot",
    pause = "Pause", resume = "Resume", stop = "Stop", saveHead = "Save farm run", save = "Save", discard = "Discard",
    runSaved = "Farm run saved: %s", runSub = "%s  ·  %s%s", lastSess = "Last session: %s", lastSub = "%s  ·  %s%s",
    sessDone = "Session: %s", bestAt = "best: %s",
    settings = "Settings", tabWindow = "Window", tabGoal = "Goal", tabTime = "Play time",
    winSec = "Window", showWin = "Show window", lock = "Lock window", showMinimap = "Minimap button", size = "Size",
    detailSec = "Details", showDetails = "Show details", showSess = "This session", showSpots = "Best farm spots", showFarms = "Farm log", fuse = "Show in LevelETA's window", countBags = "Count bag items toward goal",
    goalSec = "Goal", goalAmount = "Goal amount", goalLevel = "Compare with level", presets = "Presets",
    pMount = "Mount", pEpic = "Epic mount", pNone = "No goal", pCustom = "Own goal", goalNameW = "Name of your goal", goalExact = "Amount in gold", goldW = "Gold", rhythm = "Play time", useRhythm = "Use my play times", wake = "Play from", bed = "Play until",
    rhythmInfo = "Uses LevelETA's play times when it is installed.", goalHours = "Count in hours of farming", hoursLeft = "%s of farming",
    language = "Language: English", reset = "Reset session", close = "Done",
    standalone = "Works on its own. Fits into LevelETA's window when both are installed.",
    leFound = "LevelETA: found, the goal is shown in its window", leMissing = "LevelETA: not installed",
    aucFound = "Auctionator: found, AH prices are used", auxFound = "auxForever: found, AH prices are used", aucMissing = "No price addon (AuctionMaster, aux, Auctionator, TSM, RECrystallize), vendor prices are used", srcFound = "%s: found, AH prices are used",
    lootBtn = "Loot", lootTitle = "Loot", lootSess = "Session", lootRun = "Farm run", lootNone = "Nothing looted yet.", lootTotal = "Total", lootTip = "Everything you looted, with its value",
    tipLeft = "Left click: show or hide", tipRight = "Right click: settings", tipShift = "Shift click: start or stop farming",
    chars = "Characters", allChars = "All characters", gph = "Gold per hour", none = "none",
    gphCap = "GOLD PER HOUR", sessCap = "SESSION %s", last15Cap = "LAST 15 MIN", bagsCap = "IN BAGS", more = "More", less = "Less",
    startFarm = "Start farm", stopSave = "Stop and save", logBtn = "Farm log", aboveAvg = "%d%% above your average", belowAvg = "%d%% below your average",
    goalCap = "%s  %s / %s", lootLine = "Looted %s  ·  %d kills", collapse = "Collapse",
    charsPill = "Chars", charsTitle = "Characters", charsTotal = "Total", charsNone = "Log in with your other characters to see them here",
    charsEnough = "%d of %d characters have %s", last4 = "Last 4 hours", avgW = "avg %s", compactW = "One line window", growUpW = "Window grows upward (bottom stays put)", simpleW = "Only gold per hour", gphShort = "Gold/hr", sparkW = "Gold per hour graph",
    amFound = "AuctionMaster: found, AH prices are used", tipCompact = "Right click the window: full, compact, only gold per hour",
    expand = "Click: show or hide details",
    autoGoal = "Next goal automatically", mountDone = "You have your mount!", nextEpic = "New goal: Epic mount",
    tabDungeon = "Dungeons", dungeonSec = "Dungeon runs", autoInst = "Farm run in every dungeon", chatSum = "Run summary in chat",
    slotAlert = "Sound when an instance is free", scepterBtn = "Scepter of Celebras button", milestone = "Toast every", offW = "Off",
    recordsSec = "Records", shareSec = "Share", shareParty = "Party", shareGuild = "Guild", noRecords = "Finish a dungeon run to see your records here.",
    instHour = "Instances this hour", freeIn = "free in %s", resetHint = "Reset to save the run", savesIn = "saves in %s",
    bosses = "Bosses", runStarted = "%s: farm run started, instance %s this hour.", newPB = "new best", bestW = "best %s",
    sumLine = "%s run: %s in %s  (%s%s)", sumBoss = "Bosses: %d", topPlace = "Number %d on your top 10 for %s.",
    recBest = "New record: most gold in one run", recRate = "New record: best gold per hour", recFast = "New record: fastest full clear",
    instDone = "%s run saved: %s", slotFree = "An instance is free", slotFreeSub = "%d of %d used this hour",
    msHead = "%s this run", msSub = "after %s",
    recRuns = "Runs: %d", recMost = "Most gold", recRateW = "Best gold per hour", recFastW = "Fastest full clear", recTop = "Top runs", recBoss = "Fastest kills",
    shareRun = "GoldETA: %s run, %s in %s (%s per hour)", shareSess = "GoldETA: this session %s in %s (%s per hour)", shareAll = "GoldETA: %s earned in %s played (%s per hour)",
    scepterTip = "Shift drag to move", scepterName = "Scepter of Celebras",
  },
  da = {
    daysFull = {"Søndag","Mandag","Tirsdag","Onsdag","Torsdag","Fredag","Lørdag"},
    months = {"jan","feb","mar","apr","maj","jun","jul","aug","sep","okt","nov","dec"},
    todayW = "I dag", tomorrowW = "I morgen", at = "%s kl. %02d:%02d", hm = "%dt %02dm",
    perHr = "/t", leftTo = "%s |cff8c94a3til %s|r", of = "af", session = "Session", ready = "%s klar", readyNow = "Klar nu!",
    measuring = "Måler...", notPace = "Ikke i dette tempo", last15 = "sidste 15 m", inBags = "i taskerne",
    before = "Klar %s før level %d", after = "%s efter level %d", dayFmt = "%d dage", oneDay = "1 dag",
    goalHead = "Mål: %s", viaGold = "via GoldETA", goldReady = "Guld klar",
    sessHead = "Denne session", net = "Netto", spotsHead = "Bedste farm spots", runsHead = "Farm-log",
    logHead = "GoldETA farm-log, bedste guld pr. time først", logLine = "%d. %s: %s/t  (%dx, %s, bedste run %s/t)", logTip = "Gem et run med samme navn for at lægge det til den farm.",
    avgAll = "Gennemsnit pr. time, i alt", noSpots = "Farm 10 min i en zone for at se den her", noRuns = "Ingen farm runs endnu",
    loot = "Looted coin", vendor = "Vendor", quest = "Quests", mail = "Mail og AH", trade = "Handel", otherIn = "Anden indtægt",
    repair = "Reparation", flight = "Flyveture", training = "Træning", ahSpend = "Auction House", buy = "Køb hos vendor", otherOut = "Andre udgifter",
    farm = "Farm", graph = "Graf", graphTitle = "Guldhistorik", income = "Indtægt", expenses = "Udgifter", netW = "Netto", cumulative = "Samlet",
    todayNet = "I dag", last7 = "Sidste 7 dage", perDay = "Pr. dag", noHist = "Fyldes op, mens du spiller", nowW = "Nu",
    farming = "Farmer %s", paused = "Pause %s", total = "I alt", coin = "Looted coin",
    itemsV = "Items, vendor-pris", itemsA = "Items, AH-pris", kills = "Kills", topLoot = "Bedste loot",
    pause = "Pause", resume = "Fortsæt", stop = "Stop", saveHead = "Gem farm run", save = "Gem", discard = "Kassér",
    runSaved = "Farm run gemt: %s", runSub = "%s  ·  %s%s", lastSess = "Sidste session: %s", lastSub = "%s  ·  %s%s",
    sessDone = "Session: %s", bestAt = "bedst: %s",
    settings = "Indstillinger", tabWindow = "Vindue", tabGoal = "Mål", tabTime = "Spilletid",
    winSec = "Vindue", showWin = "Vis vinduet", lock = "Lås vinduet", showMinimap = "Minimap-knap", size = "Størrelse",
    detailSec = "Detaljer", showDetails = "Vis detaljer", showSess = "Denne session", showSpots = "Bedste farm spots", showFarms = "Farm-log", fuse = "Vis i LevelETA's vindue", countBags = "Tæl items i tasken med",
    goalSec = "Mål", goalAmount = "Beløb", goalLevel = "Sammenlign med level", presets = "Forslag",
    pMount = "Mount", pEpic = "Epic mount", pNone = "Intet mål", pCustom = "Eget mål", goalNameW = "Navn på dit mål", goalExact = "Beløb i guld", goldW = "Guld", rhythm = "Spilletid", useRhythm = "Brug mine spilletider", wake = "Spiller fra", bed = "Spiller til",
    rhythmInfo = "Bruger LevelETA's spilletider, når den er installeret.", goalHours = "Regn i timers farming", hoursLeft = "%s farming",
    language = "Sprog: Dansk", reset = "Nulstil session", close = "Færdig",
    standalone = "Virker helt alene. Passer ind i LevelETA's vindue, når begge er installeret.",
    leFound = "LevelETA: fundet, målet vises i dens vindue", leMissing = "LevelETA: ikke installeret",
    aucFound = "Auctionator: fundet, AH-priser bruges", auxFound = "auxForever: fundet, AH-priser bruges", aucMissing = "Intet pris-addon (AuctionMaster, aux, Auctionator, TSM, RECrystallize), vendor-priser bruges", srcFound = "%s: fundet, AH-priser bruges",
    lootBtn = "Loot", lootTitle = "Loot", lootSess = "Session", lootRun = "Farm run", lootNone = "Intet lootet endnu.", lootTotal = "I alt", lootTip = "Alt hvad du har lootet, med værdi",
    tipLeft = "Venstreklik: vis eller skjul", tipRight = "Højreklik: indstillinger", tipShift = "Shift-klik: start eller stop farm",
    chars = "Karakterer", allChars = "Alle karakterer", gph = "Guld pr. time", none = "ingen",
    gphCap = "GULD PR. TIME", sessCap = "SESSION %s", last15Cap = "SIDSTE 15 MIN", bagsCap = "I TASKERNE", more = "Mere", less = "Mindre",
    startFarm = "Start farm", stopSave = "Stop og gem", logBtn = "Farm-log", aboveAvg = "%d%% over dit gennemsnit", belowAvg = "%d%% under dit gennemsnit",
    goalCap = "%s  %s / %s", lootLine = "Looted %s  ·  %d kills", collapse = "Skjul",
    charsPill = "Kar.", charsTitle = "Karakterer", charsTotal = "I alt", charsNone = "Log ind med dine andre karakterer for at se dem her",
    charsEnough = "%d af %d karakterer har %s", last4 = "Sidste 4 timer", avgW = "gns. %s", compactW = "Vindue med en linje", growUpW = "Vinduet vokser opad (bunden bliver)", simpleW = "Kun guld pr. time", gphShort = "Guld/t", sparkW = "Graf over guld pr. time",
    amFound = "AuctionMaster: fundet, AH-priser bruges", tipCompact = "Højreklik på vinduet: fuld, kompakt, kun guld pr. time",
    expand = "Klik: vis eller skjul detaljer",
    autoGoal = "Næste mål automatisk", mountDone = "Du har dit mount!", nextEpic = "Nyt mål: Epic mount",
    tabDungeon = "Dungeons", dungeonSec = "Dungeon runs", autoInst = "Farm run i alle dungeons", chatSum = "Opsummering i chatten",
    slotAlert = "Lyd når en instance er fri", scepterBtn = "Knap til Scepter of Celebras", milestone = "Besked for hver", offW = "Fra",
    recordsSec = "Rekorder", shareSec = "Del", shareParty = "Party", shareGuild = "Guild", noRecords = "Gennemfør en dungeon run for at se dine rekorder her.",
    instHour = "Instances denne time", freeIn = "fri om %s", resetHint = "Nulstil for at gemme run", savesIn = "gemmes om %s",
    bosses = "Bosser", runStarted = "%s: farm run startet, instance %s denne time.", newPB = "ny rekord", bestW = "bedst %s",
    sumLine = "%s run: %s på %s  (%s%s)", sumBoss = "Bosser: %d", topPlace = "Nummer %d på din top 10 for %s.",
    recBest = "Ny rekord: mest guld i en run", recRate = "Ny rekord: bedste guld pr. time", recFast = "Ny rekord: hurtigste full clear",
    instDone = "%s run gemt: %s", slotFree = "En instance er fri", slotFreeSub = "%d af %d brugt denne time",
    msHead = "%s i denne run", msSub = "efter %s",
    recRuns = "Runs: %d", recMost = "Mest guld", recRateW = "Bedste guld pr. time", recFastW = "Hurtigste full clear", recTop = "Bedste runs", recBoss = "Hurtigste kills",
    shareRun = "GoldETA: %s run, %s på %s (%s i timen)", shareSess = "GoldETA: denne session %s på %s (%s i timen)", shareAll = "GoldETA: %s tjent på %s spilletid (%s i timen)",
    scepterTip = "Shift træk for at flytte", scepterName = "Scepter of Celebras",
  },
}
local function T(k) return (LOC[(DB and DB.lang) or "en"] or LOC.en)[k] end
local labels = {}
local function label(f, key) labels[#labels + 1] = {f, key}; f:SetText(T(key)) end
local function updateLabels() for _, x in ipairs(labels) do x[1]:SetText(T(x[2])) end end

local defaults = {
  play = 0, samples = {}, zones = {}, runs = {}, life = {p = 0, c = 0},
  goal = 1000000, goalName = "pMount", goalLevel = 40, countBags = false,
  goalAuto = true, mountGoal = 1000000, epicGoal = 10000000,
  schedule = true, sleepStart = 23 * 60, sleepEnd = 7 * 60, goalHours = true,
  scale = 1, lang = "en", locked = false, hidden = false, mmAngle = 225, showMinimap = true,
  showDetails = false, showSpark = true, view = nil, showSess = false, showSpots = false, showFarms = true, fuse = true, tab = 1, scaleFollow = true,
  autoInst = true, chatSum = true, slotAlert = true, scepterBtn = true, milestone = 50, records = {},
}

local INC = {"loot", "vendor", "quest", "mail", "trade", "otherIn"}
local EXP = {"repair", "flight", "training", "ahSpend", "buy", "otherOut"}
-- tempoet (og dermed ETA) regner med al indtaegt minus det det koster at farme (reparation og flyveture).
-- Traening, AH-koeb og andre koeb er valg du traeffer, saa de trykker ikke tempoet ned.
local PACE_MINUS = {repair = true, flight = true}

-- ---------- smaa hjaelpere ----------
local function clock() return (GetTime and GetTime()) or 0 end
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local GI = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SI = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local CI = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
-- beloeb med spillets egne moent-ikoner. Kobber skjules over 1 guld, soelv over 1000 guld.
local function money(c)
  c = math.floor((c or 0) + 0.5)
  local neg = c < 0
  if neg then c = -c end
  local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local t
  if g > 0 then
    t = g .. GI
    if s > 0 and g < 1000 then t = t .. " " .. s .. SI end
  elseif s > 0 then
    t = s .. SI
    if k > 0 then t = t .. " " .. k .. CI end
  else
    t = k .. CI
  end
  return (neg and "-" or "") .. t
end

-- moenter i store tal: ikonerne faar en fast lille stoerrelse i stedet for at vokse med skriften
local function moneyS(c, sz)
  return (money(c):gsub(":0:0:", ":" .. sz .. ":" .. sz .. ":"))
end

local function gold(c)  -- kun hele guld, til maal ("230g / 100g")
  c = c or 0
  if math.abs(c) < 10000 then return money(c) end
  return math.floor(c / 10000) .. GI
end

local function dur(sec)
  sec = math.floor((sec or 0) + 0.5)
  if sec < 60 then return "<1m" end
  local m = math.floor(sec / 60)
  if m < 60 then return m .. "m" end
  return string.format(T("hm"), math.floor(m / 60), m % 60)
end

local function stopwatch(sec)
  sec = math.floor(sec or 0)
  local h, m, s = math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60
  if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
  return string.format("%02d:%02d", m, s)
end

local function hhmm(m) return string.format("%02d:%02d", math.floor(m / 60) % 24, m % 60) end

local function midnight(t)
  local d = date("*t", math.floor(t)); d.hour, d.min, d.sec = 0, 0, 0
  return time(d)
end

-- naturlig dato som i LevelETA: "I morgen kl. 07:04", "Mandag kl. 18:30"
local function nice(t, roundMin)
  if roundMin then
    local step = roundMin * 60
    t = math.floor((t + step / 2) / step) * step
  end
  t = math.floor(t)
  local d = date("*t", t)
  local diff = math.floor((midnight(t) - midnight(time())) / 86400 + 0.5)
  local day
  if diff <= 0 then day = T("todayW")
  elseif diff == 1 then day = T("tomorrowW")
  elseif diff < 7 then day = T("daysFull")[d.wday]
  elseif DB.lang == "da" then day = string.format("%d. %s", d.day, T("months")[d.month])
  else day = string.format("%s %d", T("months")[d.month], d.day) end
  return string.format(T("at"), day, d.hour, d.min)
end

local function LE()  -- LevelETA's API, hvis LevelETA er installeret og ny nok
  local a = _G.LevelETA_API
  if type(a) == "table" and (a.version or 0) >= 1 then return a end
end

-- ---------- spilletid (bruges kun uden LevelETA; ellers bruges LevelETA's rytme) ----------
local function inRange(m, a, b)
  if a == b then return false end
  if a < b then return m >= a and m < b end
  return m >= a or m < b
end

-- klokkeslaet hvor du har spillet playSec sekunder mere
local function eta(playSec)
  local api = DB.schedule and LE()   -- slaaet fra: regn med at du spiller videre nu, ogsaa med LevelETA
  if api and api.PlayETA then
    local ok, t = pcall(api.PlayETA, playSec)
    if ok and type(t) == "number" then return t end
  end
  local t0, need = time(), math.floor(playSec)
  if not DB.schedule or DB.sleepStart == DB.sleepEnd then return t0 + need end
  local d = date("*t", t0)
  local m, t = d.hour * 60 + d.min, t0 - d.sec
  for _ = 1, 4000 do
    local edge = inRange(m, DB.sleepStart, DB.sleepEnd) and DB.sleepEnd or DB.sleepStart
    local chunk = ((edge - m) % 1440) * 60
    if chunk == 0 then chunk = 1440 * 60 end
    if not inRange(m, DB.sleepStart, DB.sleepEnd) then
      if chunk >= need then return t + need end
      need = need - chunk
    end
    t = t + chunk
    m = edge
  end
  return t0 + playSec
end

-- ---------- tempo ----------
local function paceRate(span)  -- kobber pr. sekund spilletid over de sidste span sekunder, og hvor meget data der er
  local start = math.max(0, DB.play - span)
  local sum = 0
  for i = #DB.samples, 1, -1 do
    local x = DB.samples[i]
    if x.p < start then break end
    sum = sum + x.c
  end
  local have = math.min(span, DB.play - (DB.paceFrom or 0))
  if have < 1 then return nil, 0 end
  return sum / have, have
end

-- tempoet der bruges til ETA: de sidste 2 timer, ellers dit gennemsnit for al tid
local function rate()
  local r, have = paceRate(WINDOW)
  if r and have >= MIN_SPAN then return r end
  if DB.life.p >= 1800 then return DB.life.c / DB.life.p end
  return nil
end

local function addPace(c)
  if c == 0 then return end
  DB.samples[#DB.samples + 1] = {p = DB.play, c = c}
  DB.life.c = DB.life.c + c
  local cut = DB.play - WINDOW * 1.5
  while DB.samples[1] and DB.samples[1].p < cut do table.remove(DB.samples, 1) end
end

-- ---------- hent guld-historik fra LevelETA ----------
-- LevelETA gemmer dit guld i baggrunden. Har GoldETA ingen egne data endnu, hentes historikken en gang,
-- saa guld i timen og mount-tiden virker fra start. Kopien bliver, selv hvis LevelETA fjernes.
local function importLE()
  if DB.leImported then return end
  local api = LE()
  if not (api and api.GetGoldHistory) then return end
  local ok, h = pcall(api.GetGoldHistory)
  if not ok or type(h) ~= "table" or h.version ~= 1 or type(h.samples) ~= "table" or type(h.life) ~= "table" then return end
  if #DB.samples > 0 or DB.life.p >= 600 then DB.leImported = true; return end  -- har allerede egne data
  local lp = h.life.p or 0
  if lp < 600 then return end  -- for lidt endnu, proev igen ved naeste login
  local off = DB.play - (h.play or 0)
  if off < 0 then  -- flyt GoldETA's ur frem, saa LevelETA's tider passer ind
    local d = -off
    DB.play = DB.play + d
    if DB.sess and DB.sess.p0 then DB.sess.p0 = DB.sess.p0 + d end
    if DB.paceFrom then DB.paceFrom = DB.paceFrom + d end
    off = 0
  end
  for _, x in ipairs(h.samples) do
    local c = (x.k == "in" and x.c) or ((x.k == "repair" or x.k == "flight") and -x.c) or 0
    if c ~= 0 then DB.samples[#DB.samples + 1] = {p = x.p + off, c = c} end
  end
  table.sort(DB.samples, function(a, b) return a.p < b.p end)
  DB.paceFrom = math.min(DB.paceFrom or DB.play, DB.play - math.min(10800, lp))
  DB.life.p = DB.life.p + lp
  DB.life.c = DB.life.c + (h.life.c or 0)
  DB.leImported = true
end

-- ---------- vaerdi af items ----------
local function auctionator() return type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.GetAuctionPriceByItemID end
-- auxForever har et offentligt API (AuxForeverAPI) med priser fra dens egne AH-scanninger
local function auxOK() return type(AuxForeverAPI) == "table" and type(AuxForeverAPI.GetUsualPrice) == "function" end
-- AuctionMaster har intet API, saa dens gemte priser laeses (AuctionMasterDB, per fraktion):
-- marketPrices.data[id][1] er dens tidsvaegtede markedspris, items.data[id][1] sidste fulde scanning
local function amFaction()
  local db = _G.AuctionMasterDB
  if type(db) ~= "table" or type(db.factions) ~= "table" then return nil end
  local fac = (UnitFactionGroup and UnitFactionGroup("player")) or "Neutral"
  local t = db.factions[fac] or db.factions.Neutral
  return type(t) == "table" and t or nil
end
local function amPrice(id)
  local fa = amFaction()
  if not fa then return nil end
  for _, store in ipairs({"marketPrices", "items"}) do
    local st = type(fa[store]) == "table" and fa[store].data
    local e = type(st) == "table" and st[id]
    local v = type(e) == "table" and tonumber(e[1])
    if v and v > 0 then return math.floor(v) end
  end
end
local function amOK() return amFaction() ~= nil end
-- TradeSkillMaster 4: its public API gives the market value of an item ("DBMarket", from its AH data)
local function tsmOK() return type(TSM_API) == "table" and type(TSM_API.GetCustomPriceValue) == "function" end
local function tsmPrice(id)
  for _, src in ipairs({"DBMarket", "DBMinBuyout", "DBRecent"}) do
    local ok, v = pcall(TSM_API.GetCustomPriceValue, src, "i:" .. id)
    if ok and type(v) == "number" and v > 0 then return v end
  end
end
-- RECrystallize: the price from its own AH scan, by item id (or a link on older versions)
local function recOK() return type(RECrystallize_PriceCheckItemID) == "function" or type(RECrystallize_PriceCheck) == "function" end
local function recPrice(id)
  if type(RECrystallize_PriceCheckItemID) == "function" then
    local ok, v = pcall(RECrystallize_PriceCheckItemID, id)
    if ok and type(v) == "number" and v > 0 then return v end
  end
  if type(RECrystallize_PriceCheck) == "function" then
    local _, link = GII(id)
    if link then
      local ok, v = pcall(RECrystallize_PriceCheck, link)
      if ok and type(v) == "number" and v > 0 then return v end
    end
  end
end
local function aucLoaded() return amOK() or auctionator() or auxOK() or tsmOK() or recOK() end
-- the name of the price addon in use, for the settings
local function aucName()
  if amOK() then return "AuctionMaster" elseif auxOK() then return "auxForever" elseif auctionator() then return "Auctionator"
  elseif tsmOK() then return "TradeSkillMaster" elseif recOK() then return "RECrystallize" end
end

local function sellPrice(id)
  local ok, v = pcall(function() return select(11, GII(id)) end)
  return (ok and type(v) == "number") and v or 0
end

local function ahPrice(id)  -- AH-pris fra AuctionMaster, auxForever eller Auctionator (kun laesning), ellers nil
  if amOK() then
    local ok, v = pcall(amPrice, id)
    if ok and type(v) == "number" and v > 0 then return v end
  end
  if auxOK() then
    -- den saedvanlige pris over de sidste dage; ellers prisen fra sidste fulde scanning
    local ok, v = pcall(AuxForeverAPI.GetUsualPrice, id)
    if not (ok and type(v) == "number" and v > 0) and AuxForeverAPI.GetLatestPrice then ok, v = pcall(AuxForeverAPI.GetLatestPrice, id) end
    if ok and type(v) == "number" and v > 0 then return v end
  end
  if auctionator() then
    local ok, v = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, ADDON, id)
    if ok and type(v) == "number" and v > 0 then return v end
  end
  if tsmOK() then local v = tsmPrice(id); if v then return v end end
  if recOK() then local v = recPrice(id); if v then return v end end
end

local bagCache = {v = 0, a = 0}
local function scanBags()
  local v, a = 0, 0
  pcall(function()
    if not (C_Container and C_Container.GetContainerNumSlots) then return end
    for b = 0, 4 do
      for s = 1, C_Container.GetContainerNumSlots(b) or 0 do
        local info = C_Container.GetContainerItemInfo(b, s)
        if info and info.itemID and not info.hasNoValue then
          local n = info.stackCount or 1
          local sp = sellPrice(info.itemID) * n
          v = v + sp
          a = a + math.max(sp, (ahPrice(info.itemID) or 0) * n)
        end
      end
    end
  end)
  bagCache.v, bagCache.a = v, a
end
local function bagValue() return aucLoaded() and bagCache.a or bagCache.v end

-- ---------- session ----------
local function newSession()
  return {start = time(), p0 = DB.play, m0 = GetMoney(), inc = {}, exp = {}}
end
-- sessionen laves foerst ved login. Nogle haendelser (fx SKILL_LINES_CHANGED) kommer foer det,
-- saa her sikres der altid en session, i stedet for at falde over en tom DB.sess
local function sess()
  if type(DB.sess) ~= "table" then DB.sess = newSession() end
  if type(DB.sess.inc) ~= "table" then DB.sess.inc = {} end
  if type(DB.sess.exp) ~= "table" then DB.sess.exp = {} end
  return DB.sess
end
local function sessNet() return GetMoney() - (sess().m0 or GetMoney()) end
local function sessTime() return DB.play - (sess().p0 or DB.play) end

-- ---------- farm run ----------
-- en run maaler det du looter (coin + items vaerdi), ikke dine penge. Saa taeller et item kun een gang,
-- ogsaa hvis du saelger det til en vendor midt i runnen.
local function runValue(r)
  if not r then return 0 end
  return r.coin + (aucLoaded() and r.ah or r.vend)
end
local function runTime(r)
  if not r then return 0 end
  return r.t
end
local function runRate(r)
  local t = runTime(r)
  if t < 30 then return nil end
  return runValue(r) / t
end
local function topMob(r)
  local best, n = nil, 0
  for name, k in pairs(r.mobs or {}) do if k > n then best, n = name, k end end
  return best
end
local function runName(r)
  local mob = topMob(r)
  return mob and (r.zone .. " · " .. mob) or r.zone
end

-- ---------- byggeklodser (som i LevelETA) ----------
local function fs(parent, font, size)
  local t = parent:CreateFontString(nil, "OVERLAY")
  t:SetFont(font, size, "")
  t:SetShadowOffset(0, 0)
  if t.SetWordWrap then t:SetWordWrap(false) end
  if t.SetMaxLines then t:SetMaxLines(1) end
  local set = t.SetText
  t.SetText = function(self, s) if self._txt ~= s then self._txt = s; set(self, s) end end
  return t
end

-- lagdeling: klik loefter vinduet, saa to vinduer aldrig blandes
local function layer(frame, noMouse)
  if frame.SetToplevel then frame:SetToplevel(true) end
  frame:SetFrameLevel(40)
  frame:HookScript("OnShow", function(self) self:Raise() end)
  if not noMouse then frame:EnableMouse(true); frame:HookScript("OnMouseDown", function(self) self:Raise() end) end
end

-- de store vinduer (graf, indstillinger, karakterer) staar samme sted: kun et ad gangen er aabent,
-- saa tekst fra to vinduer aldrig blandes
local DIALOGS = { "GoldETAGraph", "GoldETASettings", "GoldETACharacters" }
local function solo(frame)
  frame:HookScript("OnShow", function(self)
    for _, n in ipairs(DIALOGS) do
      local o = _G[n]
      if o and o ~= self and o:IsShown() then o:Hide() end
    end
  end)
end

local function skin(frame, prefix, texW, canvasW)
  layer(frame)
  local top = frame:CreateTexture(nil, "BACKGROUND")
  top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(20)
  top:SetTexture(TEX .. prefix .. "Top"); top:SetTexCoord(0, texW / canvasW, 0, 40 / 64)
  local bot = frame:CreateTexture(nil, "BACKGROUND")
  bot:SetPoint("BOTTOMLEFT"); bot:SetPoint("BOTTOMRIGHT"); bot:SetHeight(20)
  bot:SetTexture(TEX .. prefix .. "Bottom"); bot:SetTexCoord(0, texW / canvasW, 0, 40 / 64)
  local mid = frame:CreateTexture(nil, "BACKGROUND")
  mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT"); mid:SetPoint("BOTTOMRIGHT", bot, "TOPRIGHT")
  mid:SetTexture(TEX .. prefix .. "Mid"); mid:SetTexCoord(0, texW / canvasW, 0, 40 / 64)
end

local function header(frame, titleText)
  local title = fs(frame, F_BOLD, 15)
  title:SetPoint("LEFT", frame, "TOPLEFT", 14, -20)
  if titleText then title:SetText(titleText) end
  local line = frame:CreateTexture(nil, "ARTWORK")
  line:SetSize(22, 2); line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
  line:SetColorTexture(1, 0.8, 0.35, 0.9)
  return title, line
end

local function movable(frame, canMove)
  frame:SetMovable(true); frame:EnableMouse(true); frame:SetClampedToScreen(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) if canMove() then self:StartMoving() end end)
end

local function pill(parent, text, w, h)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h or 24)
  local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetTexture(TEX .. "Pill"); bg:SetTexCoord(0, 240 / 256, 0, 48 / 64)
  b.bg = bg
  -- hover: lidt lysere flade (samme form som knappen)
  local hl = b:CreateTexture(nil, "BORDER"); hl:SetAllPoints(); hl:SetTexture(TEX .. "PillSolid"); hl:SetTexCoord(0, 240 / 256, 0, 48 / 64)
  hl:SetVertexColor(1, 1, 1); hl:SetAlpha(0)
  b.hl = hl
  b.text = fs(b, F_SEMI, (h and h < 22) and 11 or 12); b.text:SetPoint("CENTER"); b.text:SetTextColor(0.85, 0.87, 0.92)
  if text then b.text:SetText(text) end
  b.r, b.g, b.b = 0.85, 0.87, 0.92
  -- paint: tekstfarve. Guld eller roed faar ogsaa en kant i samme farve (valgt knap, farm der koerer)
  b.paint = function(self, r, g, bl)
    self.r, self.g, self.b = r, g, bl
    self.text:SetTextColor(r, g, bl)
  end
  b:SetScript("OnEnter", function()
    b.text:SetTextColor(1, 0.82, 0.29)
    if b.tip then GameTooltip:SetOwner(b, "ANCHOR_BOTTOM"); GameTooltip:AddLine(b.tip(), 0.9, 0.9, 0.9); GameTooltip:Show() end
  end)
  b:SetScript("OnLeave", function()
    b.text:SetTextColor(b.r, b.g, b.b)
    if b.tip then GameTooltip:Hide() end
  end)
  return b
end

-- ---------- hovedvindue ----------
local W = 260
local IW = W - 28
local f = CreateFrame("Frame", "GoldETAFrame", UIParent)
f:SetSize(W, 120)
skin(f, "Panel", 520, 1024)
movable(f, function() return not DB.locked end)
-- vinduet haenger altid i sit oeverste venstre hjoerne, saa det kun vokser nedad (fx naar en farm run starter)
-- ---------- LevelETA og GoldETA klikker sammen i stedet for at ligge oven i hinanden ----------
-- finder den naermeste side af other (under, over, hoejre, venstre), hvis me er taet paa eller overlapper.
-- Returnerer siden og me's nye oeverste venstre hjoerne i me's egne enheder (fra UIParent nederst til venstre).
local function snapSide(me, other, reach)
  if not (other and other.IsShown and other:IsShown() and me.GetLeft and other.GetLeft) then return nil end
  local s1, s2 = me:GetEffectiveScale(), other:GetEffectiveScale()
  local l, r, t, b = me:GetLeft(), me:GetRight(), me:GetTop(), me:GetBottom()
  local L, R, T, B = other:GetLeft(), other:GetRight(), other:GetTop(), other:GetBottom()
  if not (l and r and t and b and L and R and T and B) then return nil end
  l, r, t, b, L, R, T, B = l * s1, r * s1, t * s1, b * s1, L * s2, R * s2, T * s2, B * s2
  local g = 4 * s1
  local w, h = r - l, t - b
  local overlap = l < R and r > L and b < T and t > B
  local best, bd, bx, by
  for _, c in ipairs({{"below", L, B - g}, {"above", L, T + g + h}, {"right", R + g, T}, {"left", L - g - w, T}}) do
    local d = math.sqrt((c[2] - l) ^ 2 + (c[3] - t) ^ 2)
    if not bd or d < bd then best, bd, bx, by = c[1], d, c[2], c[3] end
  end
  if overlap or bd <= reach * s1 then return best, bx / s1, by / s1 end
end
-- klikket fast paa LevelETA's vindue: foelger med, naar LevelETA flyttes eller skifter hoejde
local function dock()
  local le = _G.LevelETAFrame
  if not (DB.dock and le) then return false end
  f:ClearAllPoints()
  if DB.dock == "below" then f:SetPoint("TOPLEFT", le, "BOTTOMLEFT", 0, -4)
  elseif DB.dock == "above" then f:SetPoint("BOTTOMLEFT", le, "TOPLEFT", 0, 4)
  elseif DB.dock == "right" then f:SetPoint("TOPLEFT", le, "TOPRIGHT", 4, 0)
  else f:SetPoint("TOPRIGHT", le, "TOPLEFT", -4, 0) end
  return true
end
local function pinTop()
  if DB.dock and _G.LevelETAFrame then return end  -- haenger fast paa LevelETA
  local l, t, b = f:GetLeft(), f:GetTop(), f:GetBottom()
  if not (l and t and b) then return end
  f:ClearAllPoints()
  if DB.growUp then
    -- vokser opad: bunden bliver staaende, saa det store vindue folder sig ud over det lille
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    DB.point = {"BOTTOMLEFT", "BOTTOMLEFT", l, b}
  else
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
    DB.point = {"TOPLEFT", "BOTTOMLEFT", l, t}
  end
end
f:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  DB.dock = snapSide(self, _G.LevelETAFrame, 30)
  if not dock() then pinTop() end
end)
if f.SetToplevel then f:SetToplevel(true) end  -- det vindue du klikker paa, ligger oeverst
local fTitle, fLine = header(f, "|cffffffffGold|r|cffffd24aETA|r")
-- visningen med en linje: guld i timen staar i toppen
local lineText = fs(f, F_BOLD, 13); lineText:SetPoint("LEFT", f, "TOPLEFT", 14, -20); lineText:Hide()

local function textBtn(parent, size, w, h)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.text = fs(b, size and F_SEMI or F_SEMI, size); b.text:SetPoint("CENTER")
  b.text:SetTextColor(0.55, 0.58, 0.64)
  b:SetScript("OnEnter", function() b.text:SetTextColor(1, 0.82, 0.4) end)
  b:SetScript("OnLeave", function() b.text:SetTextColor(0.55, 0.58, 0.64) end)
  return b
end

-- knapper oeverst, som foer: karakterer, graf, farm
local farmBtn = pill(f, nil, 52, 20)
farmBtn:SetPoint("TOPRIGHT", -12, -10)
local graphBtn = pill(f, nil, 46, 20)
graphBtn:SetPoint("RIGHT", farmBtn, "LEFT", -5, 0); label(graphBtn.text, "graph")
local CH = {}  -- karakter-vinduet (laves laengere nede)
local LT = {}  -- loot-vinduet (laves laengere nede)
local DG = {}  -- dungeon runs, instances i timen og rekorder (laves laengere nede)
-- en karakters navn i listen: med efternavn/realm, og med level og klasse hvis to stadig hedder det samme
DG.charLabel = function(x, list)
  local label = x.full or x.name or "?"
  local same = 0
  for _, y in ipairs(list or {}) do if (y.full or y.name) == label then same = same + 1 end end
  if same > 1 then
    local cls = x.class and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[x.class]
    label = label .. " |cff8c94a3(" .. (x.lvl and (x.lvl .. " ") or "") .. (cls or x.class or "") .. ")|r"
  end
  return label
end
local charsBtn = pill(f, nil, 42, 20)
charsBtn:SetPoint("RIGHT", graphBtn, "LEFT", -5, 0); label(charsBtn.text, "charsPill")
charsBtn.tip = function() return T("charsTitle") end
-- under "Mere": farm-log og indstillinger
local logBtn = pill(f, nil, 100, 20); label(logBtn.text, "logBtn")
local setBtn = pill(f, nil, 100, 20); label(setBtn.text, "settings")
local lootBtn = pill(f, nil, 100, 20); label(lootBtn.text, "lootBtn")
local moreBtn = textBtn(f, 11, 90, 16); moreBtn.text:ClearAllPoints(); moreBtn.text:SetPoint("LEFT")

-- farver
local GREY, WHITE, BLUE, GOLD, ORANGE, HEADC = {0.55, 0.58, 0.64}, {0.91, 0.92, 0.94}, {0.62, 0.82, 1}, {1, 0.82, 0.29}, {1, 0.6, 0.35}, {1, 0.82, 0.4}
local GREEN = {0.5, 0.88, 0.55}

-- raekker: label til venstre, vaerdi til hoejre, streg eller bjaelke under (samme maal som LevelETA)
local rowPool, rowN = {}, 0
local function getRow()
  rowN = rowN + 1
  local c = rowPool[rowN]
  if c then return c end
  c = CreateFrame("Frame", nil, f)
  c.line = c:CreateTexture(nil, "ARTWORK")
  c.line:SetPoint("BOTTOMLEFT"); c.line:SetPoint("BOTTOMRIGHT"); c.line:SetHeight(1)
  c.line:SetColorTexture(1, 1, 1, 0.06)
  c.track = c:CreateTexture(nil, "ARTWORK"); c.track:SetHeight(3)
  c.track:SetColorTexture(1, 1, 1, 0.08)
  c.fill = c:CreateTexture(nil, "OVERLAY"); c.fill:SetHeight(3)
  c.fill:SetPoint("LEFT", c.track, "LEFT")
  c.value = fs(c, F_BOLD, 13); c.value:SetJustifyH("RIGHT")
  c.title = fs(c, F_SEMI, 12); c.title:SetJustifyH("LEFT")
  c.dot = c:CreateTexture(nil, "ARTWORK"); c.dot:SetSize(7, 7); c.dot:SetTexture(TEX .. "Dot")
  rowPool[rowN] = c
  return c
end

-- kind: "main" (som LevelETA's raekker), "bar" (lille raekke med bjaelke i midten), "small", "head", "dot", "sep"
local function place(c, y, h)
  if c._y ~= y or c._h ~= h then
    c._y, c._h = y, h
    c:SetHeight(h); c:ClearAllPoints()
    c:SetPoint("TOPLEFT", 14, y); c:SetPoint("TOPRIGHT", -14, y)
  end
  c:Show()
end

local function style(c, kind)
  if c._kind == kind then return end
  c._kind = kind
  c.title:ClearAllPoints(); c.value:ClearAllPoints(); c.track:ClearAllPoints()
  c.dot:Hide(); c.line:Hide(); c.track:Hide(); c.fill:Hide(); c.value:Show()
  if kind == "main" then
    c.title:SetFont(F_SEMI, 12); c.value:SetFont(F_BOLD, 13)
    c.value:SetPoint("RIGHT"); c.title:SetPoint("LEFT"); c.title:SetPoint("RIGHT", c.value, "LEFT", -8, 0)
    c.track:SetPoint("BOTTOMLEFT", 0, 1); c.track:SetPoint("BOTTOMRIGHT", 0, 1); c.track:SetHeight(3); c.fill:SetHeight(3)
  elseif kind == "bar" or kind == "barNow" then
    local big = kind == "barNow"
    c.title:SetFont(big and F_BOLD or F_SEMI, big and 13 or 11); c.value:SetFont(F_BOLD, big and 14 or 12)
    c.title:SetPoint("LEFT"); c.title:SetWidth(106)
    c.value:SetPoint("RIGHT")
    c.track:SetPoint("LEFT", 112, 0); c.track:SetPoint("RIGHT", -74, 0)
    c.track:SetHeight(big and 6 or 4); c.fill:SetHeight(big and 6 or 4)
    c.track:SetColorTexture(1, 1, 1, 0.06)
  elseif kind == "small" then
    c.title:SetFont(F_SEMI, 11); c.value:SetFont(F_BOLD, 12)
    c.value:SetPoint("RIGHT"); c.title:SetPoint("LEFT"); c.title:SetPoint("RIGHT", c.value, "LEFT", -8, 0)
  elseif kind == "head" then
    c.title:SetFont(F_BOLD, 11); c.value:SetFont(F_SEMI, 10)
    c.title:SetPoint("LEFT"); c.value:SetPoint("RIGHT")
  elseif kind == "dot" then
    c.title:SetFont(F_SEMI, 11); c.value:Hide()
    c.dot:Show(); c.dot:ClearAllPoints(); c.dot:SetPoint("LEFT", 1, 0)
    c.title:SetPoint("LEFT", 13, 0)
  elseif kind == "sep" then
    c.title:SetText(""); c.value:SetText("")
    c.line:Show()
  end
  if kind ~= "bar" and kind ~= "barNow" then c.title:SetWidth(0) end
  c.track:SetColorTexture(1, 1, 1, kind == "main" and 0.08 or 0.06)
end

local function col(fsObj, c) fsObj:SetTextColor(c[1], c[2], c[3]) end

-- tegn en raekke. o = {kind, title, value, tc, vc, frac, fc (bjaelkens farve), fa (alpha), line, dotc}
local function row(y, o)
  local c = getRow()
  style(c, o.kind)
  c.title:SetText(o.title or "")
  if o.kind ~= "dot" and o.kind ~= "sep" then c.value:SetText(o.value or "") end
  col(c.title, o.tc or (o.kind == "head" and HEADC or GREY))
  if o.vc then col(c.value, o.vc) end
  local h
  if o.kind == "main" then
    local bar = type(o.frac) == "number"
    c.track:SetShown(bar); c.fill:SetShown(bar)
    if bar then
      local fc = o.fc or BLUE
      c.fill:SetColorTexture(fc[1], fc[2], fc[3], 0.9)
      c.fill:SetWidth(IW * math.max(0.02, math.min(1, o.frac)))
    end
    c.line:SetShown(not bar and o.line ~= false)
    h = bar and 28 or 24
  elseif o.kind == "bar" or o.kind == "barNow" then
    local bar = type(o.frac) == "number"
    c.track:SetShown(bar); c.fill:SetShown(bar)
    if bar then
      local fc = o.fc or BLUE
      c.fill:SetColorTexture(fc[1], fc[2], fc[3], o.fa or 0.35)
      c.fill:SetWidth(math.max(1, (IW - 104 - 74) * math.max(0, math.min(1, o.frac))))
    end
    h = o.kind == "barNow" and 26 or 17
  elseif o.kind == "small" then h = 17
  elseif o.kind == "head" then h = 20
  elseif o.kind == "dot" then
    local dc = o.dotc or GREY
    c.dot:SetVertexColor(dc[1], dc[2], dc[3]); h = 18
  elseif o.kind == "sep" then h = 13
  end
  place(c, y, h)
  return y - h
end

-- knapper i en farm run (pause og stop)
local runPause = pill(f, nil, (IW - 8) / 2, 22)
local runStop = pill(f, nil, (IW - 8) / 2, 22)
runPause:Hide(); runStop:Hide()

-- chips under raekkerne: "22g sidste 15 m", "6g 85s i taskerne"
local chip1 = fs(f, F_SEMI, 11)
local chip2 = fs(f, F_SEMI, 11)

-- ---------- mini graf: guld i timen de sidste 4 timer, en soejle pr. 10 minutter ----------
local SP_N, SP_SPAN, SP_H = 24, 600, 34
local spark = CreateFrame("Frame", nil, f)
spark.bars = {}
for i = 1, SP_N do
  local t = spark:CreateTexture(nil, "ARTWORK"); t:SetColorTexture(0.62, 0.82, 1, 0.4); spark.bars[i] = t
end
spark.avgLine = spark:CreateTexture(nil, "OVERLAY"); spark.avgLine:SetHeight(1); spark.avgLine:SetColorTexture(1, 1, 1, 0.28)
spark.l1 = fs(spark, F_SEMI, 10); spark.l1:SetPoint("BOTTOMLEFT", 0, 0); spark.l1:SetTextColor(0.55, 0.58, 0.64)
spark.l2 = fs(spark, F_SEMI, 10); spark.l2:SetPoint("BOTTOMRIGHT", 0, 0); spark.l2:SetTextColor(0.55, 0.58, 0.64)
local function drawSpark(y)
  local h = DB.hist
  local sums, cnt, now, filled = {}, {}, time(), 0
  if h then
    for _, p in ipairs(h) do
      -- aeldre versioner gemte {t =, m =}: dem springer vi over
      local k = (type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number") and (SP_N - math.floor((now - p[1]) / SP_SPAN)) or 0
      if k >= 1 and k <= SP_N then
        if not cnt[k] then filled = filled + 1 end
        sums[k] = (sums[k] or 0) + p[2]; cnt[k] = (cnt[k] or 0) + 1
      end
    end
  end
  if filled < 3 then spark:Hide(); return y end
  local vals, mx, tot, n = {}, 0, 0, 0
  for k = 1, SP_N do
    if cnt[k] then vals[k] = sums[k] / cnt[k]; mx = math.max(mx, vals[k]); tot = tot + vals[k]; n = n + 1 end
  end
  if mx <= 0 then spark:Hide(); return y end
  local gap = 2
  local bw = (IW - gap * (SP_N - 1)) / SP_N
  spark:ClearAllPoints(); spark:SetPoint("TOPLEFT", 14, y - 8); spark:SetSize(IW, SP_H + 16)
  local lastK
  for k = 1, SP_N do if vals[k] then lastK = k end end
  for k = 1, SP_N do
    local b = spark.bars[k]
    if vals[k] then
      local bh = math.max(2, math.floor(SP_H * vals[k] / mx))
      b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", spark, "BOTTOMLEFT", (k - 1) * (bw + gap), 15); b:SetSize(bw, bh)
      b:SetColorTexture(0.62, 0.82, 1, k == lastK and 0.9 or 0.4); b:Show()
    else b:Hide() end
  end
  local avg = tot / n
  spark.avgLine:ClearAllPoints(); spark.avgLine:SetPoint("BOTTOMLEFT", spark, "BOTTOMLEFT", 0, 15 + math.floor(SP_H * avg / mx)); spark.avgLine:SetWidth(IW)
  spark.l1:SetText(T("last4")); spark.l2:SetText(string.format(T("avgW"), money(avg * 3600)))
  spark:Show()
  return y - (SP_H + 16) - 10
end

-- ---------- toast (som LevelETA's advarsel) ----------
local toast = CreateFrame("Button", "GoldETAToast", UIParent)
toast:SetSize(280, 48); toast:SetPoint("TOP", UIParent, "TOP", 0, -150); toast:SetFrameStrata("HIGH"); toast:Hide()
skin(toast, "Panel", 520, 1024); toast:EnableMouse(false)
do
  local icon = toast:CreateTexture(nil, "ARTWORK"); icon:SetSize(26, 26); icon:SetPoint("LEFT", 12, 0); icon:SetTexture(LOGO)
  local title = fs(toast, F_BOLD, 13); title:SetPoint("TOPLEFT", 48, -9); title:SetTextColor(1, 0.82, 0.29)
  local sub = fs(toast, F_SEMI, 11); sub:SetPoint("TOPLEFT", 48, -27); sub:SetTextColor(0.75, 0.78, 0.84)
  local t = 0
  toast:SetScript("OnClick", function() toast:Hide() end)
  toast:SetScript("OnUpdate", function(self, dt)
    t = t + dt
    local a = t < 0.25 and t / 0.25 or (t > 7 and math.max(0, 1 - (t - 7)) or 1)
    self:SetAlpha(a)
    if t > 8 then self:Hide() end
  end)
  toast.show = function(head, text)
    title:SetText(head); sub:SetText(text)
    local w = math.max(title:GetStringWidth() or 0, sub:GetStringWidth() or 0) + 64
    toast:SetWidth(math.max(240, math.min(420, w)))
    t = 0; toast:SetAlpha(0); toast:Show()
    if PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081) end
  end
end

-- ---------- beregninger til visning ----------
-- farm-log: alle runs med samme navn laegges sammen til en farm, saa du kan se hvilken der giver mest i timen
local function addFarm(name, zone, t, v, at)
  if not name or t <= 0 then return end
  DB.farms = DB.farms or {}
  local fm = DB.farms[name]
  if not fm then fm = {t = 0, v = 0, n = 0, best = 0}; DB.farms[name] = fm end
  fm.t, fm.v, fm.n = fm.t + t, fm.v + v, fm.n + 1
  if t >= 300 then fm.best = math.max(fm.best or 0, v / t) end  -- korte runs er for tilfaeldige til "bedste"
  fm.zone, fm.last = zone or fm.zone, at or time()
end
local function farmList()
  local l = {}
  for name, fm in pairs(DB.farms or {}) do
    if fm.t > 0 then l[#l + 1] = {name = name, r = fm.v / fm.t, n = fm.n, t = fm.t, best = fm.best or 0} end
  end
  table.sort(l, function(a, b) return a.r > b.r end)
  return l
end

local function goalInfo()
  local have = GetMoney() + (DB.countBags and bagValue() or 0)
  local goal = math.max(1, DB.goal)
  local r = rate()
  local left = goal - have
  local res = {have = have, goal = goal, frac = math.min(1, have / goal), r = r, left = left}
  if left <= 0 then res.done = true
  elseif r and r > 0 then
    res.playSec = left / r
    res.at = eta(res.playSec)
  end
  -- sammenlign med LevelETA's ETA til et level (fx mount ved 40)
  local api = LE()
  if api and api.GetLevelETA and UnitLevel("player") < DB.goalLevel then
    local ok, lt = pcall(api.GetLevelETA, DB.goalLevel)
    if ok and type(lt) == "number" then
      res.levelAt = lt
      if res.done then res.levelDiff = lt - time()
      elseif res.at then res.levelDiff = lt - res.at end
    end
  end
  return res
end

local function wallDur(sec)  -- forskel i rigtig tid: "2 dage" eller "5t 20m"
  sec = math.abs(sec)
  if sec >= 86400 * 1.5 then return string.format(T("dayFmt"), math.floor(sec / 86400 + 0.5)) end
  if sec >= 86400 then return T("oneDay") end
  return dur(sec)
end

local function goalLabel()
  if DB.goalName == "pCustom" then
    local n = DB.customName and DB.customName:gsub("^%s+", ""):gsub("%s+$", "")
    return (n and n ~= "") and n or T("pCustom")
  end
  return T(DB.goalName or "pMount")
end

-- til LevelETA's XP-bar: guld i timen og hvor meget guld der mangler til maalet, som faerdig tekst
GoldETA_API = {
  version = 1,
  GoldPerHourText = function()
    if not DB then return nil end
    local r = rate()
    if not r then return nil end
    return money(r * 3600) .. "|cff8c94a3" .. T("perHr") .. "|r"
  end,
  GoalLeftText = function()
    if not DB or DB.noGoal then return nil end
    local gi = goalInfo()
    if gi.done then return string.format(T("ready"), goalLabel()) end
    return string.format(T("leftTo"), gold(gi.left), goalLabel())
  end,
}

-- hvornaar maalet er naaet, som tekst. Med "Regn i timers farming" vises den spilletid, der mangler
-- med dit guld i timen lige nu ("2t 50m farming"). Ellers en dato ud fra dine spilletider.
local function etaText(gi)
  if gi.done then return T("readyNow") end
  if gi.playSec and DB.goalHours then return string.format(T("hoursLeft"), dur(gi.playSec)) end
  if gi.at then return nice(gi.at, 15) end
  if gi.r then return T("notPace") end
  return T("measuring")
end

local function compareLine(gi)
  if not gi.levelDiff then return nil end
  if gi.levelDiff >= 0 then return string.format(T("before"), wallDur(gi.levelDiff), DB.goalLevel), {0.36, 1, 0.48} end
  return string.format(T("after"), wallDur(gi.levelDiff), DB.goalLevel), ORANGE
end

-- ---------- tegn vinduet ----------
local function drawRun(y)
  local r = DB.run
  y = row(y, {kind = "small", title = T("coin"), value = money(r.coin), vc = WHITE})
  y = row(y, {kind = "small", title = T("itemsV"), value = money(r.vend), vc = WHITE})
  if aucLoaded() then y = row(y, {kind = "small", title = T("itemsA"), value = money(r.ah), vc = BLUE}) end
  y = row(y, {kind = "small", title = T("kills"), value = tostring(r.kills), vc = WHITE})
  if r.inst then y = row(y, {kind = "small", title = T("bosses"), value = tostring(#(r.bosses or {})), vc = WHITE}) end
  -- bedste loot
  local list = {}
  for id, it in pairs(r.items) do list[#list + 1] = {id = id, n = it.n, v = aucLoaded() and it.a or it.v} end
  table.sort(list, function(a, b) return a.v > b.v end)
  if #list > 0 then
    y = y - 4
    y = row(y, {kind = "head", title = T("topLoot"), value = ""})
    for i = 1, math.min(3, #list) do
      local x = list[i]
      local name = (GII(x.id)) or ("item " .. x.id)
      y = row(y, {kind = "small", title = name .. " ×" .. x.n, value = money(x.v), vc = WHITE})
    end
  end
  return y - 6
end

local function drawDetails(y)
  -- denne session: indtaegt og udgifter
  if DB.showSess then
  y = row(y, {kind = "sep"}) - 4
  y = row(y, {kind = "head", title = T("sessHead"), value = ""})
  local items, mx = {}, 1
  for _, k in ipairs(INC) do local v = sess().inc[k] or 0; if v > 0 then items[#items + 1] = {k, v, false}; mx = math.max(mx, v) end end
  for _, k in ipairs(EXP) do local v = sess().exp[k] or 0; if v > 0 then items[#items + 1] = {k, v, true}; mx = math.max(mx, v) end end
  if #items == 0 then
    y = row(y, {kind = "small", title = T("measuring"), value = ""})
  else
    for _, it in ipairs(items) do
      local neg = it[3]
      y = row(y, {kind = "bar", title = T(it[1]), value = money(neg and -it[2] or it[2]), vc = neg and ORANGE or WHITE,
        frac = it[2] / mx, fc = neg and ORANGE or BLUE, fa = neg and 0.6 or 0.5})
    end
    local net = sessNet()
    y = y - 4
    y = row(y, {kind = "small", title = T("net"), value = (net >= 0 and "+" or "") .. money(net), vc = net >= 0 and GOLD or ORANGE})
  end
  end

  -- bedste farm spots
  if DB.showSpots then
  y = row(y, {kind = "sep"}) - 4
  y = row(y, {kind = "head", title = T("spotsHead"), value = ""})
  local zl = {}
  local useA = aucLoaded()
  for name, z in pairs(DB.zones) do
    if z.t >= MIN_ZONE then zl[#zl + 1] = {name = name, r = (useA and z.a or z.v) / z.t} end
  end
  table.sort(zl, function(a, b) return a.r > b.r end)
  if #zl == 0 then
    y = row(y, {kind = "small", title = T("noSpots"), value = ""})
  else
    local cur = GetZoneText and GetZoneText()
    for i = 1, math.min(5, #zl) do
      local z = zl[i]
      local now = z.name == cur
      y = row(y, {kind = "bar", title = z.name, tc = now and BLUE or GREY, value = money(z.r * 3600), vc = i == 1 and BLUE or WHITE,
        frac = z.r / zl[1].r, fc = BLUE, fa = i == 1 and 0.9 or 0.35})
    end
  end
  end

  -- farm-log
  if DB.showFarms then
  y = row(y, {kind = "sep"}) - 4
  y = row(y, {kind = "head", title = T("runsHead"), value = ""})
  local fl = farmList()
  if #fl == 0 then
    y = row(y, {kind = "small", title = T("noRuns"), value = ""})
  else
    -- dine farms sorteret efter guld i timen (alle runs med samme navn lagt sammen), bedste oeverst
    for i = 1, math.min(6, #fl) do
      local x = fl[i]
      local title = x.name .. (x.n > 1 and ("  |cff5c6270" .. x.n .. "x|r") or "")
      y = row(y, {kind = "bar", title = title, tc = i == 1 and BLUE or GREY, value = money(x.r * 3600), vc = i == 1 and BLUE or WHITE,
        frac = x.r / math.max(1e-9, fl[1].r), fc = BLUE, fa = i == 1 and 0.9 or 0.35})
    end
  end
  if DB.life.p >= 600 then
    y = y - 6
    y = row(y, {kind = "small", title = T("avgAll"), value = money(DB.life.c / DB.life.p * 3600), vc = GOLD})
  end
  end
  return y
end

local mmWant
local updateFuse  -- LevelETA-sektionen (defineres laengere nede)

local function hideLayout()
  for i = 1, #rowPool do rowPool[i]:Hide() end
  spark:Hide(); chip1:Hide(); chip2:Hide()
  runPause:Hide(); runStop:Hide(); logBtn:Hide(); setBtn:Hide(); lootBtn:Hide(); moreBtn:Hide()
end

local function refresh()
  if not DB then return end
  if DB.hidden then
    f:Hide()
  else
    local sc = DB.scale
    if DB.scaleFollow and LE() and type(LevelETADB) == "table" and type(LevelETADB.scale) == "number" then sc = LevelETADB.scale end
    if f._scale ~= sc then f._scale = sc; f:SetScale(sc) end
    rowN = 0
    hideLayout()
    local view = DB.view or "simple"
    local micro, line = view == "micro", view == "line"
    local wantW = micro and 200 or W
    if f._w ~= wantW then f._w = wantW; f:SetWidth(wantW) end
    local head = not micro and not line
    fTitle:SetShown(head); fLine:SetShown(head); lineText:SetShown(line)
    farmBtn:SetShown(not micro); graphBtn:SetShown(head); charsBtn:SetShown(head)

    local gi = goalInfo()
    -- guld i timen: groen over dit gennemsnit, orange under (kun naar den ikke er nul)
    local gColor, suffix = WHITE, ""
    if gi.r and gi.r > 0 and DB.life.p >= 1800 and DB.life.c > 0 then
      local d = gi.r / (DB.life.c / DB.life.p) - 1
      if d >= 0.1 then gColor = GREEN; suffix = "  |cff80e08c+" .. math.floor(d * 100 + 0.5) .. "%|r"
      elseif d <= -0.1 then gColor = ORANGE; suffix = "  |cffff9959-" .. math.min(99, math.floor(-d * 100 + 0.5)) .. "%|r" end
    end
    local gphText = gi.r and (money(gi.r * 3600) .. T("perHr")) or T("measuring")
    local run = DB.run
    local y

    if line then
      lineText:SetText(gphText); lineText:SetTextColor(gColor[1], gColor[2], gColor[3])
      y = -32
    elseif micro then
      y = row(-8, {kind = "main", title = T("gphShort"), value = gphText, vc = gColor, line = false}) - 4
    else
      y = -44
      if run then
        local rr = runRate(run)
        y = row(y, {kind = "main", title = string.format(T(run.paused and "paused" or "farming"), stopwatch(runTime(run))),
          tc = run.paused and GREY or {1, 0.45, 0.4}, value = rr and (money(rr * 3600) .. T("perHr")) or T("measuring"), vc = BLUE})
        y = row(y, {kind = "main", title = run.zone, value = money(runValue(run)), vc = GOLD})
        if run.inst and DG.rows then y = DG.rows(y, run) end
        y = y - 4
        runPause:ClearAllPoints(); runPause:SetPoint("TOPLEFT", f, "TOPLEFT", 14, y); runPause:SetSize((IW - 8) / 2, 22); runPause:Show()
        runPause.text:SetText(T(run.paused and "resume" or "pause"))
        runStop:ClearAllPoints(); runStop:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, y); runStop:SetSize((IW - 8) / 2, 22); runStop:Show()
        runStop.text:SetText(T("stop"))
        y = y - 28
      end
      if DB.noGoal then
        y = row(y, {kind = "main", title = T("goldW"), value = money(GetMoney()), vc = BLUE})
      else
        y = row(y, {kind = "main", title = goalLabel(),
          value = string.format("%s / %s  |cff5c6270%d%%|r", gold(gi.have), gold(gi.goal), math.floor(gi.frac * 100)), vc = BLUE, frac = gi.frac})
      end
      y = row(y, {kind = "main", title = T("gph") .. suffix, value = gphText, vc = gColor})
      if not DB.noGoal then
        y = row(y, {kind = "main", title = string.format(T("ready"), goalLabel()), value = etaText(gi), vc = GOLD, line = false})
      end
      -- mere eller mindre
      y = y - 4
      moreBtn:ClearAllPoints(); moreBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 14, y); moreBtn:Show()
      moreBtn.text:SetText((view == "more" and T("less") or T("more")) .. (view == "more" and "  -" or "  +"))
      y = y - 18

      if view == "more" then
        local net = sessNet()
        y = row(y, {kind = "main", title = T("session") .. " " .. dur(sessTime()), value = (net >= 0 and "+" or "") .. money(net),
          vc = net >= 0 and WHITE or ORANGE})
        local cl, cc = compareLine(gi)
        if cl and not DB.noGoal then y = row(y, {kind = "dot", title = cl, tc = {0.75, 0.78, 0.84}, dotc = cc}) end
        if DB.showSpark then y = drawSpark(y) end
        -- det sidste kvarter og taskerne
        local r15, have15 = paceRate(SHORT)
        y = y - 6
        chip1:ClearAllPoints(); chip1:SetPoint("TOPLEFT", 14, y)
        if r15 and have15 >= 300 then
          chip1:SetText("|cff9fd0ff" .. money(r15 * 3600) .. "|r |cff8c94a3" .. T("last15") .. "|r"); chip1:Show()
        else chip1:SetText(""); chip1:Hide() end
        chip2:ClearAllPoints()
        if chip1:IsShown() then chip2:SetPoint("LEFT", chip1, "RIGHT", 14, 0) else chip2:SetPoint("TOPLEFT", 14, y) end
        chip2:SetText("|cff9fd0ff" .. money(bagValue()) .. "|r |cff8c94a3" .. T("inBags") .. "|r"); chip2:Show()
        y = y - 16
        if run then y = drawRun(y - 4) end
        if DB.showSess or DB.showSpots or DB.showFarms then y = drawDetails(y - 4) end
        y = y - 8
        local bw = (IW - 12) / 3
        logBtn:ClearAllPoints(); logBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 14, y); logBtn:SetSize(bw, 20); logBtn:Show()
        lootBtn:ClearAllPoints(); lootBtn:SetPoint("LEFT", logBtn, "RIGHT", 6, 0); lootBtn:SetSize(bw, 20); lootBtn:Show()
        setBtn:ClearAllPoints(); setBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, y); setBtn:SetSize(bw, 20); setBtn:Show()
        y = y - 26
      end
    end
    f:SetHeight(-y + 12)
    f:Show()
  end

  -- farm-knappen oeverst
  if DB.run then
    farmBtn.text:SetText(stopwatch(runTime(DB.run)))
    if DB.run.paused then farmBtn:paint(0.55, 0.58, 0.64) else farmBtn:paint(1, 0.45, 0.4) end
  else
    farmBtn.text:SetText(T("farm")); farmBtn:paint(1, 0.82, 0.4)
  end
  -- kun naar indstillingen aendres: en knap-pose maa selv skjule og vise knappen
  if GoldETAMinimapButton and mmWant ~= DB.showMinimap then mmWant = DB.showMinimap; GoldETAMinimapButton:SetShown(DB.showMinimap) end
  if updateFuse then updateFuse() end
end

-- ---------- naeste maal: foerst mount (level 40), saa epic mount (level 60) ----------
-- ridning laeses fra dine skills (75 = mount, 150 = epic). Mount-samlingen bruges, hvis skill ikke kan laeses.
local function ridingRank()
  local best = 0
  pcall(function()
    if not (GetNumSkillLines and GetSkillLineInfo) then return end
    for i = 1, GetNumSkillLines() do
      local name, isHeader, _, rank = GetSkillLineInfo(i)
      if not isHeader and type(name) == "string" and name:lower():find("riding", 1, true) and type(rank) == "number" then
        best = math.max(best, rank)
      end
    end
  end)
  if best == 0 then
    pcall(function()
      if not (C_MountJournal and C_MountJournal.GetMountIDs) then return end
      for _, id in ipairs(C_MountJournal.GetMountIDs() or {}) do
        if select(11, C_MountJournal.GetMountInfoByID(id)) then best = 75; return end
      end
    end)
  end
  return best
end

local function setGoal(key)
  if key == "pNone" then DB.noGoal = true; return end  -- intet maal: kun guld i timen, session og logs
  DB.noGoal = false
  DB.goalName = key
  if key == "pCustom" then DB.goal = DB.customGoal or DB.goal; return end  -- dit eget maal: dit eget navn og beloeb
  DB.goal = key == "pEpic" and DB.epicGoal or DB.mountGoal
  DB.goalLevel = key == "pEpic" and 60 or 40
end

local function autoGoal()
  if not DB or not DB.goalAuto or DB.noGoal then return end
  local r = ridingRank()
  if r >= 150 then return end  -- epic er naaet: behold maalet som det er
  local want = r >= 75 and "pEpic" or "pMount"
  if DB.goalName ~= want then
    local was = DB.goalName
    setGoal(want)
    if was == "pMount" and want == "pEpic" then toast.show(T("mountDone"), T("nextEpic")) end
    refresh()
  end
end

-- ---------- gem farm run ----------
local saveFrame = CreateFrame("Frame", "GoldETASave", UIParent)
saveFrame:SetSize(300, 132); saveFrame:SetPoint("CENTER", 0, 120); saveFrame:SetFrameStrata("HIGH"); saveFrame:Hide()
skin(saveFrame, "Panel", 520, 1024)
movable(saveFrame, function() return true end)
saveFrame:SetScript("OnDragStop", saveFrame.StopMovingOrSizing)
local saveTitle = header(saveFrame); label(saveTitle, "saveHead")
local saveInfo = fs(saveFrame, F_SEMI, 11); saveInfo:SetPoint("TOPRIGHT", -14, -15); saveInfo:SetTextColor(0.62, 0.82, 1)
local edit = CreateFrame("EditBox", nil, saveFrame)
edit:SetSize(272, 24); edit:SetPoint("TOPLEFT", 14, -48); edit:SetAutoFocus(false)
edit:SetFont(F_SEMI, 12, ""); edit:SetTextColor(0.91, 0.92, 0.94); edit:SetTextInsets(10, 10, 0, 0)
do
  round(edit, "BACKGROUND", 1, 1, 1, 0.06)
end
local saveBtn = pill(saveFrame, nil, 130, 24); saveBtn:SetPoint("BOTTOMRIGHT", -14, 14); label(saveBtn.text, "save"); saveBtn:paint(1, 0.82, 0.4)
local discardBtn = pill(saveFrame, nil, 130, 24); discardBtn:SetPoint("BOTTOMLEFT", 14, 14); label(discardBtn.text, "discard")
local pendingRun

-- gem en run i farm-loggen (bruges af gem-vinduet og af dungeon runs, der gemmes af sig selv)
DG.save = function(r, name)
  local v = runValue(r)
  table.insert(DB.runs, {name = name, zone = r.zone, t = r.t, v = v, coin = r.coin, vend = r.vend, ah = r.ah, kills = r.kills, at = time()})
  while #DB.runs > 40 do table.remove(DB.runs, 1) end
  addFarm(name, r.zone, r.t, v, time())
  return v
end

local function finishSave(keep)
  local r = pendingRun
  pendingRun = nil
  saveFrame:Hide()
  if not (keep and r) then return end
  local name = edit:GetText()
  if not name or name:gsub("%s", "") == "" then name = runName(r) end
  local v = DG.save(r, name)
  local rr = r.t > 0 and v / r.t or 0
  toast.show(string.format(T("runSaved"), money(v)), string.format(T("runSub"), dur(r.t), money(rr * 3600), T("perHr")))
  refresh()
end
saveBtn:SetScript("OnClick", function() finishSave(true) end)
discardBtn:SetScript("OnClick", function() finishSave(false) end)
edit:SetScript("OnEnterPressed", function() finishSave(true) end)
edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

local function startRun()
  DB.run = {zone = (GetZoneText and GetZoneText()) or "?", t = 0, coin = 0, vend = 0, ah = 0, kills = 0, mobs = {}, items = {}, paused = false}
  if DB.hidden then DB.hidden = false end
  refresh()
end
local function stopRun()
  local r = DB.run
  if not r then return end
  if r.inst and DG.finish then DG.finish(r); return end  -- dungeon run: gemmes under instancens navn uden at spoerge
  DB.run = nil
  if r.t < 30 then refresh(); return end  -- under et halvt minut: ikke vaerd at gemme
  pendingRun = r
  edit:SetText(runName(r))
  saveInfo:SetText(money(runValue(r)) .. "  ·  " .. dur(r.t))
  saveFrame:Show()
  edit:SetFocus(); edit:HighlightText()
  refresh()
end
local function toggleRun() if DB.run then stopRun() else startRun() end end
GoldETA_ToggleFarm = function() if DB then toggleRun() end end  -- til keybind

-- hoejreklik skifter visning: simpel, kun tal, en linje, og rundt igen
local NEXT_VIEW = {simple = "micro", more = "micro", micro = "line", line = "simple"}
f:HookScript("OnDragStart", function() f._dragged = true end)
f:SetScript("OnMouseUp", function(_, btn)
  if not DB then return end
  if btn == "RightButton" then DB.view = NEXT_VIEW[DB.view or "simple"] or "simple"; refresh()
  elseif f._dragged then f._dragged = false  -- et traek er ikke et klik
  elseif DB.view == "micro" or DB.view == "line" then DB.view = (DB.bigView == "more") and "more" or "simple"; refresh()  -- klik paa det lille vindue: fold ud
  else
    -- klik paa logoet/titlen: lille igen (som i LayerETA). Den store visning huskes
    local cx, cy = GetCursorPosition()
    local sc = f:GetEffectiveScale()
    local top = f:GetTop()
    if cy and top and sc and sc > 0 and top - cy / sc <= 40 then
      DB.bigView = DB.view; DB.view = "micro"; refresh()
    end
  end
end)
farmBtn:SetScript("OnClick", toggleRun)
charsBtn:SetScript("OnClick", function() CH.toggle() end)
moreBtn:SetScript("OnClick", function() DB.view = (DB.view == "more") and "simple" or "more"; refresh() end)
runStop:SetScript("OnClick", stopRun)
runPause:SetScript("OnClick", function() if DB.run then DB.run.paused = not DB.run.paused; DB.run.left = nil; refresh() end end)
local function printFarmLog()
  local fl = farmList()
  print("|cffffd24a" .. T("logHead") .. "|r")
  if #fl == 0 then print(T("noRuns")) end
  for i, x in ipairs(fl) do
    print(string.format(T("logLine"), i, x.name, money(x.r * 3600), x.n, dur(x.t), money(x.best * 3600)))
  end
  if #fl > 0 then print("|cff8c94a3" .. T("logTip") .. "|r") end
end
logBtn:SetScript("OnClick", printFarmLog)
lootBtn:SetScript("OnClick", function() if LT.toggle then LT.toggle() end end)

-- ---------- dungeon runs: en run pr. instance, instances i timen, bosser og rekorder ----------
-- Gaar du ind i en dungeon, starter en farm run af sig selv. Gaar du ud, holder den pause. Nulstiller du
-- instancen (eller er du ude i 10 min), gemmes den under instancens navn, med en opsummering i chatten.
-- Kommer du ind i samme instance igen uden at nulstille, fortsaetter den samme run.
do
  local RESUME = 600
  local MARA, SCEPTER = 349, 17191
  -- Maraudons bosser efter npc id (virker paa alle sprog). Princess Theradras er sidste boss.
  local BOSS = {[13282] = true, [12258] = true, [12236] = true, [12237] = true, [12225] = true,
    [12203] = true, [13601] = true, [13596] = true, [12201] = true}
  local END_BOSS = {[MARA] = 12201}

  local function hidden(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, s = pcall(issecretvalue, v)
    return not ok or s == true
  end
  local function say(msg) print("|cffffd24aGoldETA|r  " .. msg) end
  local function plain(c)  -- beloeb uden ikoner, til chat med andre
    c = math.floor((c or 0) + 0.5)
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    if g > 0 then return g .. "g " .. s .. "s" end
    return s .. "s " .. k .. "c"
  end

  -- er vi i en dungeon? navn og instance id. Kun 5-mands dungeons: en raid er ikke en farm run
  local function instNow()
    if type(IsInInstance) ~= "function" then return nil end
    local ok, inInst, itype = pcall(IsInInstance)
    if not ok or hidden(inInst) or hidden(itype) or not inInst or itype ~= "party" then return nil end
    local name, _, _, _, _, _, _, id = GetInstanceInfo()
    if hidden(name) then name = nil end
    if hidden(id) then id = nil end
    return name or (GetRealZoneText and GetRealZoneText()) or "?", id
  end

  -- instances den sidste time: InstanceETA's tal, hvis den er installeret, ellers GoldETA's egne
  local function lock()
    if type(InstanceETA_Lockout) == "function" then
      local ok, h, hl, nextAt = pcall(InstanceETA_Lockout)
      if ok and type(h) == "number" then return h, hl or 5, nextAt end
    end
    local now, keep = time(), {}
    for _, t in ipairs(ADB.enters or {}) do if now - t < 3600 then keep[#keep + 1] = t end end
    table.sort(keep)
    ADB.enters = keep
    local hl = 5
    return #keep, hl, (#keep >= hl) and (keep[#keep - hl + 1] + 3600) or nil
  end
  DG.lock = lock

  local function rec(inst)
    DB.records = type(DB.records) == "table" and DB.records or {}
    local x = DB.records[inst]
    if type(x) ~= "table" then x = {n = 0}; DB.records[inst] = x end
    x.top = x.top or {}; x.boss = x.boss or {}
    return x
  end

  -- raekker under runnen i vinduet: instances i timen, og nedtaelling naar du er ude
  DG.rows = function(y, r)
    local h, hl, nextAt = lock()
    local v = h .. "/" .. hl
    if nextAt and nextAt > time() then v = v .. "  |cff8c94a3" .. string.format(T("freeIn"), stopwatch(nextAt - time())) .. "|r" end
    y = row(y, {kind = "small", title = T("instHour"), value = v, vc = h >= hl and ORANGE or (h == hl - 1 and GOLD or GREEN)})
    if r.left then
      y = row(y, {kind = "small", title = T("resetHint"),
        value = string.format(T("savesIn"), stopwatch(math.max(0, RESUME - (time() - r.left)))), vc = GREY})
    end
    return y
  end

  local function hasBoss(r, id)
    for _, b in ipairs(r.bosses or {}) do if b.id == id then return true end end
  end

  -- en boss er doed: tiden fra runnens start, og din hurtigste tid paa den boss
  local function bossKill(name, id)
    local r = DB.run
    if not (r and r.inst and not r.left) or type(name) ~= "string" or name == "" then return end
    r.bosses = r.bosses or {}
    for _, b in ipairs(r.bosses) do
      if b.n == name or (id and b.id == id) then
        if id and not b.id then b.id = id end
        return
      end
    end
    local t = r.t or 0
    r.bosses[#r.bosses + 1] = {n = name, id = id, t = t}
    local x = rec(r.inst)
    local pb = x.boss[name]
    if DB.chatSum then
      local line = name .. "  " .. stopwatch(t)
      if pb and t < pb then line = line .. "  |cff80e08c" .. T("newPB") .. "|r"
      elseif pb then line = line .. "  |cff8c94a3" .. string.format(T("bestW"), stopwatch(pb)) .. "|r" end
      say(line)
    end
    if not pb or t < pb then x.boss[name] = t end
    refresh()
  end

  local function npcOf(guid)
    if type(guid) ~= "string" or hidden(guid) then return nil end
    return tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
  end
  -- doede bosser du har i target eller under musen
  local function scanUnits()
    for _, u in ipairs({"target", "mouseover"}) do
      if UnitExists(u) then
        local id = npcOf(UnitGUID(u))
        if id and BOSS[id] then
          local ok, dead = pcall(UnitIsDead, u)
          if ok and not hidden(dead) and dead then
            local name = UnitName(u)
            if not hidden(name) then bossKill(name, id) end
          end
        end
      end
    end
  end
  -- naar du looter en boss
  local function scanLoot()
    if type(GetLootSourceInfo) ~= "function" or type(GetNumLootItems) ~= "function" then return end
    for i = 1, GetNumLootItems() do
      local ok, guid = pcall(GetLootSourceInfo, i)
      local id = ok and npcOf(guid)
      if id and BOSS[id] then
        local name = UnitExists("target") and npcOf(UnitGUID("target")) == id and UnitName("target") or nil
        if name and not hidden(name) then bossKill(name, id) end
        return
      end
    end
  end

  -- gem en dungeon run, opdater rekorder og skriv en opsummering
  DG.finish = function(r)
    if DB.run == r then DB.run = nil end
    local v = runValue(r)
    if (r.t or 0) < 30 or (v <= 0 and #(r.bosses or {}) == 0) then refresh(); return end  -- kun lige inde og ud igen
    v = DG.save(r, r.inst)
    local x = rec(r.inst)
    x.n = (x.n or 0) + 1
    local perHr = r.t > 0 and v / r.t * 3600 or 0
    local news = {}
    if not x.best or v > x.best then
      if x.best then news[#news + 1] = T("recBest") end
      x.best, x.bestAt = v, time()
    end
    if r.t >= 120 and (not x.rate or perHr > x.rate) then
      if x.rate then news[#news + 1] = T("recRate") end
      x.rate = perHr
    end
    local endBoss = END_BOSS[r.map]
    if endBoss and hasBoss(r, endBoss) and (not x.fast or r.t < x.fast) then
      if x.fast then news[#news + 1] = T("recFast") end
      x.fast = r.t
    end
    local me = {v = v, t = r.t, at = time(), b = #(r.bosses or {})}
    table.insert(x.top, me)
    table.sort(x.top, function(a, b) return a.v > b.v end)
    while #x.top > 10 do table.remove(x.top) end
    local place
    for i, e in ipairs(x.top) do if e == me then place = i end end
    DB.lastInst = r.inst
    if DB.chatSum then
      local nb = #(r.bosses or {})
      say(string.format(T("sumLine"), r.inst, money(v), stopwatch(r.t), money(perHr), T("perHr"))
        .. (nb > 0 and ("  ·  " .. string.format(T("sumBoss"), nb)) or ""))
      for _, n in ipairs(news) do say("|cff80e08c" .. n .. "|r") end
      if place and x.n > 1 then say("|cff8c94a3" .. string.format(T("topPlace"), place, r.inst) .. "|r") end
    end
    toast.show(news[1] or string.format(T("instDone"), r.inst, money(v)), string.format(T("runSub"), dur(r.t), money(perHr), T("perHr")))
    if DG.recRefresh then DG.recRefresh() end
    refresh()
  end

  -- ind og ud af instances
  -- noStart: efter en /reload eller et login starter der ingen ny run, kun naar du faktisk gaar ind i en dungeon
  DG.check = function(noStart)
    if not DB or not ADB then return end
    local name, id = instNow()
    local r = DB.run
    if name then
      if id == MARA then DB.maraName = name end
      if r and r.inst then
        local gone = r.last and time() - r.last > RESUME  -- logget ud laenge inde i instancen
        if r.inst == name and not gone and not r.left then return end  -- stadig inde
        if r.inst == name and not gone and not r.reset and time() - r.left < RESUME then
          r.left, r.paused = nil, false; refresh(); return  -- tilbage i samme instance
        end
        DG.finish(r)
      elseif r then
        return  -- en farm run, du selv har startet, fortsaetter og taeller dungeonen med
      end
      if not DB.autoInst or noStart then return end
      startRun()
      r = DB.run
      r.inst, r.map, r.zone, r.bosses, r.last = name, id, name, {}, time()
      ADB.enters = ADB.enters or {}
      table.insert(ADB.enters, time())
      if DB.chatSum then
        -- lidt senere, saa InstanceETA (hvis den er med) har talt den nye instance med
        local function tell() local h, hl = lock(); say(string.format(T("runStarted"), name, h .. "/" .. hl)) end
        if C_Timer and C_Timer.After then C_Timer.After(3, tell) else tell() end
      end
      refresh()
    elseif r and r.inst and not r.left then
      r.left, r.paused = time(), true
      refresh()
    end
  end

  -- "Maraudon has been reset." (spillets egen tekst, saa det virker paa alle sprog)
  local resetPat
  local function onSystem(msg)
    local r = DB and DB.run
    if not (r and r.inst and r.left) or type(msg) ~= "string" or hidden(msg) then return end
    if resetPat == nil then
      resetPat = false
      local g = _G.INSTANCE_RESET_SUCCESS
      if type(g) == "string" and g:find("%%s") then
        local p = g:gsub("%%s", "\1"):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("\1", "(.+)")
        resetPat = "^" .. p .. "$"
      end
    end
    if not resetPat then return end
    local inst = msg:match(resetPat)
    if inst and inst == r.inst then DG.finish(r) end
  end

  local slotAcc, wasFull = 0, nil
  DG.tick = function()
    local r = DB.run
    if r and r.inst then
      if r.left then
        if time() - r.left >= RESUME then DG.finish(r); r = nil end
      else
        r.last = time()
        scanUnits()
      end
    end
    -- en besked for hver X guld i runnen
    r = DB.run
    if r and not r.paused and (DB.milestone or 0) > 0 then
      local step = DB.milestone * 10000
      local m = math.floor(runValue(r) / step)
      if m > (r.ms or 0) then
        r.ms = m
        toast.show(string.format(T("msHead"), gold(m * step)), string.format(T("msSub"), stopwatch(r.t)))
      end
    end
    -- lyd naar en instance bliver fri igen
    slotAcc = slotAcc + 1
    if slotAcc >= 5 then
      slotAcc = 0
      local h, hl = lock()
      local full = h >= hl
      if wasFull and not full and DB.slotAlert then
        toast.show(T("slotFree"), string.format(T("slotFreeSub"), h, hl))
        if PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.READY_CHECK) or 8960) end
      end
      wasFull = full
    end
  end

  -- rekorder som tekst (indstillinger og /geta records)
  DG.recText = function(inst)
    local x = DB.records and inst and DB.records[inst]
    if type(x) ~= "table" or (x.n or 0) == 0 then return T("noRecords") end
    local L = {}
    local function ln(a, b) L[#L + 1] = "|cff8c94a3" .. a .. "|r  " .. b end
    L[1] = "|cffffd24a" .. inst .. "|r  |cff8c94a3" .. string.format(T("recRuns"), x.n) .. "|r"
    if x.best then ln(T("recMost"), money(x.best)) end
    if x.rate then ln(T("recRateW"), money(x.rate) .. T("perHr")) end
    if x.fast then ln(T("recFastW"), stopwatch(x.fast)) end
    if #x.top > 1 then
      L[#L + 1] = "|cffffd24a" .. T("recTop") .. "|r"
      for i = 1, math.min(5, #x.top) do
        local e = x.top[i]
        L[#L + 1] = string.format("%d.  %s  |cff8c94a3%s|r", i, money(e.v), stopwatch(e.t))
      end
    end
    return table.concat(L, "\n")
  end
  DG.records = function()
    local inst = DB.lastInst
    say(DG.recText(inst))
    local x = inst and DB.records and DB.records[inst]
    if type(x) == "table" and type(x.boss) == "table" then
      local b = {}
      for n, t in pairs(x.boss) do b[#b + 1] = {n = n, t = t} end
      table.sort(b, function(p, q) return p.t < q.t end)
      if #b > 0 then say("|cffffd24a" .. T("recBoss") .. "|r") end
      for _, e in ipairs(b) do say(e.n .. "  " .. stopwatch(e.t)) end
    end
  end

  -- del din run, session eller alt i chatten (party, guild, say)
  DG.share = function(where, what)
    local ch = where
    if not ch then
      if IsInRaid and IsInRaid() then ch = "RAID"
      elseif IsInGroup and IsInGroup() then ch = "PARTY"
      else ch = "SAY" end
    end
    local msg
    local r = DB.run
    if what == "all" then
      local p = DB.life.p
      msg = string.format(T("shareAll"), plain(DB.life.c), dur(p), plain(p > 0 and DB.life.c / p * 3600 or 0))
    elseif r and (r.t or 0) > 0 then
      msg = string.format(T("shareRun"), r.inst or r.zone, plain(runValue(r)), dur(r.t), plain(runValue(r) / r.t * 3600))
    else
      local t, net = sessTime(), sessNet()
      msg = string.format(T("shareSess"), plain(net), dur(t), plain(t > 0 and net / t * 3600 or 0))
    end
    if (ch == "PARTY" and not (IsInGroup and IsInGroup())) or (ch == "GUILD" and not (IsInGuild and IsInGuild())) then ch = "SAY" end
    SendChatMessage(msg, ch)
  end

  -- ---------- knap til Scepter of Celebras: vises ved Maraudon, naar du har den i taskerne ----------
  local sb = CreateFrame("Button", "GoldETAScepterButton", UIParent, "SecureActionButtonTemplate")
  sb:SetSize(40, 40); sb:SetFrameStrata("MEDIUM"); sb:Hide()
  sb:SetAttribute("type", "item"); sb:SetAttribute("item", "item:" .. SCEPTER)
  sb:RegisterForClicks("AnyUp", "AnyDown")
  sb:SetMovable(true); sb:SetClampedToScreen(true); sb:RegisterForDrag("LeftButton")
  round(sb, "BACKGROUND", 0.05, 0.06, 0.08, 0.92, 8)
  local icon = sb:CreateTexture(nil, "ARTWORK"); icon:SetPoint("TOPLEFT", 4, -4); icon:SetPoint("BOTTOMRIGHT", -4, 4)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  local cd = CreateFrame("Cooldown", nil, sb, "CooldownFrameTemplate"); cd:SetAllPoints(icon)
  local hl = sb:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(icon); hl:SetColorTexture(1, 1, 1, 0.15)
  sb:SetScript("OnDragStart", function(self) if IsShiftKeyDown() and not InCombatLockdown() then self:StartMoving() end end)
  sb:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    DB.scepterPos = {p, rp, x, y}
  end)
  sb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(SCEPTER) else GameTooltip:AddLine(T("scepterName"), 1, 1, 1) end
    GameTooltip:AddLine(T("scepterTip"), 0.55, 0.58, 0.64)
    GameTooltip:Show()
  end)
  sb:SetScript("OnLeave", function() GameTooltip:Hide() end)

  local function count(id)
    local f = (C_Item and C_Item.GetItemCount) or GetItemCount
    local ok, n = pcall(f, id)
    return ok and type(n) == "number" and n or 0
  end
  local function nearMara()
    local name, id = instNow()
    if name then return id == MARA end
    local sub = (GetSubZoneText and GetSubZoneText()) or ""
    if hidden(sub) then return false end
    return sub ~= "" and (sub == DB.maraName or sub == "Maraudon")
  end
  local placed = false
  local function updScepter()
    if not DB or InCombatLockdown() then return end
    if not placed then
      placed = true
      sb:ClearAllPoints()
      local p = DB.scepterPos
      if type(p) == "table" and p[1] then sb:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else sb:SetPoint("CENTER", UIParent, "CENTER", 0, -140) end
    end
    local want = DB.scepterBtn and count(SCEPTER) > 0 and nearMara()
    if want then
      local tex = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(SCEPTER)) or (GetItemIcon and GetItemIcon(SCEPTER))
      icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
      local gcd = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
      local ok, start, d = pcall(gcd, SCEPTER)
      if ok and start and d and d > 0 then cd:SetCooldown(start, d) else cd:Clear() end
    end
    sb:SetShown(want and true or false)
  end
  DG.scepter = updScepter

  local D = CreateFrame("Frame")
  for _, ev in ipairs({"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "CHAT_MSG_SYSTEM",
    "ENCOUNTER_END", "LOOT_OPENED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN"}) do
    pcall(D.RegisterEvent, D, ev)
  end
  D:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, a5)
    if not DB or not ADB then return end
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
      local noStart = event == "PLAYER_ENTERING_WORLD" and (a1 or a2) and true or false  -- login eller /reload
      if C_Timer and C_Timer.After then C_Timer.After(1, function() DG.check(noStart); updScepter() end) else DG.check(noStart); updScepter() end
    elseif event == "CHAT_MSG_SYSTEM" then onSystem(a1)
    elseif event == "ENCOUNTER_END" then if a5 == 1 and not hidden(a2) then bossKill(a2, nil) end
    elseif event == "LOOT_OPENED" then scanLoot()
    else updScepter() end
  end)
end

-- ---------- historik og graf: indtaegt og udgifter pr. dag, fordelt paa kilder ----------
local G = {}
do
  local function dayKey(t) return date("%Y-%m-%d", t) end
  local function today()
    DB.days = DB.days or {}
    local k = dayKey(time())
    local d = DB.days[k]
    if not d then d = {inc = {}, exp = {}}; DB.days[k] = d end
    d.inc, d.exp = d.inc or {}, d.exp or {}
    return d
  end
  -- hver guld-aendring gemmes pr. dag og kilde (samme kilder som "Denne session")
  G.add = function(cat, delta)
    if not DB or delta == 0 then return end
    local d = today()
    if delta > 0 then d.inc[cat] = (d.inc[cat] or 0) + delta
    else d.exp[cat] = (d.exp[cat] or 0) - delta end
    if not G.pruned then
      G.pruned = true
      local cut = dayKey(time() - 60 * 86400)
      for key in pairs(DB.days) do if key < cut then DB.days[key] = nil end end
    end
    if G.frame and G.frame:IsShown() then G.draw() end
  end
  G.track = function() end  -- (gammel snapshot-maaling, ikke brugt mere)

  local COLS = {
    loot = {0.95, 0.62, 0.18}, vendor = {0.38, 0.62, 1}, quest = {0.22, 0.78, 0.58}, mail = {0.95, 0.38, 0.28},
    trade = {0.72, 0.52, 1}, otherIn = {0.62, 0.64, 0.7},
    repair = {1, 0.45, 0.45}, flight = {0.38, 0.62, 1}, training = {0.72, 0.52, 1}, ahSpend = {0.95, 0.62, 0.18},
    buy = {0.22, 0.78, 0.58}, otherOut = {0.62, 0.64, 0.7}, net = {1, 0.82, 0.29},
  }
  local GW, X0, CW, CH, TOPY = 520, 64, 230, 200, -112
  local g = CreateFrame("Frame", "GoldETAGraph", UIParent)
  g:SetSize(GW, 362); g:SetPoint("CENTER"); g:SetFrameStrata("HIGH"); g:Hide()
  skin(g, "Wide", 1040, 2048); solo(g)
  movable(g, function() return true end)
  g:SetScript("OnDragStop", g.StopMovingOrSizing)
  tinsert(UISpecialFrames, "GoldETAGraph")
  label(header(g), "graphTitle")
  local cx = CreateFrame("Button", nil, g)
  cx:SetSize(20, 20); cx:SetPoint("TOPRIGHT", -10, -10)
  local cxT = fs(cx, F_BOLD, 16); cxT:SetPoint("CENTER"); cxT:SetText("×"); cxT:SetTextColor(0.55, 0.58, 0.64)
  cx:SetScript("OnEnter", function() cxT:SetTextColor(1, 1, 1) end)
  cx:SetScript("OnLeave", function() cxT:SetTextColor(0.55, 0.58, 0.64) end)
  cx:SetScript("OnClick", function() g:Hide() end)
  G.frame = g

  -- knapper: indtaegt / udgifter / netto, 7 / 14 / 30 dage, akkumuleret
  local mode, days, cum = "inc", 7, false
  local modeB, rangeB = {}, {}
  local function paintAll()
    for k, b in pairs(modeB) do if k == mode then b:paint(1, 0.82, 0.4) else b:paint(0.55, 0.58, 0.64) end end
    for k, b in pairs(rangeB) do if k == days then b:paint(1, 0.82, 0.4) else b:paint(0.55, 0.58, 0.64) end end
  end
  local x = 14
  for _, m in ipairs({{"inc", "income"}, {"exp", "expenses"}, {"net", "netW"}}) do
    local b = pill(g, nil, 72, 22); b:SetPoint("TOPLEFT", x, -48); label(b.text, m[2]); x = x + 78
    b:SetScript("OnClick", function() mode = m[1]; paintAll(); G.draw() end)
    modeB[m[1]] = b
  end
  x = x + 8
  for _, n in ipairs({7, 14, 30}) do
    local b = pill(g, nil, 42, 22); b:SetPoint("TOPLEFT", x, -48); b.text:SetText(n .. "d"); x = x + 48
    b:SetScript("OnClick", function() days = n; paintAll(); G.draw() end)
    rangeB[n] = b
  end
  x = x + 8  -- the last pill fills the rest of the row, so it never runs past the window edge
  local cumB = pill(g, nil, GW - 14 - x, 22); cumB:SetPoint("TOPLEFT", x, -48); label(cumB.text, "cumulative")
  cumB:SetScript("OnClick", function() cum = not cum; if cum then cumB:paint(1, 0.82, 0.4) else cumB:paint(0.55, 0.58, 0.64) end; G.draw() end)
  cumB:paint(0.55, 0.58, 0.64)
  paintAll()

  -- selve grafen
  local c = CreateFrame("Frame", nil, g); c:SetPoint("TOPLEFT", X0, TOPY); c:SetSize(CW, CH)
  local grid, gridT = {}, {}
  for i = 0, 4 do
    local t = c:CreateTexture(nil, "BORDER"); t:SetHeight(1); t:SetColorTexture(1, 1, 1, i == 0 and 0.14 or 0.06)
    local tx = fs(g, F_SEMI, 10); tx:SetTextColor(0.55, 0.58, 0.64); tx:SetJustifyH("RIGHT")
    grid[i], gridT[i] = t, tx
  end
  local xl = {}
  for i = 1, 3 do local t = fs(g, F_SEMI, 10); t:SetTextColor(0.55, 0.58, 0.64); xl[i] = t end
  xl[1]:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, -6)
  xl[2]:SetPoint("TOP", c, "BOTTOM", 0, -6)
  xl[3]:SetPoint("TOPRIGHT", c, "BOTTOMRIGHT", 0, -6)
  local empty = fs(c, F_SEMI, 12); empty:SetPoint("CENTER"); empty:SetTextColor(0.55, 0.58, 0.64); label(empty, "noHist")
  local canLine = c.CreateLine ~= nil
  local segs, dots = {}, {}
  local function seg(i)
    local l = segs[i]
    if l == nil then
      local ok, nl = pcall(c.CreateLine, c, nil, "ARTWORK")
      l = (ok and nl) or false
      if l then l:SetThickness(2) end
      segs[i] = l
    end
    return l
  end
  local function dot(i)
    local t = dots[i]
    if not t then t = c:CreateTexture(nil, "OVERLAY"); t:SetSize(5, 5); t:SetTexture(TEX .. "Dot"); dots[i] = t end
    return t
  end
  -- musen over en dag: tooltip med alle kilder den dag
  local hits = {}
  local cur = {}

  -- forklaring til hoejre: farve, navn og sum for perioden
  local LX = X0 + CW + 22
  local leg = {}
  for i = 1, 8 do
    local sw = g:CreateTexture(nil, "ARTWORK"); sw:SetSize(12, 2)
    local nm = fs(g, F_SEMI, 11); nm:SetTextColor(0.85, 0.87, 0.92)
    local v = fs(g, F_BOLD, 11); v:SetJustifyH("RIGHT")
    sw:SetPoint("TOPLEFT", g, "TOPLEFT", LX, TOPY - 6 - (i - 1) * 20)
    nm:SetPoint("LEFT", sw, "RIGHT", 6, 0)
    v:SetPoint("RIGHT", g, "TOPLEFT", GW - 16, TOPY - 7 - (i - 1) * 20)
    leg[i] = {sw = sw, nm = nm, v = v}
  end

  local function nice(raw)
    if raw <= 0 then return 1 end
    local mag = 10 ^ math.floor(math.log10 and math.log10(raw) or (math.log(raw) / math.log(10)))
    local n = raw / mag
    return (n <= 1 and 1 or n <= 2 and 2 or n <= 5 and 5 or 10) * mag
  end

  G.draw = function()
    if not DB then return end
    local now = time()
    local base = midnight(now) + 43200
    local ts, series = {}, {}
    for i = 1, days do ts[i] = base - (days - i) * 86400 end
    local keys = mode == "inc" and INC or mode == "exp" and EXP or {"net"}
    local any = false
    for _, k in ipairs(keys) do series[#series + 1] = {k = k, v = {}, sum = 0} end
    for i, t in ipairs(ts) do
      local d = DB.days and DB.days[dayKey(t)]
      if d then any = true end
      for _, s in ipairs(series) do
        local v = 0
        if d then
          if s.k == "net" then
            for _, k in ipairs(INC) do v = v + ((d.inc or {})[k] or 0) end
            for _, k in ipairs(EXP) do v = v - ((d.exp or {})[k] or 0) end
          elseif mode == "inc" then v = (d.inc or {})[s.k] or 0
          else v = (d.exp or {})[s.k] or 0 end
        end
        s.sum = s.sum + v
        s.v[i] = cum and s.sum or v
      end
    end
    -- kun kilder med noget i perioden, stoerst foerst
    local shown = {}
    for _, s in ipairs(series) do if s.k == "net" or s.sum ~= 0 then shown[#shown + 1] = s end end
    table.sort(shown, function(a, b) return math.abs(a.sum) > math.abs(b.sum) end)
    while #shown > 7 do table.remove(shown) end
    empty:SetShown(not any)

    local lo, hi = 0, 1
    for _, s in ipairs(shown) do for i = 1, days do
      if s.v[i] > hi then hi = s.v[i] end
      if s.v[i] < lo then lo = s.v[i] end
    end end
    local step = nice((hi - lo) / 4)
    hi = math.ceil(hi / step) * step; lo = math.floor(lo / step) * step
    if hi - lo < step * 4 then hi = lo + step * 4 end
    local function Y(v) return (v - lo) / (hi - lo) * CH end
    for i = 0, 4 do
      local v = lo + (hi - lo) * i / 4
      local y = CH * i / 4
      grid[i]:ClearAllPoints(); grid[i]:SetPoint("LEFT", c, "BOTTOMLEFT", 0, y); grid[i]:SetPoint("RIGHT", c, "BOTTOMRIGHT", 0, y)
      grid[i]:SetColorTexture(1, 1, 1, v == 0 and 0.16 or 0.06)
      gridT[i]:ClearAllPoints(); gridT[i]:SetPoint("RIGHT", c, "BOTTOMLEFT", -6, y)
      gridT[i]:SetText(v == 0 and "0" or ((v < 0 and "-" or "") .. gold(math.abs(v))))
    end
    local function dstr(t) local d = date("*t", t); return string.format("%d. %s", d.day, T("months")[d.month]) end
    xl[1]:SetText(dstr(ts[1])); xl[2]:SetText(dstr(ts[math.floor((days + 1) / 2)])); xl[3]:SetText(T("todayW"))

    local dx = CW / math.max(1, days - 1)
    local si, di = 0, 0
    for _, s in ipairs(shown) do
      local col = COLS[s.k] or COLS.otherIn
      for i = 1, days do
        local px, py = (i - 1) * dx, Y(s.v[i])
        if i > 1 then
          si = si + 1
          local l = canLine and seg(si)
          if l then
            l:SetColorTexture(col[1], col[2], col[3], 0.95)
            l:SetStartPoint("BOTTOMLEFT", c, (i - 2) * dx, Y(s.v[i - 1])); l:SetEndPoint("BOTTOMLEFT", c, px, py); l:Show()
          end
        end
        if not canLine or days <= 14 then
          di = di + 1
          local t = dot(di); t:SetVertexColor(col[1], col[2], col[3]); t:ClearAllPoints(); t:SetPoint("CENTER", c, "BOTTOMLEFT", px, py); t:Show()
        end
      end
    end
    for i = si + 1, #segs do if segs[i] then segs[i]:Hide() end end
    for i = di + 1, #dots do dots[i]:Hide() end

    -- forklaring
    local total = 0
    for i, r in ipairs(leg) do
      local s = shown[i]
      if s then
        local col = COLS[s.k] or COLS.otherIn
        r.sw:SetColorTexture(col[1], col[2], col[3], 1); r.sw:Show()
        r.nm:SetText(T(s.k == "net" and "netW" or s.k)); r.nm:Show()
        r.v:SetText(money(s.sum)); r.v:SetTextColor(0.91, 0.92, 0.94); r.v:Show()
        total = total + s.sum
      elseif i == #shown + 1 and mode ~= "net" and #shown > 1 then
        r.sw:Hide(); r.nm:SetText("|cffffd24a" .. T("total") .. "|r"); r.nm:Show()
        r.v:SetText(money(total)); r.v:SetTextColor(1, 0.82, 0.29); r.v:Show()
      else
        r.sw:Hide(); r.nm:Hide(); r.v:Hide()
      end
    end

    -- felter til musen, et pr. dag
    cur = {ts = ts, shown = shown, cum = cum}
    for i = 1, 30 do
      local h = hits[i]
      if i <= days then
        if not h then
          h = CreateFrame("Frame", nil, c); h:EnableMouse(true)
          h:SetScript("OnEnter", function(self)
            local j = self.i
            local t = cur.ts and cur.ts[j]
            if not t then return end
            local d = date("*t", t)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(string.format("%s %d. %s", T("daysFull")[d.wday], d.day, T("months")[d.month]), 1, 0.82, 0.3)
            for _, s in ipairs(cur.shown) do
              local col = COLS[s.k] or COLS.otherIn
              GameTooltip:AddDoubleLine(T(s.k == "net" and "netW" or s.k), money(s.v[j]), col[1], col[2], col[3], 1, 1, 1)
            end
            GameTooltip:Show()
          end)
          h:SetScript("OnLeave", function() GameTooltip:Hide() end)
          hits[i] = h
        end
        h.i = i
        h:ClearAllPoints(); h:SetSize(math.max(8, dx), CH)
        h:SetPoint("CENTER", c, "BOTTOMLEFT", (i - 1) * dx, CH / 2); h:Show()
      elseif h then
        h:Hide()
      end
    end
  end
  g:SetScript("OnShow", function() G.draw() end); g:HookScript("OnShow", function(self) self:Raise() end)
  G.toggle = function() if g:IsShown() then g:Hide() else g:Show() end end
  graphBtn:SetScript("OnClick", G.toggle)
end

-- ---------- sektion i LevelETA's vindue ----------
do
  local sec, rowsF, h = nil, {}, 0
  local SW = W - 28
  local function sRow(i)
    local c = rowsF[i]
    if c then return c end
    c = CreateFrame("Frame", nil, sec)
    c.title = fs(c, F_SEMI, 12); c.title:SetPoint("LEFT"); c.title:SetJustifyH("LEFT")
    c.value = fs(c, F_BOLD, 13); c.value:SetPoint("RIGHT"); c.value:SetJustifyH("RIGHT")
    c.track = c:CreateTexture(nil, "ARTWORK"); c.track:SetPoint("BOTTOMLEFT", 0, 1); c.track:SetPoint("BOTTOMRIGHT", 0, 1)
    c.track:SetHeight(3); c.track:SetColorTexture(1, 1, 1, 0.08)
    c.fill = c:CreateTexture(nil, "OVERLAY"); c.fill:SetPoint("BOTTOMLEFT", c.track, "BOTTOMLEFT"); c.fill:SetHeight(3)
    c.fill:SetColorTexture(1, 0.82, 0.29, 0.9)
    c.dot = c:CreateTexture(nil, "ARTWORK"); c.dot:SetSize(7, 7); c.dot:SetTexture(TEX .. "Dot"); c.dot:SetPoint("LEFT", 1, 0)
    rowsF[i] = c
    return c
  end
  local sepT, headT, viaT

  local function build(parent)
    sec = CreateFrame("Frame", nil, parent)
    sec:SetAllPoints(parent)
    sepT = sec:CreateTexture(nil, "ARTWORK"); sepT:SetHeight(1); sepT:SetColorTexture(1, 1, 1, 0.06)
    sepT:SetPoint("TOPLEFT", 0, -6); sepT:SetPoint("TOPRIGHT", 0, -6)
    headT = fs(sec, F_BOLD, 11); headT:SetTextColor(1, 0.82, 0.4); headT:SetPoint("TOPLEFT", 0, -16)
    viaT = fs(sec, F_SEMI, 10); viaT:SetTextColor(0.36, 0.38, 0.44); viaT:SetPoint("TOPRIGHT", 0, -17)
    updateFuse()
  end

  local function height() return h end

  updateFuse = function()
    local api = LE()
    if not api then return end
    if not api._goldReg then
      api._goldReg = true
      pcall(api.RegisterSection, ADDON, build, height)
      return
    end
    local newH = 0
    if DB.fuse and sec and not DB.noGoal then  -- intet maal: intet at vise i LevelETA's vindue
      local gi = goalInfo()
      headT:SetText(string.format(T("goalHead"), goalLabel())); viaT:SetText("")
      local y = -34
      local c = sRow(1)
      c:SetHeight(28); c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, y); c:SetPoint("TOPRIGHT", 0, y)
      c.title:SetText(gold(gi.have) .. " / " .. gold(gi.goal)); c.title:SetTextColor(0.55, 0.58, 0.64)
      if gi.done then
        c.value:SetText(string.format("|cff5c6270%d%%|r", math.floor(gi.frac * 100)))
      else
        c.value:SetText(string.format("|cffffd24a%s|r  |cff5c6270%d%%|r", gi.r and (money(gi.r * 3600) .. T("perHr")) or T("measuring"), math.floor(gi.frac * 100)))
      end
      c.track:Show(); c.fill:Show(); c.dot:Hide()
      c.fill:SetWidth(SW * math.max(0.02, gi.frac)); c:Show()
      y = y - 28
      c = sRow(2)
      c:SetHeight(24); c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, y); c:SetPoint("TOPRIGHT", 0, y)
      c.title:SetText(T("goldReady")); c.title:SetTextColor(0.55, 0.58, 0.64)
      c.value:SetText("|cffffd24a" .. (etaText(gi)) .. "|r")
      c.track:Hide(); c.fill:Hide(); c.dot:Hide(); c:Show()
      y = y - 24
      local cl, cc = compareLine(gi)
      c = sRow(3)
      if cl then
        c:SetHeight(18); c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, y); c:SetPoint("TOPRIGHT", 0, y)
        c.title:ClearAllPoints(); c.title:SetPoint("LEFT", 13, 0)
        c.title:SetFont(F_SEMI, 11); c.title:SetText(cl); c.title:SetTextColor(0.75, 0.78, 0.84)
        c.value:SetText(""); c.track:Hide(); c.fill:Hide()
        c.dot:SetVertexColor(cc[1], cc[2], cc[3]); c.dot:Show(); c:Show()
        y = y - 18
      else
        c:Hide()
      end
      newH = -y + 2
      sec:Show()
    elseif sec then
      sec:Hide()
    end
    if newH ~= h then
      h = newH
      if api.Refresh then pcall(api.Refresh) end  -- LevelETA's vindue skal skifte hoejde
    end
  end
end

-- ---------- indstillinger ----------
local S, controls, toggleSettings, toggleWindow
do
local SW, COL = 520, 260
S = CreateFrame("Frame", "GoldETASettings", UIParent)
S:SetSize(SW, 480); S:SetPoint("CENTER"); S:SetFrameStrata("HIGH"); S:Hide()
skin(S, "Wide", 1040, 2048); solo(S)
movable(S, function() return true end)
S:SetScript("OnDragStop", S.StopMovingOrSizing)
tinsert(UISpecialFrames, "GoldETASettings")
local sTitle = header(S)
label(sTitle, "settings")

local closeX = CreateFrame("Button", nil, S)
closeX:SetSize(20, 20); closeX:SetPoint("TOPRIGHT", -10, -10)
local closeT = fs(closeX, F_BOLD, 16); closeT:SetPoint("CENTER"); closeT:SetText("×"); closeT:SetTextColor(0.55, 0.58, 0.64)
closeX:SetScript("OnEnter", function() closeT:SetTextColor(1, 1, 1) end)
closeX:SetScript("OnLeave", function() closeT:SetTextColor(0.55, 0.58, 0.64) end)
closeX:SetScript("OnClick", function() S:Hide() end)

controls = {}
local colX = 0
local host = S

local function section(y, key)
  local t = fs(host, F_BOLD, 11); t:SetPoint("TOPLEFT", colX + 18, y); t:SetTextColor(1, 0.82, 0.4)
  label(t, key)
end

local function toggle(y, lkey, get, set)
  local c = CreateFrame("CheckButton", nil, host)
  c:SetSize(32, 18); c:SetPoint("TOPRIGHT", host, "TOPLEFT", colX + COL - 18, y)
  local off = c:CreateTexture(nil, "ARTWORK"); off:SetAllPoints(); off:SetTexture(TEX .. "ToggleOff"); off:SetTexCoord(0, 1, 0, 36 / 64)
  local on = c:CreateTexture(nil, "ARTWORK"); on:SetAllPoints(); on:SetTexture(TEX .. "ToggleOn"); on:SetTexCoord(0, 1, 0, 36 / 64)
  local t = fs(host, F_SEMI, 12); t:SetPoint("TOPLEFT", colX + 18, y - 2); t:SetTextColor(0.85, 0.87, 0.92)
  label(t, lkey)
  local function show() local v = get(); on:SetShown(v); off:SetShown(not v) end
  c:SetScript("OnClick", function() set(not get()); show(); refresh() end)
  c.load = show
  controls[#controls + 1] = c
end

local function slider(y, lkey, minV, maxV, step, get, set, fmt)
  local t = fs(host, F_SEMI, 12); t:SetPoint("TOPLEFT", colX + 18, y); t:SetTextColor(0.85, 0.87, 0.92)
  label(t, lkey)
  local val = fs(host, F_BOLD, 12); val:SetPoint("TOPRIGHT", host, "TOPLEFT", colX + COL - 18, y); val:SetTextColor(1, 0.82, 0.4)
  local tw = COL - 36
  local s = CreateFrame("Slider", nil, host)
  s:SetOrientation("HORIZONTAL")
  s:SetSize(tw, 16); s:SetPoint("TOPLEFT", colX + 18, y - 18)
  local track = s:CreateTexture(nil, "BACKGROUND")
  track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(3); track:SetColorTexture(1, 1, 1, 0.12)
  local fill = s:CreateTexture(nil, "ARTWORK")
  fill:SetPoint("LEFT"); fill:SetHeight(3); fill:SetColorTexture(1, 0.8, 0.35, 0.9)
  s:SetThumbTexture(TEX .. "Thumb")
  local thumb = s:GetThumbTexture(); if thumb then thumb:SetSize(16, 16) end
  s:SetMinMaxValues(minV, maxV); s:SetValueStep(step)
  if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
  s:EnableMouseWheel(true)
  s:SetScript("OnMouseWheel", function(self, d)
    self:SetValue(math.max(minV, math.min(maxV, self:GetValue() + d * step)))
  end)
  local function paint(v)
    val:SetText(fmt(v))
    fill:SetWidth(math.max(1, tw * (v - minV) / (maxV - minV)))
  end
  s:SetScript("OnValueChanged", function(self, v)
    v = math.floor(v / step + 0.5) * step
    paint(v)
    if self.loading then return end
    set(v); refresh()
  end)
  s.load = function() s.loading = true; s:SetValue(get()); paint(get()); s.loading = false end
  controls[#controls + 1] = s
end

-- et tekstfelt: Enter eller klik vaek gemmer, Esc fortryder
local function input(y, lkey, get, set, numeric)
  local t = fs(host, F_SEMI, 12); t:SetPoint("TOPLEFT", colX + 18, y); t:SetTextColor(0.85, 0.87, 0.92)
  label(t, lkey)
  local e = CreateFrame("EditBox", nil, host)
  e:SetSize(COL - 36, 24); e:SetPoint("TOPLEFT", colX + 18, y - 18); e:SetAutoFocus(false)
  e:SetFont(F_SEMI, 12, ""); e:SetTextColor(0.91, 0.92, 0.94); e:SetTextInsets(10, 10, 0, 0)
  e:SetMaxLetters(numeric and 7 or 28)
  if numeric and e.SetNumeric then e:SetNumeric(true) end
  round(e, "BACKGROUND", 1, 1, 1, 0.06)
  local function commit(self)
    if self.done then return end
    self.done = true
    set(self:GetText()); self:ClearFocus(); refresh()
    for _, c in ipairs(controls) do c.load() end
  end
  e:SetScript("OnEditFocusGained", function(self) self.done = false end)
  e:SetScript("OnEnterPressed", commit)
  e:SetScript("OnEditFocusLost", commit)
  e:SetScript("OnEscapePressed", function(self) self.done = true; self:SetText(get()); self:ClearFocus() end)
  e.load = function() if not e:HasFocus() then e:SetText(get()) end end
  controls[#controls + 1] = e
end

local TABS = {"tabWindow", "tabGoal", "tabTime", "tabDungeon"}
local pages, tabBtns = {}, {}
local function paintTabs()
  for k, b in ipairs(tabBtns) do
    local on = k == (DB and DB.tab or 1)
    b:paint(on and 1 or 0.55, on and 0.82 or 0.58, on and 0.4 or 0.64)
    b.bg:SetAlpha(on and 1 or 0.45)
  end
end
local function showTab(i)
  DB.tab = i
  for k, p in ipairs(pages) do p:SetShown(k == i) end
  paintTabs()
end
local TBW = (SW - 36 - 8 * (#TABS - 1)) / #TABS
for i, key in ipairs(TABS) do
  local b = pill(S, nil, TBW); b:SetPoint("TOPLEFT", 18 + (i - 1) * (TBW + 8), -48); label(b.text, key)
  b:SetScript("OnClick", function() showTab(i) end)
  tabBtns[i] = b
  local pg = CreateFrame("Frame", nil, S); pg:SetAllPoints(S); pg:Hide()
  pages[i] = pg
end
local pctFmt = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end
local clockFmt = function(v) return hhmm(v) end

-- fane 1: vinduet
host = pages[1]
colX = 0
section(-92, "winSec")
toggle(-114, "showWin", function() return not DB.hidden end, function(v) DB.hidden = not v end)
toggle(-142, "lock", function() return DB.locked end, function(v) DB.locked = v end)
toggle(-170, "showMinimap", function() return DB.showMinimap end, function(v) DB.showMinimap = v end)
toggle(-254, "compactW", function() return DB.view == "line" end, function(v) DB.view = v and "line" or "simple" end)
toggle(-280, "simpleW", function() return DB.view == "micro" end, function(v) DB.view = v and "micro" or "simple" end)
toggle(-306, "growUpW", function() return DB.growUp end, function(v) DB.growUp = v; pinTop() end)
slider(-202, "size", 0.6, 2.0, 0.05, function() return f._scale or DB.scale end, function(v) DB.scale = v; DB.scaleFollow = false end, pctFmt)
colX = COL
section(-92, "detailSec")
toggle(-114, "showSess", function() return DB.showSess end, function(v) DB.showSess = v end)
toggle(-142, "showSpots", function() return DB.showSpots end, function(v) DB.showSpots = v end)
toggle(-170, "showFarms", function() return DB.showFarms end, function(v) DB.showFarms = v end)
toggle(-198, "fuse", function() return DB.fuse end, function(v) DB.fuse = v end)
toggle(-226, "countBags", function() return DB.countBags end, function(v) DB.countBags = v end)
toggle(-254, "sparkW", function() return DB.showSpark end, function(v) DB.showSpark = v end)

-- fane 2: maal
host = pages[2]
colX = 0
section(-92, "goalSec")
slider(-116, "goalAmount", 5, 2000, 5, function() return math.floor(DB.goal / 10000) end,
  function(v)
    DB.goal = v * 10000
    if DB.goalName == "pEpic" then DB.epicGoal = DB.goal
    elseif DB.goalName == "pCustom" then DB.customGoal = DB.goal
    else DB.mountGoal = DB.goal end
  end, function(v) return v .. GI end)
slider(-162, "goalLevel", 10, 60, 1, function() return DB.goalLevel end, function(v) DB.goalLevel = v end,
  function(v) return tostring(v) end)
-- dit eget maal: skriv et navn eller et beloeb, saa skifter maalet til dit eget
local function useCustom()
  if DB.goalName ~= "pCustom" or DB.noGoal then
    DB.customGoal = DB.customGoal or DB.goal
    DB.goalAuto = false
    setGoal("pCustom")
  end
end
input(-212, "goalNameW", function() return DB.customName or "" end, function(v)
  v = (v or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if v == (DB.customName or "") then return end
  DB.customName = v; useCustom()
end)
input(-264, "goalExact", function() return tostring(math.floor((DB.goalName == "pCustom" and DB.goal or DB.customGoal or DB.goal) / 10000)) end, function(v)
  local g = tonumber(v)
  if not g or g < 1 then return end
  if DB.goalName == "pCustom" and not DB.noGoal and DB.goal == g * 10000 then return end
  DB.customGoal = g * 10000; useCustom(); DB.goal = DB.customGoal
end, true)
colX = COL
section(-92, "presets")
local function preset(y, key)
  local b = pill(host, nil, COL - 36); b:SetPoint("TOPLEFT", colX + 18, y)
  label(b.text, key)
  b:SetScript("OnClick", function()
    DB.goalAuto = false  -- du har selv valgt: skift ikke automatisk
    setGoal(key)
    for _, c in ipairs(controls) do c.load() end
    refresh()
  end)
end
preset(-114, "pMount")
preset(-146, "pEpic")
preset(-178, "pCustom")
preset(-210, "pNone")
toggle(-248, "autoGoal", function() return DB.goalAuto end, function(v) DB.goalAuto = v; if v then DB.noGoal = false; autoGoal() end end)

-- fane 3: spilletid
host = pages[3]
colX = 0
section(-92, "rhythm")
toggle(-114, "useRhythm", function() return DB.schedule end, function(v) DB.schedule = v end)
slider(-146, "wake", 0, 1410, 30, function() return DB.sleepEnd end, function(v) DB.sleepEnd = v end, clockFmt)
slider(-192, "bed", 0, 1410, 30, function() return DB.sleepStart end, function(v) DB.sleepStart = v end, clockFmt)
toggle(-250, "goalHours", function() return DB.goalHours end, function(v) DB.goalHours = v end)
colX = COL
local rInfo = fs(host, F_SEMI, 11); rInfo:SetPoint("TOPLEFT", colX + 18, -116); rInfo:SetTextColor(0.55, 0.58, 0.64)
rInfo:SetWidth(SW - COL - 36); rInfo:SetMaxLines(3); rInfo:SetJustifyH("LEFT"); rInfo:SetJustifyV("TOP"); if rInfo.SetWordWrap then rInfo:SetWordWrap(true) end; if rInfo.SetMaxLines then rInfo:SetMaxLines(0) end  -- bryd linjen, saa den ikke loeber ud over kanten
label(rInfo, "rhythmInfo")

-- fane 4: dungeons (farm runs i instances, rekorder, del i chatten)
host = pages[4]
colX = 0
section(-92, "dungeonSec")
toggle(-114, "autoInst", function() return DB.autoInst end, function(v) DB.autoInst = v end)
toggle(-142, "chatSum", function() return DB.chatSum end, function(v) DB.chatSum = v end)
toggle(-170, "slotAlert", function() return DB.slotAlert end, function(v) DB.slotAlert = v end)
toggle(-198, "scepterBtn", function() return DB.scepterBtn end, function(v) DB.scepterBtn = v; if DG.scepter then DG.scepter() end end)
slider(-228, "milestone", 0, 500, 10, function() return DB.milestone or 0 end, function(v) DB.milestone = v end,
  function(v) return v > 0 and (v .. GI) or T("offW") end)
section(-280, "shareSec")
local shareP = pill(host, nil, 106); shareP:SetPoint("TOPLEFT", colX + 18, -298); label(shareP.text, "shareParty")
shareP:SetScript("OnClick", function() DG.share("PARTY") end)
local shareG = pill(host, nil, 106); shareG:SetPoint("LEFT", shareP, "RIGHT", 12, 0); label(shareG.text, "shareGuild")
shareG:SetScript("OnClick", function() DG.share("GUILD") end)
colX = COL
section(-92, "recordsSec")
local recText = fs(host, F_SEMI, 11); recText:SetPoint("TOPLEFT", colX + 18, -116); recText:SetWidth(SW - COL - 36)
recText:SetJustifyH("LEFT"); recText:SetJustifyV("TOP"); recText:SetTextColor(0.85, 0.87, 0.92)
if recText.SetWordWrap then recText:SetWordWrap(true) end
if recText.SetMaxLines then recText:SetMaxLines(0) end
if recText.SetSpacing then recText:SetSpacing(3) end
DG.recRefresh = function() if DG.recText then recText:SetText(DG.recText(DB.lastInst)) end end
host:HookScript("OnShow", DG.recRefresh)
host = S

-- info: LevelETA og Auctionator
local infoText = fs(S, F_SEMI, 11); infoText:SetPoint("TOPLEFT", 18, -350); infoText:SetTextColor(0.55, 0.58, 0.64)
label(infoText, "standalone")
local leDot = S:CreateTexture(nil, "ARTWORK"); leDot:SetSize(7, 7); leDot:SetPoint("TOPLEFT", 19, -370); leDot:SetTexture(TEX .. "Dot")
local leText = fs(S, F_SEMI, 11); leText:SetPoint("TOPLEFT", 32, -368)
local aucDot = S:CreateTexture(nil, "ARTWORK"); aucDot:SetSize(7, 7); aucDot:SetPoint("TOPLEFT", 19, -388); aucDot:SetTexture(TEX .. "Dot")
local aucText = fs(S, F_SEMI, 11); aucText:SetPoint("TOPLEFT", 32, -386)
aucText:SetWidth(SW - 50); aucText:SetJustifyH("LEFT"); if aucText.SetWordWrap then aucText:SetWordWrap(true) end; if aucText.SetMaxLines then aucText:SetMaxLines(0) end

local langBtn = pill(S, nil, 140); langBtn:SetPoint("BOTTOMLEFT", 18, 16); label(langBtn.text, "language")
langBtn:SetScript("OnClick", function()
  DB.lang = (DB.lang == "da") and "en" or "da"
  updateLabels(); refresh()
  S:GetScript("OnShow")(S)
end)
local resetBtn = pill(S, nil, 130); resetBtn:SetPoint("LEFT", langBtn, "RIGHT", 10, 0); label(resetBtn.text, "reset")
resetBtn:SetScript("OnClick", function() DB.sess = newSession(); refresh() end)
local doneBtn = pill(S, nil, 100); doneBtn:SetPoint("BOTTOMRIGHT", -18, 16); label(doneBtn.text, "close")
doneBtn:SetScript("OnClick", function() S:Hide() end)

local function status(dot, text, ok, yes, no)
  if ok then
    dot:SetVertexColor(0.36, 1, 0.48); text:SetText(T(yes)); text:SetTextColor(0.85, 0.87, 0.92)
  else
    dot:SetVertexColor(0.54, 0.56, 0.6); text:SetText(T(no)); text:SetTextColor(0.55, 0.58, 0.64)
  end
end
S:SetScript("OnShow", function()
  -- kun et sæt indstillinger ad gangen: LevelETA's lukkes, naar GoldETA's aabnes
  if type(LevelETASettings) == "table" and LevelETASettings.IsShown and LevelETASettings:IsShown() then LevelETASettings:Hide() end
  updateLabels()
  status(leDot, leText, LE() ~= nil, "leFound", "leMissing")
  status(aucDot, aucText, aucLoaded() and true or false, "aucFound", "aucMissing")
  if aucLoaded() then aucText:SetText(string.format(T("srcFound"), aucName() or "?")) end
  for _, c in ipairs(controls) do c.load() end
  showTab(DB.tab or 1)
end)
S:HookScript("OnShow", function(self) self:Raise() end)

toggleSettings = function() S:SetShown(not S:IsShown()) end
setBtn:SetScript("OnClick", function() toggleSettings() end)
toggleWindow = function()
  -- gaar ud fra den gemte tilstand, ikke fra om vinduet lige er synligt (en knap-pose eller andet addon kan klikke uden for vores egen knap)
  DB.hidden = not DB.hidden
  if DB.hidden then f:Hide() else f:Show(); refresh() end
  if S:IsShown() then for _, c in ipairs(controls) do c.load() end end
end
end

-- ---------- karakterer: guld, guld i timen og maal for alle dine karakterer ----------
do
  local ROWS, RH = 14, 22
  local c = CreateFrame("Frame", "GoldETACharacters", UIParent)
  c:SetSize(330, 120); c:SetPoint("CENTER", 0, 60); c:SetFrameStrata("HIGH"); c:Hide()
  skin(c, "Panel", 520, 1024); solo(c)
  movable(c, function() return true end)
  c:SetScript("OnDragStop", c.StopMovingOrSizing)
  tinsert(UISpecialFrames, "GoldETACharacters")
  label(header(c), "charsTitle")
  local cx = CreateFrame("Button", nil, c)
  cx:SetSize(20, 20); cx:SetPoint("TOPRIGHT", -10, -10)
  local cxT = fs(cx, F_BOLD, 16); cxT:SetPoint("CENTER"); cxT:SetText("×"); cxT:SetTextColor(0.55, 0.58, 0.64)
  cx:SetScript("OnEnter", function() cxT:SetTextColor(1, 1, 1) end)
  cx:SetScript("OnLeave", function() cxT:SetTextColor(0.55, 0.58, 0.64) end)
  cx:SetScript("OnClick", function() c:Hide() end)
  local total = fs(c, F_BOLD, 12); total:SetPoint("TOPRIGHT", -36, -14); total:SetJustifyH("RIGHT")
  local rows = {}
  for i = 1, ROWS do
    local r = {}
    r.name = fs(c, F_SEMI, 12); r.name:SetPoint("TOPLEFT", 14, -48 - (i - 1) * RH); r.name:SetWidth(110); r.name:SetJustifyH("LEFT")
    r.m = fs(c, F_BOLD, 12); r.m:SetPoint("TOPRIGHT", -112, -48 - (i - 1) * RH); r.m:SetJustifyH("RIGHT")
    r.r = fs(c, F_SEMI, 11); r.r:SetPoint("TOPRIGHT", -14, -49 - (i - 1) * RH); r.r:SetJustifyH("RIGHT")
    r.line = c:CreateTexture(nil, "ARTWORK"); r.line:SetHeight(1); r.line:SetColorTexture(1, 1, 1, 0.05)
    r.line:SetPoint("TOPLEFT", 14, -48 - (i - 1) * RH - 18); r.line:SetPoint("TOPRIGHT", -14, -48 - (i - 1) * RH - 18)
    rows[i] = r
  end
  local foot = fs(c, F_SEMI, 11); foot:SetTextColor(0.55, 0.58, 0.64)
  CH.draw = function()
    if not (DB and ADB) then return end
    local list, sum = {}, 0
    for _, x in pairs(ADB.chars) do list[#list + 1] = x; sum = sum + (x.m or 0) end
    table.sort(list, function(a, b) return (a.m or 0) > (b.m or 0) end)
    local meKey = ADB.chars[charKey()]
    local n = math.min(ROWS, #list)
    local enough = 0
    for i = 1, ROWS do
      local r, x = rows[i], list[i]
      if x then
        local cc = RAID_CLASS_COLORS and x.class and RAID_CLASS_COLORS[x.class]
        r.name:SetText(DG and DG.charLabel and DG.charLabel(x, list) or (x.name or "?"))
        if x == meKey then r.name:SetText(r.name:GetText() .. "  |cff5c6270*|r") end
        if cc then r.name:SetTextColor(cc.r, cc.g, cc.b) else r.name:SetTextColor(0.85, 0.87, 0.92) end
        r.m:SetText(money(x.m or 0)); r.m:SetTextColor(1, 1, 1)
        local gh = x.r and x.r > 0 and money(x.r * 3600) .. T("perHr") or "|cff5c6270-|r"
        r.r:SetText(gh); r.r:SetTextColor(0.62, 0.82, 1)
        r.name:Show(); r.m:Show(); r.r:Show(); r.line:Show()
        if not DB.noGoal and (x.m or 0) >= DB.goal then enough = enough + 1 end
      else r.name:Hide(); r.m:Hide(); r.r:Hide(); r.line:Hide() end
    end
    total:SetText("|cff8c94a3" .. T("charsTotal") .. "|r " .. money(sum)); total:SetTextColor(1, 0.82, 0.29)
    foot:ClearAllPoints(); foot:SetPoint("TOPLEFT", 14, -48 - math.max(n, 1) * RH - 6)
    if n <= 1 then foot:SetText(T("charsNone"))
    elseif DB.noGoal then foot:SetText("")
    else foot:SetText(string.format(T("charsEnough"), enough, #list, gold(DB.goal))) end
    c:SetHeight(48 + math.max(n, 1) * RH + 34)
  end
  c:SetScript("OnShow", CH.draw); c:HookScript("OnShow", function(self) self:Raise() end)
  CH.toggle = function() c:SetShown(not c:IsShown()) end
end

-- ---------- loot: alt hvad du har lootet i sessionen eller farm runnen, med antal og vaerdi ----------
do
  local ROWS, RH = 16, 22
  local c = CreateFrame("Frame", "GoldETALoot", UIParent)
  c:SetSize(320, 120); c:SetPoint("CENTER", 40, 40); c:SetFrameStrata("HIGH"); c:Hide()
  skin(c, "Panel", 520, 1024); solo(c)
  movable(c, function() return true end)
  c:SetScript("OnDragStop", c.StopMovingOrSizing)
  tinsert(UISpecialFrames, "GoldETALoot")
  label(header(c), "lootTitle")
  local cx = CreateFrame("Button", nil, c)
  cx:SetSize(20, 20); cx:SetPoint("TOPRIGHT", -10, -10)
  local cxT = fs(cx, F_BOLD, 16); cxT:SetPoint("CENTER"); cxT:SetText("×"); cxT:SetTextColor(0.55, 0.58, 0.64)
  cx:SetScript("OnEnter", function() cxT:SetTextColor(1, 1, 1) end)
  cx:SetScript("OnLeave", function() cxT:SetTextColor(0.55, 0.58, 0.64) end)
  cx:SetScript("OnClick", function() c:Hide() end)
  -- which list: the session or the farm run (only while one runs)
  local which = "sess"
  local tabS = pill(c, nil, 70, 20); tabS:SetPoint("TOPRIGHT", -36, -10); label(tabS.text, "lootSess")
  local tabR = pill(c, nil, 70, 20); tabR:SetPoint("RIGHT", tabS, "LEFT", -5, 0); label(tabR.text, "lootRun")
  local total = fs(c, F_BOLD, 12); total:SetJustifyH("RIGHT")
  local totalL = fs(c, F_SEMI, 11); totalL:SetTextColor(0.55, 0.58, 0.64)
  local offset = 0
  local rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Button", nil, c)
    r:SetHeight(RH); r:SetPoint("TOPLEFT", 14, -44 - (i - 1) * RH); r:SetPoint("TOPRIGHT", -14, -44 - (i - 1) * RH)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 0, 0); r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.v = fs(r, F_BOLD, 12); r.v:SetPoint("RIGHT", 0, 0); r.v:SetJustifyH("RIGHT")
    r.n = fs(r, F_SEMI, 11); r.n:SetPoint("RIGHT", r.v, "LEFT", -10, 0); r.n:SetTextColor(0.55, 0.58, 0.64)
    r.name = fs(r, F_SEMI, 12); r.name:SetPoint("LEFT", r.icon, "RIGHT", 7, 0); r.name:SetPoint("RIGHT", r.n, "LEFT", -8, 0); r.name:SetJustifyH("LEFT")
    r.line = r:CreateTexture(nil, "ARTWORK"); r.line:SetHeight(1); r.line:SetColorTexture(1, 1, 1, 0.05)
    r.line:SetPoint("BOTTOMLEFT"); r.line:SetPoint("BOTTOMRIGHT")
    r:SetScript("OnEnter", function(self)
      if not self.id then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      pcall(GameTooltip.SetItemByID, GameTooltip, self.id)
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
  end
  local empty = fs(c, F_SEMI, 12); empty:SetPoint("TOPLEFT", 14, -50); empty:SetTextColor(0.55, 0.58, 0.64)
  LT.draw = function()
    if not DB then return end
    if which == "run" and not DB.run then which = "sess" end
    tabR:SetShown(DB.run ~= nil)
    tabS.text:SetTextColor(which == "sess" and 1 or 0.55, which == "sess" and 0.82 or 0.58, which == "sess" and 0.4 or 0.64)
    tabR.text:SetTextColor(which == "run" and 1 or 0.55, which == "run" and 0.82 or 0.58, which == "run" and 0.4 or 0.64)
    local src = which == "run" and DB.run and DB.run.items or sess().items or {}
    local useA = aucLoaded()
    local list, sum = {}, 0
    for id, it in pairs(src) do
      local v = useA and it.a or it.v
      list[#list + 1] = {id = id, n = it.n, v = v}
      sum = sum + v
    end
    table.sort(list, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.id < b.id end)
    offset = math.max(0, math.min(offset, #list - ROWS))
    local n = math.min(ROWS, #list)
    for i = 1, ROWS do
      local r, x = rows[i], list[i + offset]
      if x then
        local name, _, q, _, _, _, _, _, _, icon = GII(x.id)
        r.id = x.id
        r.icon:SetTexture(icon or 134400)
        r.name:SetText(name or ("item " .. x.id))
        local qc = ITEM_QUALITY_COLORS and q and ITEM_QUALITY_COLORS[q]
        if qc then r.name:SetTextColor(qc.r, qc.g, qc.b) else r.name:SetTextColor(0.85, 0.87, 0.92) end
        r.n:SetText("×" .. x.n)
        r.v:SetText(money(x.v)); r.v:SetTextColor(1, 1, 1)
        r:Show()
      else r.id = nil; r:Hide() end
    end
    empty:SetShown(#list == 0); empty:SetText(T("lootNone"))
    local bottom = -44 - math.max(n, #list == 0 and 1 or 0) * RH - 8
    totalL:ClearAllPoints(); totalL:SetPoint("TOPLEFT", 14, bottom); totalL:SetText(T("lootTotal") .. (#list > ROWS and ("  |cff5c6270" .. #list .. " items|r") or ""))
    total:ClearAllPoints(); total:SetPoint("TOPRIGHT", -14, bottom); total:SetText(money(sum)); total:SetTextColor(1, 0.82, 0.29)
    c:SetHeight(-bottom + 28)
  end
  c:EnableMouseWheel(true)
  c:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3; LT.draw() end)
  tabS:SetScript("OnClick", function() which = "sess"; offset = 0; LT.draw() end)
  tabR:SetScript("OnClick", function() which = "run"; offset = 0; LT.draw() end)
  c:SetScript("OnShow", function() if DB and DB.run then which = "run" end; LT.draw() end)
  c:HookScript("OnShow", function(self) self:Raise() end)
  LT.toggle = function() c:SetShown(not c:IsShown()) end
  -- a new item: the open list follows, a moment later (several items can come at once)
  local soon
  LT.refresh = function()
    if not c:IsShown() or soon then return end
    soon = true
    C_Timer.After(0.3, function() soon = nil; if c:IsShown() then LT.draw() end end)
  end
end

-- ---------- minimap-knap ----------
local mmb = CreateFrame("Button", "GoldETAMinimapButton", Minimap)
mmb:SetSize(31, 31); mmb:SetFrameStrata("MEDIUM"); mmb:SetFrameLevel(8)
mmb:RegisterForClicks("LeftButtonUp", "RightButtonUp"); mmb:RegisterForDrag("LeftButton")
mmb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local mmBg = mmb:CreateTexture(nil, "BACKGROUND")
mmBg:SetSize(20, 20); mmBg:SetPoint("TOPLEFT", 7, -5); mmBg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
local mmIcon = mmb:CreateTexture(nil, "ARTWORK")
mmIcon:SetSize(21, 21); mmIcon:SetPoint("TOPLEFT", 5, -5); mmIcon:SetTexture(LOGO)
local mmBorder = mmb:CreateTexture(nil, "OVERLAY")
mmBorder:SetSize(53, 53); mmBorder:SetPoint("TOPLEFT"); mmBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
-- look like a LibDBIcon button: centred like the others in minimap bags, and skins such as
-- DarkMode (which dress every "LibDBIcon10_" button, ring included) dress this one too
mmBg:ClearAllPoints(); mmIcon:ClearAllPoints(); mmBorder:ClearAllPoints(); mmBorder:SetPoint("TOPLEFT")
if AddonCompartmentFrame then
  mmBorder:SetSize(50, 50); mmBg:SetSize(24, 24); mmBg:SetPoint("CENTER"); mmIcon:SetSize(18, 18); mmIcon:SetPoint("CENTER")
else
  mmBorder:SetSize(53, 53); mmBg:SetSize(20, 20); mmBg:SetPoint("TOPLEFT", 7, -5); mmIcon:SetSize(17, 17); mmIcon:SetPoint("TOPLEFT", 7, -6)
end
if _G["LibDBIcon10_GoldETA"] == nil then _G["LibDBIcon10_GoldETA"] = mmb end

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local function placeButton()
  local a = math.rad(DB.mmAngle)
  local rad = (Minimap:GetWidth() / 2) + 5
  mmb:ClearAllPoints()
  mmb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * rad, math.sin(a) * rad)
end
mmb:SetScript("OnDragStart", function(self)
  self:SetScript("OnUpdate", function()
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local sc = Minimap:GetEffectiveScale()
    DB.mmAngle = math.deg(atan2(py / sc - my, px / sc - mx))
    placeButton()
  end)
end)
mmb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
-- et klik, uanset om det kommer fra vores egen knap eller fra en knap-pose, der kalder OnClick selv
local function mmClick(btn)
  if not DB then return end
  if IsShiftKeyDown and IsShiftKeyDown() then toggleRun()
  elseif btn == "RightButton" then toggleSettings()
  else toggleWindow() end
end
mmb:SetScript("OnClick", function(_, btn) mmClick(btn) end)
GoldETA_MinimapClick = mmClick  -- til knap-poser, der vil kalde klikket direkte

-- LibDataBroker: saa knap-poser og bars (ButtonBin, Titan og andre) kan vise GoldETA og klikke paa den
do
  local ok, ldb = pcall(function() return LibStub and LibStub("LibDataBroker-1.1", true) end)
  if ok and ldb then
    pcall(function()
      ldb:NewDataObject("GoldETA", {
        type = "launcher", label = NAME, icon = LOGO,
        OnClick = function(_, btn) mmClick(btn) end,
        OnTooltipShow = function(tt)
          tt:AddLine(NAME, 1, 0.82, 0.3)
          tt:AddLine(T("tipLeft"), 0.6, 0.6, 0.6); tt:AddLine(T("tipRight"), 0.6, 0.6, 0.6); tt:AddLine(T("tipShift"), 0.6, 0.6, 0.6)
        end,
      })
    end)
  end
end
mmb:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine(NAME, 1, 0.82, 0.3)
  local gi = goalInfo()
  GameTooltip:AddDoubleLine(T("gph"), gi.r and money(gi.r * 3600) or T("measuring"), 0.85, 0.85, 0.85, 0.62, 0.82, 1)
  if not DB.noGoal then
    GameTooltip:AddDoubleLine(string.format(T("ready"), goalLabel()),
      etaText(gi), 0.85, 0.85, 0.85, 1, 0.82, 0)
  end
  -- alle karakterer paa kontoen
  local list, sum = {}, 0
  for _, c in pairs(ADB.chars) do list[#list + 1] = c; sum = sum + (c.m or 0) end
  if #list > 1 then
    table.sort(list, function(a, b) return (a.m or 0) > (b.m or 0) end)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("chars"), 1, 0.82, 0.4)
    for i = 1, math.min(10, #list) do
      local c = list[i]
      local cc = RAID_CLASS_COLORS and c.class and RAID_CLASS_COLORS[c.class]
      GameTooltip:AddDoubleLine(DG and DG.charLabel and DG.charLabel(c, list) or c.name, money(c.m), cc and cc.r or 0.85, cc and cc.g or 0.85, cc and cc.b or 0.85, 1, 1, 1)
    end
    GameTooltip:AddDoubleLine(T("allChars"), money(sum), 1, 0.82, 0.4, 1, 1, 1)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(T("tipLeft"), 0.6, 0.6, 0.6)
  GameTooltip:AddLine(T("tipRight"), 0.6, 0.6, 0.6)
  GameTooltip:AddLine(T("tipShift"), 0.6, 0.6, 0.6)
  GameTooltip:AddLine(T("tipCompact"), 0.6, 0.6, 0.6)
  GameTooltip:Show()
end)
mmb:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- ---------- hvor kommer pengene fra? ----------
local ctx = {}         -- hvilke vinduer er aabne (merchant, mail, AH, taxa, traener, handel)
local until_ = {}      -- korte tidsvinduer efter en haendelse: loot, quest, reparation, flyvning, handel
local lastMoney
local function within(k) return until_[k] and clock() <= until_[k] end

local function category(delta)
  if delta > 0 then
    if ctx.merchant then return "vendor" end
    if ctx.mail then return "mail" end
    if ctx.quest then return "quest" end
    if within("loot") then return "loot" end
    if within("quest") then return "quest" end
    if within("merchant") then return "vendor" end
    if ctx.trade or within("trade") then return "trade" end
    return "otherIn"
  end
  if ctx.merchant or within("merchant") then
    if within("repair") then return "repair" end
    return "buy"
  end
  if ctx.taxi or within("taxi") then return "flight" end
  if ctx.trainer then return "training" end
  if ctx.ah then return "ahSpend" end
  if ctx.trade or within("trade") then return "trade" end
  return "otherOut"
end

local function zoneKey() return (GetZoneText and GetZoneText()) or "?" end
local function zone()
  local k = zoneKey()
  if k == "" then k = "?" end
  local z = DB.zones[k]
  if not z then z = {t = 0, v = 0, a = 0}; DB.zones[k] = z end
  return z
end

local function onMoney()
  G.track()
  local m = GetMoney()
  if not lastMoney then lastMoney = m; return end
  local delta = m - lastMoney
  lastMoney = m
  if delta == 0 then return end
  local cat = category(delta)
  G.add(cat, delta)
  if delta > 0 then
    sess().inc[cat] = (sess().inc[cat] or 0) + delta
    addPace(delta)
  else
    sess().exp[cat] = (sess().exp[cat] or 0) - delta
    if PACE_MINUS[cat] then addPace(delta) end
  end
  if cat == "loot" then
    local z = zone(); z.v = z.v + delta; z.a = z.a + delta
    if DB.run and not DB.run.paused then DB.run.coin = DB.run.coin + delta end
  end
  local c = ADB.chars[charKey()]
  if c then c.m = m end
end

-- "You receive loot: [Silk Cloth]x3." bygget af spillets egne tekster, saa det virker paa alle sprog
local lootPats
local function makePat(g)
  if type(g) ~= "string" then return nil end
  local p = g:gsub("%%s", "\1"):gsub("%%d", "\2")
  p = p:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
  p = p:gsub("\1", "(.+)"):gsub("\2", "(%%d+)")
  return "^" .. p .. "$"
end
local function onLootMsg(msg)
  if type(msg) ~= "string" then return end
  if issecretvalue then
    local ok, secret = pcall(issecretvalue, msg)
    if not ok or secret then return end
  end
  if not lootPats then
    lootPats = {}
    local m = makePat(_G.LOOT_ITEM_SELF_MULTIPLE)
    if m then lootPats[#lootPats + 1] = {m, true} end
    local s = makePat(_G.LOOT_ITEM_SELF)
    if s then lootPats[#lootPats + 1] = {s, false} end
  end
  local link, n
  for _, p in ipairs(lootPats) do
    local a, b = msg:match(p[1])
    if a then link, n = a, p[2] and tonumber(b) or 1; break end
  end
  if not link then return end
  local id = tonumber(link:match("item:(%d+)"))
  if not id then return end
  local v = sellPrice(id) * n
  local a = math.max(v, (ahPrice(id) or 0) * n)
  local z = zone(); z.v = z.v + v; z.a = z.a + a
  -- every item of the session, for the loot list
  local se = sess()
  se.items = type(se.items) == "table" and se.items or {}
  local si = se.items[id] or {n = 0, v = 0, a = 0}
  si.n, si.v, si.a = si.n + n, si.v + v, si.a + a
  se.items[id] = si
  if LT.refresh then LT.refresh() end
  local r = DB.run
  if r and not r.paused then
    r.vend, r.ah = r.vend + v, r.ah + a
    local it = r.items[id] or {n = 0, v = 0, a = 0}
    it.n, it.v, it.a = it.n + n, it.v + v, it.a + a
    r.items[id] = it
  end
end

-- kills: "<mob> dies, you gain N experience." (samme metode som LevelETA)
local killPat
local function onXPMsg(msg)
  local r = DB.run
  if not r or r.paused or type(msg) ~= "string" then return end
  if issecretvalue then
    local ok, secret = pcall(issecretvalue, msg)
    if not ok or secret then return end
  end
  if killPat == nil then
    killPat = false
    local g = _G.COMBATLOG_XPGAIN_FIRSTPERSON
    if type(g) == "string" and g:find("%%s") then
      local p = g:gsub("%%s", "\1"):gsub("%%d", "\2")
      p = p:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
      p = p:gsub("\1", "(.-)"):gsub("\2", "%%d+")
      killPat = "^" .. p
    end
  end
  if not killPat then return end
  local ok, mob = pcall(string.match, msg, killPat)
  if ok and mob and mob ~= "" then
    r.kills = r.kills + 1
    r.mobs[mob] = (r.mobs[mob] or 0) + 1
  end
end

if hooksecurefunc then
  pcall(hooksecurefunc, "RepairAllItems", function() until_.repair = clock() + 3 end)
end

-- ---------- events ----------
local bagPending = false
local function bagsSoon()
  if bagPending then return end
  bagPending = true
  local function run() bagPending = false; scanBags(); if f:IsShown() then refresh() end end
  if C_Timer and C_Timer.After then C_Timer.After(1, run) else run() end
end

local E = CreateFrame("Frame")
for _, ev in ipairs({"ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "PLAYER_MONEY", "CHAT_MSG_MONEY", "CHAT_MSG_LOOT",
  "CHAT_MSG_COMBAT_XP_GAIN", "LOOT_OPENED", "LOOT_CLOSED", "QUEST_TURNED_IN", "MERCHANT_SHOW", "MERCHANT_CLOSED",
  "MAIL_SHOW", "MAIL_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "TAXIMAP_OPENED", "TAXIMAP_CLOSED",
  "TRAINER_SHOW", "TRAINER_CLOSED", "QUEST_COMPLETE", "QUEST_FINISHED", "TRADE_SHOW", "TRADE_CLOSED", "BAG_UPDATE_DELAYED", "ZONE_CHANGED_NEW_AREA",
  "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "NEW_MOUNT_ADDED", "COMPANION_LEARNED"}) do
  pcall(E.RegisterEvent, E, ev)
end

E:SetScript("OnEvent", function(_, event, a1, a2)
  if event == "ADDON_LOADED" then
    if a1 == ADDON then
      GoldETADB = GoldETADB or {}
      DB = GoldETADB
      if DB.showSess == nil and DB.showDetails then DB.showSess, DB.showSpots, DB.showFarms = true, true, true end
      for k, v in pairs(defaults) do if DB[k] == nil then DB[k] = v end end
      -- gamle mini graf punkter ({t =, m =}) fra foer 3.1 kan ikke tegnes: fjern dem
      if type(DB.hist) == "table" then
        local keep = {}
        for _, p in ipairs(DB.hist) do if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then keep[#keep + 1] = p end end
        DB.hist = keep
      end
      -- foerste gang (eller opgraderet fra foer 3.2): start lille. Visningen huskes pr. karakter.
      if DB.view == nil then DB.view = DB.compact and not DB.simple and "line" or "micro" end
      if not DB.farms then  -- foerste gang: byg farm-loggen ud fra de runs der allerede er gemt
        DB.farms = {}
        for _, r in ipairs(DB.runs or {}) do addFarm(r.name, r.zone, r.t or 0, r.v or 0, r.at) end
      end
      GoldETAAccountDB = GoldETAAccountDB or {}
      ADB = GoldETAAccountDB
      ADB.chars = ADB.chars or {}
      updateLabels()
      f:ClearAllPoints()
      if dock() then -- klikket fast paa LevelETA
      elseif DB.point then f:SetPoint(DB.point[1], UIParent, DB.point[2], DB.point[3], DB.point[4])
      else f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -360) end
      placeButton()
    end
    return
  end
  if not DB then return end
  if event == "PLAYER_ENTERING_WORLD" then
    lastMoney = GetMoney()
    G.track()
    local key = charKey()
    local _, class = UnitClass("player")
    -- de gamle navne-noegler (foer 3.6.3) blandede karakterer med samme navn sammen: vaek med dem, hver
    -- karakter kommer igen, naar den logger ind
    if key:find("^Player%-") then
      for k in pairs(ADB.chars) do if not k:find("^Player%-") then ADB.chars[k] = nil end end
    end
    local old = ADB.chars[key]
    ADB.chars[key] = {name = UnitName("player"), full = charFullName(), class = class, m = lastMoney,
      lvl = UnitLevel("player"), r = old and old.r}
    if a1 or not DB.sess then  -- nyt login: ny session, og en kort opsummering af den forrige
      local old = DB.sess
      if old and (DB.play - (old.p0 or DB.play)) >= 600 then
        local t = DB.play - old.p0
        local net = (old.mEnd or old.m0 or 0) - (old.m0 or 0)
        if C_Timer and C_Timer.After then
          C_Timer.After(6, function()
            toast.show(string.format(T("lastSess"), (net >= 0 and "+" or "") .. money(net)),
              string.format(T("lastSub"), dur(t), money(net / t * 3600), T("perHr")))
          end)
        end
      end
      DB.sess = newSession()
      if not DB.paceFrom then DB.paceFrom = DB.play end
    end
    importLE()
    -- er LevelETA med, starter GoldETA's eget vindue skjult (alt kan ses via minimap-knappen)
    if a1 and DB.fuse and LE() and DB.hiddenByFuse == nil then DB.hidden, DB.hiddenByFuse = true, true end
    scanBags()
    if C_Timer and C_Timer.After then
      C_Timer.After(2, function() refresh(); pinTop() end)
      C_Timer.After(4, autoGoal)
    else autoGoal() end
    refresh()
  elseif event == "PLAYER_LOGOUT" then
    if DB.sess then DB.sess.mEnd = GetMoney() end
  elseif event == "PLAYER_MONEY" then
    onMoney()
    if f:IsShown() then refresh() elseif updateFuse then updateFuse() end
  elseif event == "CHAT_MSG_MONEY" then until_.loot = clock() + 1.5
  elseif event == "CHAT_MSG_LOOT" then onLootMsg(a1)
  elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then onXPMsg(a1)
  elseif event == "LOOT_OPENED" then until_.loot = clock() + 600
  elseif event == "LOOT_CLOSED" then until_.loot = clock() + 1.5
  elseif event == "QUEST_TURNED_IN" then until_.quest = clock() + 2
  elseif event == "QUEST_COMPLETE" then ctx.quest = true
  elseif event == "QUEST_FINISHED" then ctx.quest = nil; until_.quest = clock() + 2
  elseif event == "MERCHANT_SHOW" then ctx.merchant = true
  elseif event == "MERCHANT_CLOSED" then ctx.merchant = nil; until_.merchant = clock() + 1
  elseif event == "MAIL_SHOW" then ctx.mail = true
  elseif event == "MAIL_CLOSED" then ctx.mail = nil
  elseif event == "AUCTION_HOUSE_SHOW" then ctx.ah = true
  elseif event == "AUCTION_HOUSE_CLOSED" then ctx.ah = nil
  elseif event == "TAXIMAP_OPENED" then ctx.taxi = true
  elseif event == "TAXIMAP_CLOSED" then ctx.taxi = nil; until_.taxi = clock() + 3
  elseif event == "TRAINER_SHOW" then ctx.trainer = true
  elseif event == "TRAINER_CLOSED" then ctx.trainer = nil
  elseif event == "TRADE_SHOW" then ctx.trade = true
  elseif event == "TRADE_CLOSED" then ctx.trade = nil; until_.trade = clock() + 3
  elseif event == "BAG_UPDATE_DELAYED" then bagsSoon()
  elseif event == "SKILL_LINES_CHANGED" or event == "NEW_MOUNT_ADDED" or event == "COMPANION_LEARNED" then autoGoal()
  elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_LEVEL_UP" then
    if f:IsShown() then refresh() end
  end
end)

-- ---------- uret: et tik i sekundet, intet arbejde i hvert billede ----------
local acc, histAcc = 0, 0
-- Forever skjuler nogle svar for addons ("secret values"): et skjult ja/nej maa ikke testes direkte,
-- saa her bliver det til false, og tiden taeller videre som normalt
local function yes(fn, unit)
  if type(fn) ~= "function" then return false end
  local ok, v = pcall(fn, unit)
  if not ok then return false end
  if type(issecretvalue) == "function" then
    local okS, hidden = pcall(issecretvalue, v)
    if not okS or hidden == true then return false end
  end
  return v == true
end
local function farming()  -- taeller kun tid i en zone, naar du er ude og farme (ikke i byen, paa flyvetur, AFK eller doed)
  if yes(IsResting) then return false end
  if yes(UnitOnTaxi, "player") then return false end
  if yes(UnitIsDeadOrGhost, "player") then return false end
  if yes(UnitIsAFK, "player") then return false end
  return true
end
local function tick(el)
  if not DB then return end
  DB.play = DB.play + el
  DB.life.p = DB.life.p + el
  if farming() then
    local z = zone(); z.t = z.t + el
  end
  local r = DB.run
  if r and not r.paused then r.t = r.t + el end
  if DG.tick then DG.tick() end
  r = DB.run
  histAcc = histAcc + el
  if histAcc >= 120 then  -- hvert andet minut: gem tempoet til mini grafen og til karakter-listen
    histAcc = 0
    local r = rate()
    if r and r > 0 then
      DB.hist = DB.hist or {}
      DB.hist[#DB.hist + 1] = {time(), r}
      while #DB.hist > 130 do table.remove(DB.hist, 1) end
      local ch = ADB and ADB.chars[charKey()]
      if ch then ch.r = r end
    end
  end
  acc = acc + el
  if f:IsShown() then
    if r or acc >= 5 then acc = 0; refresh() end
  elseif acc >= 15 then
    acc = 0
    if updateFuse then updateFuse() end
  end
end
if C_Timer and C_Timer.NewTicker and GetTime then
  local last = GetTime()
  C_Timer.NewTicker(1, function() local now = GetTime(); tick(now - last); last = now end)
else
  local a, clockFrame = 0, CreateFrame("Frame")
  clockFrame:SetScript("OnUpdate", function(_, el) a = a + el; if a >= 1 then tick(a); a = 0 end end)
end

-- ---------- kommandoer og keybind ----------
BINDING_HEADER_GOLDETA = "GoldETA"
BINDING_NAME_GOLDETA_FARM = "Start or stop farm run"

SLASH_GOLDETA1 = "/goldeta"
SLASH_GOLDETA2 = "/geta"
SlashCmdList.GOLDETA = function(msg)
  msg = (msg or ""):lower()
  if msg == "farm" then toggleRun()
  elseif msg == "show" or msg == "vis" then toggleWindow()
  elseif msg == "graph" or msg == "graf" then G.toggle()
  elseif msg == "chars" or msg == "karakterer" then CH.toggle()
  elseif msg == "compact" or msg == "kompakt" then DB.view = (DB.view == "line") and "simple" or "line"; refresh()
  elseif msg == "simple" or msg == "simpel" then DB.view = (DB.view == "micro") and "simple" or "micro"; refresh()
  elseif msg == "more" or msg == "mere" then DB.view = (DB.view == "more") and "simple" or "more"; refresh()
  elseif msg == "log" then printFarmLog()
  elseif msg == "loot" then LT.toggle()
  elseif msg == "records" or msg == "rekorder" then DG.records()
  elseif msg:match("^share") or msg:match("^del") then
    local where = msg:match("party") and "PARTY" or msg:match("guild") and "GUILD" or msg:match("say") and "SAY" or msg:match("raid") and "RAID" or nil
    DG.share(where, msg:match("all") and "all" or nil)
  elseif msg == "summary" or msg == "opsummering" then
    local t, net = sessTime(), sessNet()
    toast.show(string.format(T("sessDone"), (net >= 0 and "+" or "") .. money(net)),
      string.format(T("lastSub"), dur(t), money(t > 0 and net / t * 3600 or 0), T("perHr")))
  else toggleSettings() end
end
