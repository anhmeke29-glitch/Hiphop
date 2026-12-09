-- Zaibeocuto x Traianimeirl | Standalone Hydra & Sea King Hop + Boss Fight Sea 2 v2.6
-- Fix Persistent ON/OFF Toggle Save (Preserve State on Reload + Resilient File/Env/QOT State Sync) | Repo Hiphop
local function _vn(s)
	return (string.gsub(s, "~(%x%x)", function(h)
		return string.char(tonumber(h, 16))
	end))
end

local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env.StopZxTHydraHop) == "function" then
	pcall(env.StopZxTHydraHop, true)
end

-- Wait until game & LocalPlayer are fully loaded (critical when auto-executed on server join)
if not game:IsLoaded() then
	pcall(function()
		game.Loaded:Wait()
	end)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local VirtualInputManager = nil
pcall(function()
	VirtualInputManager = game:GetService("VirtualInputManager")
end)

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	local t0 = os.clock()
	while not Players.LocalPlayer and (os.clock() - t0) < 20 do
		task.wait(0.15)
	end
	LocalPlayer = Players.LocalPlayer
end
if not LocalPlayer then
	return
end

-- ============================================================================
-- CONFIGURATION (Windows: 04:19-04:25 & 08:50-08:53 | Turbo Hop + Hydra Live)
-- ============================================================================
local CONFIG = {
	-- Strict milestones: #1 is 04:20-04:23 only; #2 onward is -5m before up to exact milestone minute (NO +5m after!)
	TimeWindows = {
		{ MinSec = 4 * 3600 + 20 * 60,  MaxSec = 4 * 3600 + 23 * 60 + 59,  SpawnSec = 4 * 3600 + 20 * 60,  Label = "04:20-04:23" },
		{ MinSec = 8 * 3600 + 45 * 60,  MaxSec = 8 * 3600 + 50 * 60 + 59,  SpawnSec = 8 * 3600 + 50 * 60,  Label = "08:45-08:50" },
		{ MinSec = 13 * 3600 + 15 * 60, MaxSec = 13 * 3600 + 20 * 60 + 59, SpawnSec = 13 * 3600 + 20 * 60, Label = "13:15-13:20" },
		{ MinSec = 17 * 3600 + 45 * 60, MaxSec = 17 * 3600 + 50 * 60 + 59, SpawnSec = 17 * 3600 + 50 * 60, Label = "17:45-17:50" },
		{ MinSec = 22 * 3600 + 25 * 60, MaxSec = 22 * 3600 + 30 * 60 + 59, SpawnSec = 22 * 3600 + 30 * 60, Label = "22:25-22:30" },
	},
	DynamicRepeatBaseSec = 22 * 3600 + 30 * 60,  -- Repeat every +4h20m after 22:30:00 (1d 02:50, 1d 07:10, ...)
	DynamicRepeatStepSec = 4 * 3600 + 20 * 60,   -- +4h20m00s (15600s)
	DynamicEarlySec = 5 * 60,                    -- Subtract up to 5m before each subsequent milestone
	DynamicLateSec = 59,                         -- NO +5m after: ends at :59 of the exact milestone minute
	SeaKingStepSec = 3600,                       -- Sea King (Sea Beast): every 1 hour
	SeaKingEarlyMinSec = 58 * 60,                -- Strict -2m before hour (:58:00 -> 00:58, 01:58, 02:58...)
	SeaKingEarlyMaxSec = 59 * 60 + 59,           -- Strict -1m before hour (:59:59 -> 00:59, 01:59, 02:59...)
	BossHoverHeight = 48,                        -- Safe hover height above boss
	BossMinWaterClearance = 52,                  -- Strict clearance above sea surface for Devil Fruit users
	BossHitboxSize = 44,                         -- Hitbox expansion size on Hydra / Sea King
	BossSoonThresholdSec = 5 * 60,               -- Stop hopping ONLY when REAL in-game timer <= 5 minutes (300s)
	BossSoonMaxWaitSec = 390,                    -- Safety max wait (6m30s) if boss countdown ends without Hydra spawning
	Sea2PlaceId = 6381829480,
	ReloadUrl = (type(env.ZxT_HydraHopUrl) == "string" and env.ZxT_HydraHopUrl ~= "")
		and env.ZxT_HydraHopUrl
		or "https://raw.githubusercontent.com/anhmeke29-glitch/Hiphop/refs/heads/main/ZxT_HydraHop.lua",
	StateFile = "ZxT_HydraHop_State_v2.json",
	CacheScriptFile = "ZxT_HydraHop_Cache.lua",
	AutoExecFolder = "autoexec",
	AutoExecFile = "autoexec/ZxT_HydraHop_AutoRun.lua",
	VisitedTTL = 900,                         -- Remember already-looted servers for 15 minutes
	EntryChestCheckSec = 3.5,                 -- Short 3.5s grace period on new server to check for Hydra chest / LIVE Boss
	PostHydraChestWaitSec = 35.0,             -- After LIVE Hydra dies, wait up to 35s for reward chest to spawn & loot
	PostLootVerifySec = 1.6,                  -- Brief 1.6s verify after receiving chest reward to ensure no extra chest remains
	ChestMinHoldSec = 1.15,                   -- Minimum hold while firing Touch/Prompt/Click on chest
	ChestConfirmWaitSec = 5.5,                -- Hold up to 5.5s on chest until chest despawns or reward stat increases
	ChestMaxWaitSec = 10.0,                   -- Max total TP + loot attempt per chest
	JoinPulseSec = 0.55,                      -- Fast join pulse (0.55s avoids TeleportService Flooded; instant retry on TeleportInitFailed)
	RemoteRefreshSec = 2.5,                   -- Auto-invoke GetServerLists:InvokeServer(page) every 2.5s
	MaxRemotePages = 12,                      -- Scan pages 1..12 (auto-stops early when a page has 0 new servers)
	PageDelaySec = 0.12,                      -- Tiny delay between page calls so remote is not throttled
	BrowserScanInterval = 0.50,               -- Fallback UI scan interval if remote is unavailable
	BrowserRefreshSec = 2.5,                  -- Fallback UI refresh interval
	MiniIconUrl = "https://raw.githubusercontent.com/anhmeke29-glitch/ZxT-Pro/main/ZxT_MiniIcon.jpg",
	MiniIconFallbackUrl = "https://raw.githubusercontent.com/anhmeke29-glitch/Script-ZxT/main/ZxT_MiniIcon.jpg",
	MiniIconFile = "ZxT_MiniIcon_v2.jpg",
	LedSpeed = 140,
	LedStep = 0.03,
}

local GUI_NAME = "ZxTHydraHopGui"

local STATE = {
	Enabled = false,
	HopMode = "HYDRA", -- "HYDRA" | "SEAKING"
	HoldOnHydraLive = true, -- Default ON: NEVER hop while Boss is LIVE; wait until chest is looted & reward received!
	AutoLootChest = true,   -- Default ON: Continuously auto-loot Boss chests (even when Auto Hop is OFF!)
	AutoFightBoss = false,  -- Toggle: Teleport above Hydra / Sea King & auto-attack (M1 + Z/X/C/V + Anti-Water)
	Stopped = false,
	Phase = "IDLE", -- "IDLE" | "LOOT_CHECK" | "WAIT_HYDRA_LIVE" | "POST_HYDRA_WAIT" | "LOOTING" | "HOP_SCAN"
	Status = _vn("S~E1~BA~B5n s~C3~A0ng | 5 m~E1~BB~91c Hydra (+5p) | G~E1~BA~B7p Boss LIVE gi~E1~BB~AF SV"),
	StartedAt = os.clock(),
	LootCheckSince = 0,
	PostHydraSince = 0,
	BossSoonSince = 0,
	SawHydraLiveThisServer = false,
	RewardConfirmedThisServer = false,
	ServerDoneLooting = false,
	PreLootSnapshot = nil,
	LastChestScanAt = -10,
	LastHydraScanAt = -10,
	HydraLive = false,
	LiveBossModel = nil,
	LiveBossRoot = nil,
	LiveBossName = "",
	LastM1At = 0,
	LastSkillAt = 0,
	SkillIdx = 1,
	LastBusoChar = nil,
	WaterSurfaceY = 20,
	LastWaterCheckAt = -10,
	BossSpawningSoon = false,
	BossSoonSec = nil,
	CurrentServerUptimeSec = nil,
	CurrentServerUptimeAt = 0,
	HydraStatusText = _vn("~C4~90ang qu~C3~A9t..."),
	HydraHpText = "",
	SeaTimerText = "--:--",
	SeaTimerSec = nil,
	ActiveChestPart = nil,
	ActiveChestCf = nil,
	ActiveChestLabel = "",
	ActiveChestYOff = 3.0,
	ActiveChestStartedAt = 0,
	ActiveChestArrivedAt = 0,
	ActiveChestHoldUntil = 0,
	LastChestTouchAt = 0,
	LastTpPrepareAt = 0,
	LootedParts = setmetatable({}, { __mode = "k" }),
	LootedModels = setmetatable({}, { __mode = "k" }),
	LootedPositions = {},
	LootedThisServer = 0,
	TotalLooted = 0,
	TotalHops = 0,
	VisitedJobs = {},
	CachedCandidates = {},
	JoinCursor = 1,
	LastJoinPulseAt = -10,
	LastScanTotal = 0,
	LastScanMatched = 0,
	LastScanSkipped = 0,
	LastBrowserScanAt = -10,
	LastRefreshAt = -10,
	FetchingRemote = false,
	LastRemoteFetchAt = -10,
	LastRemotePages = 0,
	LastRemoteSource = "Init",
	JoinTargetKey = nil,
	JoinTargetJobId = nil,
	JoinTargetTimeText = "",
	QueuedTeleport = false,
	LastQueueAt = -10,
	HasQueueFn = false,
	Connections = {},
	LedGradients = {},
	LedAngle = 0,
	LedTimer = 0,
	Ui = {},
}

-- ============================================================================
-- UTILITIES & PERSISTENCE (With Triple Auto-Re-Execute Support)
-- ============================================================================
local function trimStr(s)
	return (string.gsub(tostring(s or ""), "^%s*(.-)%s*$", "%1"))
end

local function stripRichTags(s)
	return trimStr(string.gsub(tostring(s or ""), "<[^>]+>", ""))
end

local function normalizeKey(s)
	local low = string.lower(tostring(s or ""))
	return (string.gsub(low, "[^%w]", ""))
end

local function formatHMS(sec)
	sec = math.max(0, math.floor(tonumber(sec) or 0))
	local d = math.floor(sec / 86400)
	local rem = sec % 86400
	local h = math.floor(rem / 3600)
	local m = math.floor((rem % 3600) / 60)
	local s = rem % 60
	if d > 0 then
		return string.format("%dd %02d:%02d:%02d", d, h, m, s)
	end
	return string.format("%02d:%02d:%02d", h, m, s)
end

