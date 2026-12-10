-- Zaibeocuto x Traianimeirl | Standalone Hydra Hop + Auto Fight + Auto Loot + Auto Store Fruit Sea 2 v4.0
-- Fixed Fast 0.5s Full-Server Retry Delay + Adjustable Retry Count Only (1-10x) | Repo Hiphop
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
	-- Strict Hydra-only milestones within 24 hours (IGNORE all servers >= 1 day!)
	MaxAllowedUptimeSec = 86399,                 -- Strictly under 1 day (< 24:00:00)
	TimeWindows = {
		{ MinSec = 4 * 3600 + 20 * 60,  MaxSec = 4 * 3600 + 23 * 60 + 59,  SpawnSec = 4 * 3600 + 20 * 60,  Label = "04:20-04:23" },
		{ MinSec = 8 * 3600 + 45 * 60,  MaxSec = 8 * 3600 + 50 * 60 + 59,  SpawnSec = 8 * 3600 + 50 * 60,  Label = "08:45-08:50" },
		{ MinSec = 13 * 3600 + 10 * 60, MaxSec = 13 * 3600 + 13 * 60 + 59, SpawnSec = 13 * 3600 + 10 * 60, Label = "13:10-13:13" },
		{ MinSec = 17 * 3600 + 37 * 60, MaxSec = 17 * 3600 + 40 * 60 + 59, SpawnSec = 17 * 3600 + 37 * 60, Label = "17:37-17:40" },
		{ MinSec = 22 * 3600 + 0 * 60,  MaxSec = 22 * 3600 + 3 * 60 + 59,  SpawnSec = 22 * 3600 + 0 * 60,  Label = "22:00-22:03" },
	},
	BossHoverHeight = 48,                        -- Safe hover height above boss
	BossMinWaterClearance = 52,                  -- Strict clearance above sea surface for Devil Fruit users
	BossHitboxSize = 44,                         -- Hitbox expansion size on Hydra / Sea King
	BossSoonThresholdSec = 10 * 60,              -- Stop hopping when REAL in-game Sea timer <= 10 minutes (600s)
	BossSoonMaxWaitSec = 12 * 60,                -- Safety max wait (12m) for boss spawn + fight if timer hits 0
	Sea2PlaceId = 6381829480,
	ReloadUrl = (type(env.ZxT_HydraHopUrl) == "string" and env.ZxT_HydraHopUrl ~= "")
		and env.ZxT_HydraHopUrl
		or "https://raw.githubusercontent.com/anhmeke29-glitch/Hiphop/refs/heads/main/ZxT_HydraHop.lua",
	StateFile = "ZxT_HydraHop_State_v2.json",
	CacheScriptFile = "ZxT_HydraHop_Cache.lua",
	AutoExecFolder = "autoexec",
	AutoExecFile = "autoexec/ZxT_HydraHop_AutoRun.lua",
	VisitedTTL = 150,                         -- Auto-expire visited servers after 2m30s
	AutoClearVisitedSec = 150,                -- Fixed auto-clear visited server history every 2m30s (persisted across hops)
	EntryChestCheckSec = 7.5,                 -- Relaxed 7.5s grace period on new server so islands/chests/BoardTemplate finish streaming
	PostHydraChestWaitSec = 45.0,             -- After LIVE Hydra dies, wait up to 45s for reward chest to spawn & loot
	PostRewardHopDelaySec = 1.8,              -- Brief 1.8s pause after reward is confirmed before starting hop
	ChestMinHoldSec = 0.85,                   -- Brief settle hold once EXP/Gem gain is detected
	ChestConfirmWaitSec = 10.0,               -- Stay on chest max 10s; if no EXP/Gem gain after 10s -> hop immediately!
	ChestMaxWaitSec = 12.0,                   -- Absolute safety ceiling (12s total incl. TP) -> hop immediately!
	JoinPulseSec = 1.15,                      -- Relaxed 1.15s hop pulse so chests/bosses have time to open and never get skipped
	FullServerRetryCount = 3,                 -- Default retry count per FULL server (adjustable 1..10 in UI)
	FullRetryDelaySec = 0.50,                 -- Fixed fast 0.5s retry spacing on FULL servers
	FloodedCooldownSec = 2.5,                 -- Auto-backoff if Roblox returns TeleportResult.Flooded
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
	HoldOnHydraLive = true, -- Default ON: NEVER hop while Boss is LIVE; wait until chest is looted & reward received!
	AutoLootChest = true,   -- Default ON: Continuously auto-loot Boss chests (even when Auto Hop is OFF!)
	AutoFightBoss = false,  -- Toggle: Teleport above Hydra & auto-attack (M1 + Z/X/C/V + Anti-Water)
	AutoStoreFruit = true,  -- Default ON: Auto-store received Devil Fruit into inventory before hopping!
	StoringFruit = false,
	StoringFruitSince = 0,
	LastFruitScanAt = -10,
	TotalFruitsStored = 0,
	SkippedFruitTools = setmetatable({}, { __mode = "k" }),
	FruitRetryCounts = setmetatable({}, { __mode = "k" }),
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
	ActiveChestHadBoard = false,
	RewardSignalAt = 0,
	PostRewardHoldUntil = 0,
	LastChestTouchAt = 0,
	LastTpPrepareAt = 0,
	LootedParts = setmetatable({}, { __mode = "k" }),
	LootedModels = setmetatable({}, { __mode = "k" }),
	LootedPositions = {},
	LootedThisServer = 0,
	TotalLooted = 0,
	TotalHops = 0,
	VisitedJobs = {},
	LastVisitedClearEpoch = os.time(),
	CachedCandidates = {},
	JoinCursor = 1,
	FullRetryCount = 3,
	FullRetryJobId = nil,
	FullRetryAttempt = 0,
	LastJoinPulseAt = -10,
	NextJoinAt = 0,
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
		.. 'g._ZxTHydraHopCarry={Enabled=%s,HoldOnHydraLive=%s,AutoLootChest=%s,AutoFightBoss=%s,AutoStoreFruit=%s,FullRetryCount=%d}; '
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
		tostring(STATE.HoldOnHydraLive == true),
		tostring(STATE.AutoLootChest == true),
		tostring(STATE.AutoFightBoss == true),
		tostring(STATE.AutoStoreFruit == true),
		math.clamp(math.floor(tonumber(STATE.FullRetryCount) or CONFIG.FullServerRetryCount or 3), 1, 10),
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
	if type(data.LastVisitedClearEpoch) == "number" and data.LastVisitedClearEpoch > 0 then
		STATE.LastVisitedClearEpoch = math.floor(data.LastVisitedClearEpoch)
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
	if data.HoldOnHydraLive ~= nil then
		STATE.HoldOnHydraLive = (data.HoldOnHydraLive == true)
	end
	if data.AutoLootChest ~= nil then
		STATE.AutoLootChest = (data.AutoLootChest == true)
	end
	if data.AutoFightBoss ~= nil then
		STATE.AutoFightBoss = (data.AutoFightBoss == true)
	end
	if data.AutoStoreFruit ~= nil then
		STATE.AutoStoreFruit = (data.AutoStoreFruit == true)
	end
	if tonumber(data.FullRetryCount) then
		STATE.FullRetryCount = math.clamp(math.floor(tonumber(data.FullRetryCount)), 1, 10)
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
		HoldOnHydraLive = STATE.HoldOnHydraLive == true,
		AutoLootChest = STATE.AutoLootChest == true,
		AutoFightBoss = STATE.AutoFightBoss == true,
		AutoStoreFruit = STATE.AutoStoreFruit == true,
		FullRetryCount = math.clamp(math.floor(tonumber(STATE.FullRetryCount) or CONFIG.FullServerRetryCount or 3), 1, 10),
		TotalLooted = tonumber(STATE.TotalLooted) or 0,
		TotalHops = tonumber(STATE.TotalHops) or 0,
		VisitedJobs = cleanVisited,
		LastVisitedClearEpoch = tonumber(STATE.LastVisitedClearEpoch) or os.time(),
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
		if pcall(replicatesignal, btn.Activated) then
			fired = true
		end
		pcall(replicatesignal, btn.TouchTap)
	end
	if type(firesignal) == "function" then
		if pcall(firesignal, btn.MouseButton1Click) then
			fired = true
		end
		if pcall(firesignal, btn.Activated) then
			fired = true
		end
		pcall(firesignal, btn.TouchTap)
		pcall(firesignal, btn.MouseButton1Down)
		pcall(firesignal, btn.MouseButton1Up)
	end
	if VirtualInputManager then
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
			pcall(function()
				VirtualInputManager:SendTouchEvent(0, 0, cx, cy)
				task.wait(0.04)
				VirtualInputManager:SendTouchEvent(0, 2, cx, cy)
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

	local soonSec = nil
	if not foundLive and type(seaSec) == "number" and seaSec >= 1 and seaSec <= CONFIG.BossSoonThresholdSec then
		soonSec = seaSec
	end

	STATE.HydraLive = foundLive
	STATE.LiveBossModel = foundModel
	STATE.LiveBossRoot = foundRoot
	STATE.LiveBossName = (foundName ~= "" and foundName) or "Hydra"
	STATE.BossSpawningSoon = (not foundLive) and (soonSec ~= nil)
	STATE.BossSoonSec = soonSec
	STATE.HydraHpText = hpSummary
	if foundLive then
		STATE.HydraStatusText = "Hydra: LIVE!" .. hpSummary .. " | Sea: " .. STATE.SeaTimerText
	elseif soonSec ~= nil then
		STATE.HydraStatusText = "Hydra: " .. _vn("CH~C6~AFA C~C3~93") .. " | Sea: " .. STATE.SeaTimerText .. " (" .. _vn("CH~E1~BB~9C <=10p") .. ")"
	else
		STATE.HydraStatusText = "Hydra: " .. _vn("CH~C6~AFA C~C3~93") .. " | Sea: " .. STATE.SeaTimerText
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
	local snap = { Gems = {}, Exps = {}, Levels = {} }
	pcall(function()
		local function scanContainer(container, prefix)
			if not container then return end
			for _, ch in ipairs(container:GetChildren()) do
				if ch:IsA("ValueBase") then
					local num = tonumber(ch.Value)
					if num then
						local low = string.lower(ch.Name)
						local key = prefix .. ch.Name
						if string.find(low, "gem", 1, true) then
							snap.Gems[key] = num
						elseif string.find(low, "exp", 1, true) then
							snap.Exps[key] = num
						elseif low == "lvl" or low == "lv" or string.find(low, "level", 1, true) then
							snap.Levels[key] = num
						end
					end
				end
			end
		end
		scanContainer(LocalPlayer and LocalPlayer:FindFirstChild("PlayerStats"), "PS:")
		scanContainer(LocalPlayer and LocalPlayer:FindFirstChild("leaderstats"), "LS:")
	end)
	return snap
end

-- STRICT check: returns (true, reasonText) ONLY when Gem, EXP, or Level strictly INCREASES (or explicit Gem/EXP reward toast appears)!
local function hasRewardSnapshotChanged(before)
	if type(before) ~= "table" then
		return false, ""
	end
	local cur = captureRewardSnapshot()
	for k, cv in pairs(cur.Gems) do
		local bv = before.Gems and before.Gems[k]
		if type(bv) == "number" and cv > bv then
			return true, string.format("+%d Gem", math.floor(cv - bv))
		end
	end
	for k, cv in pairs(cur.Levels) do
		local bv = before.Levels and before.Levels[k]
		if type(bv) == "number" and cv > bv then
			return true, string.format("+%d Lv(EXP)", math.floor(cv - bv))
		end
	end
	for k, cv in pairs(cur.Exps) do
		local bv = before.Exps and before.Exps[k]
		if type(bv) == "number" and cv > bv then
			return true, "+EXP"
		end
	end
	if STATE.RewardSignalAt > 0 and STATE.RewardSignalAt >= (STATE.ActiveChestStartedAt or 0) then
		return true, "+EXP/Gem"
	end
	return false, ""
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
			local touched = { [part] = true }
			local extraCount = 0
			for _, sub in ipairs(owner:GetDescendants()) do
				local tp = nil
				if sub:IsA("TouchTransmitter") and sub.Parent and sub.Parent:IsA("BasePart") then
					tp = sub.Parent
				elseif sub:IsA("BasePart") and extraCount < 10 then
					tp = sub
				end
				if tp and not touched[tp] then
					touched[tp] = true
					extraCount = extraCount + 1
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

	local function isPartOrModelLooted(part, ignoreRadius)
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
		if not ignoreRadius then
			local pos = part.Position
			for _, lPos in ipairs(STATE.LootedPositions) do
				if (pos - lPos).Magnitude <= 45 then
					return true
				end
			end
		end
		return false
	end

	local function considerChest(part, label, baseScore, yOff, ignoreRadius)
		if not part or not part.Parent or not part:IsA("BasePart") then
			return
		end
		if isPartOrModelLooted(part, ignoreRadius) then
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
					considerChest(landPart, "REWARDS " .. ad.Name .. " (" .. tag .. ")", 540, yOff, true)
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
-- MODULE 2.5: AUTO STORE DEVIL FRUIT TO INVENTORY (Safe Remote + Native Store UI)
-- ============================================================================
local FRUIT_TOOL_EXCLUDE = {
	"fruitbag", "fruitnotifier", "fruitradar", "fruitfinder",
	"fruitstorage", "fruittracker", "fruitcompass", "fruitslot",
}

local function isPhysicalFruitTool(tool)
	if not tool or not tool.Parent or not tool:IsA("Tool") then
		return false
	end
	if STATE.SkippedFruitTools[tool] then
		return false
	end
	local rawName = trimStr(tool.Name)
	local low = string.lower(rawName)
	local norm = normalizeKey(rawName)
	if norm == "" then
		return false
	end
	for _, ex in ipairs(FRUIT_TOOL_EXCLUDE) do
		if string.find(norm, ex, 1, true) then
			return false
		end
	end
	-- Exclude player's equipped Devil Fruit combat moveset tool (e.g., "Dragon", "Light", "Magma" without "Fruit")
	local ps = LocalPlayer and LocalPlayer:FindFirstChild("PlayerStats")
	local dfVal = ps and ps:FindFirstChild("DFName")
	if dfVal and dfVal:IsA("StringValue") and dfVal.Value ~= "" then
		local dfNorm = normalizeKey(dfVal.Value)
		if dfNorm ~= "" and norm == dfNorm and not string.find(low, "fruit", 1, true) then
			return false
		end
	end
	local tType = string.lower(tostring(tool:GetAttribute("ToolType") or tool:GetAttribute("Type") or tool:GetAttribute("Category") or ""))
	if string.find(tType, "sword", 1, true) or string.find(tType, "fighting", 1, true) or string.find(tType, "melee", 1, true) or string.find(tType, "gun", 1, true) then
		return false
	end
	-- Physical fruits in King Legacy contain "fruit" in name (e.g. "Dragon Fruit", "Light Fruit", "Bomb Fruit") or FruitItem attribute
	if string.find(low, "fruit", 1, true) or string.find(tType, "fruititem", 1, true) or tool:GetAttribute("IsFruit") == true then
		return true
	end
	return false
end

local function findStorableFruitTool()
	local char = LocalPlayer and LocalPlayer.Character
	if char then
		for _, item in ipairs(char:GetChildren()) do
			if isPhysicalFruitTool(item) then
				return item
			end
		end
	end
	local bp = LocalPlayer and LocalPlayer:FindFirstChild("Backpack")
	if bp then
		for _, item in ipairs(bp:GetChildren()) do
			if isPhysicalFruitTool(item) then
				return item
			end
		end
	end
	return nil
end

local function isGuiAncestryVisible(obj)
	local cur = obj
	while cur do
		if cur:IsA("ScreenGui") then
			return cur.Enabled
		end
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return false
end

local function getGuiButtonLabelText(btn)
	local parts = {}
	if btn:IsA("TextButton") and type(btn.Text) == "string" and btn.Text ~= "" then
		table.insert(parts, stripRichTags(btn.Text))
	end
	for _, sub in ipairs(btn:GetDescendants()) do
		if sub:IsA("TextLabel") and type(sub.Text) == "string" and sub.Text ~= "" then
			table.insert(parts, stripRichTags(sub.Text))
		end
	end
	return string.lower(trimStr(table.concat(parts, " ")))
end

local function hasFruitActionSibling(btn)
	-- Walk up 1..2 ancestors (handles wrappers like Frame > TextButton) to check if sibling buttons are Eat / Drop / Decline!
	local cur = btn and btn.Parent
	for _ = 1, 2 do
		if not cur or cur:IsA("ScreenGui") or cur:IsA("PlayerGui") then
			break
		end
		for _, sub in ipairs(cur:GetDescendants()) do
			if sub ~= btn and (sub:IsA("TextButton") or sub:IsA("ImageButton")) and sub.Visible then
				local st = getGuiButtonLabelText(sub) .. " " .. string.lower(sub.Name)
				if string.find(st, "eat", 1, true)
					or string.find(st, "drop", 1, true)
					or string.find(st, "decline", 1, true)
				then
					return true
				end
			end
		end
		cur = cur.Parent
	end
	return false
end

local function findFruitPopupButton(mode)
	local pGui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	if not pGui then
		return nil
	end
	local bestBtn, bestScore = nil, -1
	for _, sg in ipairs(pGui:GetChildren()) do
		if sg:IsA("ScreenGui") and sg.Enabled and sg.Name ~= GUI_NAME then
			local sgLow = string.lower(sg.Name)
			for _, desc in ipairs(sg:GetDescendants()) do
				if (desc:IsA("TextButton") or desc:IsA("ImageButton")) and desc.Visible and isGuiAncestryVisible(desc) then
					local txt = getGuiButtonLabelText(desc)
					local nLow = string.lower(desc.Name)
					local comb = txt .. " " .. nLow
					if mode == "STORE" then
						local isBad = string.find(comb, "eat", 1, true)
							or string.find(comb, "drop", 1, true)
							or string.find(comb, "decline", 1, true)
							or string.find(comb, "cancel", 1, true)
							or string.find(comb, "close", 1, true)
							or string.find(comb, "buy", 1, true)
							or string.find(comb, "shop", 1, true)
							or string.find(comb, "robux", 1, true)
							or string.find(comb, "gamepass", 1, true)
							or string.find(comb, "unstore", 1, true)
							or string.find(comb, "take", 1, true)
							or string.find(comb, "withdraw", 1, true)
							or string.find(comb, "gift", 1, true)
							or string.find(comb, "trade", 1, true)
						if not isBad then
							local isStore = (txt == "collect" or txt == "store" or txt == "keep" or txt == "collect fruit" or txt == "store fruit" or txt == "keep fruit")
								or string.find(txt, "collect", 1, true)
								or string.find(txt, "store", 1, true)
								or string.find(txt, "keep", 1, true)
								or nLow == "collect" or nLow == "store" or nLow == "keep"
								or nLow == "collectbtn" or nLow == "storebtn" or nLow == "keepbtn"
							if isStore then
								local hasSibling = hasFruitActionSibling(desc)
								-- Require either a Fruit/Eat/Confirm ScreenGui OR sibling Eat/Drop/Decline buttons so we never click unrelated "Collect" buttons (like daily/quest rewards)
								local inFruitGui = string.find(sgLow, "fruit", 1, true) or string.find(sgLow, "eat", 1, true) or string.find(sgLow, "confirm", 1, true) or string.find(sgLow, "tool", 1, true)
								if hasSibling or inFruitGui then
									local score = 10
									if txt == "collect" or txt == "store" or txt == "keep" then score = score + 30 end
									if inFruitGui then score = score + 30 end
									if hasSibling then score = score + 120 end
									if score > bestScore then
										bestScore = score
										bestBtn = desc
									end
								end
							end
						end
					elseif mode == "CONFIRM" then
						if string.find(sgLow, "fruit", 1, true) or string.find(sgLow, "eat", 1, true) or string.find(sgLow, "confirm", 1, true) then
							if txt == "yes" or txt == "confirm" or txt == "accept" or txt == "ok" then
								return desc
							end
						end
					elseif mode == "CANCEL" then
						if string.find(sgLow, "fruit", 1, true) or string.find(sgLow, "eat", 1, true) or hasFruitActionSibling(desc) then
							if txt == "decline" or txt == "cancel" or txt == "close" or txt == "no" or txt == "x" then
								return desc
							end
						end
					end
				end
			end
		end
	end
	return bestBtn
end

local function trySafeStoreFruitRemotes(fruitName)
	local chest = ReplicatedStorage:FindFirstChild("Chest")
	if not chest then
		return false
	end
	local containers = {}
	local rems = chest:FindFirstChild("Remotes")
	if rems then
		local funcs = rems:FindFirstChild("Functions")
		local evs = rems:FindFirstChild("Events")
		if funcs then table.insert(containers, funcs) end
		if evs then table.insert(containers, evs) end
	end
	local firedAny = false
	for _, cont in ipairs(containers) do
		for _, obj in ipairs(cont:GetChildren()) do
			local low = string.lower(obj.Name)
			local isSafeStore = (string.find(low, "collect", 1, true) or string.find(low, "store", 1, true) or string.find(low, "keep", 1, true) or string.find(low, "save", 1, true))
				and string.find(low, "fruit", 1, true)
				and not string.find(low, "eat", 1, true)
				and not string.find(low, "drop", 1, true)
				and not string.find(low, "unstore", 1, true)
			if isSafeStore then
				firedAny = true
				if obj:IsA("RemoteFunction") then
					pcall(obj.InvokeServer, obj, fruitName)
				elseif obj:IsA("RemoteEvent") then
					pcall(obj.FireServer, obj, fruitName)
				end
			end
		end
	end
	return firedAny
end

local function isFruitStillInInventory(tool)
	if not tool or not tool.Parent then
		return false
	end
	local bp = LocalPlayer and LocalPlayer:FindFirstChild("Backpack")
	local char = LocalPlayer and LocalPlayer.Character
	return (bp and tool:IsDescendantOf(bp)) or (char and tool:IsDescendantOf(char))
end

local function startAutoStoreFruitAsync(fruitTool)
	if STATE.StoringFruit or STATE.Stopped or not STATE.AutoStoreFruit then
		return
	end
	if not isPhysicalFruitTool(fruitTool) then
		return
	end
	-- Lock this exact tool instance immediately so UnequipTools / Backpack.ChildAdded / HOP_SCAN NEVER re-equips it!
	STATE.SkippedFruitTools[fruitTool] = true
	STATE.StoringFruit = true
	STATE.StoringFruitSince = os.clock()
	task.spawn(function()
		pcall(function()
			local fruitName = tostring(fruitTool.Name)
			STATE.Status = _vn("Ph~C3~A1t hi~E1~BB~87n Fruit -> ~C4~90ang c~E1~BA~A5t v~C3~A0o kho: ") .. fruitName
			local char = LocalPlayer and LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local prevTool = char and char:FindFirstChildOfClass("Tool")
			if prevTool == fruitTool then
				prevTool = nil
			end

			-- Step 1: Try explicit safe Collect/Store remote only if present (no wasted wait if none found)
			if trySafeStoreFruitRemotes(fruitName) then
				task.wait(0.20)
			end

			-- Step 2: Fast 1-shot equip -> Activate -> click Collect ONCE -> exit immediately when stored!
			if isFruitStillInInventory(fruitTool) and char and hum and hum.Health > 0 then
				if fruitTool.Parent ~= char then
					pcall(function() hum:EquipTool(fruitTool) end)
					task.wait(0.18)
				end
				if fruitTool.Parent == char then
					pcall(fruitTool.Activate, fruitTool)
					local clickedStore = false
					local waitPopupUntil = os.clock() + 1.15
					while os.clock() < waitPopupUntil and isFruitStillInInventory(fruitTool) and not STATE.Stopped do
						local storeBtn = findFruitPopupButton("STORE")
						if storeBtn then
							clickGuiButton(storeBtn)
							clickedStore = true
							break
						end
						task.wait(0.08)
					end
					if clickedStore then
						-- Wait briefly for confirmation popup or tool removal; exit IMMEDIATELY the instant tool vanishes!
						local confirmUntil = os.clock() + 0.85
						local clickedConfirm = false
						while os.clock() < confirmUntil and isFruitStillInInventory(fruitTool) and not STATE.Stopped do
							if not clickedConfirm then
								local confBtn = findFruitPopupButton("CONFIRM")
								if confBtn then
									clickGuiButton(confBtn)
									clickedConfirm = true
								end
							end
							task.wait(0.08)
						end
					end
				end
			end

			if not isFruitStillInInventory(fruitTool) then
				STATE.TotalFruitsStored = STATE.TotalFruitsStored + 1
				STATE.Status = _vn("~C4~90~C3~A3 c~E1~BA~A5t Fruit v~C3~A0o kho ~C4~91~E1~BB~93: ") .. fruitName
			else
				-- Already owned / storage full: close popup & unequip cleanly right away (no second retry!)
				local cancelBtn = findFruitPopupButton("CANCEL")
				if cancelBtn then
					clickGuiButton(cancelBtn)
				end
				if hum and fruitTool.Parent == char then
					pcall(function() hum:UnequipTools() end)
				end
				STATE.Status = _vn("Kho ~C4~91~C3~A3 ~C4~91~E1~BA~A7y/tr~C3~B9ng -> B~E1~BB~8F qua, Hop ti~E1~BA~BFp: ") .. fruitName
			end

			-- Re-equip previous combat tool cleanly
			if prevTool and prevTool.Parent and hum and hum.Health > 0 then
				pcall(function() hum:EquipTool(prevTool) end)
			end
		end)
		STATE.StoringFruit = false
		STATE.StoringFruitSince = 0
	end)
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
	-- Reject all servers >= 1 day (24:00:00+)
	if uptimeSec >= 86400 or uptimeSec > CONFIG.MaxAllowedUptimeSec then
		return nil
	end
	for _, win in ipairs(CONFIG.TimeWindows) do
		if uptimeSec >= win.MinSec and uptimeSec <= win.MaxSec then
			return win.Label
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

local function fireJoinNonStop(cand, idx, total, retryNum, retryMax)
	if not cand then
		return false
	end
	STATE.JoinTargetKey = cand.RowKey
	STATE.JoinTargetJobId = cand.JobId
	STATE.JoinTargetTimeText = cand.Label or formatHMS(cand.UptimeSec)
	STATE.TotalHops = STATE.TotalHops + 1
	if type(retryNum) == "number" and type(retryMax) == "number" and retryMax > 1 then
		STATE.Status = string.format(
			_vn("Join FULL [%d/%d] (Th~E1~BB~AD %d/%d) (%s) %s (%d/%d)..."),
			idx or 1,
			total or 1,
			retryNum,
			retryMax,
			cand.WinTag or "",
			STATE.JoinTargetTimeText,
			cand.Playing or 0,
			cand.MaxPlayers or 12
		)
	else
		STATE.Status = string.format(
			_vn("Join [%d/%d] (%s) %s (%d/%d)..."),
			idx or 1,
			total or 1,
			cand.WinTag or "",
			STATE.JoinTargetTimeText,
			cand.Playing or 0,
			cand.MaxPlayers or 12
		)
	end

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
	local out = { "=== ZxT HYDRA HOP v4.0 REMOTE PROBE ===" }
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
	STATE.RewardSignalAt = 0
	STATE.PostRewardHoldUntil = 0
	STATE.PreLootSnapshot = nil
	table.clear(STATE.LootedParts)
	table.clear(STATE.LootedModels)
	table.clear(STATE.LootedPositions)
	STATE.LastChestScanAt = -10
	STATE.LastHydraScanAt = -10
	STATE.LastRemoteFetchAt = -10
	STATE.FetchingRemote = false
	STATE.CachedCandidates = {}
	STATE.FullRetryJobId = nil
	STATE.FullRetryAttempt = 0
	STATE.NextJoinAt = 0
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
		STATE.Status = _vn("Boss c~C3~B2n <=10p s~E1~BA~AFp ra! D~E1~BB~ABng Hop ch~E1~BB~9D Boss & nh~E1~BA~B7t r~C6~B0~C6~A1ng...")
	else
		STATE.Status = _vn("V~E1~BB~ABa v~C3~A0o SV -> Soi r~C6~B0~C6~A1ng Hydra (7.5s)...")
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

		-- Fixed auto-clear visited server history every 2m30s (persists across server hops)
		local nowEpoch = os.time()
		local clearInterval = CONFIG.AutoClearVisitedSec or 150
		if (nowEpoch - (STATE.LastVisitedClearEpoch or 0)) >= clearInterval then
			table.clear(STATE.VisitedJobs)
			STATE.JoinCursor = 1
			STATE.LastVisitedClearEpoch = nowEpoch
			savePersistentState()
		end
		if STATE.Ui.ResetVisBtn and STATE.Ui.ResetVisBtn.Parent then
			local remClear = math.max(0, clearInterval - (nowEpoch - (STATE.LastVisitedClearEpoch or nowEpoch)))
			STATE.Ui.ResetVisBtn.Text = string.format(_vn("T~E1~BB~B1 x~C3~B3a SV (2p30): %02d:%02d"), math.floor(remClear / 60), remClear % 60)
		end
	end

	if STATE.AutoStoreFruit and not STATE.StoringFruit and STATE.Phase ~= "LOOTING" and (now - STATE.LastFruitScanAt) >= 1.15 then
		STATE.LastFruitScanAt = now
		local fTool = findStorableFruitTool()
		if fTool then
			startAutoStoreFruitAsync(fTool)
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
		STATE.ActiveChestHadBoard = isBoardTemplateStillPointingAt(cPart)
		STATE.LastChestTouchAt = 0
		STATE.RewardSignalAt = 0
		STATE.PreLootSnapshot = captureRewardSnapshot()
		STATE.Phase = "LOOTING"
		instantToCFrame(root, cCf)
		STATE.Status = _vn("Th~E1~BA~A5y r~C6~B0~C6~A1ng Hydra -> ") .. STATE.ActiveChestLabel
	end

	-- PHASE 1: STRICT EXP/GEM LOOTING (Stay on chest until EXP or Gem strictly INCREASES!)
	if STATE.Phase == "LOOTING" then
		local part = STATE.ActiveChestPart
		local chestGone = (not part or not part.Parent)
		local expGemGained, gainReason = hasRewardSnapshotChanged(STATE.PreLootSnapshot)
		local elapsedTotal = now - STATE.ActiveChestStartedAt

		if chestGone or elapsedTotal >= CONFIG.ChestMaxWaitSec then
			markChestLooted(part)
			STATE.ServerDoneLooting = true
			STATE.SawHydraLiveThisServer = false
			if expGemGained then
				STATE.LootedThisServer = STATE.LootedThisServer + 1
				STATE.TotalLooted = STATE.TotalLooted + 1
				STATE.RewardConfirmedThisServer = true
				STATE.PostRewardHoldUntil = now + (CONFIG.PostRewardHopDelaySec or 1.8)
				savePersistentState()
			end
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
				if expGemGained then
					STATE.Status = string.format(_vn("~C4~90~C3~A3 nh~E1~BA~ADn %s! Chu~E1~BA~A9n b~E1~BB~8B hop SV ti~E1~BA~BFp..."), gainReason)
				else
					STATE.Status = _vn("Qu~C3~A1 10s kh~C3~B4ng nh~E1~BA~ADn ~C4~91~C6~B0~E1~BB~A3c qu~C3~A0 / r~C6~B0~C6~A1ng m~E1~BA~A5t -> Hop SV ti~E1~BA~BFp lu~C3~B4n!")
				end
			else
				STATE.Phase = "IDLE"
				STATE.Status = expGemGained and string.format(_vn("~C4~90~C3~A3 nh~E1~BA~ADn %s t~E1~BB~AB r~C6~B0~C6~A1ng Hydra!"), gainReason) or _vn("Qu~C3~A1 10s kh~C3~B4ng nh~E1~BA~B7t ~C4~91~C6~B0~E1~BB~A3c (r~C6~B0~C6~A1ng ~C4~91~C3~A3 m~E1~BB~9F/l~E1~BB~97i) -> B~E1~BB~8F qua!")
			end
			return
		end

		local baseYOff = tonumber(STATE.ActiveChestYOff) or 3.0
		local heldSec = (STATE.ActiveChestArrivedAt > 0) and (now - STATE.ActiveChestArrivedAt) or 0
		-- Cycle slight Y offsets into the chest hitbox so Touched triggers 100% reliably
		local yOff = baseYOff
		if heldSec >= 1.0 then
			local stepIdx = math.floor((heldSec - 1.0) / 0.7) % 4
			if stepIdx == 0 then
				yOff = 1.2
			elseif stepIdx == 1 then
				yOff = 0.2
			elseif stepIdx == 2 then
				yOff = -0.3
			else
				yOff = 2.4
			end
		end

		local targetCf = CFrame.new(part.Position + Vector3.new(0, yOff, 0))
		local dist = (targetCf.Position - root.Position).Magnitude

		if dist > 4.5 then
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

		heldSec = now - STATE.ActiveChestArrivedAt
		-- STRICT GATE: ONLY finish & hop when EXP or Gem strictly INCREASES!
		local rewardConfirmed = expGemGained and (heldSec >= CONFIG.ChestMinHoldSec)
		local timedOut = (heldSec >= CONFIG.ChestConfirmWaitSec)

		if rewardConfirmed or timedOut then
			-- Mark the whole chest model & server done so we NEVER loop on an already-claimed chest!
			markChestLooted(part)
			STATE.ServerDoneLooting = true
			STATE.SawHydraLiveThisServer = false
			if rewardConfirmed then
				STATE.LootedThisServer = STATE.LootedThisServer + 1
				STATE.TotalLooted = STATE.TotalLooted + 1
				STATE.RewardConfirmedThisServer = true
				STATE.PostRewardHoldUntil = now + (CONFIG.PostRewardHopDelaySec or 1.8)
				savePersistentState()
			end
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
				if rewardConfirmed then
					STATE.Status = string.format(_vn("~C4~90~C3~A3 nh~E1~BA~ADn %s! Ngh~E1~BB~89 1.8s r~E1~BB~93i Hop SV ti~E1~BA~BFp..."), gainReason)
				else
					STATE.Status = _vn("Qu~C3~A1 10s kh~C3~B4ng nh~E1~BA~B7t ~C4~91~C6~B0~E1~BB~A3c -> Hop SV ti~E1~BA~BFp lu~C3~B4n!")
				end
			else
				STATE.Phase = "IDLE"
				STATE.Status = rewardConfirmed and string.format(_vn("~C4~90~C3~A3 Auto nh~E1~BA~B7t (%s)! (Auto Hop: OFF)"), gainReason) or _vn("Qu~C3~A1 10s kh~C3~B4ng nh~E1~BA~B7t ~C4~91~C6~B0~E1~BB~A3c -> ~C4~90~C3~A3 b~E1~BB~8F qua r~C6~B0~C6~A1ng n~C3~A0y!")
			end
			return
		end

		STATE.Status = string.format(_vn("~C4~90ang m~E1~BB~9F r~C6~B0~C6~A1ng ch~E1~BB~9D t~C4~83ng EXP/Gem: %s (%.1fs/%.0fs)"), tostring(STATE.ActiveChestLabel), heldSec, CONFIG.ChestConfirmWaitSec)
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

	-- PHASE 1A: STAY IN SERVER WHEN REAL SEA TIMER <= 10 MINUTES (UNTIL BOSS SPAWNS, DIES & CHEST IS LOOTED!)
	if STATE.Phase == "WAIT_HYDRA_SOON" then
		if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.25 then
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

		-- If Sea timer jumped back up above 11m (boss cycle finished/reset), switch to short POST_HYDRA_WAIT to catch any chest then hop!
		if waitedSoon >= 5.0 and type(STATE.SeaTimerSec) == "number" and STATE.SeaTimerSec > (CONFIG.BossSoonThresholdSec + 60) then
			STATE.BossSoonSince = 0
			STATE.Phase = "POST_HYDRA_WAIT"
			STATE.PostHydraSince = now
			STATE.LastChestScanAt = -10
			STATE.Status = _vn("Boss v~E1~BB~ABa qua ~C4~91~E1~BB~A3t! Canh nhanh r~C6~B0~C6~A1ng r~E1~BB~93i hop ti~E1~BA~BFp...")
			return
		end

		if waitedSoon < CONFIG.BossSoonMaxWaitSec then
			local rem = STATE.BossSoonSec
			if type(rem) == "number" and rem > 0 then
				STATE.Status = string.format(_vn("Boss s~E1~BA~AFp ra (%02d:%02d) - D~E1~BB~ABng Hop ch~E1~BB~9D Boss & r~C6~B0~C6~A1ng..."), math.floor(rem / 60), rem % 60)
			else
				STATE.Status = string.format(_vn("Boss ~C4~91ang ra / ~C4~91~C3~A1nh (Sea: %s) - Ch~E1~BB~9D r~C6~B0~C6~A1ng xu~E1~BA~A5t hi~E1~BB~87n..."), tostring(STATE.SeaTimerText))
			end
			return
		end

		-- Safety release if countdown finished and no boss/chest appeared after 12m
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
			STATE.Status = _vn("Boss c~C3~B2n <=10p s~E1~BA~AFp ra! D~E1~BB~ABng Hop ch~E1~BB~9D Boss & nh~E1~BA~B7t r~C6~B0~C6~A1ng...")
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
				STATE.Status = _vn("Ph~C3~A1t hi~E1~BB~87n Boss <=10p s~E1~BA~AFp ra! D~E1~BB~ABng Hop ch~E1~BB~9D Boss & r~C6~B0~C6~A1ng...")
				return
			end

			if STATE.AutoLootChest and (now - STATE.LastChestScanAt) >= 0.40 then
				STATE.LastChestScanAt = now
				local cCf, cLbl, cPart, cYOff = findHydraLiveChest(char, root.Position)
				if cCf and cPart then
					beginLootChest(cCf, cLbl, cPart, cYOff)
					return
				end
			end
		end

		if STATE.AutoStoreFruit then
			if STATE.StoringFruit then
				if (now - (STATE.StoringFruitSince or now)) < 2.5 then
					STATE.Status = _vn("~C4~90ang c~E1~BA~A5t Fruit v~C3~A0o kho ~C4~91~E1~BB~93 tr~C6~B0~E1~BB~9Bc khi Hop...")
					return
				else
					STATE.StoringFruit = false
				end
			end
			local pendingFruit = findStorableFruitTool()
			if pendingFruit then
				startAutoStoreFruitAsync(pendingFruit)
				STATE.Status = _vn("Ph~C3~A1t hi~E1~BB~87n Fruit m~E1~BB~9Bi! ~C4~90ang c~E1~BA~A5t kho tr~C6~B0~E1~BB~9Bc khi Hop...")
				return
			end
		end

		if now < (STATE.PostRewardHoldUntil or 0) then
			STATE.Status = string.format(_vn("~C4~90~C3~A3 nh~E1~BA~ADn qu~C3~A0! Ch~E1~BB~9D ~E1~BB~95n ~C4~91~E1~BB~8Bnh r~E1~BB~93i Hop (%.1fs)..."), math.max(0, STATE.PostRewardHoldUntil - now))
			return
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
			if now >= (STATE.NextJoinAt or 0) then
				STATE.LastJoinPulseAt = now
				-- If we are mid-retry on a FULL server, keep targeting that exact JobId if it is still in the list
				local idx = STATE.JoinCursor
				if STATE.FullRetryJobId then
					local foundIdx = nil
					for i, c in ipairs(cands) do
						if c.JobId == STATE.FullRetryJobId then
							foundIdx = i
							break
						end
					end
					if foundIdx then
						idx = foundIdx
					else
						STATE.FullRetryJobId = nil
						STATE.FullRetryAttempt = 0
					end
				end
				if idx < 1 or idx > #cands then
					idx = 1
				end
				local cand = cands[idx]
				local maxRetries = math.clamp(math.floor(tonumber(STATE.FullRetryCount) or CONFIG.FullServerRetryCount or 3), 1, 10)
				local retryDelay = CONFIG.FullRetryDelaySec or 0.50
				if (cand.FreeSlots or 0) <= 0 and maxRetries > 1 then
					if STATE.FullRetryJobId ~= cand.JobId then
						STATE.FullRetryJobId = cand.JobId
						STATE.FullRetryAttempt = 1
					else
						STATE.FullRetryAttempt = STATE.FullRetryAttempt + 1
					end
					local curTry = STATE.FullRetryAttempt
					if curTry >= maxRetries then
						STATE.FullRetryJobId = nil
						STATE.FullRetryAttempt = 0
						STATE.JoinCursor = (idx % #cands) + 1
					else
						STATE.JoinCursor = idx
					end
					STATE.NextJoinAt = now + retryDelay
					fireJoinNonStop(cand, idx, #cands, curTry, maxRetries)
				else
					STATE.FullRetryJobId = nil
					STATE.FullRetryAttempt = 0
					STATE.JoinCursor = (idx % #cands) + 1
					STATE.NextJoinAt = now + (CONFIG.JoinPulseSec or 1.15)
					fireJoinNonStop(cand, idx, #cands, 1, 1)
				end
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
	panel.Size = UDim2.fromOffset(304, 316)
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
	titleLbl.Text = "ZxT HYDRA HOP v4.0 (RETRY 0.5S)"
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
	hopHydraBtn.Size = UDim2.new(1, -16, 0, 34)
	hopHydraBtn.Position = UDim2.fromOffset(8, 120)
	hopHydraBtn.Font = Enum.Font.GothamBold
	hopHydraBtn.TextSize = 11
	hopHydraBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", hopHydraBtn).CornerRadius = UDim.new(0, 7)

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

	local storeFruitBtn = Instance.new("TextButton", panel)
	storeFruitBtn.Size = UDim2.new(0.5, -11, 0, 28)
	storeFruitBtn.Position = UDim2.new(0.5, 3, 0, 222)
	storeFruitBtn.Font = Enum.Font.GothamBold
	storeFruitBtn.TextSize = 10
	storeFruitBtn.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", storeFruitBtn).CornerRadius = UDim.new(0, 7)

	local function refreshToggleVisual()
		if STATE.Enabled then
			hopHydraBtn.BackgroundColor3 = Color3.fromRGB(32, 145, 92)
			hopHydraBtn.Text = _vn("AUTO HOP HYDRA (5 M~E1~BB~90C <24H): ON")
		else
			hopHydraBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			hopHydraBtn.Text = _vn("AUTO HOP HYDRA (5 M~E1~BB~90C <24H): OFF")
		end
		if STATE.AutoFightBoss then
			fightBossBtn.BackgroundColor3 = Color3.fromRGB(195, 58, 52)
			fightBossBtn.Text = _vn("AUTO ~C4~90~C3~81NH HYDRA: ON")
		else
			fightBossBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			fightBossBtn.Text = _vn("AUTO ~C4~90~C3~81NH HYDRA: OFF")
		end
		if STATE.HoldOnHydraLive then
			holdLiveBtn.BackgroundColor3 = Color3.fromRGB(180, 118, 28)
			holdLiveBtn.Text = _vn("Boss LIVE / Sea <=10p: GI~E1~BB~AE SV CH~E1~BB~9C R~C6~AF~C6~A0NG (ON)")
		else
			holdLiveBtn.BackgroundColor3 = Color3.fromRGB(42, 48, 64)
			holdLiveBtn.Text = _vn("Boss LIVE / Sea <=10p: V~E1~BA~AAN HOP TI~E1~BA~BEP (OFF)")
		end
		if STATE.AutoLootChest then
			lootNowBtn.BackgroundColor3 = Color3.fromRGB(30, 135, 165)
			lootNowBtn.Text = _vn("AUTO NH~E1~BA~B6T R~C6~AF~C6~A0NG: ON")
		else
			lootNowBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			lootNowBtn.Text = _vn("AUTO NH~E1~BA~B6T R~C6~AF~C6~A0NG: OFF")
		end
		if STATE.AutoStoreFruit then
			storeFruitBtn.BackgroundColor3 = Color3.fromRGB(132, 72, 185)
			storeFruitBtn.Text = _vn("AUTO C~E1~BA~A4T FRUIT: ON")
		else
			storeFruitBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
			storeFruitBtn.Text = _vn("AUTO C~E1~BA~A4T FRUIT: OFF")
		end
	end
	refreshToggleVisual()

	-- Row 5: Adjustable Full Server Retry Count ONLY (1..10x) | Fixed 0.5s Fast Retry Spacing
	local retryBox = Instance.new("Frame", panel)
	retryBox.Size = UDim2.new(1, -16, 0, 24)
	retryBox.Position = UDim2.fromOffset(8, 254)
	retryBox.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	Instance.new("UICorner", retryBox).CornerRadius = UDim.new(0, 6)

	local retryMinusBtn = Instance.new("TextButton", retryBox)
	retryMinusBtn.Size = UDim2.fromOffset(30, 20)
	retryMinusBtn.Position = UDim2.fromOffset(2, 2)
	retryMinusBtn.BackgroundColor3 = Color3.fromRGB(52, 58, 76)
	retryMinusBtn.Font = Enum.Font.GothamBold
	retryMinusBtn.TextSize = 13
	retryMinusBtn.TextColor3 = Color3.new(1, 1, 1)
	retryMinusBtn.Text = "-"
	Instance.new("UICorner", retryMinusBtn).CornerRadius = UDim.new(0, 5)

	local retryPlusBtn = Instance.new("TextButton", retryBox)
	retryPlusBtn.Size = UDim2.fromOffset(30, 20)
	retryPlusBtn.Position = UDim2.new(1, -32, 0, 2)
	retryPlusBtn.BackgroundColor3 = Color3.fromRGB(52, 58, 76)
	retryPlusBtn.Font = Enum.Font.GothamBold
	retryPlusBtn.TextSize = 13
	retryPlusBtn.TextColor3 = Color3.new(1, 1, 1)
	retryPlusBtn.Text = "+"
	Instance.new("UICorner", retryPlusBtn).CornerRadius = UDim.new(0, 5)

	local retryLbl = Instance.new("TextLabel", retryBox)
	retryLbl.Size = UDim2.new(1, -68, 1, 0)
	retryLbl.Position = UDim2.fromOffset(34, 0)
	retryLbl.BackgroundTransparency = 1
	retryLbl.Font = Enum.Font.GothamBold
	retryLbl.TextSize = 10
	retryLbl.TextColor3 = Color3.fromRGB(220, 235, 255)

	local function refreshRetryVisual()
		local cnt = math.clamp(math.floor(tonumber(STATE.FullRetryCount) or CONFIG.FullServerRetryCount or 3), 1, 10)
		retryLbl.Text = string.format(_vn("Th~E1~BB~AD Join l~E1~BA~A1i SV Full: %dx (C~E1~BB~91 ~C4~91~E1~BB~8Bnh 0.5s)"), cnt)
	end
	refreshRetryVisual()

	retryMinusBtn.Activated:Connect(function()
		STATE.FullRetryCount = math.clamp((tonumber(STATE.FullRetryCount) or 3) - 1, 1, 10)
		STATE.FullRetryAttempt = 0
		savePersistentState()
		refreshRetryVisual()
	end)

	retryPlusBtn.Activated:Connect(function()
		STATE.FullRetryCount = math.clamp((tonumber(STATE.FullRetryCount) or 3) + 1, 1, 10)
		savePersistentState()
		refreshRetryVisual()
	end)

	local probeBtn = Instance.new("TextButton", panel)
	probeBtn.Size = UDim2.new(0.32, -8, 0, 24)
	probeBtn.Position = UDim2.fromOffset(8, 284)
	probeBtn.BackgroundColor3 = Color3.fromRGB(70, 62, 118)
	probeBtn.Font = Enum.Font.GothamBold
	probeBtn.TextSize = 10
	probeBtn.TextColor3 = Color3.new(1, 1, 1)
	probeBtn.Text = "COPY LOG"
	Instance.new("UICorner", probeBtn).CornerRadius = UDim.new(0, 6)

	local resetVisBtn = Instance.new("TextButton", panel)
	resetVisBtn.Size = UDim2.new(0.68, -14, 0, 24)
	resetVisBtn.Position = UDim2.new(0.32, 6, 0, 284)
	resetVisBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	resetVisBtn.Font = Enum.Font.Gotham
	resetVisBtn.TextSize = 10
	resetVisBtn.TextColor3 = Color3.fromRGB(210, 220, 235)
	resetVisBtn.Text = _vn("T~E1~BB~B1 x~C3~B3a SV (2p30): 02:30")
	Instance.new("UICorner", resetVisBtn).CornerRadius = UDim.new(0, 6)

	hopHydraBtn.Activated:Connect(function()
		if STATE.Enabled then
			stopCycle()
		else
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

	storeFruitBtn.Activated:Connect(function()
		STATE.AutoStoreFruit = not STATE.AutoStoreFruit
		if STATE.AutoStoreFruit then
			table.clear(STATE.SkippedFruitTools)
			table.clear(STATE.FruitRetryCounts)
			STATE.LastFruitScanAt = -10
			STATE.Status = _vn("Auto C~E1~BA~A5t Fruit: ON (Nh~E1~BA~ADn Fruit l~C3~A0 t~E1~BB~B1 b~E1~BB~8F v~C3~B4 kho ~C4~91~E1~BB~93)")
			local fTool = findStorableFruitTool()
			if fTool then
				startAutoStoreFruitAsync(fTool)
			end
		else
			STATE.Status = _vn("Auto C~E1~BA~A5t Fruit: OFF")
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
		STATE.LastVisitedClearEpoch = os.time()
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
		ResetVisBtn = resetVisBtn,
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
	local retryWait = CONFIG.FullRetryDelaySec or 0.50
	local maxRetries = math.clamp(math.floor(tonumber(STATE.FullRetryCount) or CONFIG.FullServerRetryCount or 3), 1, 10)
	local resName = tostring(teleportResult and teleportResult.Name or "Full")
	if teleportResult == Enum.TeleportResult.Flooded or string.find(string.lower(resName), "flood", 1, true) then
		local cool = math.max(CONFIG.FloodedCooldownSec or 3.5, retryWait + 1.5)
		STATE.NextJoinAt = os.clock() + cool
		STATE.Status = string.format(_vn("B~C3~A1o Flooded (Spam) -> T~E1~BB~B1 ngh~E1~BB~89 %.1fs r~E1~BB~93i Join ti~E1~BA~BFp..."), cool)
		return
	end
	STATE.NextJoinAt = os.clock() + retryWait
	if STATE.FullRetryJobId and STATE.FullRetryAttempt > 0 then
		STATE.Status = string.format(_vn("B~C3~A1o %s -> Ch~E1~BB~9D %.1fs th~E1~BB~AD l~E1~BA~A1i SV Full (%d/%d)..."), resName, retryWait, STATE.FullRetryAttempt, maxRetries)
	else
		STATE.Status = string.format(_vn("B~C3~A1o %s -> Ch~E1~BB~9D %.1fs Join ti~E1~BA~BFp..."), resName, retryWait)
	end
end))

-- Strict EXP / Gem reward notification watcher (only triggers on explicit Gem or EXP gain text!)
local pGuiWatch = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
if pGuiWatch then
	table.insert(STATE.Connections, pGuiWatch.DescendantAdded:Connect(function(desc)
		if STATE.Phase ~= "LOOTING" then
			return
		end
		if desc:IsA("TextLabel") then
			task.defer(function()
				if not desc or not desc.Parent or STATE.Phase ~= "LOOTING" then return end
				local low = string.lower(stripRichTags(desc.Text))
				local hasGemToast = string.find(low, "gem", 1, true) and (string.find(low, "earned", 1, true) or string.find(low, "+", 1, true) or string.find(low, "received", 1, true))
				local hasExpToast = string.find(low, "exp", 1, true) and (string.find(low, "earned", 1, true) or string.find(low, "+", 1, true) or string.find(low, "gained", 1, true) or string.find(low, "received", 1, true))
				if hasGemToast or hasExpToast then
					STATE.RewardSignalAt = os.clock()
				end
			end)
		end
	end))
end

-- Instant Auto Store Fruit watcher on Backpack.ChildAdded
local function bindFruitBackpackWatcher()
	local bp = LocalPlayer and LocalPlayer:FindFirstChild("Backpack")
	if bp then
		table.insert(STATE.Connections, bp.ChildAdded:Connect(function(child)
			if STATE.Stopped or not STATE.AutoStoreFruit then
				return
			end
			if child:IsA("Tool") then
				task.delay(0.35, function()
					if not STATE.Stopped and STATE.AutoStoreFruit and isPhysicalFruitTool(child) then
						startAutoStoreFruitAsync(child)
					end
				end)
			end
		end))
	end
end
bindFruitBackpackWatcher()
table.insert(STATE.Connections, LocalPlayer.CharacterAdded:Connect(function()
	task.delay(0.6, bindFruitBackpackWatcher)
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