local function getQueueOnTeleportFn()
	local g = (type(getgenv) == "function" and getgenv()) or _G
	local f0 = (type(getfenv) == "function" and pcall(getfenv, 0) and getfenv(0)) or nil
	return (type(queue_on_teleport) == "function" and queue_on_teleport)
		or (type(queueonteleport) == "function" and queueonteleport)
		or (type(queue_on_tp) == "function" and queue_on_tp)
		or (type(g) == "table" and type(g.queue_on_teleport) == "function" and g.queue_on_teleport)
		or (type(g) == "table" and type(g.queueonteleport) == "function" and g.queueonteleport)
		or (type(f0) == "table" and type(f0.queue_on_teleport) == "function" and f0.queue_on_teleport)
		or (type(syn) == "table" and type(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
		or (type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport)
		or (type(krnl) == "table" and type(krnl.queue_on_teleport) == "function" and krnl.queue_on_teleport)
		or (type(delta) == "table" and type(delta.queue_on_teleport) == "function" and delta.queue_on_teleport)
		or nil
end

STATE.HasQueueFn = (getQueueOnTeleportFn() ~= nil)

local function prefetchCacheAsync()
	if type(writefile) ~= "function" then
		return
	end
	task.spawn(function()
		local ok, src = pcall(function()
			return game:HttpGet(CONFIG.ReloadUrl .. "?cache=" .. tostring(os.time()))
		end)
		if ok and type(src) == "string" and #src > 500 then
			pcall(writefile, CONFIG.CacheScriptFile, src)
		end
	end)
end

local function buildAutoReloadPayload()
	-- Resilient 5-attempt loader + carries current ON/OFF toggles in getgenv() as backup if filesystem is unavailable
	return string.format(
		'task.spawn(function() '
		.. 'repeat task.wait(0.25) until game:IsLoaded(); task.wait(2.0); '
		.. 'local g=(type(getgenv)=="function" and getgenv()) or _G; '
		.. 'if g._ZxTHydraHopJob==game.JobId then return end; '
		.. 'g._ZxTHydraHopCarry={Enabled=%s,HopMode=%q,HoldOnHydraLive=%s,AutoLootChest=%s,AutoFightBoss=%s}; '
		.. 'local url=%q; local cf=%q; '
		.. 'for i=1,5 do '
		.. 'local ok,body=pcall(function() return game:HttpGet(url.."?hop="..tostring(os.time()).."_"..i) end); '
		.. 'if ok and type(body)=="string" and #body>500 then '
		.. 'if type(writefile)=="function" then pcall(writefile,cf,body) end; '
		.. 'local fn=loadstring(body); if fn then fn(); return end; '
		.. 'end; '
		.. 'task.wait(1.8); '
		.. 'end; '
		.. 'if type(readfile)=="function" then '
		.. 'local okc,cached=pcall(readfile,cf); '
		.. 'if okc and type(cached)=="string" and #cached>500 then local fn=loadstring(cached); if fn then fn() end end; '
		.. 'end; '
		.. 'end)',
		tostring(STATE.Enabled == true),
		tostring(STATE.HopMode or "HYDRA"),
		tostring(STATE.HoldOnHydraLive == true),
		tostring(STATE.AutoLootChest == true),
		tostring(STATE.AutoFightBoss == true),
		CONFIG.ReloadUrl,
		CONFIG.CacheScriptFile
	)
end

-- Install a state-gated loader in executor's autoexec/ folder (runs ONLY when StateFile has Enabled=true!)
local function syncAutoExecLoader()
	if type(writefile) ~= "function" then
		return
	end
	pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" then
			if not isfolder(CONFIG.AutoExecFolder) then
				makefolder(CONFIG.AutoExecFolder)
			end
		end
		local autoLoader = string.format(
			'repeat task.wait(0.2) until game:IsLoaded(); task.wait(1.0); '
			.. 'if type(isfile) == "function" and type(readfile) == "function" and isfile(%q) then '
			.. 'local raw = readfile(%q); '
			.. 'if type(raw) == "string" and string.find(raw, "\\"Enabled\\":true", 1, true) then '
			.. 'local ok, src = pcall(function() return game:HttpGet(%q .. "?auto=" .. tostring(os.time())) end); '
			.. 'if ok and type(src) == "string" and #src > 200 then '
			.. 'pcall(writefile, %q, src); loadstring(src)(); '
			.. 'elseif isfile(%q) then '
			.. 'loadstring(readfile(%q))(); '
			.. 'end end end',
			CONFIG.StateFile,
			CONFIG.StateFile,
			CONFIG.ReloadUrl,
			CONFIG.CacheScriptFile,
			CONFIG.CacheScriptFile,
			CONFIG.CacheScriptFile
		)
		writefile(CONFIG.AutoExecFile, autoLoader)
	end)
end

local function queueReloadOnTeleport(forceQueue)
	local now = os.clock()
	if STATE.QueuedTeleport and not forceQueue then
		return true
	end
	if forceQueue and (now - (STATE.LastQueueAt or -10)) < 2.5 then
		return STATE.QueuedTeleport
	end
	local qot = getQueueOnTeleportFn()
	if not qot then
		STATE.HasQueueFn = false
		return false
	end
	STATE.HasQueueFn = true
	local ok = pcall(qot, buildAutoReloadPayload())
	if ok then
		STATE.QueuedTeleport = true
		STATE.LastQueueAt = now
	end
	return ok
end

local function pruneVisited()
	local nowEpoch = os.time()
	for k, ts in pairs(STATE.VisitedJobs) do
		if type(ts) ~= "number" or (nowEpoch - ts) > CONFIG.VisitedTTL then
			STATE.VisitedJobs[k] = nil
		end
	end
end

local function getWriteFileFn()
	return (type(writefile) == "function" and writefile)
		or (type(env) == "table" and type(env.writefile) == "function" and env.writefile)
		or nil
end

local function getReadFileFn()
	return (type(readfile) == "function" and readfile)
		or (type(env) == "table" and type(env.readfile) == "function" and env.readfile)
		or nil
end

local function applyLoadedStateTable(data)
	if type(data) ~= "table" then
		return false
	end
	if type(data.VisitedJobs) == "table" then
		STATE.VisitedJobs = data.VisitedJobs
		pruneVisited()
	end
	if data.TotalLooted ~= nil then
		STATE.TotalLooted = tonumber(data.TotalLooted) or STATE.TotalLooted
	end
	if data.TotalHops ~= nil then
		STATE.TotalHops = tonumber(data.TotalHops) or STATE.TotalHops
	end
	if data.Enabled ~= nil then
		STATE.Enabled = (data.Enabled == true)
	end
	if data.HopMode == "SEAKING" or data.HopMode == "HYDRA" then
		STATE.HopMode = data.HopMode
	end
	if data.HoldOnHydraLive ~= nil then
		STATE.HoldOnHydraLive = (data.HoldOnHydraLive == true)
	end
	if data.AutoLootChest ~= nil then
		STATE.AutoLootChest = (data.AutoLootChest == true)
	end
	if data.AutoFightBoss ~= nil then
		STATE.AutoFightBoss = (data.AutoFightBoss == true)
	end
	return true
end

local function savePersistentState()
	pruneVisited()
	local cleanVisited = {}
	for k, ts in pairs(STATE.VisitedJobs) do
		if type(k) == "string" and k ~= "" and type(ts) == "number" then
			cleanVisited[k] = math.floor(ts)
		end
	end
	local payload = {
		Enabled = STATE.Enabled == true,
		HopMode = (STATE.HopMode == "SEAKING") and "SEAKING" or "HYDRA",
		HoldOnHydraLive = STATE.HoldOnHydraLive == true,
		AutoLootChest = STATE.AutoLootChest == true,
		AutoFightBoss = STATE.AutoFightBoss == true,
		TotalLooted = tonumber(STATE.TotalLooted) or 0,
		TotalHops = tonumber(STATE.TotalHops) or 0,
		VisitedJobs = cleanVisited,
		SavedAt = os.time(),
	}
	env._ZxTHydraHopSavedState = payload
	local wf = getWriteFileFn()
	if wf then
		local okEnc, encoded = pcall(HttpService.JSONEncode, HttpService, payload)
		if okEnc and type(encoded) == "string" and #encoded > 2 then
			pcall(wf, CONFIG.StateFile, encoded)
		end
	end
	syncAutoExecLoader()
end

local function loadPersistentState()
	local loadedFromFile = false
	local rf = getReadFileFn()
	if rf then
		local okRead, raw = pcall(rf, CONFIG.StateFile)
		if okRead and type(raw) == "string" and #raw > 2 then
			local okDec, data = pcall(HttpService.JSONDecode, HttpService, raw)
			if okDec and type(data) == "table" then
				loadedFromFile = applyLoadedStateTable(data)
			end
		end
	end
	if not loadedFromFile then
		if type(env._ZxTHydraHopSavedState) == "table" then
			applyLoadedStateTable(env._ZxTHydraHopSavedState)
		elseif type(env._ZxTHydraHopCarry) == "table" then
			applyLoadedStateTable(env._ZxTHydraHopCarry)
		end
	end
end

local function getCharRoot()
	local char = LocalPlayer and LocalPlayer.Character
	if not char or not char.Parent then
		return nil, nil
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return nil, nil
	end
	return char, root
end

local function notifyTeleportPrepare(pos)
	pcall(function()
		local chest = ReplicatedStorage:FindFirstChild("Chest")
		local rems = chest and chest:FindFirstChild("Remotes")
		local prep = rems and rems:FindFirstChild("TeleportPrepare")
		if not prep then
			return
		end
		if prep:IsA("RemoteEvent") then
			prep:FireServer(pos)
		elseif prep:IsA("RemoteFunction") then
			task.spawn(pcall, prep.InvokeServer, prep, pos)
		end
	end)
end

local function instantToCFrame(root, cf)
	if not root or not root.Parent or typeof(cf) ~= "CFrame" then
		return false
	end
	local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if hum and hum.Sit then
		hum.Sit = false
	end
	local now = os.clock()
	if (now - STATE.LastTpPrepareAt) >= 0.25 then
		STATE.LastTpPrepareAt = now
		notifyTeleportPrepare(cf.Position)
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = cf
	return true
end

-- Multi-signal immediate button clicker (works on iOS Delta, Android, and PC)
local function clickGuiButton(btn)
	if not btn or not btn.Parent then
		return false
	end
	local fired = false
	if type(replicatesignal) == "function" then
		if pcall(replicatesignal, btn.MouseButton1Click) then
			fired = true
		end
		pcall(replicatesignal, btn.Activated)
	end
	if type(firesignal) == "function" then
		if pcall(firesignal, btn.MouseButton1Click) then
			fired = true
		end
		if pcall(firesignal, btn.Activated) then
			fired = true
		end
		pcall(firesignal, btn.MouseButton1Down)
		pcall(firesignal, btn.MouseButton1Up)
	end
	if not fired and VirtualInputManager then
		task.spawn(function()
			local screenGui = btn:FindFirstAncestorOfClass("ScreenGui")
			local inset = (screenGui and screenGui.IgnoreGuiInset) and Vector2.zero or GuiService:GetGuiInset()
			local cx = math.floor(btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5 + inset.X)
			local cy = math.floor(btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y)
			local panel = STATE.Ui.Panel
			local hid = false
			if panel and panel.Parent and panel.Visible then
				local pPos = panel.AbsolutePosition
				local pSz = panel.AbsoluteSize
				if cx >= (pPos.X - 6) and cx <= (pPos.X + pSz.X + 6) and cy >= (pPos.Y - 6) and cy <= (pPos.Y + pSz.Y + 6) then
					panel.Visible = false
					hid = true
				end
			end
			pcall(function()
				VirtualInputManager:SendMouseMoveEvent(cx, cy, game)
				task.wait(0.03)
				VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
				task.wait(0.05)
				VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
			end)
			if hid and panel and panel.Parent then
				panel.Visible = true
			end
		end)
		fired = true
	end
	return fired
end

-- ============================================================================
-- MODULE 1: LIVE HYDRA DETECTOR (Exact Same Detection Logic as Main Farm Script)
-- ============================================================================
local HYDRA_KEYS = { "hydraseaking", "hydrasb", "hydra" }
local SEAKING_KEYS = { "seaking", "serpent", "seabeast", "seamonster" }
local HYDRA_EXCLUDE = {
	"forger", "summon", "lore", "quest", "codex", "test", "dummy",
	"fortress", "voyager", "mask", "galleon", "smasher", "fang",
	"scepter", "hydrahead", "puzzle", "picture", "board", "egg",
	"altar", "crystal", "spawner", "pedestal", "shrine", "offer",
	"statue", "portal",
}

local function isTargetBossNameMatch(rawName)
	local clean = string.gsub(tostring(rawName or ""), "%s*%[.-%]", "")
	local norm = normalizeKey(clean)
	if norm == "" then
		return false
	end
	for _, ex in ipairs(HYDRA_EXCLUDE) do
		if string.find(norm, ex, 1, true) then
			return false
		end
	end
	if STATE.HopMode == "SEAKING" then
		-- In Sea King mode, exclude Hydra models so we track real Sea King / Sea Beast
		if string.find(norm, "hydra", 1, true) then
			return false
		end
		for _, k in ipairs(SEAKING_KEYS) do
			if string.find(norm, k, 1, true) then
				return true
			end
		end
		return false
	end
	for _, k in ipairs(HYDRA_KEYS) do
		if string.find(norm, k, 1, true) then
			return true
		end
	end
	return false
end

local function formatShortHp(hp, maxHp)
	if type(hp) ~= "number" or hp <= 0 then
		return ""
	end
	local function fmt(n)
		if n >= 1e6 then
			return string.format("%.2fM", n / 1e6)
		elseif n >= 1e3 then
			return string.format("%.0fK", n / 1e3)
		end
		return tostring(math.floor(n))
	end
	if type(maxHp) == "number" and maxHp > 0 and maxHp < 1e12 then
		return string.format(" (%s/%s)", fmt(hp), fmt(maxHp))
	end
	return string.format(" (%s)", fmt(hp))
end

local function parseCountdownSeconds(raw)
	if type(raw) == "number" then
		if raw >= 0 and raw <= 86400 then
			return math.floor(raw)
		end
		return nil
	end
	if type(raw) ~= "string" then
		return nil
	end
	local s = string.lower(stripRichTags(raw))
	if s == "" then
		return nil
	end
	local h, m, sec = string.match(s, "(%d+)%s*:%s*(%d+)%s*:%s*(%d+)")
	if h and m and sec then
		return (tonumber(h) or 0) * 3600 + (tonumber(m) or 0) * 60 + (tonumber(sec) or 0)
	end
	local m2, s2 = string.match(s, "(%d+)%s*:%s*(%d+)")
	if m2 and s2 then
		return (tonumber(m2) or 0) * 60 + (tonumber(s2) or 0)
	end
	local hm = string.match(s, "(%d+)%s*m")
	local hs = string.match(s, "(%d+)%s*s")
	if hm or hs then
		local hh = string.match(s, "(%d+)%s*h")
		return (tonumber(hh) or 0) * 3600 + (tonumber(hm) or 0) * 60 + (tonumber(hs) or 0)
	end
	return nil
end

local function readSeaBossTimerInfo()
	local raw = ReplicatedStorage:GetAttribute("SecondSeaMonsterSpawnText")
		or ReplicatedStorage:GetAttribute("SeaMonsterSpawnText")
		or ReplicatedStorage:GetAttribute("ThirdSeaMonsterSpawnText")
	if raw == nil or raw == "" then
		for k, v in pairs(ReplicatedStorage:GetAttributes()) do
			local low = string.lower(tostring(k))
			if (string.find(low, "seamonster", 1, true) or string.find(low, "seaboss", 1, true) or string.find(low, "hydra", 1, true))
				and (string.find(low, "spawn", 1, true) or string.find(low, "time", 1, true))
			then
				raw = v
				break
			end
		end
	end
	if raw == nil or raw == "" then
		for _, vName in ipairs({ "SeaMonsterTime", "HydraTime", "SeaKingTime", "TimeLeft" }) do
			local obj = ReplicatedStorage:FindFirstChild(vName)
			if obj and obj:IsA("ValueBase") and obj.Value ~= nil and obj.Value ~= "" then
				raw = obj.Value
				break
			end
		end
	end
	local secVal = parseCountdownSeconds(raw)
	if type(secVal) == "number" then
		local h = math.floor(secVal / 3600)
		local m = math.floor((secVal % 3600) / 60)
		local s = secVal % 60
		local txt = (h > 0) and string.format("%02d:%02d:%02d", h, m, s) or string.format("%02d:%02d", m, s)
		return txt, secVal
	elseif type(raw) == "string" then
		local s = stripRichTags(raw)
		if s ~= "" then
			return string.sub(s, 1, 18), nil
		end
	end
	return "--:--", nil
end

-- Live Boss detector (Hydra or Sea King depending on STATE.HopMode) + REAL in-game timer ONLY (no estimated uptime countdown!)
local function scanHydraLiveStatus()
	local seaTxt, seaSec = readSeaBossTimerInfo()
	STATE.SeaTimerText = seaTxt
	STATE.SeaTimerSec = seaSec

	local allNpc = workspace:FindFirstChild("AllNPC")
	local playerChars = workspace:FindFirstChild("PlayerCharacters")
	local foundLive = false
	local hpSummary = ""
	local foundModel = nil
	local foundRoot = nil
	local foundName = ""

	local function getModelRootPart(m)
		if not m or not m.Parent then return nil end
		local hrp = m:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then return hrp end
		if m.PrimaryPart and m.PrimaryPart:IsA("BasePart") then return m.PrimaryPart end
		for _, pn in ipairs({ "UpperTorso", "Torso", "Head", "RootPart", "Hitbox" }) do
			local p = m:FindFirstChild(pn)
			if p and p:IsA("BasePart") then return p end
		end
		return m:FindFirstChildWhichIsA("BasePart", true)
	end

	-- 1. Check PlayerGui.MainGui.StarterFrame.BossesHealthBar (visible boss HP bar)
	local pGui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	local mainGui = pGui and pGui:FindFirstChild("MainGui")
	local starter = mainGui and mainGui:FindFirstChild("StarterFrame")
	local bhb = starter and starter:FindFirstChild("BossesHealthBar")
	local frames = bhb and bhb:FindFirstChild("Frames")
	if frames then
		for _, f in ipairs(frames:GetChildren()) do
			if f:IsA("GuiObject") and f.Visible then
				if isTargetBossNameMatch(f.Name) then
					foundLive = true
				end
				local hpFrame = f:FindFirstChild("HPFrame")
				local lbl = hpFrame and hpFrame:FindFirstChild("BossName")
				if lbl and lbl:IsA("TextLabel") and isTargetBossNameMatch(lbl.Text) then
					foundLive = true
				end
			end
		end
	end

	-- 2. Scan Workspace boss containers & ReplicatedStorage (just like BossController.ScanBosses)
	local seen = {}
	local function inspectModel(model)
		if seen[model] or not model:IsA("Model") then
			return
		end
		seen[model] = true
		if (allNpc and model:IsDescendantOf(allNpc)) or (playerChars and model:IsDescendantOf(playerChars)) or Players:GetPlayerFromCharacter(model) then
			return
		end
		local matched = isTargetBossNameMatch(model.Name)
		local hum = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildWhichIsA("Humanoid", true)
		if not matched and hum and type(hum.DisplayName) == "string" and hum.DisplayName ~= "" then
			matched = isTargetBossNameMatch(hum.DisplayName)
		end
		if not matched then
			local dispAttr = model:GetAttribute("DisplayName") or model:GetAttribute("BossName") or model:GetAttribute("MobName")
			if type(dispAttr) == "string" and dispAttr ~= "" then
				matched = isTargetBossNameMatch(dispAttr)
			end
		end
		if not matched and hum then
			local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
			local bb = head and head:FindFirstChildOfClass("BillboardGui")
			if bb then
				for _, sub in ipairs(bb:GetDescendants()) do
					if sub:IsA("TextLabel") and sub.Text ~= "" and isTargetBossNameMatch(sub.Text) then
						matched = true
						break
					end
				end
			end
		end
		if not matched then
			return
		end

		local isFake = hum and string.find(string.lower(hum.Name), "fake", 1, true) ~= nil
		if hum and not isFake and hum.Health > 0 and hum.MaxHealth > 0 and hum.MaxHealth < 1e12 then
			foundLive = true
			hpSummary = formatShortHp(hum.Health, hum.MaxHealth)
			if model:IsDescendantOf(workspace) then
				local r = getModelRootPart(model)
				if r then
					foundModel = model
					foundRoot = r
					foundName = model.Name
				end
			end
			return
		end
		local attrHp = model:GetAttribute("Health") or model:GetAttribute("HP")
		local attrMax = model:GetAttribute("MaxHealth") or model:GetAttribute("MaxHP")
		if type(attrHp) == "number" and attrHp > 0 then
			foundLive = true
			hpSummary = formatShortHp(attrHp, tonumber(attrMax))
			if model:IsDescendantOf(workspace) then
				local r = getModelRootPart(model)
				if r then
					foundModel = model
					foundRoot = r
					foundName = model.Name
				end
			end
		end
	end

	for _, rName in ipairs({
		"SeaMonster", "GhostMonster", "Monster", "MOB", "Monsters", "Enemies",
		"Boss", "Bosses", "WorldBoss", "RaidBoss", "EventBoss", "SeaBoss",
	}) do
		local container = workspace:FindFirstChild(rName)
		if container then
			for _, desc in ipairs(container:GetDescendants()) do
				if desc:IsA("Model") then
					inspectModel(desc)
					if foundLive and hpSummary ~= "" then
						break
					end
				end
			end
		end
		if foundLive and hpSummary ~= "" then
			break
		end
	end

	if not foundLive then
		for _, child in ipairs(workspace:GetChildren()) do
			if child:IsA("Model") then
				inspectModel(child)
			end
		end
		for _, child in ipairs(ReplicatedStorage:GetChildren()) do
			if child:IsA("Model") then
				inspectModel(child)
			end
		end
	end

	-- ONLY use real in-game countdown timer (NEVER estimate from server uptime!).
	-- In Sea King mode, SeaTimerSec IS the real Sea King countdown; in Hydra mode, never confuse Sea King's timer with Hydra.
	local soonSec = nil
	if not foundLive and STATE.HopMode == "SEAKING" then
		if type(seaSec) == "number" and seaSec >= 1 and seaSec <= CONFIG.BossSoonThresholdSec then
			soonSec = seaSec
		end
	end

	local bossTag = (STATE.HopMode == "SEAKING") and "Sea King" or "Hydra"
	STATE.HydraLive = foundLive
	STATE.LiveBossModel = foundModel
	STATE.LiveBossRoot = foundRoot
	STATE.LiveBossName = (foundName ~= "" and foundName) or bossTag
	STATE.BossSpawningSoon = (not foundLive) and (soonSec ~= nil)
	STATE.BossSoonSec = soonSec
	STATE.HydraHpText = hpSummary
	if foundLive then
		STATE.HydraStatusText = bossTag .. ": LIVE!" .. hpSummary
	elseif soonSec ~= nil then
		STATE.HydraStatusText = string.format(bossTag .. ": " .. _vn("S~E1~BA~AEP RA (%02d:%02d)"), math.floor(soonSec / 60), soonSec % 60)
	else
		STATE.HydraStatusText = bossTag .. ": " .. _vn("CH~C6~AFA C~C3~93") .. " | Sea: " .. STATE.SeaTimerText
	end
	return foundLive
end

-- ============================================================================
-- MODULE 1.5: BUILT-IN BOSS FIGHTER (Hydra / Sea King | Anti-Water Hover + M1 + Z/X/C/V)
-- ============================================================================
local BOSS_ORIG_SIZES = setmetatable({}, { __mode = "k" })
local SKILL_KEYS = { "Z", "X", "C", "V" }
local KEYCODE_MAP = {
	Z = Enum.KeyCode.Z,
	X = Enum.KeyCode.X,
	C = Enum.KeyCode.C,
	V = Enum.KeyCode.V,
}
local SWORD_TIPS = { "sword", "weapon", "katana", "blade", "scythe", "trident", "spear", "axe", "hammer", "dagger", "cutlass", "staff", "gun", "rifle", "bow" }
local FRUIT_TIPS = { "fruit", "devil", "blox", "ability", "power", "df" }

local function getWaterSurfaceY(pos, character)
	local now = os.clock()
	if (now - (STATE.LastWaterCheckAt or -10)) < 0.65 and type(STATE.WaterSurfaceY) == "number" then
		return STATE.WaterSurfaceY
	end
	STATE.LastWaterCheckAt = now
	if pos then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = character and { character } or {}
		local ok, res = pcall(workspace.Raycast, workspace, Vector3.new(pos.X, 260, pos.Z), Vector3.new(0, -360, 0), params)
		if ok and res and res.Material == Enum.Material.Water then
			STATE.WaterSurfaceY = res.Position.Y
			return STATE.WaterSurfaceY
		end
	end
	STATE.WaterSurfaceY = math.max(STATE.WaterSurfaceY or 20, 16)
	return STATE.WaterSurfaceY
end

local function setHoverStabilizer(root, enabled)
	if not root or not root.Parent then
		return
	end
	local bv = root:FindFirstChild("ZxTHopHoverBV")
	if enabled then
		if not bv then
			bv = Instance.new("BodyVelocity")
			bv.Name = "ZxTHopHoverBV"
			bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
			bv.Velocity = Vector3.zero
			bv.Parent = root
		else
			bv.Velocity = Vector3.zero
		end
	elseif bv then
		bv:Destroy()
	end
end

local function restoreBossHitboxes()
	for rp, orig in pairs(BOSS_ORIG_SIZES) do
		if rp and rp.Parent then
			pcall(function() rp.Size = orig end)
		end
		BOSS_ORIG_SIZES[rp] = nil
	end
end

local function expandBossHitbox(tRoot)
	if not tRoot or not tRoot.Parent then
		return
	end
	if not BOSS_ORIG_SIZES[tRoot] then
		BOSS_ORIG_SIZES[tRoot] = tRoot.Size
	end
	local orig = BOSS_ORIG_SIZES[tRoot]
	local hs = CONFIG.BossHitboxSize or 44
	local sz = Vector3.new(math.max(hs, orig.X), math.max(hs, orig.Y), math.max(hs, orig.Z))
	if tRoot.Size ~= sz then
		pcall(function()
			tRoot.Size = sz
			tRoot.CanCollide = false
		end)
	end
end

local function classifyToolPrefix(tool)
	if not tool or not tool:IsA("Tool") then
		return "FS", "None"
	end
	local rawName = trimStr(tool.Name)
	local low = string.lower(rawName)
	local toolType = string.lower(tostring(tool:GetAttribute("ToolType") or tool:GetAttribute("Type") or tool:GetAttribute("Category") or ""))
	local ps = LocalPlayer and LocalPlayer:FindFirstChild("PlayerStats")
	local dfVal = ps and ps:FindFirstChild("DFName")
	if dfVal and dfVal:IsA("StringValue") and dfVal.Value ~= "" and string.lower(dfVal.Value) ~= "none" then
		if normalizeKey(rawName) == normalizeKey(dfVal.Value) then
			return "DF", rawName
		end
	end
	if string.find(toolType, "fruit", 1, true) or string.find(toolType, "df", 1, true) then
		return "DF", rawName
	end
	if string.find(toolType, "sword", 1, true) or string.find(toolType, "weapon", 1, true) then
		return "SW", rawName
	end
	for _, k in ipairs(FRUIT_TIPS) do
		if string.find(low, k, 1, true) then
			return "DF", rawName
		end
	end
	for _, k in ipairs(SWORD_TIPS) do
		if string.find(low, k, 1, true) then
			return "SW", rawName
		end
	end
	if low == "combat" or low == "none" or rawName == "" then
		return "FS", "None"
	end
	return "FS", rawName
end

local function ensureWeaponEquipped(char)
	local cur = char:FindFirstChildOfClass("Tool")
	if cur then
		return cur
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local bp = LocalPlayer and LocalPlayer:FindFirstChild("Backpack")
	if not hum or not bp then
		return nil
	end
	local bestTool, bestRank = nil, -1
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") then
			local pref = classifyToolPrefix(t)
			local rk = (pref == "DF") and 3 or ((pref == "SW") and 2 or 1)
			if rk > bestRank then
				bestRank = rk
				bestTool = t
			end
		end
	end
	if bestTool then
		pcall(function() hum:EquipTool(bestTool) end)
	end
	return bestTool
end

local function ensureBusoHaki(char)
	if STATE.LastBusoChar == char then
		return
	end
	STATE.LastBusoChar = char
	pcall(function()
		local chest = ReplicatedStorage:FindFirstChild("Chest")
		local rems = chest and chest:FindFirstChild("Remotes")
		local evs = rems and rems:FindFirstChild("Events")
		local arm = evs and evs:FindFirstChild("Armament")
		if arm and arm:IsA("RemoteEvent") then
			arm:FireServer()
		end
	end)
end

local function getSkillActionRemote()
	local chest = ReplicatedStorage:FindFirstChild("Chest")
	local rems = chest and chest:FindFirstChild("Remotes")
	local funcs = rems and rems:FindFirstChild("Functions")
	local sa = funcs and funcs:FindFirstChild("SkillAction")
	return (sa and sa:IsA("RemoteFunction")) and sa or nil
end

local function stepBossFight(char, root, dt)
	local model = STATE.LiveBossModel
	local tRoot = STATE.LiveBossRoot
	if not model or not model.Parent or not tRoot or not tRoot.Parent then
		setHoverStabilizer(root, false)
		return false
	end
	local bHum = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildWhichIsA("Humanoid", true)
	if bHum and bHum.Health <= 0 then
		setHoverStabilizer(root, false)
		restoreBossHitboxes()
		return false
	end

	local now = os.clock()
	setHoverStabilizer(root, true)
	expandBossHitbox(tRoot)
	ensureBusoHaki(char)
	local tool = ensureWeaponEquipped(char)

	local origSz = BOSS_ORIG_SIZES[tRoot] or tRoot.Size
	local waterY = getWaterSurfaceY(tRoot.Position, char)
	local hoverY = math.max(origSz.Y * 0.5 + 14, CONFIG.BossHoverHeight or 48)
	local desiredY = math.max(tRoot.Position.Y + hoverY, waterY + (CONFIG.BossMinWaterClearance or 52))

	local hoverPos = Vector3.new(tRoot.Position.X, desiredY, tRoot.Position.Z)
	local goal = CFrame.lookAt(hoverPos, tRoot.Position)
	local distToGoal = (hoverPos - root.Position).Magnitude

	if distToGoal > 28 or root.Position.Y < (desiredY - 10) then
		instantToCFrame(root, goal)
	else
		local alpha = 1 - (1 - 0.45) ^ (dt * 60)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = root.CFrame:Lerp(goal, math.clamp(alpha, 0, 1))
	end

	local distToBoss = (tRoot.Position - root.Position).Magnitude
	if distToBoss <= math.max(hoverY + 45, 95) then
		local pref, wName = classifyToolPrefix(tool)
		local noSpace = string.gsub(wName, "%s+", "")
		local skillRem = getSkillActionRemote()
		local aimCf = CFrame.lookAt(tRoot.Position, tRoot.Position + (tRoot.Position - root.Position).Unit)

		-- Cycle Skills Z/X/C/V every 0.70s
		if (now - STATE.LastSkillAt) >= 0.70 then
			STATE.LastSkillAt = now
			local key = SKILL_KEYS[STATE.SkillIdx] or "Z"
			STATE.SkillIdx = (STATE.SkillIdx % #SKILL_KEYS) + 1
			local skPayload = {
				Type = "Down",
				MouseHit = aimCf,
				Hit = CFrame.new(tRoot.Position),
				Pos = tRoot.Position,
				Target = tRoot,
			}
			if skillRem then
				local act1 = pref .. "_" .. wName .. "_" .. key
				task.spawn(pcall, skillRem.InvokeServer, skillRem, act1, skPayload)
				if noSpace ~= wName then
					local act2 = pref .. "_" .. noSpace .. "_" .. key
					task.spawn(pcall, skillRem.InvokeServer, skillRem, act2, skPayload)
				end
			end
			if VirtualInputManager and KEYCODE_MAP[key] then
				local kc = KEYCODE_MAP[key]
				task.spawn(function()
					pcall(function()
						VirtualInputManager:SendKeyEvent(true, kc, false, game)
						task.wait(0.08)
						VirtualInputManager:SendKeyEvent(false, kc, false, game)
					end)
				end)
			end
		end

		-- Fire M1 every 0.10s
		if (now - STATE.LastM1At) >= 0.10 then
			STATE.LastM1At = now
			if tool and tool:IsA("Tool") then
				pcall(tool.Activate, tool)
			end
			if skillRem then
				local m1Payload = {
					Type = "M1",
					MouseHit = aimCf,
					Hit = CFrame.new(tRoot.Position),
					Pos = tRoot.Position,
					Target = tRoot,
				}
				local act1 = pref .. "_" .. wName .. "_M1"
				task.spawn(pcall, skillRem.InvokeServer, skillRem, act1, m1Payload)
				if noSpace ~= wName then
					local act2 = pref .. "_" .. noSpace .. "_M1"
					task.spawn(pcall, skillRem.InvokeServer, skillRem, act2, m1Payload)
				end
			end
		end
	end

	STATE.Status = string.format(_vn("~C4~90ang ~C4~91~C3~A1nh %s%s (Y:%.0f)"), tostring(STATE.LiveBossName), tostring(STATE.HydraHpText or ""), desiredY)
	return true
end

-- ============================================================================
-- MODULE 2: HYDRA CHEST LOOTER (Exact Depth King Mechanism Adapted for Sea 2 Hydra)
-- ============================================================================
local CHEST_EXCLUDE = {
	"quest", "forger", "dummy", "boat", "ship", "spawn", "npc",
	"sell", "buy", "gacha", "trade", "dealer", "portal",
}

local function strHasAny(low, list)
	if not low or low == "" then
		return false
	end
	for _, k in ipairs(list) do
		if string.find(low, k, 1, true) then
			return true
		end
	end
	return false
end

local function isTierChestModelName(name)
	local s = trimStr(tostring(name or ""))
	if string.match(s, "^[Tt][1-9]$") ~= nil then
		return true
	end
	if string.match(string.lower(s), "^tier%s*[1-9]$") ~= nil then
		return true
	end
	return false
end

local function resolvePartForNode(node)
	if not node or not node.Parent then
		return nil
	end
	if node:IsA("BasePart") then
		return node
	end
	if node:IsA("Model") then
		return node.PrimaryPart
			or node:FindFirstChild("HumanoidRootPart")
			or node:FindFirstChild("RootPart")
			or node:FindFirstChild("Hitbox")
			or node:FindFirstChild("Main")
			or node:FindFirstChild("Base")
			or node:FindFirstChildWhichIsA("BasePart")
			or node:FindFirstChildWhichIsA("BasePart", true)
	end
	return node:FindFirstAncestorWhichIsA("BasePart")
end

local function resolveChestLandingPoint(node)
	if not node or not node.Parent then
		return nil, 2.5
	end
	local mapParent = node.Parent
	if mapParent then
		local cp = mapParent:FindFirstChild("ChestPoint")
		if cp and cp:IsA("BasePart") then
			return cp, 3.0
		end
	end
	if node:IsA("BasePart") then
		local lowN = string.lower(node.Name)
		if lowN == "chestpoint" then
			return node, 3.0
		elseif lowN == "rootpart" then
			return node, 1.8
		end
		return node, 2.2
	end
	if node:IsA("Model") then
		local rp = node:FindFirstChild("RootPart")
		if rp and rp:IsA("BasePart") then
			return rp, 1.8
		end
		local p = resolvePartForNode(node)
		if p then
			return p, 2.2
		end
	end
	local fallback = resolvePartForNode(node)
	return fallback, 2.2
end

local function captureRewardSnapshot()
	local snap = { Beli = 0, Gems = 0, MatLen = 0, MatHash = "" }
	pcall(function()
		local ps = LocalPlayer and LocalPlayer:FindFirstChild("PlayerStats")
		if not ps then
			return
		end
		local beli = ps:FindFirstChild("Belis") or ps:FindFirstChild("Beli") or ps:FindFirstChild("Money")
		if beli and beli:IsA("ValueBase") then
			snap.Beli = tonumber(beli.Value) or 0
		end
		local gems = ps:FindFirstChild("Gem") or ps:FindFirstChild("Gems")
		if gems and gems:IsA("ValueBase") then
			snap.Gems = tonumber(gems.Value) or 0
		end
		local mat = ps:FindFirstChild("Material")
		if mat and mat:IsA("StringValue") then
			snap.MatHash = mat.Value
			snap.MatLen = #mat.Value
		end
	end)
	return snap
end

local function hasRewardSnapshotChanged(before)
	if type(before) ~= "table" then
		return false
	end
	local cur = captureRewardSnapshot()
	if cur.Beli ~= before.Beli or cur.Gems ~= before.Gems or cur.MatHash ~= before.MatHash then
		return true
	end
	return false
end

local function isBoardTemplateStillPointingAt(part)
	local pGui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	if not pGui then
		return false
	end
	local board = pGui:FindFirstChild("BoardTemplate")
	if board and board:IsA("BillboardGui") and board.Enabled and board.Adornee and board.Adornee.Parent then
		if not part then
			return true
		end
		if board.Adornee == part or part:IsDescendantOf(board.Adornee) or board.Adornee:IsDescendantOf(part.Parent or part) then
			return true
		end
	end
	return false
end

local function touchChestPart(root, part)
	if not root or not root.Parent or not part or not part.Parent then
		return
	end
	local owner = part:FindFirstAncestorWhichIsA("Model") or part
	if type(firetouchinterest) == "function" then
		pcall(firetouchinterest, root, part, 0)
		task.delay(0.06, function()
			if root and root.Parent and part and part.Parent then
				pcall(firetouchinterest, root, part, 1)
			end
		end)
		if owner and owner ~= part then
			for _, sub in ipairs(owner:GetDescendants()) do
				if sub:IsA("TouchTransmitter") and sub.Parent and sub.Parent:IsA("BasePart") and sub.Parent ~= part then
					local tp = sub.Parent
					pcall(firetouchinterest, root, tp, 0)
					task.delay(0.06, function()
						if root and root.Parent and tp and tp.Parent then
							pcall(firetouchinterest, root, tp, 1)
						end
					end)
				end
			end
		end
	end
	local pp = part:FindFirstChildWhichIsA("ProximityPrompt", true)
		or (owner and owner:FindFirstChildWhichIsA("ProximityPrompt", true))
	if pp and pp.Parent and pp.Enabled then
		pcall(function() pp.HoldDuration = 0 end)
		if type(fireproximityprompt) == "function" then
			pcall(fireproximityprompt, pp)
		end
	end
	local cd = part:FindFirstChildWhichIsA("ClickDetector", true)
		or (owner and owner:FindFirstChildWhichIsA("ClickDetector", true))
	if cd and cd.Parent and type(fireclickdetector) == "function" then
		pcall(fireclickdetector, cd)
	end
end

local function markChestLooted(part)
	if not part then
		return
	end
	STATE.LootedParts[part] = true
	pcall(function()
		if part:IsA("BasePart") and part.Position.Magnitude > 25 then
			table.insert(STATE.LootedPositions, part.Position)
		end
	end)
	local owner = part:FindFirstAncestorWhichIsA("Model")
	if owner and owner ~= workspace and owner ~= LocalPlayer.Character then
		local oLow = string.lower(owner.Name)
		if string.find(oLow, "chest", 1, true) or isTierChestModelName(owner.Name) or string.find(oLow, "reward", 1, true) then
			STATE.LootedModels[owner] = true
			for _, sub in ipairs(owner:GetDescendants()) do
				if sub:IsA("BasePart") then
					STATE.LootedParts[sub] = true
				end
			end
		end
	end
end

local function findHydraLiveChest(character, refPos)
	local allNpc = workspace:FindFirstChild("AllNPC")
	local playerChars = workspace:FindFirstChild("PlayerCharacters")
	local monsterRoot = workspace:FindFirstChild("Monster")
	local mobRoot = workspace:FindFirstChild("MOB")
	local islFolder = workspace:FindFirstChild("Island")
	local islsFolder = workspace:FindFirstChild("Islands")

	local bestPart, bestPos, bestLabel, bestScore, bestYOff = nil, nil, nil, -1, 3.0

	local function isIgnoredBranch(inst)
		return (allNpc ~= nil and inst:IsDescendantOf(allNpc))
			or (playerChars ~= nil and inst:IsDescendantOf(playerChars))
			or (monsterRoot ~= nil and inst:IsDescendantOf(monsterRoot))
			or (mobRoot ~= nil and inst:IsDescendantOf(mobRoot))
			or (character ~= nil and inst:IsDescendantOf(character))
	end

	local function isPartOrModelLooted(part)
		if STATE.LootedParts[part] then
			return true
		end
		local cur = part.Parent
		while cur and cur ~= workspace do
			if STATE.LootedModels[cur] then
				return true
			end
			cur = cur.Parent
		end
		local pos = part.Position
		for _, lPos in ipairs(STATE.LootedPositions) do
			if (pos - lPos).Magnitude <= 45 then
				return true
			end
		end
		return false
	end

	local function considerChest(part, label, baseScore, yOff)
		if not part or not part.Parent or not part:IsA("BasePart") then
			return
		end
		if isPartOrModelLooted(part) then
			return
		end
		if isIgnoredBranch(part) then
			return
		end
		local pos = part.Position
		if pos.Magnitude < 25 then
			return
		end
		local dist = refPos and (pos - refPos).Magnitude or 0
		local score = baseScore - math.min(dist * 0.0004, 25)
		if score > bestScore then
			bestPart = part
			bestPos = pos
			bestLabel = label
			bestScore = score
			bestYOff = yOff or 3.0
		end
	end

	-- Priority 1: PlayerGui.BoardTemplate / REWARDS BillboardGui
	local pGui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	if pGui then
		local function checkPlayerBillboard(bb)
			if not bb or not bb.Parent or not bb:IsA("BillboardGui") or not bb.Enabled then
				return
			end
			local ad = bb.Adornee
			if not ad or not ad.Parent or not ad:IsDescendantOf(workspace) then
				return
			end
			local hasRewards = false
			for _, sub in ipairs(bb:GetDescendants()) do
				if sub:IsA("TextLabel") or sub:IsA("TextButton") then
					local clean = string.lower(stripRichTags(sub.Text))
					if clean == "rewards" or clean == "reward" or string.find(clean, "rewards", 1, true) or string.find(clean, "hydra", 1, true) then
						hasRewards = true
						break
					end
				end
			end
			if hasRewards then
				local landPart, yOff = resolveChestLandingPoint(ad)
				if landPart then
					local tag = (ad.Parent and ad.Parent ~= workspace) and ad.Parent.Name or "Hydra"
					considerChest(landPart, "REWARDS " .. ad.Name .. " (" .. tag .. ")", 540, yOff)
				end
			end
		end

		local directBoard = pGui:FindFirstChild("BoardTemplate")
		if directBoard then
			checkPlayerBillboard(directBoard)
		end
		for _, child in ipairs(pGui:GetChildren()) do
			if child ~= directBoard and child:IsA("BillboardGui") and child.Enabled and child.Adornee then
				checkPlayerBillboard(child)
			end
		end
	end

	-- Priority 2: Sea 2 Legacy Island / Hydra / Sea King islands (Map.T1..T9 / ChestPoint / Hydra chests)
	for _, folder in ipairs({ islFolder, islsFolder, workspace }) do
		if folder then
			for _, isl in ipairs(folder:GetChildren()) do
				if (isl:IsA("Model") or isl:IsA("Folder")) and not isIgnoredBranch(isl) then
					local norm = normalizeKey(isl.Name)
					local isHydraIsland = string.find(norm, "legacy", 1, true) ~= nil
						or string.find(norm, "hydra", 1, true) ~= nil
						or string.find(norm, "seaking", 1, true) ~= nil
						or string.find(norm, "seaevent", 1, true) ~= nil
						or string.find(norm, "gateofbehemoth", 1, true) ~= nil
						or string.find(norm, "behemoth", 1, true) ~= nil
					if isHydraIsland then
						local mapNode = isl:FindFirstChild("Map") or isl
						local chestPoint = mapNode:FindFirstChild("ChestPoint") or isl:FindFirstChild("ChestPoint", true)
						local foundTier = false
						for _, child in ipairs(mapNode:GetChildren()) do
							if child:IsA("Model") and (isTierChestModelName(child.Name) or string.find(string.lower(child.Name), "chest", 1, true)) then
								foundTier = true
								local landPart, yOff
								if isTierChestModelName(child.Name) and chestPoint and chestPoint:IsA("BasePart") then
									landPart, yOff = chestPoint, 3.0
								else
									landPart, yOff = resolveChestLandingPoint(child)
								end
								if landPart then
									considerChest(landPart, "Hydra " .. child.Name .. " (" .. isl.Name .. ")", 460, yOff)
								end
							end
						end
						for _, desc in ipairs(isl:GetDescendants()) do
							if desc:IsA("Model") and (isTierChestModelName(desc.Name) or string.find(string.lower(desc.Name), "chest", 1, true)) then
								local lp, yo = resolveChestLandingPoint(desc)
								if lp then
									foundTier = true
									considerChest(lp, "Hydra " .. desc.Name .. " (" .. isl.Name .. ")", 430, yo)
								end
							elseif desc:IsA("TouchTransmitter") and desc.Parent and desc.Parent:IsA("BasePart") then
								local owner = desc.Parent:FindFirstAncestorWhichIsA("Model") or desc.Parent
								local chain = string.lower(owner.Name .. " " .. desc.Parent.Name)
								if not strHasAny(chain, CHEST_EXCLUDE) and (string.find(chain, "chest", 1, true) or string.find(chain, "reward", 1, true) or isTierChestModelName(owner.Name)) then
									foundTier = true
									considerChest(desc.Parent, "Hydra Chest (" .. isl.Name .. ")", 410, 2.2)
								end
							end
						end
						if not foundTier and chestPoint and chestPoint:IsA("BasePart") and string.find(norm, "hydra", 1, true) then
							considerChest(chestPoint, "ChestPoint (" .. isl.Name .. ")", 350, 3.0)
						end
					end
				end
			end
		end
	end

	if bestPos and bestPart then
		return CFrame.new(bestPos + Vector3.new(0, bestYOff, 0)), bestLabel, bestPart, bestYOff
	end

	-- Priority 3: Fallback scan for Workspace chest containers
	local seenPart = {}
	for _, fName in ipairs({
		"AllChest", "Chest", "Chests", "Treasure", "Treasures",
		"Rewards", "Drops", "BossChests", "SeaEvents", "Events",
	}) do
		local node = workspace:FindFirstChild(fName)
		if node and node.Parent and not isIgnoredBranch(node) then
			for _, desc in ipairs(node:GetDescendants()) do
				if desc:IsA("BillboardGui") and desc.Enabled then
					local hasRewardText = false
					for _, sub in ipairs(desc:GetDescendants()) do
						if sub:IsA("TextLabel") or sub:IsA("TextButton") then
							local clean = string.lower(stripRichTags(sub.Text))
							if clean == "rewards" or clean == "reward" or string.find(clean, "rewards", 1, true) then
								hasRewardText = true
								break
							end
						end
					end
					if hasRewardText then
						local part, yOff = resolveChestLandingPoint(desc.Adornee or desc.Parent)
						if part and not seenPart[part] then
							local owner = part:FindFirstAncestorWhichIsA("Model") or part
							if not strHasAny(string.lower(owner.Name .. " " .. part.Name), CHEST_EXCLUDE) then
								seenPart[part] = true
								considerChest(part, "REWARDS (" .. owner.Name .. ")", 260, yOff)
							end
						end
					end
				elseif desc:IsA("TouchTransmitter") and desc.Parent and desc.Parent:IsA("BasePart") then
					local part = desc.Parent
					if not seenPart[part] then
						local owner = part:FindFirstAncestorWhichIsA("Model") or part
						local chain = string.lower(owner.Name .. " " .. part.Name)
						if not strHasAny(chain, CHEST_EXCLUDE) and (string.find(chain, "chest", 1, true) or string.find(chain, "reward", 1, true) or string.find(chain, "hydra", 1, true)) then
							seenPart[part] = true
							considerChest(part, "Chest (" .. owner.Name .. ")", 200, 2.2)
						end
					end
				end
			end
		end
	end

	if bestPos and bestPart then
		return CFrame.new(bestPos + Vector3.new(0, bestYOff, 0)), bestLabel, bestPart, bestYOff
	end
	return nil, nil, nil, 3.0
end

-- ============================================================================
-- MODULE 3: DUAL-WINDOW (04:19-04:25 & 08:50-08:53) TURBO SERVER BROWSER HOPPER
-- ============================================================================
local function getNowEpochSeconds()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	if ok and type(t) == "number" and t > 1500000000 then
		return t
	end
	return os.time()
end

local function parseServerUptimeSeconds(raw, keyHint)
	local nowEpoch = getNowEpochSeconds()
	local keyLow = string.lower(tostring(keyHint or ""))
	if type(raw) == "number" then
		-- Millisecond Unix start timestamp (e.g. 1765270000000)
		if raw >= 1000000000000 then
			local diff = math.floor(nowEpoch - (raw / 1000))
			if diff >= 0 and diff <= 8640000 then
				return diff
			end
			return nil
		end
		-- Second Unix start timestamp (e.g. 1765270000)
		if raw >= 1500000000 and raw <= (nowEpoch + 600) then
			local diff = math.floor(nowEpoch - raw)
			if diff >= 0 and diff <= 8640000 then
				return diff
			end
			return nil
		end
		-- Explicit minute-based key (e.g. UptimeMinutes)
		if keyLow ~= "" and string.find(keyLow, "min", 1, true) and not string.find(keyLow, "max", 1, true) and raw >= 1 and raw <= 14400 then
			return math.floor(raw * 60)
		end
		-- Direct duration in seconds (e.g. 15600 = 04:20:00, 31860 = 08:51:00)
		if raw >= 60 and raw <= 8640000 then
			return math.floor(raw)
		end
		return nil
	end
	local s = string.lower(stripRichTags(raw))
	if s == "" then
		return nil
	end
	-- Pure numeric string (duration or timestamp)
	local pureNum = tonumber(s)
	if pureNum then
		return parseServerUptimeSeconds(pureNum, keyHint)
	end
	-- 0. DD:HH:MM:SS (4-part colon format, e.g. 1:02:50:12)
	local d4, h4, m4, s4 = string.match(s, "(%d+)%s*:%s*(%d+)%s*:%s*(%d+)%s*:%s*(%d+)")
	if d4 and h4 and m4 and s4 then
		return (tonumber(d4) or 0) * 86400 + (tonumber(h4) or 0) * 3600 + (tonumber(m4) or 0) * 60 + (tonumber(s4) or 0)
	end
	-- Extract leading/inline day count (e.g. "1 day", "2 days", "1d", "1d,", "1 ngay")
	local dayCount = tonumber(string.match(s, "(%d+)%s*days?"))
		or tonumber(string.match(s, "(%d+)%s*d[%s,:;]"))
		or tonumber(string.match(s, "(%d+)%s*d$"))
		or tonumber(string.match(s, "(%d+)%s*ng"))
		or 0
	local daySec = dayCount * 86400
	-- 1. [Xd] HH:MM:SS (e.g. 04:21:35 or 1 day 02:50:12 or 1d 02:50:12)
	local h3, m3, s3 = string.match(s, "(%d+)%s*:%s*(%d+)%s*:%s*(%d+)")
	if h3 and m3 and s3 then
		return daySec + (tonumber(h3) or 0) * 3600 + (tonumber(m3) or 0) * 60 + (tonumber(s3) or 0)
	end
	-- 2. [Xd] Xh Ym Zs / 1d 2h 50m / 1 day 2hr 50min / 4h 22m
	local hTag = string.match(s, "(%d+)%s*h") or string.match(s, "(%d+)%s*g")
	local mTag = string.match(s, "(%d+)%s*m") or string.match(s, "(%d+)%s*p")
	local sTag = string.match(s, "(%d+)%s*s")
	if dayCount > 0 or hTag or mTag then
		if hTag or mTag or sTag then
			return daySec + (tonumber(hTag) or 0) * 3600 + (tonumber(mTag) or 0) * 60 + (tonumber(sTag) or 0)
		elseif dayCount > 0 then
			-- Check if there is a trailing HH:MM after "1 day " (e.g. "1 day 02:50")
			local h2d, m2d = string.match(s, "(%d+)%s*:%s*(%d+)")
			if h2d and m2d then
				return daySec + (tonumber(h2d) or 0) * 3600 + (tonumber(m2d) or 0) * 60
			end
			return daySec
		end
	end
	-- 3. HH:MM (e.g. 04:20 or 8:51)
	local h2, m2 = string.match(s, "^[^%d]*(%d+)%s*:%s*(%d+)[^%d]*$")
	if h2 and m2 then
		local hn = tonumber(h2) or 0
		local mn = tonumber(m2) or 0
		if hn >= 0 and mn >= 0 and mn < 60 then
			return hn * 3600 + mn * 60
		end
	end
	return nil
end

local function parsePlayerCount(raw)
	local s = stripRichTags(raw)
	local cur, maxP = string.match(s, "(%d+)%s*/%s*(%d+)")
	if cur and maxP then
		local cNum = tonumber(cur)
		local mNum = tonumber(maxP)
		if cNum and mNum and mNum >= 2 and mNum <= 50 then
			return cNum, mNum
		end
	end
	return nil, nil
end

local function extractJobIdFromText(s)
	return string.match(tostring(s or ""), "%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x")
end

local function getMatchedWindowLabel(uptimeSec)
	if type(uptimeSec) ~= "number" then
		return nil
	end
	if STATE.HopMode == "SEAKING" then
		-- Strict -2m to -1m BEFORE each hour: 00:58-00:59, 01:58-01:59, 02:58-02:59, ..., 17:58-17:59, 1d 00:58-00:59...
		local step = CONFIG.SeaKingStepSec
		local minOff = CONFIG.SeaKingEarlyMinSec
		local maxOff = CONFIG.SeaKingEarlyMaxSec
		if uptimeSec < minOff then
			return nil
		end
		local offset = uptimeSec % step
		if offset >= minOff and offset <= maxOff then
			local hourBase = uptimeSec - offset
			local sd = math.floor(hourBase / 86400)
			local sh = math.floor((hourBase % 86400) / 3600)
			if sd > 0 then
				return string.format("%dd %02d:58-%02d:59", sd, sh, sh)
			end
			return string.format("%02d:58-%02d:59", sh, sh)
		end
		return nil
	end
	for _, win in ipairs(CONFIG.TimeWindows) do
		if uptimeSec >= win.MinSec and uptimeSec <= win.MaxSec then
			return win.Label
		end
	end
	-- Dynamic continuation from 22:30:00 (+4h20m every cycle), each with -5m before and +5m after
	local baseSec = CONFIG.DynamicRepeatBaseSec
	local stepSec = CONFIG.DynamicRepeatStepSec
	local earlySec = CONFIG.DynamicEarlySec
	local lateSec = CONFIG.DynamicLateSec
	if uptimeSec >= (baseSec + stepSec - earlySec) then
		local k = math.floor(((uptimeSec - baseSec) + earlySec) / stepSec)
		if k >= 1 then
			local spawnSec = baseSec + k * stepSec
			local minS = spawnSec - earlySec
			local maxS = spawnSec + lateSec
			if uptimeSec >= minS and uptimeSec <= maxS then
				local sd = math.floor(minS / 86400)
				local sRem = minS % 86400
				local sh = math.floor(sRem / 3600)
				local sm = math.floor((sRem % 3600) / 60)
				local endDisp = spawnSec
				local eh = math.floor((endDisp % 86400) / 3600)
				local em = math.floor((endDisp % 3600) / 60)
				if sd > 0 then
					return string.format("%dd %02d:%02d-%02d:%02d", sd, sh, sm, eh, em)
				end
				return string.format("%02d:%02d-%02d:%02d", sh, sm, eh, em)
			end
		end
	end
	return nil
end

local function findServerBrowserFrame()
	local pGui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	if not pGui then
		return nil, nil
	end
	local mainGui = pGui:FindFirstChild("MainGui")
	if mainGui then
		local sbf = mainGui:FindFirstChild("ServerBrowserFrame", true)
		if sbf and sbf:IsA("GuiObject") then
			return sbf, mainGui
		end
	end
	for _, gui in ipairs(pGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Name ~= GUI_NAME then
			local gLow = string.lower(gui.Name)
			if string.find(gLow, "serverbrowser", 1, true) or string.find(gLow, "serverlist", 1, true) then
				local fr = gui:FindFirstChildWhichIsA("Frame") or gui
				return fr, gui
			end
			for _, desc in ipairs(gui:GetDescendants()) do
				if desc:IsA("GuiObject") then
					local dLow = string.lower(desc.Name)
					if string.find(dLow, "serverbrowser", 1, true) or dLow == "serverlistframe" then
						return desc, gui
					end
				end
			end
		end
	end
	return nil, nil
end

local function ensureServerBrowserOpen()
	local frame, screenGui = findServerBrowserFrame()
	if not frame then
		return nil
	end
	if screenGui and screenGui:IsA("ScreenGui") and not screenGui.Enabled then
		pcall(function() screenGui.Enabled = true end)
	end
	if frame:IsA("GuiObject") and not frame.Visible then
		local pGui = LocalPlayer:FindFirstChild("PlayerGui")
		local openedByBtn = false
		if pGui then
			for _, gui in ipairs(pGui:GetChildren()) do
				if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= GUI_NAME then
					for _, b in ipairs(gui:GetDescendants()) do
						if (b:IsA("TextButton") or b:IsA("ImageButton")) and b.Visible then
							local bLow = string.lower(b.Name)
							local bTxt = b:IsA("TextButton") and string.lower(stripRichTags(b.Text)) or ""
							if string.find(bLow, "serverbrowser", 1, true)
								or string.find(bLow, "serverlist", 1, true)
								or string.find(bTxt, "server", 1, true)
							then
								if not b:IsDescendantOf(frame) then
									clickGuiButton(b)
									openedByBtn = true
									break
								end
							end
						end
					end
					if openedByBtn then
						break
					end
				end
			end
		end
		if not openedByBtn then
			pcall(function() frame.Visible = true end)
		end
	end
	return frame
end

local function clickBrowserRefresh(frame)
	if not frame or not frame.Parent then
		return false
	end
	for _, b in ipairs(frame:GetDescendants()) do
		if (b:IsA("TextButton") or b:IsA("ImageButton")) and b.Visible then
			local bLow = string.lower(b.Name)
			local bTxt = b:IsA("TextButton") and string.lower(stripRichTags(b.Text)) or ""
			if bTxt == "" then
				local lbl = b:FindFirstChildWhichIsA("TextLabel", true)
				if lbl then
					bTxt = string.lower(stripRichTags(lbl.Text))
				end
			end
			if string.find(bLow, "refresh", 1, true)
				or string.find(bLow, "reload", 1, true)
				or string.find(bTxt, "refresh", 1, true)
				or string.find(bTxt, "reload", 1, true)
			then
				clickGuiButton(b)
				return true
			end
		end
	end
	return false
end

local function scanServerBrowserCandidates()
	local frame = ensureServerBrowserOpen()
	local candidates = {}
	local totalRows = 0
	local matchedInWindow = 0
	local skippedCount = 0

	local function tryAddCandidate(rowKey, jobId, uptimeSec, playing, maxP, joinBtn, labelText)
		if not uptimeSec then
			return
		end
		totalRows = totalRows + 1
		local winTag = getMatchedWindowLabel(uptimeSec)
		if not winTag then
			return
		end
		matchedInWindow = matchedInWindow + 1
		local isCurrent = (jobId ~= nil and jobId == game.JobId)
		local isAlreadyLooted = (jobId ~= nil and STATE.VisitedJobs[jobId] ~= nil)
		-- NEVER skip full servers, NEVER cooldown failed servers: join ALL 04:19-04:25 & 08:50-08:53 servers non-stop!
		if isCurrent or isAlreadyLooted then
			skippedCount = skippedCount + 1
			return
		end
		local freeSlots = (playing ~= nil and maxP ~= nil) and math.max(0, maxP - playing) or 0
		table.insert(candidates, {
			RowKey = rowKey or jobId or tostring(uptimeSec),
			JobId = jobId,
			UptimeSec = uptimeSec,
			WinTag = winTag,
			Playing = playing or 0,
			MaxPlayers = maxP or 12,
			FreeSlots = freeSlots,
			JoinBtn = joinBtn,
			Label = labelText or formatHMS(uptimeSec),
		})
	end

	-- Method 1: Parse visible rows inside ServerBrowserFrame ScrollingFrame(s)
	if frame and frame.Parent then
		local scrollContainers = {}
		for _, desc in ipairs(frame:GetDescendants()) do
			if desc:IsA("ScrollingFrame") then
				table.insert(scrollContainers, desc)
			end
		end
		if #scrollContainers == 0 then
			table.insert(scrollContainers, frame)
		end

		local seenRow = {}
		for _, scroller in ipairs(scrollContainers) do
			for _, row in ipairs(scroller:GetChildren()) do
				if not seenRow[row] and (row:IsA("Frame") or row:IsA("ImageLabel") or row:IsA("ImageButton") or row:IsA("TextButton")) and row.Visible then
					local rLow = string.lower(row.Name)
					if rLow ~= "template" and not string.find(rLow, "sample", 1, true) and not string.find(rLow, "uilist", 1, true) and not string.find(rLow, "uigrid", 1, true) then
						seenRow[row] = true
						local jobId = extractJobIdFromText(row.Name)
						local uptimeSec = nil
						local playing, maxP = nil, nil
						local joinBtn = nil
						local rowSignatureParts = {}

						for aName, aVal in pairs(row:GetAttributes()) do
							local aLow = string.lower(tostring(aName))
							if not jobId and (string.find(aLow, "job", 1, true) or string.find(aLow, "id", 1, true)) then
								jobId = extractJobIdFromText(aVal)
							end
							if not uptimeSec and (string.find(aLow, "time", 1, true) or string.find(aLow, "age", 1, true) or string.find(aLow, "up", 1, true)) then
								uptimeSec = parseServerUptimeSeconds(aVal)
							end
						end

						if row:IsA("TextButton") or row:IsA("ImageButton") then
							joinBtn = row
						end

						for _, sub in ipairs(row:GetDescendants()) do
							if sub:IsA("StringValue") then
								if not jobId then
									jobId = extractJobIdFromText(sub.Value)
								end
								if not uptimeSec then
									uptimeSec = parseServerUptimeSeconds(sub.Value)
								end
							elseif sub:IsA("NumberValue") or sub:IsA("IntValue") then
								local sLow = string.lower(sub.Name)
								if not uptimeSec and (string.find(sLow, "time", 1, true) or string.find(sLow, "age", 1, true) or string.find(sLow, "up", 1, true)) then
									uptimeSec = parseServerUptimeSeconds(sub.Value)
								end
							elseif sub:IsA("TextLabel") or sub:IsA("TextButton") then
								local txt = stripRichTags(sub.Text)
								if txt ~= "" then
									table.insert(rowSignatureParts, txt)
									if not jobId then
										jobId = extractJobIdFromText(txt)
									end
									if not playing then
										local cP, mP = parsePlayerCount(txt)
										if cP then
											playing, maxP = cP, mP
										end
									end
									if not uptimeSec then
										local parsedT = parseServerUptimeSeconds(txt)
										if parsedT then
											uptimeSec = parsedT
										end
									end
								end
							end
							if sub:IsA("TextButton") or sub:IsA("ImageButton") then
								local bLow = string.lower(sub.Name)
								local bTxt = sub:IsA("TextButton") and string.lower(stripRichTags(sub.Text)) or ""
								if bTxt == "" then
									local bl = sub:FindFirstChildWhichIsA("TextLabel", true)
									if bl then bTxt = string.lower(stripRichTags(bl.Text)) end
								end
								if string.find(bLow, "join", 1, true)
									or string.find(bLow, "play", 1, true)
									or string.find(bLow, "tele", 1, true)
									or string.find(bTxt, "join", 1, true)
									or string.find(bTxt, "play", 1, true)
								then
									joinBtn = sub
								elseif not joinBtn then
									joinBtn = sub
								end
							end
						end

						if uptimeSec then
							local rowKey = jobId or (row.Name .. "|" .. table.concat(rowSignatureParts, "|"))
							tryAddCandidate(rowKey, jobId, uptimeSec, playing, maxP, joinBtn, formatHMS(uptimeSec))
						end
					end
				end
			end
		end
	end

	-- Method 2: Check ReplicatedStorage server list RemoteFunction (if UI returned 0)
	if totalRows == 0 then
		pcall(function()
			local chest = ReplicatedStorage:FindFirstChild("Chest")
			local rems = chest and chest:FindFirstChild("Remotes")
			local funcs = rems and rems:FindFirstChild("Functions")
			if funcs then
				for _, rf in ipairs(funcs:GetChildren()) do
					if rf:IsA("RemoteFunction") then
						local rLow = string.lower(rf.Name)
						if string.find(rLow, "server", 1, true) and (string.find(rLow, "get", 1, true) or string.find(rLow, "list", 1, true) or string.find(rLow, "browser", 1, true)) then
							local okR, res = pcall(rf.InvokeServer, rf)
							if okR and type(res) == "table" then
								for k, v in pairs(res) do
									if type(v) == "table" then
										local jId = extractJobIdFromText(v.JobId or v.jobId or v.Id or v.id or k)
										local upSec = parseServerUptimeSeconds(v.ServerTime or v.Time or v.Uptime or v.Age or v.time or v.age)
										local pl = tonumber(v.Players or v.playing or v.PlayerCount)
										local mp = tonumber(v.MaxPlayers or v.maxPlayers or 12)
										if jId and upSec then
											tryAddCandidate(jId, jId, upSec, pl, mp, nil, formatHMS(upSec))
										end
									end
								end
							end
						end
					end
				end
			end
		end)
	end

	-- Sort: open slots first, then by UptimeSec so order stays deterministic during rapid round-robin
	table.sort(candidates, function(a, b)
		if (a.FreeSlots > 0) ~= (b.FreeSlots > 0) then
			return a.FreeSlots > 0
		end
		if a.FreeSlots ~= b.FreeSlots then
			return a.FreeSlots > b.FreeSlots
		end
		return a.UptimeSec < b.UptimeSec
	end)

	STATE.LastScanTotal = totalRows
	STATE.LastScanMatched = matchedInWindow
	STATE.LastScanSkipped = skippedCount
	return candidates
end

-- Exact SimpleSpy-verified King Legacy Server List Remote:
--   ReplicatedStorage.Chest.Assets.Modules.Network.ClientNetwork.GetServerLists:InvokeServer(page)
local function getClientNetworkFolder()
	local chest = ReplicatedStorage:FindFirstChild("Chest")
	local assets = chest and chest:FindFirstChild("Assets")
	local mods = assets and assets:FindFirstChild("Modules")
	local net = mods and mods:FindFirstChild("Network")
	return net and net:FindFirstChild("ClientNetwork") or nil
end

local function getServerListsRemote()
	local cn = getClientNetworkFolder()
	local direct = cn and cn:FindFirstChild("GetServerLists")
	if direct and direct:IsA("RemoteFunction") then
		return direct
	end
	local chest = ReplicatedStorage:FindFirstChild("Chest")
	if chest then
		local deep = chest:FindFirstChild("GetServerLists", true)
		if deep and deep:IsA("RemoteFunction") then
			return deep
		end
	end
	return nil
end

local function getJoinServerRemote()
	local cn = getClientNetworkFolder()
	if not cn then
		return nil
	end
	for _, child in ipairs(cn:GetChildren()) do
		if child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
			local low = string.lower(child.Name)
			if (string.find(low, "join", 1, true) or string.find(low, "teleport", 1, true)) and string.find(low, "server", 1, true) then
				return child
			end
		end
	end
	return nil
end

local function parseSingleRemoteServerRecord(recKey, rec)
	if type(rec) ~= "table" then
		return nil
	end
	local jobId = extractJobIdFromText(recKey)
	local uptimeSec = nil
	local uptimePriority = 0
	local playing, maxP = nil, nil
	local placeId = nil

	for k, v in pairs(rec) do
		local kStr = tostring(k)
		local kLow = string.lower(kStr)
		if type(v) == "string" then
			if not jobId then
				local j = extractJobIdFromText(v)
				if j then
					jobId = j
				end
			end
			if not playing then
				local cP, mP = parsePlayerCount(v)
				if cP then
					playing, maxP = cP, mP
				end
			end
			if uptimePriority < 3 then
				local parsed = parseServerUptimeSeconds(v, kLow)
				if parsed then
					local pr = (string.find(kLow, "time", 1, true) or string.find(kLow, "age", 1, true) or string.find(kLow, "up", 1, true) or string.find(kLow, "start", 1, true) or string.find(kLow, "create", 1, true)) and 3 or 2
					if pr > uptimePriority then
						uptimeSec = parsed
						uptimePriority = pr
					end
				end
			end
		elseif type(v) == "number" then
			if string.find(kLow, "place", 1, true) and v > 100000 then
				placeId = math.floor(v)
			elseif string.find(kLow, "max", 1, true) and v >= 2 and v <= 100 then
				maxP = math.floor(v)
			elseif (string.find(kLow, "play", 1, true) or string.find(kLow, "count", 1, true) or string.find(kLow, "curr", 1, true)) and v >= 0 and v <= 100 then
				playing = math.floor(v)
			else
				local isTimeKey = string.find(kLow, "time", 1, true)
					or string.find(kLow, "age", 1, true)
					or string.find(kLow, "up", 1, true)
					or string.find(kLow, "start", 1, true)
					or string.find(kLow, "create", 1, true)
					or string.find(kLow, "open", 1, true)
					or string.find(kLow, "elaps", 1, true)
					or string.find(kLow, "dur", 1, true)
					or string.find(kLow, "born", 1, true)
					or string.find(kLow, "stamp", 1, true)
					or string.find(kLow, "sec", 1, true)
				if isTimeKey then
					local parsed = parseServerUptimeSeconds(v, kLow)
					if parsed and uptimePriority < 4 then
						uptimeSec = parsed
						uptimePriority = 4
					end
				elseif type(k) == "number" and uptimePriority < 1 then
					-- Positional array fallback: ignore small ints (player count/ping) and PlaceId
					if v ~= game.PlaceId and ((v >= 1500000000) or (v >= 600 and v <= 604800)) then
						local parsed = parseServerUptimeSeconds(v, "")
						if parsed then
							uptimeSec = parsed
							uptimePriority = 1
						end
					end
				end
			end
		elseif type(v) == "table" then
			if (string.find(kLow, "play", 1, true) or string.find(kLow, "user", 1, true)) and not playing then
				local cnt = 0
				for _ in pairs(v) do cnt = cnt + 1 end
				if cnt <= 50 then
					playing = cnt
				end
			end
		end
	end

	if jobId and uptimeSec then
		return {
			JobId = jobId,
			UptimeSec = uptimeSec,
			Playing = playing or 0,
			MaxPlayers = maxP or 12,
			PlaceId = placeId,
		}
	end
	return nil
end

local function collectRecordsFromRemoteResponse(raw, outList, seenIds, depth)
	depth = depth or 0
	if depth > 5 or raw == nil then
		return
	end
	if type(raw) == "string" then
		local okJ, dec = pcall(HttpService.JSONDecode, HttpService, raw)
		if okJ and type(dec) == "table" then
			collectRecordsFromRemoteResponse(dec, outList, seenIds, depth + 1)
		end
		return
	end
	if type(raw) ~= "table" then
		return
	end
	-- First check if `raw` itself is a single server record
	local direct = parseSingleRemoteServerRecord(nil, raw)
	if direct then
		if not seenIds[direct.JobId] then
			seenIds[direct.JobId] = true
			table.insert(outList, direct)
		end
		return
	end
	-- Otherwise iterate children (array of servers, dict keyed by JobId, or wrapper table)
	for k, v in pairs(raw) do
		if type(v) == "table" then
			local rec = parseSingleRemoteServerRecord(k, v)
			if rec then
				if not seenIds[rec.JobId] then
					seenIds[rec.JobId] = true
					table.insert(outList, rec)
				end
			else
				collectRecordsFromRemoteResponse(v, outList, seenIds, depth + 1)
			end
		elseif type(v) == "string" and #v > 10 and (string.sub(v, 1, 1) == "{" or string.sub(v, 1, 1) == "[") then
			collectRecordsFromRemoteResponse(v, outList, seenIds, depth + 1)
		end
	end
end

local function buildCandidatesFromRemoteRecords(records)
	local candidates = {}
	local matchedInWindow = 0
	local skippedCount = 0
	for _, rec in ipairs(records) do
		if rec.JobId == game.JobId and type(rec.UptimeSec) == "number" then
			STATE.CurrentServerUptimeSec = rec.UptimeSec
			STATE.CurrentServerUptimeAt = os.clock()
		end
		if not rec.PlaceId or rec.PlaceId == game.PlaceId then
			local winTag = getMatchedWindowLabel(rec.UptimeSec)
			if winTag then
				matchedInWindow = matchedInWindow + 1
				local isCurrent = (rec.JobId == game.JobId)
				local isAlreadyLooted = (STATE.VisitedJobs[rec.JobId] ~= nil)
				if isCurrent or isAlreadyLooted then
					skippedCount = skippedCount + 1
				else
					local freeSlots = math.max(0, (rec.MaxPlayers or 12) - (rec.Playing or 0))
					table.insert(candidates, {
						RowKey = rec.JobId,
						JobId = rec.JobId,
						PlaceId = rec.PlaceId or game.PlaceId,
						UptimeSec = rec.UptimeSec,
						WinTag = winTag,
						Playing = rec.Playing or 0,
						MaxPlayers = rec.MaxPlayers or 12,
						FreeSlots = freeSlots,
						JoinBtn = nil,
						Label = formatHMS(rec.UptimeSec),
					})
				end
			end
		end
	end
	table.sort(candidates, function(a, b)
		if (a.FreeSlots > 0) ~= (b.FreeSlots > 0) then
			return a.FreeSlots > 0
		end
		if a.FreeSlots ~= b.FreeSlots then
			return a.FreeSlots > b.FreeSlots
		end
		return a.UptimeSec < b.UptimeSec
	end)
	return candidates, matchedInWindow, skippedCount
end

local function refreshServerListsAsync()
	if STATE.FetchingRemote or STATE.Stopped then
		return
	end
	local remote = getServerListsRemote()
	if not remote then
		STATE.LastRemoteSource = "NoRemote"
		return
	end
	STATE.FetchingRemote = true
	STATE.LastRemoteFetchAt = os.clock()

	task.spawn(function()
		local allRecords = {}
		local seenIds = {}
		local pagesScanned = 0

		for page = 1, CONFIG.MaxRemotePages do
			if STATE.Stopped or not STATE.Enabled then
				break
			end
			local ok, res = pcall(remote.InvokeServer, remote, page)
			if not ok or res == nil then
				break
			end
			local prevCount = #allRecords
			collectRecordsFromRemoteResponse(res, allRecords, seenIds, 0)
			pagesScanned = page
			local added = #allRecords - prevCount

			-- Immediately publish any matching 4:19-4:25 / 8:50-8:53 servers found so far (ZERO delay!)
			local cands, matched, skipped = buildCandidatesFromRemoteRecords(allRecords)
			STATE.LastScanTotal = #allRecords
			STATE.LastScanMatched = matched
			STATE.LastScanSkipped = skipped
			STATE.LastRemotePages = pagesScanned
			STATE.LastRemoteSource = "Remote"
			if #cands > 0 then
				STATE.CachedCandidates = cands
			end

			-- Stop paginating if this page added 0 new servers
			if added == 0 then
				break
			end
			if page < CONFIG.MaxRemotePages then
				task.wait(CONFIG.PageDelaySec)
			end
		end

		-- Finalize list even if 0 matched (clears stale candidates)
		local finalCands, finalMatched, finalSkipped = buildCandidatesFromRemoteRecords(allRecords)
		STATE.LastScanTotal = #allRecords
		STATE.LastScanMatched = finalMatched
		STATE.LastScanSkipped = finalSkipped
		STATE.LastRemotePages = pagesScanned
		STATE.CachedCandidates = finalCands
		STATE.LastRemoteFetchAt = os.clock()
		STATE.FetchingRemote = false
	end)
end

local function fireJoinNonStop(cand, idx, total)
	if not cand then
		return false
	end
	STATE.JoinTargetKey = cand.RowKey
	STATE.JoinTargetJobId = cand.JobId
	STATE.JoinTargetTimeText = cand.Label or formatHMS(cand.UptimeSec)
	STATE.TotalHops = STATE.TotalHops + 1
	STATE.Status = string.format(
		_vn("Join [%d/%d] (%s) %s (%d/%d)..."),
		idx or 1,
		total or 1,
		cand.WinTag or "",
		STATE.JoinTargetTimeText,
		cand.Playing or 0,
		cand.MaxPlayers or 12
	)

	-- Persist current server & arm auto-re-execute before firing teleport!
	if not STATE.VisitedJobs[game.JobId] then
		STATE.VisitedJobs[game.JobId] = os.time()
		savePersistentState()
	end
	queueReloadOnTeleport(false)

	local fired = false
	if cand.JobId and cand.JobId ~= "" then
		local targetPlace = cand.PlaceId or game.PlaceId
		local ok = pcall(function()
			TeleportService:TeleportToPlaceInstance(targetPlace, cand.JobId, LocalPlayer)
		end)
		if ok then
			fired = true
		end
		if not fired then
			local joinRem = getJoinServerRemote()
			if joinRem then
				if joinRem:IsA("RemoteEvent") then
					fired = pcall(joinRem.FireServer, joinRem, cand.JobId)
				elseif joinRem:IsA("RemoteFunction") then
					task.spawn(pcall, joinRem.InvokeServer, joinRem, cand.JobId)
					fired = true
				end
			end
		end
	end
	if not fired and cand.JoinBtn and cand.JoinBtn.Parent then
		if clickGuiButton(cand.JoinBtn) then
			fired = true
		end
	end
	return fired
end

-- ============================================================================
-- DIAGNOSTIC PROBE (1-Click Copy of ServerBrowserFrame & Hydra Status)
-- ============================================================================
local function dumpSimpleValue(val, depth)
	depth = depth or 0
	local t = type(val)
	if t == "table" then
		if depth >= 2 then return "{...}" end
		local parts = {}
		local cnt = 0
		for k, v in pairs(val) do
			cnt = cnt + 1
			if cnt > 8 then
				table.insert(parts, "...+")
				break
			end
			table.insert(parts, tostring(k) .. "=" .. dumpSimpleValue(v, depth + 1))
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	elseif t == "string" then
		return string.format("%q", string.sub(val, 1, 60))
	end
	return tostring(val)
end

local function copyBrowserProbeLog()
	local out = { "=== ZxT HOP v2.6 REMOTE PROBE ===" }
	local function add(s) table.insert(out, tostring(s)) end
	add("PlaceId=" .. tostring(game.PlaceId) .. " | JobId=" .. tostring(game.JobId))
	add("NowEpoch=" .. tostring(math.floor(getNowEpochSeconds())) .. " | Hydra=" .. tostring(STATE.HydraStatusText))

	local cn = getClientNetworkFolder()
	if cn then
		local names = {}
		for _, ch in ipairs(cn:GetChildren()) do
			if string.find(string.lower(ch.Name), "server", 1, true) or string.find(string.lower(ch.Name), "join", 1, true) or string.find(string.lower(ch.Name), "tele", 1, true) then
				table.insert(names, ch.Name .. "(" .. ch.ClassName .. ")")
			end
		end
		add("ClientNetwork(server/join): " .. table.concat(names, ", "))
	end

	local rem = getServerListsRemote()
	if rem then
		add("GetServerLists: " .. rem:GetFullName())
		local ok, res = pcall(rem.InvokeServer, rem, 1)
		add("InvokeServer(1) ok=" .. tostring(ok) .. " type=" .. type(res))
		if ok and type(res) == "table" then
			local shown = 0
			for k, v in pairs(res) do
				shown = shown + 1
				if shown <= 6 then
					add("  [" .. tostring(k) .. "] = " .. dumpSimpleValue(v, 0))
				end
			end
			local recs, seen = {}, {}
			collectRecordsFromRemoteResponse(res, recs, seen, 0)
			add("ParsedRecords(p1)=" .. tostring(#recs))
			for i = 1, math.min(#recs, 5) do
				local r = recs[i]
				add(string.format("  Rec#%d: Job=%s | Up=%s (%ds) | Pl=%d/%d | Win=%s",
					i, string.sub(r.JobId, 1, 14), formatHMS(r.UptimeSec), r.UptimeSec, r.Playing, r.MaxPlayers, tostring(getMatchedWindowLabel(r.UptimeSec) or "NO")))
			end
		elseif ok and type(res) == "string" then
			add("RawStr=" .. string.sub(res, 1, 300))
		end
	else
		add("GetServerLists: NOT FOUND")
	end

	local char, root = getCharRoot()
	local cf, lbl = findHydraLiveChest(char, root and root.Position or nil)
	add("HydraLiveChest: " .. tostring(lbl or "NONE") .. (cf and string.format(" (%.0f,%.0f,%.0f)", cf.Position.X, cf.Position.Y, cf.Position.Z) or ""))

	local report = table.concat(out, "\n")
	if type(setclipboard) == "function" then
		pcall(setclipboard, report)
	end
	print(report)
	STATE.Status = _vn("~C4~90~C3~A3 copy log GetServerLists v~C3~A0o b~E1~BB~99 nh~E1~BB~9B t~E1~BA~A1m!")
end

-- ============================================================================
-- MAIN LOOP CONTROLLER
-- ============================================================================
local function startCycle()
	STATE.Enabled = true
	STATE.Phase = "LOOT_CHECK"
	STATE.LootCheckSince = os.clock()
	STATE.PostHydraSince = 0
	STATE.BossSoonSince = 0
	STATE.SawHydraLiveThisServer = false
	STATE.RewardConfirmedThisServer = false
	STATE.ServerDoneLooting = false
	STATE.PreLootSnapshot = nil
	STATE.LastChestScanAt = -10
	STATE.LastHydraScanAt = -10
	STATE.LastRemoteFetchAt = -10
	STATE.FetchingRemote = false
	STATE.CachedCandidates = {}
	STATE.ActiveChestPart = nil
	STATE.ActiveChestCf = nil
	STATE.ActiveChestArrivedAt = 0
	STATE.ActiveChestHoldUntil = 0
	scanHydraLiveStatus()
	if STATE.HydraLive and STATE.HoldOnHydraLive then
		STATE.SawHydraLiveThisServer = true
		STATE.Phase = "WAIT_HYDRA_LIVE"
		STATE.Status = _vn("Hydra ~C4~91ang LIVE! Gi~E1~BB~AF SV ch~E1~BB~9D h~E1~BA~A1 Boss & nh~E1~BA~B7t r~C6~B0~C6~A1ng...")
	elseif STATE.BossSpawningSoon and STATE.HoldOnHydraLive then
		STATE.BossSoonSince = os.clock()
		STATE.Phase = "WAIT_HYDRA_SOON"
		STATE.Status = _vn("Boss c~C3~B2n <=5p s~E1~BA~AFp ra! D~E1~BB~ABng Hop ch~E1~BB~9D Boss & nh~E1~BA~B7t r~C6~B0~C6~A1ng...")
	else
		STATE.Status = _vn("V~E1~BB~ABa v~C3~A0o SV -> Soi nhanh r~C6~B0~C6~A1ng Hydra (3.5s)...")
	end
	savePersistentState()
	queueReloadOnTeleport(true)
end

local function stopCycle()
	STATE.Enabled = false
	STATE.Phase = "IDLE"
	STATE.ActiveChestPart = nil
	STATE.ActiveChestCf = nil
	local _, r = getCharRoot()
	if r then setHoverStabilizer(r, false) end
	restoreBossHitboxes()
	STATE.Status = _vn("~C4~90~C3~A3 d~E1~BB~ABng | B~E1~BA~A5m n~C3~BAt b~C3~AAn d~C6~B0~E1~BB~9Bi ~C4~91~E1~BB~83 ch~E1~BA~A1y")
	savePersistentState()
end

local function stepMain(dt)
	if STATE.Stopped then
		return
	end

	-- Rotate Red-Blue LED border
	if #STATE.LedGradients > 0 then
		STATE.LedTimer = STATE.LedTimer + dt
		if STATE.LedTimer >= CONFIG.LedStep then
			STATE.LedAngle = (STATE.LedAngle + STATE.LedTimer * CONFIG.LedSpeed) % 360
			STATE.LedTimer = 0
			for _, item in ipairs(STATE.LedGradients) do
				if item.Target and item.Target.Parent and item.Target.Visible and item.Gradient and item.Gradient.Parent then
					item.Gradient.Rotation = STATE.LedAngle
				end
			end
		end
	end

	-- Periodically check whether Hydra is LIVE in this server (even while menu is OFF!)
	local now = os.clock()
	if (now - STATE.LastHydraScanAt) >= 0.55 then
		STATE.LastHydraScanAt = now
		scanHydraLiveStatus()
	end

	-- Refresh status HUD every ~0.20s
	if STATE.Ui.StatusLabel and STATE.Ui.StatusLabel.Parent and (now - (STATE.Ui.LastStatusAt or 0)) >= 0.20 then
		STATE.Ui.LastStatusAt = now
		local seaBase = (game.PlaceId == CONFIG.Sea2PlaceId) and "SEA 2" or ("P:" .. tostring(game.PlaceId))
		local qTag = STATE.HasQueueFn and (STATE.QueuedTeleport and "QOT:OK" or "QOT:RDY") or "NO-QOT"
		local seaTag = seaBase .. "|" .. qTag
		STATE.Ui.StatusLabel.Text = string.format(
			_vn("%s~0ATr~E1~BA~A1ng th~C3~A1i: %s~0AQu~C3~A9t SV: %d | ~C4~90~C3~BAng gi~E1~BB~9D: %d | R~C6~B0~C6~A1ng: %d | Hop: %d (%s)"),
			STATE.HydraStatusText,
			STATE.Status,
			STATE.LastScanTotal,
			STATE.LastScanMatched,
			STATE.TotalLooted,
			STATE.TotalHops,
			seaTag
		)
		if STATE.HydraLive or STATE.BossSpawningSoon then
			STATE.Ui.StatusLabel.TextColor3 = Color3.fromRGB(255, 230, 95)
		else
			STATE.Ui.StatusLabel.TextColor3 = Color3.fromRGB(175, 240, 200)
		end
	end

	if not STATE.Enabled and not STATE.AutoLootChest and not STATE.AutoFightBoss then
		return
	end

	local char, root = getCharRoot()
	if not char or not root then
		STATE.Status = _vn("~C4~90ang ch~E1~BB~9D nh~C3~A2n v~E1~BA~ADt h~E1~BB~93i sinh...")
		return
	end

	local function beginLootChest(cCf, cLbl, cPart, cYOff)
		setHoverStabilizer(root, false)
		restoreBossHitboxes()
		STATE.ActiveChestCf = cCf
		STATE.ActiveChestLabel = cLbl or "Hydra Chest"
		STATE.ActiveChestPart = cPart
		STATE.ActiveChestYOff = cYOff or 3.0
		STATE.ActiveChestStartedAt = now
		STATE.ActiveChestArrivedAt = 0
		STATE.ActiveChestHoldUntil = 0
		STATE.LastChestTouchAt = 0
		STATE.PreLootSnapshot = captureRewardSnapshot()
		STATE.Phase = "LOOTING"
		instantToCFrame(root, cCf)
		STATE.Status = _vn("Th~E1~BA~A5y r~C6~B0~C6~A1ng Hydra -> ") .. STATE.ActiveChestLabel
	end

	-- PHASE 1: LOOTING AN ACTIVE HYDRA CHEST UNTIL REWARD IS RECEIVED (Depth King Exact TP + Confirm Reward)
	if STATE.Phase == "LOOTING" then
		local part = STATE.ActiveChestPart
		local chestGone = (not part or not part.Parent)
		local rewardChanged = hasRewardSnapshotChanged(STATE.PreLootSnapshot)
		local elapsedTotal = now - STATE.ActiveChestStartedAt

		if chestGone or elapsedTotal >= CONFIG.ChestMaxWaitSec then
			markChestLooted(part)
			STATE.LootedThisServer = STATE.LootedThisServer + 1
			STATE.TotalLooted = STATE.TotalLooted + 1
			STATE.RewardConfirmedThisServer = true
			STATE.ServerDoneLooting = true
			STATE.SawHydraLiveThisServer = false
			savePersistentState()
			STATE.ActiveChestPart = nil
			STATE.ActiveChestCf = nil
			STATE.ActiveChestArrivedAt = 0
			STATE.ActiveChestHoldUntil = 0
			if root.Position.Y < 35 then
				instantToCFrame(root, CFrame.new(root.Position.X, 45, root.Position.Z))
			end
			if STATE.Enabled then
				STATE.Phase = "HOP_SCAN"
				STATE.LastRemoteFetchAt = -10
				STATE.LastBrowserScanAt = -10
				STATE.Status = _vn("~C4~90~C3~A3 nh~E1~BA~ADn qu~C3~A0 r~C6~B0~C6~A1ng Hydra! Chuy~E1~BB~83n th~E1~BA~B3ng sang Hop SV ti~E1~BA~BFp...")
			else
				STATE.Phase = "IDLE"
				STATE.Status = _vn("~C4~90~C3~A3 Auto nh~E1~BA~B7t xong r~C6~B0~C6~A1ng Hydra! (~C4~90ang canh r~C6~B0~C6~A1ng m~E1~BB~9Bi...)")
			end
			return
		end

		local yOff = tonumber(STATE.ActiveChestYOff) or 3.0
		local targetCf = CFrame.new(part.Position + Vector3.new(0, yOff, 0))
		local dist = (targetCf.Position - root.Position).Magnitude

		if dist > 4.0 then
			instantToCFrame(root, targetCf)
			STATE.Status = _vn("Tele t~E1~BB~9Bi r~C6~B0~C6~A1ng Hydra: ") .. tostring(STATE.ActiveChestLabel)
			return
		end

		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = targetCf

		if STATE.ActiveChestArrivedAt == 0 then
			STATE.ActiveChestArrivedAt = now
		end
		if (now - STATE.LastChestTouchAt) >= 0.15 then
			STATE.LastChestTouchAt = now
			touchChestPart(root, part)
		end

		local heldSec = now - STATE.ActiveChestArrivedAt
		local boardStillActive = isBoardTemplateStillPointingAt(part)
		local rewardReady = (heldSec >= CONFIG.ChestMinHoldSec) and (rewardChanged or (not boardStillActive and heldSec >= 1.8) or heldSec >= CONFIG.ChestConfirmWaitSec)

		if rewardReady then
			markChestLooted(part)
			STATE.LootedThisServer = STATE.LootedThisServer + 1
			STATE.TotalLooted = STATE.TotalLooted + 1
			STATE.RewardConfirmedThisServer = true
			STATE.ServerDoneLooting = true
			STATE.SawHydraLiveThisServer = false
			savePersistentState()
			STATE.ActiveChestPart = nil
			STATE.ActiveChestCf = nil
			STATE.ActiveChestArrivedAt = 0
			STATE.ActiveChestHoldUntil = 0
			if root.Position.Y < 35 then
				instantToCFrame(root, CFrame.new(root.Position.X, 45, root.Position.Z))
			end
			if STATE.Enabled then
				STATE.Phase = "HOP_SCAN"
				STATE.LastRemoteFetchAt = -10
				STATE.LastBrowserScanAt = -10
				STATE.Status = _vn("~C4~90~C3~A3 nh~E1~BA~ADn qu~C3~A0 r~C6~B0~C6~A1ng Hydra! B~E1~BB~8F r~C6~B0~C6~A1ng c~C5~A9 -> Hop SV ti~E1~BA~BFp...")
			else
				STATE.Phase = "IDLE"
				STATE.Status = _vn("~C4~90~C3~A3 Auto nh~E1~BA~B7t & nh~E1~BA~ADn qu~C3~A0 r~C6~B0~C6~A1ng Hydra! (Auto Hop: OFF)")
			end
			return
		end

		STATE.Status = string.format(_vn("~C4~90ang m~E1~BB~9F & ch~E1~BB~9D nh~E1~BA~ADn qu~C3~A0: %s (%.1fs)"), tostring(STATE.ActiveChestLabel), heldSec)
		return
	end

	-- STANDALONE MODE (When Auto Hop is OFF): Auto Loot Chest + Auto Fight Live Boss!
	if not STATE.Enabled then
		if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.35 then
			STATE.LastChestScanAt = now
			local cCf, cLbl, cPart, cYOff = findHydraLiveChest(char, root.Position)
			if cCf and cPart then
				beginLootChest(cCf, cLbl, cPart, cYOff)
				return
			end
		end
		if STATE.AutoFightBoss and STATE.HydraLive then
			if stepBossFight(char, root, dt) then
				return
			end
		else
			setHoverStabilizer(root, false)
		end
		return
	end

	-- PHASE 1A: STAY IN SERVER WHEN BOSS SPAWNS IN <= 5 MINUTES (UNTIL BOSS SPAWNS, DIES & CHEST REWARD RECEIVED!)
	if STATE.Phase == "WAIT_HYDRA_SOON" then
		if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.30 then
			STATE.LastChestScanAt = now
			local cCf, cLbl, cPart, cYOff = findHydraLiveChest(char, root.Position)
			if cCf and cPart then
				beginLootChest(cCf, cLbl, cPart, cYOff)
				return
			end
		end

		if not STATE.HoldOnHydraLive or STATE.ServerDoneLooting then
			STATE.Phase = "HOP_SCAN"
			STATE.LastRemoteFetchAt = -10
			return
		end

		-- Boss just spawned LIVE -> move to WAIT_HYDRA_LIVE!
		if STATE.HydraLive then
			STATE.SawHydraLiveThisServer = true
			STATE.Phase = "WAIT_HYDRA_LIVE"
			STATE.Status = _vn("Hydra ~C4~91ang LIVE! Kh~C3~B4ng chuy~E1~BB~83n SV - ch~E1~BB~9D h~E1~BA~A1 Boss & r~C6~B0~C6~A1ng...")
			return
		end

		if STATE.BossSoonSince == 0 then
			STATE.BossSoonSince = now
		end
		local waitedSoon = now - STATE.BossSoonSince
		if waitedSoon < CONFIG.BossSoonMaxWaitSec then
			local rem = STATE.BossSoonSec
			if type(rem) == "number" and rem > 0 then
				STATE.Status = string.format(_vn("Boss s~E1~BA~AFp ra (%02d:%02d) - D~E1~BB~ABng Hop ch~E1~BB~9D Boss & r~C6~B0~C6~A1ng..."), math.floor(rem / 60), rem % 60)
			else
				STATE.Status = string.format(_vn("~C4~90ang ch~E1~BB~9D Boss xu~E1~BA~A5t hi~E1~BB~87n (%.0fs) - D~E1~BB~ABng Hop..."), math.max(0, CONFIG.BossSoonMaxWaitSec - waitedSoon))
			end
			return
		end

		-- Safety release if countdown finished and Hydra did not spawn after 6m30s
		STATE.BossSoonSince = 0
		STATE.Phase = "HOP_SCAN"
		STATE.LastRemoteFetchAt = -10
		STATE.LastBrowserScanAt = -10
		STATE.Status = _vn("Qu~C3~A1 gi~E1~BB~9D ch~E1~BB~9D Boss kh~C3~B4ng ra -> Chuy~E1~BB~83n sang Hop SV ti~E1~BA~BFp...")
		return
	end

	-- PHASE 1B: STAY IN SERVER WHILE HYDRA IS LIVE (NEVER HOP UNTIL BOSS DIES & CHEST REWARD IS LOOTED!)
	if STATE.Phase == "WAIT_HYDRA_LIVE" then
		-- Check if a Hydra chest already spawned (tele & loot immediately!)
		if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.30 then
			STATE.LastChestScanAt = now
			local cCf, cLbl, cPart, cYOff = findHydraLiveChest(char, root.Position)
			if cCf and cPart then
				beginLootChest(cCf, cLbl, cPart, cYOff)
				return
			end
		end

		if not STATE.HoldOnHydraLive then
			STATE.Phase = "HOP_SCAN"
			STATE.LastRemoteFetchAt = -10
			return
		end

		if STATE.HydraLive then
			STATE.SawHydraLiveThisServer = true
			if STATE.AutoFightBoss then
				if stepBossFight(char, root, dt) then
					return
				end
			else
				setHoverStabilizer(root, false)
			end
			STATE.Status = _vn("Hydra ~C4~91ang LIVE! Kh~C3~B4ng chuy~E1~BB~83n SV - ch~E1~BB~9D h~E1~BA~A1 Boss & r~C6~B0~C6~A1ng...")
			return
		end

		-- Boss just died! Release hover & move to POST_HYDRA_WAIT to catch the reward chest immediately
		setHoverStabilizer(root, false)
		restoreBossHitboxes()
		STATE.Phase = "POST_HYDRA_WAIT"
		STATE.PostHydraSince = now
		STATE.LastChestScanAt = -10
		STATE.Status = _vn("Hydra v~E1~BB~ABa b~E1~BB~8B h~E1~BA~A1! ~C4~90ang ch~E1~BB~9D r~C6~B0~C6~A1ng xu~E1~BA~A5t hi~E1~BB~87n ~C4~91~E1~BB~83 tele nh~E1~BA~B7t...")
		return
	end

	-- PHASE 1C: WAIT FOR REWARD CHEST RIGHT AFTER HYDRA DIES
	if STATE.Phase == "POST_HYDRA_WAIT" then
		-- If another Hydra is LIVE, go back to WAIT_HYDRA_LIVE
		if STATE.HydraLive and STATE.HoldOnHydraLive then
			STATE.Phase = "WAIT_HYDRA_LIVE"
			return
		end

		if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.25 then
			STATE.LastChestScanAt = now
			local cCf, cLbl, cPart, cYOff = findHydraLiveChest(char, root.Position)
			if cCf and cPart then
				beginLootChest(cCf, cLbl, cPart, cYOff)
				return
			end
		end

		local waited = now - STATE.PostHydraSince
		if waited < CONFIG.PostHydraChestWaitSec then
			STATE.Status = string.format(_vn("Ch~E1~BB~9D r~C6~B0~C6~A1ng Hydra hi~E1~BB~87n ~C4~91~E1~BB~83 nh~E1~BA~B7t (%.1fs)..."), math.max(0, CONFIG.PostHydraChestWaitSec - waited))
			return
		end

		-- Safety release if user didn't participate / no chest spawned after 35s
		STATE.SawHydraLiveThisServer = false
		STATE.Phase = "HOP_SCAN"
		STATE.LastRemoteFetchAt = -10
		STATE.LastBrowserScanAt = -10
		STATE.Status = _vn("H~E1~BA~BFt th~E1~BB~9Di gian ch~E1~BB~9D r~C6~B0~C6~A1ng -> Chuy~E1~BB~83n sang Hop SV ti~E1~BA~BFp...")
		return
	end

	-- PHASE 2: SHORT ENTRY CHECK ON NEW SERVER (3.5s) -> LOOT CHEST OR LOCK LIVE HYDRA BEFORE HOPPING
	if STATE.Phase == "LOOT_CHECK" then
		if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.25 then
			STATE.LastChestScanAt = now
			local cCf, cLbl, cPart, cYOff = findHydraLiveChest(char, root.Position)
			if cCf and cPart then
				beginLootChest(cCf, cLbl, cPart, cYOff)
				return
			end
		end

		-- If Hydra is LIVE or spawning in <= 5m and HoldOnHydraLive is ON -> DO NOT HOP!
		if STATE.HydraLive and STATE.HoldOnHydraLive then
			STATE.SawHydraLiveThisServer = true
			STATE.Phase = "WAIT_HYDRA_LIVE"
			STATE.Status = _vn("Hydra ~C4~91ang LIVE! Kh~C3~B4ng chuy~E1~BB~83n SV - ch~E1~BB~9D h~E1~BA~A1 Boss & r~C6~B0~C6~A1ng...")
			return
		end
		if STATE.BossSpawningSoon and STATE.HoldOnHydraLive then
			STATE.BossSoonSince = now
			STATE.Phase = "WAIT_HYDRA_SOON"
			STATE.Status = _vn("Boss c~C3~B2n <=5p s~E1~BA~AFp ra! D~E1~BB~ABng Hop ch~E1~BB~9D Boss & nh~E1~BA~B7t r~C6~B0~C6~A1ng...")
			return
		end

		local elapsed = now - STATE.LootCheckSince
		if elapsed < CONFIG.EntryChestCheckSec then
			STATE.Status = string.format(_vn("Ki~E1~BB~83m tra r~C6~B0~C6~A1ng Hydra sau khi v~C3~A0o SV (%.1fs)..."), math.max(0, CONFIG.EntryChestCheckSec - elapsed))
			return
		end

		-- No LIVE Hydra & no chest -> start Turbo Hop across the 5 Hydra windows!
		STATE.Phase = "HOP_SCAN"
		STATE.LastRemoteFetchAt = -10
		STATE.LastBrowserScanAt = -10
		STATE.LastRefreshAt = -10
		STATE.Status = _vn("Kh~C3~B4ng c~C3~B3 r~C6~B0~C6~A1ng/Boss -> Hop 5 m~E1~BB~91c Hydra (+5p)...")
		return
	end

	-- PHASE 3: DIRECT GetServerLists:InvokeServer(page) TURBO JOIN ALL 5 HYDRA WINDOWS
	if STATE.Phase == "HOP_SCAN" then
		-- Only check for LIVE Hydra or new chests if we have NOT already looted this server!
		if not STATE.ServerDoneLooting then
			if STATE.HydraLive and STATE.HoldOnHydraLive then
				STATE.SawHydraLiveThisServer = true
				STATE.Phase = "WAIT_HYDRA_LIVE"
				STATE.Status = _vn("Ph~C3~A1t hi~E1~BB~87n Hydra LIVE! D~E1~BB~ABng Hop ch~E1~BB~9D h~E1~BA~A1 Boss & nh~E1~BA~B7t r~C6~B0~C6~A1ng...")
				return
			end
			if STATE.BossSpawningSoon and STATE.HoldOnHydraLive then
				STATE.BossSoonSince = now
				STATE.Phase = "WAIT_HYDRA_SOON"
				STATE.Status = _vn("Ph~C3~A1t hi~E1~BB~87n Boss <=5p s~E1~BA~AFp ra! D~E1~BB~ABng Hop ch~E1~BB~9D Boss & r~C6~B0~C6~A1ng...")
				return
			end

			if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.75 then
				STATE.LastChestScanAt = now
				local cCf, cLbl, cPart, cYOff = findHydraLiveChest(char, root.Position)
				if cCf and cPart then
					beginLootChest(cCf, cLbl, cPart, cYOff)
					return
				end
			end
		end

		local hasRemote = (getServerListsRemote() ~= nil)
		if hasRemote then
			-- Auto-refresh via direct GetServerLists:InvokeServer(1..N) in background every 2.5s (no UI needed!)
			if not STATE.FetchingRemote and (now - STATE.LastRemoteFetchAt) >= CONFIG.RemoteRefreshSec then
				refreshServerListsAsync()
			end
		else
			-- Fallback to UI ServerBrowserFrame only if GetServerLists remote is absent
			local frame = ensureServerBrowserOpen()
			if frame and (now - STATE.LastRefreshAt) >= CONFIG.BrowserRefreshSec then
				STATE.LastRefreshAt = now
				clickBrowserRefresh(frame)
			end
			if #STATE.CachedCandidates == 0 or (now - STATE.LastBrowserScanAt) >= CONFIG.BrowserScanInterval then
				STATE.LastBrowserScanAt = now
				STATE.CachedCandidates = scanServerBrowserCandidates()
			end
		end

		local cands = STATE.CachedCandidates
		if #cands > 0 then
			if (now - STATE.LastJoinPulseAt) >= CONFIG.JoinPulseSec then
				STATE.LastJoinPulseAt = now
				if STATE.JoinCursor < 1 or STATE.JoinCursor > #cands then
					STATE.JoinCursor = 1
				end
				local idx = STATE.JoinCursor
				STATE.JoinCursor = (idx % #cands) + 1
				fireJoinNonStop(cands[idx], idx, #cands)
			end
			return
		end

		if hasRemote then
			if STATE.FetchingRemote then
				STATE.Status = string.format(_vn("~C4~90ang g~E1~BB~8Di GetServerLists trang %d..."), math.max(1, STATE.LastRemotePages))
			else
				local waitR = math.max(0, CONFIG.RemoteRefreshSec - (now - STATE.LastRemoteFetchAt))
				STATE.Status = string.format(_vn("~C4~90ang Auto-Refresh GetServerLists (%.1fs) | %d trang"), waitR, STATE.LastRemotePages)
			end
		else
			STATE.Status = _vn("M~E1~BB~9F b~E1~BA~A3ng Server Browser trong game ~C4~91~E1~BB~83 qu~C3~A9t!")
		end
	end
end

-- ============================================================================
-- COMPACT MOBILE UI (ZxT Red-Blue LED Border + MiniIcon + Focused Controls)
-- ============================================================================
local function loadMiniIconAsset()
	local getAsset = (type(getcustomasset) == "function" and getcustomasset)
		or (type(getsynasset) == "function" and getsynasset)
	if not getAsset then
		return ""
	end
	if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG.MiniIconFile) then
		local okR, bytes = pcall(readfile, CONFIG.MiniIconFile)
		if okR and type(bytes) == "string" and #bytes > 200 then
			local okA, uri = pcall(getAsset, CONFIG.MiniIconFile)
			if okA and type(uri) == "string" and uri ~= "" then
				return uri
			end
		end
	end
	if type(writefile) == "function" then
		for _, url in ipairs({ CONFIG.MiniIconUrl, CONFIG.MiniIconFallbackUrl }) do
			local okH, data = pcall(function() return game:HttpGet(url) end)
			if okH and type(data) == "string" and #data > 200 then
				pcall(writefile, CONFIG.MiniIconFile, data)
				local okA, uri = pcall(getAsset, CONFIG.MiniIconFile)
				if okA and type(uri) == "string" and uri ~= "" then
					return uri
				end
			end
		end
	end
	return ""
end

local function attachRedBlueLed(target, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 2.2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Parent = target

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 45, 70)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(30, 145, 255)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 45, 70)),
	})
	grad.Parent = stroke
	table.insert(STATE.LedGradients, { Target = target, Gradient = grad })
end

local function makeDraggable(handle, target)
	local dragging = false
	local dragStart, startPos
	local c1 = handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
		end
	end)
	local c2 = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	local c3 = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	table.insert(STATE.Connections, c1)
	table.insert(STATE.Connections, c2)
	table.insert(STATE.Connections, c3)
end

local function cleanupOldGui()
	local parents = { CoreGui }
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and typeof(h) == "Instance" then
			table.insert(parents, h)
		end
	end
	local pGui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	if pGui then
		table.insert(parents, pGui)
	end
	for _, p in ipairs(parents) do
		pcall(function()
			for _, ch in ipairs(p:GetChildren()) do
				if ch.Name == GUI_NAME then
					ch:Destroy()
				end
			end
		end)
	end
end

local function buildUI()
	cleanupOldGui()

	local gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local mounted = false
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and typeof(h) == "Instance" then
			gui.Parent = h
			mounted = true
		end
	end
	if not mounted then
		local ok = pcall(function() gui.Parent = CoreGui end)
		mounted = ok
	end
	if not mounted then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end

	-- Mini toggle button
	local miniBtn = Instance.new("ImageButton")
	miniBtn.Name = "MiniToggle"
	miniBtn.Size = UDim2.fromOffset(48, 48)
	miniBtn.Position = UDim2.new(0, 14, 0.32, 0)
	miniBtn.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
	miniBtn.Image = loadMiniIconAsset()
	miniBtn.Visible = false
	miniBtn.Parent = gui
	Instance.new("UICorner", miniBtn).CornerRadius = UDim.new(0, 10)
	attachRedBlueLed(miniBtn, 2.2)

	if miniBtn.Image == "" then
		local mt = Instance.new("TextLabel", miniBtn)
		mt.Size = UDim2.fromScale(1, 1)
		mt.BackgroundTransparency = 1
		mt.Text = "ZxT"
		mt.Font = Enum.Font.GothamBold
		mt.TextSize = 14
		mt.TextColor3 = Color3.fromRGB(255, 255, 255)
	end

	-- Main compact panel
	local panel = Instance.new("Frame")
	panel.Name = "MainPanel"
	panel.Size = UDim2.fromOffset(304, 288)
	panel.Position = UDim2.new(0, 14, 0.20, 0)
	panel.BackgroundColor3 = Color3.fromRGB(15, 17, 24)
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
	attachRedBlueLed(panel, 2.2)

	local titleBar = Instance.new("Frame", panel)
	titleBar.Size = UDim2.new(1, 0, 0, 32)
	titleBar.BackgroundColor3 = Color3.fromRGB(22, 25, 36)
	Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 10)

	local titleLbl = Instance.new("TextLabel", titleBar)
	titleLbl.Size = UDim2.new(1, -68, 1, 0)
	titleLbl.Position = UDim2.fromOffset(10, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = "ZxT HOP v2.6 (LUU ON/OFF)"
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 11
	titleLbl.TextColor3 = Color3.fromRGB(255, 225, 115)
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left

	local hideBtn = Instance.new("TextButton", titleBar)
	hideBtn.Size = UDim2.fromOffset(24, 22)
	hideBtn.Position = UDim2.new(1, -56, 0.5, -11)
	hideBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 72)
	hideBtn.Text = "-"
	hideBtn.Font = Enum.Font.GothamBold
	hideBtn.TextSize = 14
	hideBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", hideBtn).CornerRadius = UDim.new(0, 6)

	local closeBtn = Instance.new("TextButton", titleBar)
	closeBtn.Size = UDim2.fromOffset(24, 22)
	closeBtn.Position = UDim2.new(1, -28, 0.5, -11)
	closeBtn.BackgroundColor3 = Color3.fromRGB(175, 48, 58)
	closeBtn.Text = "X"
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

	local statusBox = Instance.new("Frame", panel)
	statusBox.Size = UDim2.new(1, -16, 0, 76)
	statusBox.Position = UDim2.fromOffset(8, 38)
	statusBox.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
	Instance.new("UICorner", statusBox).CornerRadius = UDim.new(0, 7)

	local statusLbl = Instance.new("TextLabel", statusBox)
	statusLbl.Size = UDim2.new(1, -12, 1, -8)
	statusLbl.Position = UDim2.fromOffset(6, 4)
	statusLbl.BackgroundTransparency = 1
	statusLbl.Font = Enum.Font.Code
	statusLbl.TextSize = 11
	statusLbl.TextWrapped = true
	statusLbl.TextXAlignment = Enum.TextXAlignment.Left
	statusLbl.TextYAlignment = Enum.TextYAlignment.Top
	statusLbl.TextColor3 = Color3.fromRGB(175, 240, 200)
	statusLbl.Text = STATE.Status

	local hopHydraBtn = Instance.new("TextButton", panel)
	hopHydraBtn.Size = UDim2.new(0.5, -11, 0, 34)
	hopHydraBtn.Position = UDim2.fromOffset(8, 120)
	hopHydraBtn.Font = Enum.Font.GothamBold
	hopHydraBtn.TextSize = 11
	hopHydraBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", hopHydraBtn).CornerRadius = UDim.new(0, 7)

	local hopSeaKingBtn = Instance.new("TextButton", panel)
	hopSeaKingBtn.Size = UDim2.new(0.5, -11, 0, 34)
	hopSeaKingBtn.Position = UDim2.new(0.5, 3, 0, 120)
	hopSeaKingBtn.Font = Enum.Font.GothamBold
	hopSeaKingBtn.TextSize = 11
	hopSeaKingBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", hopSeaKingBtn).CornerRadius = UDim.new(0, 7)

	local fightBossBtn = Instance.new("TextButton", panel)
	fightBossBtn.Size = UDim2.new(1, -16, 0, 28)
	fightBossBtn.Position = UDim2.fromOffset(8, 158)
	fightBossBtn.Font = Enum.Font.GothamBold
	fightBossBtn.TextSize = 11
	fightBossBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", fightBossBtn).CornerRadius = UDim.new(0, 7)

	local holdLiveBtn = Instance.new("TextButton", panel)
	holdLiveBtn.Size = UDim2.new(1, -16, 0, 26)
	holdLiveBtn.Position = UDim2.fromOffset(8, 190)
	holdLiveBtn.Font = Enum.Font.GothamBold
	holdLiveBtn.TextSize = 11
	holdLiveBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", holdLiveBtn).CornerRadius = UDim.new(0, 7)

	local lootNowBtn = Instance.new("TextButton", panel)
	lootNowBtn.Size = UDim2.new(0.5, -11, 0, 28)
	lootNowBtn.Position = UDim2.fromOffset(8, 222)
	lootNowBtn.Font = Enum.Font.GothamBold
	lootNowBtn.TextSize = 10
	lootNowBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", lootNowBtn).CornerRadius = UDim.new(0, 7)

	local function refreshToggleVisual()
		if STATE.Enabled and STATE.HopMode == "HYDRA" then
			hopHydraBtn.BackgroundColor3 = Color3.fromRGB(32, 145, 92)
			hopHydraBtn.Text = "HOP HYDRA: ON"
		else
			hopHydraBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			hopHydraBtn.Text = "HOP HYDRA: OFF"
		end
		if STATE.Enabled and STATE.HopMode == "SEAKING" then
			hopSeaKingBtn.BackgroundColor3 = Color3.fromRGB(28, 122, 185)
			hopSeaKingBtn.Text = "HOP SEA KING: ON"
		else
			hopSeaKingBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			hopSeaKingBtn.Text = "HOP SEA KING: OFF"
		end
		if STATE.AutoFightBoss then
			fightBossBtn.BackgroundColor3 = Color3.fromRGB(195, 58, 52)
			fightBossBtn.Text = _vn("AUTO ~C4~90~C3~81NH BOSS (HYDRA / SEA KING): ON")
		else
			fightBossBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			fightBossBtn.Text = _vn("AUTO ~C4~90~C3~81NH BOSS (HYDRA / SEA KING): OFF")
		end
		if STATE.HoldOnHydraLive then
			holdLiveBtn.BackgroundColor3 = Color3.fromRGB(180, 118, 28)
			holdLiveBtn.Text = _vn("Boss LIVE / Timer <=5p: GI~E1~BB~AE SV (ON)")
		else
			holdLiveBtn.BackgroundColor3 = Color3.fromRGB(42, 48, 64)
			holdLiveBtn.Text = _vn("Boss LIVE / Timer <=5p: V~E1~BA~AAN HOP (OFF)")
		end
		if STATE.AutoLootChest then
			lootNowBtn.BackgroundColor3 = Color3.fromRGB(30, 135, 165)
			lootNowBtn.Text = _vn("AUTO NH~E1~BA~B6T R~C6~AF~C6~A0NG: ON")
		else
			lootNowBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			lootNowBtn.Text = _vn("AUTO NH~E1~BA~B6T R~C6~AF~C6~A0NG: OFF")
		end
	end
	refreshToggleVisual()

	local probeBtn = Instance.new("TextButton", panel)
	probeBtn.Size = UDim2.new(0.5, -11, 0, 28)
	probeBtn.Position = UDim2.new(0.5, 3, 0, 222)
	probeBtn.BackgroundColor3 = Color3.fromRGB(70, 62, 118)
	probeBtn.Font = Enum.Font.GothamBold
	probeBtn.TextSize = 11
	probeBtn.TextColor3 = Color3.new(1, 1, 1)
	probeBtn.Text = "COPY LOG REMOTE"
	Instance.new("UICorner", probeBtn).CornerRadius = UDim.new(0, 7)

	local resetVisBtn = Instance.new("TextButton", panel)
	resetVisBtn.Size = UDim2.new(1, -16, 0, 24)
	resetVisBtn.Position = UDim2.fromOffset(8, 256)
	resetVisBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	resetVisBtn.Font = Enum.Font.Gotham
	resetVisBtn.TextSize = 10
	resetVisBtn.TextColor3 = Color3.fromRGB(210, 220, 235)
	resetVisBtn.Text = _vn("X~C3~B3a l~E1~BB~8Bch s~E1~BB~AD SV ~C4~91~C3~A3 v~C3~A0o nh~E1~BA~B7t")
	Instance.new("UICorner", resetVisBtn).CornerRadius = UDim.new(0, 6)

	hopHydraBtn.Activated:Connect(function()
		if STATE.Enabled and STATE.HopMode == "HYDRA" then
			stopCycle()
		else
			STATE.HopMode = "HYDRA"
			STATE.JoinCursor = 1
			startCycle()
		end
		refreshToggleVisual()
	end)

	hopSeaKingBtn.Activated:Connect(function()
		if STATE.Enabled and STATE.HopMode == "SEAKING" then
			stopCycle()
		else
			STATE.HopMode = "SEAKING"
			STATE.JoinCursor = 1
			startCycle()
		end
		refreshToggleVisual()
	end)

	fightBossBtn.Activated:Connect(function()
		STATE.AutoFightBoss = not STATE.AutoFightBoss
		if not STATE.AutoFightBoss then
			local _, r = getCharRoot()
			if r then setHoverStabilizer(r, false) end
			restoreBossHitboxes()
			STATE.Status = _vn("Auto ~C4~90~C3~A1nh Boss: OFF")
		else
			STATE.LastHydraScanAt = -10
			STATE.Status = _vn("Auto ~C4~90~C3~A1nh Boss: ON (Th~E1~BA~A5y Boss LIVE l~C3~A0 bay qua ~C4~91~C3~A1nh!)")
		end
		savePersistentState()
		refreshToggleVisual()
	end)

	holdLiveBtn.Activated:Connect(function()
		STATE.HoldOnHydraLive = not STATE.HoldOnHydraLive
		savePersistentState()
		refreshToggleVisual()
	end)

	lootNowBtn.Activated:Connect(function()
		STATE.AutoLootChest = not STATE.AutoLootChest
		if STATE.AutoLootChest then
			-- Re-arm loot scanner immediately for current server
			STATE.ServerDoneLooting = false
			table.clear(STATE.LootedParts)
			table.clear(STATE.LootedModels)
			table.clear(STATE.LootedPositions)
			STATE.LastChestScanAt = -10
			STATE.Status = _vn("Auto Nh~E1~BA~B7t R~C6~B0~C6~A1ng: ON (~C4~90ang t~E1~BB~B1 ~C4~91~E1~BB~99ng qu~C3~A9t r~C6~B0~C6~A1ng Hydra...)")
		else
			if STATE.Phase == "LOOTING" then
				STATE.ActiveChestPart = nil
				STATE.ActiveChestCf = nil
				STATE.Phase = STATE.Enabled and "HOP_SCAN" or "IDLE"
			end
			STATE.Status = _vn("Auto Nh~E1~BA~B7t R~C6~B0~C6~A1ng: OFF")
		end
		savePersistentState()
		refreshToggleVisual()
	end)

	probeBtn.Activated:Connect(function()
		copyBrowserProbeLog()
	end)

	resetVisBtn.Activated:Connect(function()
		table.clear(STATE.VisitedJobs)
		STATE.JoinCursor = 1
		savePersistentState()
		STATE.Status = _vn("~C4~90~C3~A3 x~C3~B3a l~E1~BB~8Bch s~E1~BB~AD SV ~C4~91~C3~A3 v~C3~A0o!")
	end)

	hideBtn.Activated:Connect(function()
		panel.Visible = false
		miniBtn.Visible = true
	end)

	miniBtn.Activated:Connect(function()
		panel.Visible = true
		miniBtn.Visible = false
	end)

	closeBtn.Activated:Connect(function()
		if type(env.StopZxTHydraHop) == "function" then
			env.StopZxTHydraHop()
		end
	end)

	makeDraggable(titleBar, panel)
	makeDraggable(miniBtn, miniBtn)

	STATE.Ui = {
		Gui = gui,
		Panel = panel,
		MiniBtn = miniBtn,
		StatusLabel = statusLbl,
		RefreshToggle = refreshToggleVisual,
		LastStatusAt = 0,
	}
end

-- ============================================================================
-- EVENTS & LIFECYCLE
-- ============================================================================
local function stopAll(preserveState)
	STATE.Stopped = true
	local _, r = getCharRoot()
	if r then setHoverStabilizer(r, false) end
	restoreBossHitboxes()
	if not preserveState then
		STATE.Enabled = false
		savePersistentState()
	end
	for _, conn in ipairs(STATE.Connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(STATE.Connections)
	cleanupOldGui()
end
env.StopZxTHydraHop = stopAll

env._ZxTHydraHopJob = game.JobId
loadPersistentState()
syncAutoExecLoader()
prefetchCacheAsync()
scanHydraLiveStatus()
buildUI()

-- Queue auto-reload on LocalPlayer.OnTeleport as well (covers native game ServerBrowser button clicks!)
table.insert(STATE.Connections, LocalPlayer.OnTeleport:Connect(function(teleportState)
	if STATE.Stopped or not STATE.Enabled then
		return
	end
	if teleportState == Enum.TeleportState.Started then
		savePersistentState()
		queueReloadOnTeleport(false)
	end
end))

-- Never clear Roblox Full Server dialog & never pause; do NOT spam queue_on_teleport on failed joins (prevents Delta queue overflow!)
table.insert(STATE.Connections, TeleportService.TeleportInitFailed:Connect(function(player, teleportResult, errMsg)
	if player ~= LocalPlayer or STATE.Stopped or not STATE.Enabled then
		return
	end
	STATE.LastJoinPulseAt = -10
	STATE.Status = string.format(_vn("B~C3~A1o %s -> V~E1~BA~ABn x~E1~BA~A3 Join ti~E1~BA~BFp..."), tostring(teleportResult and teleportResult.Name or "Full"))
end))

table.insert(STATE.Connections, RunService.Heartbeat:Connect(function(dt)
	stepMain(dt)
end))

-- Auto-resume immediately if we just hopped into this server!
if STATE.Enabled then
	if STATE.Ui.RefreshToggle then
		STATE.Ui.RefreshToggle()
	end
	startCycle()
end
