--[[ Sirius ]]
local _Z = {}
 _Z.Players = game:GetService("Players")
 _Z.RunService = game:GetService("RunService")
 _Z.UIS = game:GetService("UserInputService")
 _Z.Workspace = game:GetService("Workspace")
 _Z.HttpService = game:GetService("HttpService")
 _Z.Stats = game:GetService("Stats")
 _Z.TweenService = game:GetService("TweenService")
 _Z.SoundService = game:GetService("SoundService")
 _Z.ContentProvider = game:GetService("ContentProvider")

 _Z.env = (type(getgenv) == "function" and getgenv()) or _G
if _Z.env.SiriusUnload then pcall(_Z.env.SiriusUnload) end

 _Z.lp = _Z.Players.LocalPlayer
 
pcall(function() _Z.VIM = game:GetService("VirtualInputManager") end)
function  _Z.cam() return _Z.Workspace.CurrentCamera end

local killed, conns = false, {}
function  _Z.track(c) conns[#conns + 1] = c return c end

 _Z.CONST = {
	-- used only by Auto Prediction: a generic guess since this script can't know any specific game's real bullet speed
	AUTO_PROJECTILE_SPEED = 800,
	OWNER_NAMES = { "asherzx1lol" }, -- lowercase Roblox usernames that get the OWNER tag
	FOLDER = "Sirius",
}
 _Z.isOwner = false
for _, n in ipairs(_Z.CONST.OWNER_NAMES) do
	if _Z.lp.Name:lower() == n then _Z.isOwner = true end
end
 _Z.rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local ES, ED = Enum.EasingStyle, Enum.EasingDirection
local FB, FM = Enum.Font.GothamBold, Enum.Font.GothamMedium

----------------------------------------------------------------
-- Themes
----------------------------------------------------------------
do
	local c = _Z.rgb
	_Z.THEMES = { Sirius = { a = c(31, 26, 25), b = c(31, 26, 25), accent = c(240, 188, 104), accent2 = c(247, 204, 130),
		over = { top = c(31, 26, 25), card = c(37, 31, 30), rail = c(39, 33, 31), ctrl = c(49, 42, 39), ctrlHi = c(68, 59, 54), line = c(55, 47, 43),
			text = c(240, 236, 232), muted = c(152, 141, 134), ink = c(30, 23, 16), bad = c(238, 110, 100) } } }
end
function  _Z.derive(d)
	local r = { a = d.a, b = d.b, accent = d.accent, accent2 = d.accent2, white = WHITE, onAccent = d.over.ink,
		good = _Z.rgb(120, 214, 140), warn = _Z.rgb(250, 190, 80), rimTop = d.over.line, rimBot = d.over.line }
	for k, v in pairs(d.over) do r[k] = v end
	return r
end
function  _Z.hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end

----------------------------------------------------------------
-- State - on purpose, nothing is bound and nothing is enabled by default
----------------------------------------------------------------
 _Z.BODY_PARTS = { "Head", "HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso", "LeftUpperArm", "RightUpperArm",
	"LeftUpperLeg", "RightUpperLeg", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Closest" }
 _Z.TOAST_POS = { "Top Right", "Top Left", "Top Center", "Bottom Right", "Bottom Left", "Bottom Center" }
 _Z.GUN_PRESETS = { "Custom", "Pistol", "SMG", "Rifle", "Shotgun", "Sniper" }
-- radius-only presets: a generic script has no reliable way to detect which tool/weapon is equipped
-- across arbitrary games, so these just set a sensible Silent FOV radius for that weapon's typical range.
_Z.GUN_PRESET_RADIUS = { Pistol = 90, SMG = 120, Rifle = 160, Shotgun = 60, Sniper = 260 }
 _Z.KN = { OFF = "Off", SKIP = "Skip knife holders", PAUSE = "Pause if I hold knife" }
_Z.KN.LIST = { _Z.KN.OFF, _Z.KN.SKIP, _Z.KN.PAUSE }
 _Z.BOX_STYLES = { "Off", "Full", "Corner" }
 _Z.TRACER_FROM = { "Bottom", "Center", "Mouse" }

 _Z.TRIG = {
	PARTS = { "Any Part", "Head", "Torso", "UpperTorso", "LowerTorso", "HumanoidRootPart",
		"Arms (both)", "Left Arm", "LeftUpperArm", "LeftLowerArm", "LeftHand", "Right Arm", "RightUpperArm", "RightLowerArm", "RightHand",
		"Legs (both)", "Left Leg", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Right Leg", "RightUpperLeg", "RightLowerLeg", "RightFoot",
		"Limbs (all)" },
	GROUPS = {},
}
do
	local function set(...) local t = {} for _, n in ipairs({ ... }) do t[n] = true end return t end
	local function union(...) local t = {} for _, g in ipairs({ ... }) do for k in pairs(g) do t[k] = true end end return t end
	local G = _Z.TRIG.GROUPS
	G["Head"] = set("Head")
	G["Torso"] = set("UpperTorso", "LowerTorso", "Torso")
	G["UpperTorso"] = set("UpperTorso", "Torso")
	G["LowerTorso"] = set("LowerTorso", "Torso")
	G["HumanoidRootPart"] = set("HumanoidRootPart")
	G["Left Arm"] = set("LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm")
	G["Right Arm"] = set("RightUpperArm", "RightLowerArm", "RightHand", "Right Arm")
	G["Left Leg"] = set("LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg")
	G["Right Leg"] = set("RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg")
	for _, side in ipairs({ "Left", "Right" }) do
		for _, seg in ipairs({ "UpperArm", "LowerArm", "Hand" }) do G[side .. seg] = set(side .. seg, side .. " Arm") end
		for _, seg in ipairs({ "UpperLeg", "LowerLeg", "Foot" }) do G[side .. seg] = set(side .. seg, side .. " Leg") end
	end
	G["Arms (both)"] = union(G["Left Arm"], G["Right Arm"])
	G["Legs (both)"] = union(G["Left Leg"], G["Right Leg"])
	G["Limbs (all)"] = union(G["Arms (both)"], G["Legs (both)"])
end
function _Z.TRIG.match(sel, partName)
	if sel == "Any Part" then return true end
	local g = _Z.TRIG.GROUPS[sel]
	if g then return g[partName] == true end
	return partName == sel
end
 _Z.HBE_PARTS = { "Auto" }
for _, n in ipairs(_Z.TRIG.PARTS) do if n ~= "Any Part" then _Z.HBE_PARTS[#_Z.HBE_PARTS + 1] = n end end

 _Z.PRIORITY = { "Crosshair", "Distance", "Health" }
 _Z.DEFAULTS = {
	aimBind2 = false, aimPriority = "Crosshair", aimMarker = false, trigHit = { "Head", "Torso", "Arms", "Legs", "Root" },
	fogOn = false, fogEnd = 1000, fogColor = { 190, 170, 150 }, lightOn = false, brightness = 2, exposure = 0, clockTime = 14, camFovOn = false, camFov = 90,
	-- Aimlock: enabled is OFF and no key is bound; you arm it yourself from the menu
	aimEnabled = true, aimBind = "Mouse:2", aimMode = "Hold", aimPart = "Head", aimType = "Camera", aimSticky = true,
	aimDistance = 350, aimFovOnly = true, aimWallCheck = true, aimHitChance = 100,
	aimPredict = true, aimAutoPredict = false, aimPredictX = 0.135, aimPredictY = 0.135, aimPredictZ = 0.135,
	aimCamSmoothX = 0.08, aimCamSmoothY = 0.08, aimMouseSmoothX = 0.08, aimMouseSmoothY = 0.08, aimMouseSens = 1,
	fovSpin = false, fovConstrain = false,
	-- Silent Aim: separate FOV/part/sticky from the Aimbot above, and no camera movement at all
	saOn = false, saBind = false, saSticky = true, saSpoofMouse = false, saPart = "Head", saHitChance = 100,
	saFovOnly = true, saFovRadius = 140, saGunPreset = "Custom", saFovSpin = false, saFovConstrain = false,
	teamCheck = true, ignoreFriends = true, knockCheck = true, knockStates = false,
	trigOn = true, trigBind = "Key:LeftAlt", trigHold = true, trigPart = "Any Part", trigDist = 350, trigDelay = 40, trigRate = 16,
	trigWallCheck = true, trigTeamCheck = false, trigKnifeMode = "Off", trigFFCheck = false, trigDownCheck = false,
	hbeOn = false, hbePart = "Auto", hbeSize = 8, hbeTransp = 0.6, hbeDist = 400, hbeOutline = true, hbeTint = false, hbeColor = { 255, 85, 95 },
	fovOn = false, fovRadius = 120, fovColor = { 255, 255, 255 }, fovTbColor = false,
	espOn = false, espBind = "Key:V", espBoxStyle = "Full", espFill = false, espFillAlpha = 0.12, espName = true, espDist = true,
	espHealth = true, espHpText = false, espTool = false, espSkeleton = false, espTracer = false, espTracerFrom = "Bottom",
	espChams = false, espTeamColor = false, espTeamCheck = false, espMaxDist = 1500, espTextSize = 13,
	espBoxColor = { 255, 85, 95 }, espNameColor = { 255, 255, 255 }, espDistColor = { 175, 195, 235 }, espTracerColor = { 255, 255, 255 },
	espSkelColor = { 255, 255, 255 }, espChamFill = { 255, 85, 95 }, espChamOutline = { 255, 255, 255 },
	-- the menu-open key is the one exception: with no key bound at all you could never reach the menu again after closing it
	menuBind = "Key:F3", lockUi = false, layout = "Landscape", uiScale = 1, theme = "Sirius", hud = false, chip = true,
	toasts = true, toastPos = "Bottom Right", toastDur = 3, toastMax = 5, sfxOn = true,
	wsOn = false, wsMode = "Toggle", wsBind = "Key:Z", wsValue = 50,
	jpOn = false, jpMode = "Toggle", jpBind = "Key:X", jpValue = 80, afkOn = false,
	flyOn = false, flyMode = "Toggle", flyBind = "Key:F", flySpeed = 60,
	orbitOn = false, orbitMode = "Toggle", orbitBind = "Key:G", orbitRadius = 12, orbitSpeed = 2, orbitHeight = 3, orbitDist = 500, orbitFovOnly = false, orbitPart = "HumanoidRootPart",
	btpOn = false, btpBind = false, btpTime = 140, btpOffset = 6, btpFovOnly = false, btpPart = "HumanoidRootPart", -- Bullet TP has no range cap: it works on the closest valid target in any range
	whitelist = {},
}
 _Z.RANGE = {
	fogEnd = { 50, 5000 }, brightness = { 0, 10 }, exposure = { -3, 3 }, clockTime = { 0, 24 }, camFov = { 40, 120 },
	aimDistance = { 20, 2000 }, aimHitChance = { 1, 100 }, aimPredictX = { 0, 1 }, aimPredictY = { 0, 1 }, aimPredictZ = { 0, 1 },
	aimCamSmoothX = { 0, 1 }, aimCamSmoothY = { 0, 1 }, aimMouseSmoothX = { 0, 1 }, aimMouseSmoothY = { 0, 1 }, aimMouseSens = { 0.1, 4 },
	saFovRadius = { 20, 600 }, saHitChance = { 1, 100 },
	trigDist = { 10, 1500 }, trigDelay = { 0, 300 }, trigRate = { 1, 500 },
	hbeSize = { 2, 40 }, hbeTransp = { 0, 1 }, hbeDist = { 50, 1500 },
	fovRadius = { 20, 600 }, espMaxDist = { 100, 3000 }, espFillAlpha = { 0, 1 }, espTextSize = { 10, 20 },
	wsValue = { 16, 300 }, jpValue = { 50, 500 }, uiScale = { 0.6, 1.2 }, toastDur = { 1, 8 }, toastMax = { 1, 8 },
	flySpeed = { 10, 500 }, orbitRadius = { 3, 60 }, orbitSpeed = { 0.2, 12 }, orbitHeight = { -10, 30 }, orbitDist = { 20, 2000 },
	btpTime = { 40, 600 }, btpOffset = { 2, 30 },
}
 _Z.LAY = { Landscape = { w = 900, h = 590 }, Portrait = { w = 580, h = 700 } }
function  _Z.inList(list, v) for _, x in ipairs(list) do if x == v then return true end end return false end

function  _Z.DEFAULTS_COPY()
	local out = {}
	for k, v in pairs(_Z.DEFAULTS) do
		if type(v) == "table" then
			local c = {}
			for a, b in pairs(v) do c[a] = b end
			out[k] = c
		else
			out[k] = v
		end
	end
	return out
end
 _Z.S = _Z.DEFAULTS_COPY()
function  _Z.col(t) return Color3.fromRGB(t[1], t[2], t[3]) end
function  _Z.tcol(c) return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } end

----------------------------------------------------------------
-- Config files - manual profiles only. Nothing auto-saves or auto-loads: every
-- execute starts from these defaults, and a run that's closed and started again
-- never carries over state you didn't explicitly save to a named profile.
----------------------------------------------------------------
local FOLDER = _Z.CONST.FOLDER
 _Z.hasFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
function  _Z.ensureFolder()
	if type(isfolder) == "function" and type(makefolder) == "function" then
		pcall(function() if not isfolder(FOLDER) then makefolder(FOLDER) end end)
	end
end
function  _Z.cfgPath(n) return FOLDER .. "/" .. n .. ".json" end
function  _Z.sanitize(n)
	local s = tostring(n or ""):gsub("[^%w _%-]", "")
	s = s:match("^%s*(.-)%s*$") or ""
	return s:sub(1, 32)
end
function  _Z.snapshot()
	local out = {}
	for k, v in pairs(_Z.S) do if k ~= "whitelist" then out[k] = v end end
	local wl = {}
	for id in pairs(_Z.S.whitelist) do wl[#wl + 1] = id end
	table.sort(wl)
	out.whitelist = wl
	return out
end
function  _Z.applyCfg(t)
	for k, def in pairs(_Z.DEFAULTS) do
		local v = t[k]
		if k == "whitelist" then
			_Z.S.whitelist = {}
			if type(v) == "table" then for _, id in ipairs(v) do _Z.S.whitelist[tostring(id)] = true end end
		elseif k == "trigHit" then
			if type(v) == "table" then
				local l = {}
				for _, n in ipairs({ "Head", "Torso", "Arms", "Legs", "Root" }) do if _Z.inList(v, n) then l[#l + 1] = n end end
				_Z.S.trigHit = l
			end
		elseif k == "saBind" or k == "aimBind2" or k == "aimBind" or k == "trigBind" or k == "espBind" or k == "wsBind" or k == "jpBind" or k == "flyBind" or k == "orbitBind" or k == "btpBind" then
			_Z.S[k] = (type(v) == "string" and v) or false
		elseif type(v) == type(def) then
			if type(def) == "table" then
				if #v >= 3 and tonumber(v[1]) and tonumber(v[2]) and tonumber(v[3]) then
					_Z.S[k] = { math.clamp(v[1], 0, 255), math.clamp(v[2], 0, 255), math.clamp(v[3], 0, 255) }
				end
			elseif type(def) == "number" then
				local r = _Z.RANGE[k]
				_Z.S[k] = r and math.clamp(v, r[1], r[2]) or v
			else
				_Z.S[k] = v
			end
		end
	end
	if not _Z.inList(_Z.BODY_PARTS, _Z.S.aimPart) then _Z.S.aimPart = "Head" end
	if not _Z.inList(_Z.BODY_PARTS, _Z.S.saPart) then _Z.S.saPart = "Head" end
	if _Z.S.aimType ~= "Camera" and _Z.S.aimType ~= "Mouse" then _Z.S.aimType = "Camera" end
	if not _Z.inList(_Z.GUN_PRESETS, _Z.S.saGunPreset) then _Z.S.saGunPreset = "Custom" end
	if not _Z.inList(_Z.BODY_PARTS, _Z.S.orbitPart) then _Z.S.orbitPart = "HumanoidRootPart" end
	if not _Z.inList(_Z.BODY_PARTS, _Z.S.btpPart) then _Z.S.btpPart = "HumanoidRootPart" end
	if _Z.S.trigPart == "Closest" then _Z.S.trigPart = "Any Part" end
	if not _Z.inList(_Z.TRIG.PARTS, _Z.S.trigPart) then _Z.S.trigPart = "Any Part" end
	if not _Z.inList(_Z.HBE_PARTS, _Z.S.hbePart) then _Z.S.hbePart = "Auto" end
	if not _Z.inList(_Z.BOX_STYLES, _Z.S.espBoxStyle) then _Z.S.espBoxStyle = "Full" end
	if not _Z.inList(_Z.TRACER_FROM, _Z.S.espTracerFrom) then _Z.S.espTracerFrom = "Bottom" end
	if not _Z.inList(_Z.TOAST_POS, _Z.S.toastPos) then _Z.S.toastPos = "Bottom Right" end
	for _, mk in ipairs({ "aimMode", "wsMode", "jpMode", "flyMode", "orbitMode" }) do
		if _Z.S[mk] ~= "Toggle" and _Z.S[mk] ~= "Hold" then _Z.S[mk] = "Toggle" end
	end
	if _Z.S.layout ~= "Landscape" and _Z.S.layout ~= "Portrait" then _Z.S.layout = "Landscape" end
	_Z.S.theme = "Sirius"
	if not _Z.inList(_Z.PRIORITY, _Z.S.aimPriority) then _Z.S.aimPriority = "Crosshair" end
	if not _Z.inList(_Z.KN.LIST, _Z.S.trigKnifeMode) then _Z.S.trigKnifeMode = _Z.KN.OFF end
	if type(_Z.S.menuBind) ~= "string" then _Z.S.menuBind = "Key:F3" end
end
function  _Z.listCfgs()
	local names = {}
	if type(listfiles) == "function" then
		_Z.ensureFolder()
		local ok, files = pcall(listfiles, FOLDER)
		if ok and type(files) == "table" then
			for _, f in ipairs(files) do
				local n = tostring(f):match("([^/\\]+)%.json$")
				if n then names[#names + 1] = n end
			end
		end
	end
	table.sort(names, function(a, b) return a:lower() < b:lower() end)
	return names
end

----------------------------------------------------------------
-- Targeting helpers
----------------------------------------------------------------
 _Z.friendCache = {}
function  _Z.queryFriend(p)
	if p == _Z.lp or _Z.friendCache[p.UserId] ~= nil then return end
	_Z.friendCache[p.UserId] = false
	task.spawn(function()
		local ok, r = pcall(_Z.lp.IsFriendsWith, _Z.lp, p.UserId)
		if ok then _Z.friendCache[p.UserId] = (r == true) end
	end)
end
function  _Z.isWhitelisted(p) return p ~= nil and _Z.S.whitelist[tostring(p.UserId)] == true end
function  _Z.aliveChar(ch)
	if not ch or not ch.Parent then return false end
	local h = ch:FindFirstChildOfClass("Humanoid")
	return h ~= nil and ch:FindFirstChild("HumanoidRootPart") ~= nil and h.Health > 0
end

 
do
	local KNOCK_NAMES = {}
	for _, n in ipairs({ "ko", "knocked", "knockedout", "knockout", "downed", "isdown", "isdowned", "isknocked", "ragdolled", "incapacitated" }) do
		KNOCK_NAMES[n] = true
	end
	local KNOCK_STATES = {}
	for _, n in ipairs({ "Ragdoll", "FallingDown", "PlatformStanding" }) do
		local ok, v = pcall(function() return Enum.HumanoidStateType[n] end)
		if ok and v then KNOCK_STATES[v] = true end
	end
	local cache = setmetatable({}, { __mode = "k" })
	local function flagged(name) return KNOCK_NAMES[(tostring(name):lower():gsub("[^%w]", ""))] == true end
	local function scanValues(parent)
		for _, o in ipairs(parent:GetChildren()) do
			if o:IsA("BoolValue") and o.Value and flagged(o.Name) then return true end
		end
		return false
	end
	local function scanAttrs(inst)
		for k, v in pairs(inst:GetAttributes()) do
			if v == true and flagged(k) then return true end
		end
		return false
	end
	_Z.isKnocked = function(ch, withStates)
		if not ch then return false end
		local now = os.clock()
		local c = cache[ch]
		if c and c.s == withStates and now - c.t < 0.1 then return c.v end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local v = false
		if withStates and hum and (hum.PlatformStand or KNOCK_STATES[hum:GetState()]) then v = true end
		if not v then v = scanAttrs(ch) end
		if not v and hum then v = scanAttrs(hum) end
		if not v then v = scanValues(ch) end
		if not v then
			local be = ch:FindFirstChild("BodyEffects")
			if be then v = scanValues(be) end
		end
		cache[ch] = { t = now, v = v, s = withStates }
		return v
	end
end
function  _Z.validTarget(p)
	if not p or p == _Z.lp then return false end
	if _Z.isWhitelisted(p) then return false end
	if _Z.S.ignoreFriends and _Z.friendCache[p.UserId] then return false end
	if _Z.S.teamCheck and p.Team ~= nil and p.Team == _Z.lp.Team then return false end
	if not _Z.aliveChar(p.Character) then return false end
	if _Z.S.knockCheck and _Z.isKnocked(p.Character, _Z.S.knockStates) then return false end
	return true
end

 _Z.ALIAS = {
	UpperTorso = { "UpperTorso", "Torso" }, LowerTorso = { "LowerTorso", "Torso" }, Torso = { "Torso", "UpperTorso" },
	LeftUpperArm = { "LeftUpperArm", "Left Arm" }, RightUpperArm = { "RightUpperArm", "Right Arm" },
	LeftUpperLeg = { "LeftUpperLeg", "Left Leg" }, RightUpperLeg = { "RightUpperLeg", "Right Leg" },
	["Left Arm"] = { "Left Arm", "LeftUpperArm" }, ["Right Arm"] = { "Right Arm", "RightUpperArm" },
	["Left Leg"] = { "Left Leg", "LeftUpperLeg" }, ["Right Leg"] = { "Right Leg", "RightUpperLeg" },
}
function  _Z.partFor(char, name, ref)
	if name == "Closest" then
		local c = _Z.cam()
		local best, bd = nil, math.huge
		for _, p in ipairs(char:GetChildren()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				local sp, on = c:WorldToViewportPoint(p.Position)
				if on and sp.Z > 0 then
					local d = (Vector2.new(sp.X, sp.Y) - ref).Magnitude
					if d < bd then bd, best = d, p end
				end
			end
		end
		return best or char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	end
	for _, n in ipairs(_Z.ALIAS[name] or { name }) do
		local f = char:FindFirstChild(n)
		if f and f:IsA("BasePart") then return f end
	end
	return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end
function  _Z.visibleFromCam(part, char)
	local c = _Z.cam()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { _Z.lp.Character }
	local res = _Z.Workspace:Raycast(c.CFrame.Position, part.Position - c.CFrame.Position, rp)
	return res == nil or res.Instance:IsDescendantOf(char)
end
function  _Z.localRoot() return _Z.lp.Character and _Z.lp.Character:FindFirstChild("HumanoidRootPart") end
function  _Z.acquireFor(distKey, fovOnlyKey, partKey)
	local lr = _Z.localRoot()
	if not lr then return nil end
	local c, m = _Z.cam(), _Z.UIS:GetMouseLocation()
	local best, bd = nil, math.huge
	for _, p in ipairs(_Z.Players:GetPlayers()) do
		if _Z.validTarget(p) then
			local ch = p.Character
			if (ch.HumanoidRootPart.Position - lr.Position).Magnitude <= _Z.S[distKey] then
				local part = _Z.partFor(ch, _Z.S[partKey], m)
				if part then
					local sp, on = c:WorldToViewportPoint(part.Position)
					if on and sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - m).Magnitude
						local score = d
						if distKey == "aimDistance" and _Z.S.aimPriority == "Distance" then score = (part.Position - lr.Position).Magnitude end
						if distKey == "aimDistance" and _Z.S.aimPriority == "Health" then local h = ch:FindFirstChildOfClass("Humanoid") score = h and h.Health or math.huge end
						if score < bd and (not _Z.S[fovOnlyKey] or d <= _Z.S.fovRadius) then
							bd, best = score, ch
						end
					end
				end
			end
		end
	end
	return best
end
function  _Z.acquire() return _Z.acquireFor("aimDistance", "aimFovOnly", "aimPart") end
function  _Z.rollHit(chanceKey)
	local chance = _Z.S[chanceKey] or 100
	if chance >= 100 then return true end
	return math.random(1, 100) <= chance
end
-- clamps a screen point to the edge of a circle of the given radius centered on m, if it falls outside it
function  _Z.fovClampPoint(point, m, radius)
	local off = point - m
	local d = off.Magnitude
	if d <= radius or d < 0.001 then return point end
	return m + off * (radius / d)
end
function  _Z.acquireSilent()
	local c, m = _Z.cam(), _Z.UIS:GetMouseLocation()
	local best, bd = nil, math.huge
	for _, p in ipairs(_Z.Players:GetPlayers()) do
		if _Z.validTarget(p) then
			local ch = p.Character
			local part = _Z.partFor(ch, _Z.S.saPart, m)
			if part then
				local sp, on = c:WorldToViewportPoint(part.Position)
				if on and sp.Z > 0 then
					local d = (Vector2.new(sp.X, sp.Y) - m).Magnitude
					if d < bd and (not _Z.S.saFovOnly or d <= _Z.S.saFovRadius) then bd, best = d, ch end
				end
			end
		end
	end
	return best
end
function  _Z.acquireAny(fovOnlyKey, partKey)
	-- same targeting as acquireFor, but with no distance cap at all: used by Bullet TP so it works at any range
	local c, m = _Z.cam(), _Z.UIS:GetMouseLocation()
	local best, bd = nil, math.huge
	for _, p in ipairs(_Z.Players:GetPlayers()) do
		if _Z.validTarget(p) then
			local ch = p.Character
			local part = _Z.partFor(ch, _Z.S[partKey], m)
			if part then
				local sp, on = c:WorldToViewportPoint(part.Position)
				if on and sp.Z > 0 then
					local d = (Vector2.new(sp.X, sp.Y) - m).Magnitude
					if d < bd and (not _Z.S[fovOnlyKey] or d <= _Z.S.fovRadius) then
						bd, best = d, ch
					end
				end
			end
		end
	end
	return best
end

----------------------------------------------------------------
-- Skin system
----------------------------------------------------------------
 
local refreshAll, applyLayout, showMenu, unload, toast, flag, setTab, rebuildPlayers, rebuildCfgs, panicToggle
 
 _Z.Hooks = { list = {} }
 _Z.Auth = { ok = false }
 _Z.Skin = { cur = _Z.derive(_Z.THEMES.Sirius), items = {}, grads = {}, texts = {}, anim = nil }

function  _Z.new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
function  _Z.corner(o, r) return _Z.new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
function  _Z.pad(o, l, r, t, b) return _Z.new("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, r), PaddingTop = UDim.new(0, t), PaddingBottom = UDim.new(0, b) }, o) end
function  _Z.tw(o, props, t, style, dir)
	local x = _Z.TweenService:Create(o, TweenInfo.new(t or 0.18, style or ES.Quint, dir or ED.Out), props)
	x:Play()
	return x
end
 _Z._o = 0
function  _Z.ord() _Z._o += 1 return _Z._o end
function  _Z.resolve(role) if type(role) == "function" then return role() end return role end
function  _Z.skin(o, prop, role)
	o[prop] = _Z.Skin.cur[_Z.resolve(role)]
	_Z.Skin.items[#_Z.Skin.items + 1] = { o = o, p = prop, r = role }
	return o
end
function  _Z.skinGrad(g, fn)
	g.Color = fn(_Z.Skin.cur)
	_Z.Skin.grads[#_Z.Skin.grads + 1] = { o = g, fn = fn }
	return g
end
function  _Z.skinText(l, fn)
	l.Text = fn(_Z.Skin.cur)
	_Z.Skin.texts[#_Z.Skin.texts + 1] = { o = l, fn = fn }
	return l
end
function  _Z.stroke(o, role, th)
	local s = _Z.new("UIStroke", { Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	_Z.skin(s, "Color", role or "line")
	return s
end
function  _Z.rim(o, th)
	local s = _Z.new("UIStroke", { Color = WHITE, Thickness = th or 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local g = _Z.new("UIGradient", { Rotation = 90 }, s)
	_Z.skinGrad(g, function(P) return ColorSequence.new(P.rimTop, P.rimBot) end)
	return s
end
function  _Z.txt(parent, props, role)
	props.BackgroundTransparency = 1
	props.Font = props.Font or FM
	props.TextSize = props.TextSize or 12
	local o = _Z.new("TextLabel", props, parent)
	_Z.skin(o, "TextColor3", role or "text")
	return o
end
function _Z.Skin.paint(final)
	local P = _Z.Skin.cur
	for i = #_Z.Skin.items, 1, -1 do
		local e = _Z.Skin.items[i]
		if e.o:IsDescendantOf(_Z.gui) then e.o[e.p] = P[_Z.resolve(e.r)] elseif final then table.remove(_Z.Skin.items, i) end
	end
	for _, g in ipairs(_Z.Skin.grads) do if g.o:IsDescendantOf(_Z.gui) then g.o.Color = g.fn(P) end end
	for _, t in ipairs(_Z.Skin.texts) do if t.o:IsDescendantOf(_Z.gui) then t.o.Text = t.fn(P) end end
end
function _Z.Skin.set(instant)
	local to = _Z.derive(_Z.THEMES.Sirius)
	if instant then
		for k, v in pairs(to) do _Z.Skin.cur[k] = v end
		_Z.Skin.anim = nil
		_Z.Skin.paint(true)
		return
	end
	local from = {}
	for k, v in pairs(_Z.Skin.cur) do from[k] = v end
	_Z.Skin.anim = { from = from, to = to, t0 = os.clock() }
end
function _Z.Skin.step()
	local a = _Z.Skin.anim
	if not a then return end
	local k = math.clamp((os.clock() - a.t0) / 0.5, 0, 1)
	local e = 1 - (1 - k) ^ 3
	for key, v in pairs(a.to) do _Z.Skin.cur[key] = a.from[key]:Lerp(v, e) end
	if k >= 1 then _Z.Skin.anim = nil end
	_Z.Skin.paint(k >= 1)
end
function  _Z.press(btn, baseRole, overRole)
	local sc = _Z.new("UIScale", {}, btn)
	_Z.track(btn.MouseButton1Down:Connect(function() _Z.tw(sc, { Scale = 0.96 }, 0.08) end))
	local function up() _Z.tw(sc, { Scale = 1 }, 0.22, ES.Back) end
	_Z.track(btn.MouseButton1Up:Connect(up))
	_Z.track(btn.MouseLeave:Connect(function()
		up()
		if baseRole then _Z.tw(btn, { BackgroundColor3 = _Z.Skin.cur[_Z.resolve(baseRole)] }, 0.15) end
	end))
	if overRole then _Z.track(btn.MouseEnter:Connect(function() _Z.tw(btn, { BackgroundColor3 = _Z.Skin.cur[_Z.resolve(overRole)] }, 0.15) end)) end
end
----------------------------------------------------------------
-- GUI root + window
----------------------------------------------------------------
function _Z.sfx() end
do
	local pg = _Z.lp:WaitForChild("PlayerGui")
	_Z.guiParent = pg
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then _Z.guiParent = h end
	end
	for _, parent in ipairs({ pg, _Z.guiParent }) do
		local old = parent:FindFirstChild("SiriusGui") or parent:FindFirstChild("SiriusV4Gui")
		if old then old:Destroy() end
	end
end
_Z.gui = _Z.new("ScreenGui", { Name = "SiriusGui", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 }, _Z.guiParent)
_Z.layer = _Z.new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, _Z.gui)
_Z.W, _Z.H = 690, 650

function _Z.fitK()
	local vp = _Z.cam().ViewportSize
	return math.min(1, (vp.X - 30) / _Z.W, (vp.Y - 60) / _Z.H)
end

_Z.shell = _Z.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, _Z.W, 0, _Z.H), BackgroundTransparency = 1 }, _Z.layer)
_Z.shellScale = _Z.new("UIScale", { Scale = _Z.fitK() }, _Z.shell)
-- soft amber glow around the window
_Z.glows = {}
for i = 1, 6 do
	local g = _Z.new("Frame", { Position = UDim2.new(0, -i * 3, 0, -i * 3), Size = UDim2.new(1, i * 6, 1, i * 6), BackgroundTransparency = 1, Visible = false }, _Z.shell)
	_Z.corner(g, 16 + i * 3)
	local st = _Z.new("UIStroke", { Thickness = 3, Transparency = 0.83 + i * 0.026 }, g)
	_Z.skin(st, "Color", "accent")
	_Z.glows[i] = g
end
_Z.main = _Z.new("CanvasGroup", { Size = UDim2.new(1, 0, 1, 0), BorderSizePixel = 0, Visible = false, GroupTransparency = 1 }, _Z.shell)
_Z.skin(_Z.main, "BackgroundColor3", "a")
_Z.corner(_Z.main, 16)
_Z.stroke(_Z.main, "line", 1)

function _Z.mouseIn(gui)
	local m = _Z.UIS:GetMouseLocation()
	local p, s = gui.AbsolutePosition - _Z.layer.AbsolutePosition, gui.AbsoluteSize
	return m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y
end
function _Z.overMain()
	return (_Z.main.Visible and _Z.mouseIn(_Z.main)) or (_Z.popup and _Z.mouseIn(_Z.popup.frame)) or false
end

----------------------------------------------------------------
-- Pixel icons: every "#" is one dot, horizontal runs are merged into single frames
----------------------------------------------------------------
_Z.ICONS = {
	crosshair = { "........##........", "........##........", "......######......", "....##########....", "...###..##..###...", "..###...##...###..", "..##..........##..", "..##..........##..", "######..##..######", "######..##..######", "..##..........##..", "..##..........##..", "..###...##...###..", "...###..##..###...", "....##########....", "......######......", "........##........", "........##........" },
	bolt = { "..........###.....", ".........###......", "........###.......", ".......####.......", "......####........", ".....####.........", "....##########....", "...###########....", "..###########.....", "........####......", ".......####.......", "......####........", "......###.........", ".....###..........", ".....##...........", "....##............" },
	brush = { "...............##.", "..............####", ".............#####", "............#####.", "...........#####..", "......##..#####...", ".....####.####....", "......#######.....", ".......#####......", "........####......", "...####..##.......", "..######..........", ".########.........", ".########.........", "########..........", "######............" },
	person = { "......######......", ".....########.....", ".....########.....", ".....########.....", ".....########.....", "......######......", ".......####.......", "..................", ".....########.....", "...############...", "..##############..", ".################.", ".################.", ".################." },
	eye = { "......######......", "....##########....", "..####......####..", ".###...####...###.", "###...######...###", "##....######....##", "###...######...###", ".###...####...###.", "..####......####..", "....##########....", "......######......" },
	forward = { "##......##........", "####....####......", "######..######....", "########.########.", "##################", "########.########.", "######..######....", "####....####......", "##......##........" },
	folder = { "..######..........", ".########.........", ".##################", ".#################", ".#################", ".#################", ".#################", ".#################", ".#################", ".#################", "..###############." },
	search = { "...####.....", ".##....##...", ".#......#...", "#........#..", "#........#..", "#........#..", ".#......#...", ".##....##...", "...######...", "........###.", ".........###", "..........##" },
	sliders = { "..........###.....", "..........#.#.....", "###########.#.####", "..........#.#.....", "..........###.....", "..................", ".....###..........", ".....#.#..........", "######.#.#########", ".....#.#..........", ".....###.........." },
	close = { "##.......##", "###.....###", ".###...###.", "..###.###..", "...#####...", "....###....", "...#####...", "..###.###..", ".###...###.", "###.....###", "##.......##" },
}
function _Z.pixels(parent, w, h, px, isOn, role)
	local parts = {}
	for y = 1, h do
		local x = 1
		while x <= w do
			if isOn(x, y) then
				local x2 = x
				while x2 < w and isOn(x2 + 1, y) do x2 += 1 end
				local f = _Z.new("Frame", { Position = UDim2.new(0, (x - 1) * px, 0, (y - 1) * px), Size = UDim2.new(0, (x2 - x + 1) * px, 0, px), BorderSizePixel = 0 }, parent)
				_Z.skin(f, "BackgroundColor3", role)
				parts[#parts + 1] = f
				x = x2 + 1
			else
				x += 1
			end
		end
	end
	return parts
end
function _Z.icon(parent, name, pos, role)
	local rows = _Z.ICONS[name]
	local w = #rows[1]
	local holder = _Z.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.new(0, w, 0, #rows), BackgroundTransparency = 1 }, parent)
	local parts = _Z.pixels(holder, w, #rows, 1, function(x, y) return rows[y]:sub(x, x) == "#" end, role)
	return holder, parts
end
-- the logo: an amber sun cut by a dune line
function _Z.logo(parent, size, pos)
	local holder = _Z.new("Frame", { Position = pos, Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1 }, parent)
	local n = 32
	_Z.pixels(holder, n, n, size / n, function(x, y)
		local dx, dy = x - 16.5, y - 16.5
		if dx * dx + dy * dy > 250 then return false end
		return math.abs(y - (19 + 4 * math.sin((x + 2) / n * math.pi * 1.7))) > 2.2
	end, "accent")
	return holder
end

----------------------------------------------------------------
-- Popup (dropdowns + colour picker), lives on the screen layer
----------------------------------------------------------------
_Z.popup = nil
function _Z.closeModal()
	local p = _Z.popup
	if not p then return end
	_Z.popup = nil
	_Z.activeDrag = nil
	p.catch:Destroy()
end
function _Z.openPopup(anchor, width, height)
	_Z.closeModal()
	local catch = _Z.new("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 50 }, _Z.layer)
	local k = _Z.shellScale.Scale
	local ap, as, ls = anchor.AbsolutePosition - _Z.layer.AbsolutePosition, anchor.AbsoluteSize, _Z.layer.AbsoluteSize
	local x = math.clamp(ap.X + as.X - width * k, 4, math.max(4, ls.X - width * k - 4))
	local y = ap.Y + as.Y + 4
	if y + height * k > ls.Y - 4 then y = math.max(4, ap.Y - height * k - 4) end
	local frame = _Z.new("TextButton", { Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, width, 0, height), Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 2 }, catch)
	_Z.new("UIScale", { Scale = k }, frame)
	_Z.skin(frame, "BackgroundColor3", "card")
	_Z.corner(frame, 8)
	_Z.stroke(frame, "line", 1)
	_Z.popup = { catch = catch, frame = frame }
	_Z.track(catch.MouseButton1Click:Connect(function() _Z.closeModal() end))
	return frame
end

----------------------------------------------------------------
-- Widgets
----------------------------------------------------------------
_Z.refreshers = {}
function _Z.reg(f) _Z.refreshers[#_Z.refreshers + 1] = f f() end
_Z.listening = nil
function _Z.bindText(s)
	if not s then return "None" end
	local k, n = s:match("^(%w+):(.+)$")
	if k == "Mouse" then return "Mouse " .. n end
	local short = { LeftAlt = "Alt", RightAlt = "R Alt", LeftControl = "Ctrl", RightControl = "R Ctrl", LeftShift = "Shift", RightShift = "R Shift" }
	return short[n] or n or s
end
function _Z.serialize(i)
	if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode ~= Enum.KeyCode.Unknown then return "Key:" .. i.KeyCode.Name end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then return "Mouse:1" end
	if i.UserInputType == Enum.UserInputType.MouseButton2 then return "Mouse:2" end
	if i.UserInputType == Enum.UserInputType.MouseButton3 then return "Mouse:3" end
	return nil
end

function _Z.label(parent, text, size, pos, textSize, role, font, align)
	return _Z.txt(parent, { Size = size, Position = pos or UDim2.new(), Text = text, TextSize = textSize or 12, Font = font or FM,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, role or "text")
end
function _Z.box(parent, props, role, radius)
	props.BorderSizePixel = 0
	local f = _Z.new("Frame", props, parent)
	_Z.skin(f, "BackgroundColor3", role)
	if radius then _Z.corner(f, radius) end
	return f
end
function _Z.btnBase(parent, props, role, radius)
	props.BorderSizePixel = 0
	props.AutoButtonColor = false
	props.Text = props.Text or ""
	local b = _Z.new("TextButton", props, parent)
	if role then _Z.skin(b, "BackgroundColor3", role) else b.BackgroundTransparency = 1 end
	if radius then _Z.corner(b, radius) end
	return b
end

function _Z.row(card, h, query)
	local r = _Z.new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, LayoutOrder = _Z.ord() }, card.body)
	card.rows[#card.rows + 1] = { frame = r, q = (query or ""):lower() }
	return r
end

function _Z.switch(parent, pos, key, cb)
	local b = _Z.btnBase(parent, { AnchorPoint = Vector2.new(1, 0.5), Position = pos, Size = UDim2.new(0, 36, 0, 20) }, "ctrlHi", 10)
	local knob = _Z.box(b, { Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(0, 3, 0.5, -7) }, "white", 7)
	local function paint(anim)
		local on = _Z.S[key] and true or false
		local bg = _Z.Skin.cur[on and "accent" or "ctrlHi"]
		local p = on and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
		if anim then _Z.tw(b, { BackgroundColor3 = bg }, 0.18) _Z.tw(knob, { Position = p }, 0.18)
		else b.BackgroundColor3 = bg knob.Position = p end
	end
	_Z.track(b.MouseButton1Click:Connect(function()
		_Z.S[key] = not _Z.S[key]
		paint(true)
		if cb then cb(_Z.S[key]) end
	end))
	_Z.reg(function() paint(false) end)
	return b
end

function _Z.section(page, title, sub, col, master, cb)
	local frame = _Z.box(page.cols[col], { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = _Z.ord() }, "card", 10)
	_Z.stroke(frame, "line", 1)
	_Z.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
	local head = _Z.new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, LayoutOrder = 1 }, frame)
	_Z.label(head, title, UDim2.new(1, -70, 0, 16), UDim2.new(0, 14, 0, 11), 13, "text", FB)
	_Z.label(head, sub, UDim2.new(1, -70, 0, 14), UDim2.new(0, 14, 0, 29), 11, "muted")
	if master then _Z.switch(head, UDim2.new(1, -12, 0.5, 0), master, cb) end
	_Z.box(head, { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1) }, "line")
	local body = _Z.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, frame)
	_Z.pad(body, 14, 14, 8, 12)
	_Z.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	local card = { frame = frame, body = body, rows = {}, title = title:lower() }
	page.cards[#page.cards + 1] = card
	return card
end

function _Z.check(card, text, key, cb, colorKey)
	local r = _Z.row(card, 24, text)
	local hit = _Z.btnBase(r, { Size = UDim2.new(1, colorKey and -28 or 0, 1, 0) })
	local box = _Z.box(hit, { Size = UDim2.new(0, 15, 0, 15), Position = UDim2.new(0, 0, 0.5, -7) }, "card", 4)
	local edge = _Z.new("UIStroke", { Thickness = 1.3 }, box)
	local tick = _Z.new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, box)
	for _, s in ipairs({ { 5, 9, 5, 45 }, { 9, 7, 8, -48 } }) do
		_Z.box(tick, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, s[1], 0, s[2]), Size = UDim2.new(0, s[3], 0, 2), Rotation = s[4] }, "ink")
	end
	local lbl = _Z.label(hit, text, UDim2.new(1, -24, 1, 0), UDim2.new(0, 24, 0, 0))
	local function paint()
		local on = _Z.S[key] and true or false
		box.BackgroundColor3 = _Z.Skin.cur[on and "white" or "card"]
		edge.Color = _Z.Skin.cur[on and "white" or "ctrlHi"]
		tick.Visible = on
		lbl.TextColor3 = _Z.Skin.cur[on and "text" or "muted"]
	end
	_Z.track(hit.MouseButton1Click:Connect(function()
		_Z.S[key] = not _Z.S[key]
		paint()
		if cb then cb(_Z.S[key]) end
	end))
	_Z.reg(paint)
	if colorKey then
		local sw = _Z.btnBase(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 18, 0, 14) }, "white", 4)
		_Z.reg(function() sw.BackgroundColor3 = _Z.col(_Z.S[colorKey]) end)
		_Z.track(sw.MouseButton1Click:Connect(function() _Z.openColorPicker(sw, colorKey) end))
	end
end

function _Z.colorRow(card, text, key)
	local r = _Z.row(card, 24, text)
	_Z.label(r, text, UDim2.new(1, -40, 1, 0))
	local sw = _Z.btnBase(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 28, 0, 16) }, "white", 4)
	_Z.reg(function() sw.BackgroundColor3 = _Z.col(_Z.S[key]) end)
	_Z.track(sw.MouseButton1Click:Connect(function() _Z.openColorPicker(sw, key) end))
end

-- label + value on top, thin track with a ring thumb underneath
function _Z.sliderRaw(parent, text, min, max, fmt, step, get, set)
	_Z.label(parent, text, UDim2.new(1, -80, 0, 16), UDim2.new(0, 0, 0, 0))
	local val = _Z.label(parent, "", UDim2.new(0, 80, 0, 16), UDim2.new(1, -80, 0, 0), 11, "text", FM, Enum.TextXAlignment.Right)
	local hit = _Z.btnBase(parent, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 20) })
	local track = _Z.box(hit, { Size = UDim2.new(1, -12, 0, 3), Position = UDim2.new(0, 6, 0.5, -1) }, "ctrlHi", 2)
	local fill = _Z.box(track, { Size = UDim2.new(0, 0, 1, 0) }, "accent", 2)
	local thumb = _Z.box(track, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 12, 0, 12), Position = UDim2.new(0, 0, 0.5, 0) }, "white", 6)
	_Z.box(thumb, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(0.5, 0, 0.5, 0) }, "ink", 3)
	local function paint()
		local v = get()
		local t = math.clamp((v - min) / (max - min), 0, 1)
		fill.Size = UDim2.new(t, 0, 1, 0)
		thumb.Position = UDim2.new(t, 0, 0.5, 0)
		val.Text = string.format(fmt, v)
	end
	local function drag()
		local x = _Z.UIS:GetMouseLocation().X - (track.AbsolutePosition.X - _Z.layer.AbsolutePosition.X)
		local t = math.clamp(x / math.max(1, track.AbsoluteSize.X), 0, 1)
		local v = min + (max - min) * t
		if step and step > 0 then v = math.floor(v / step + 0.5) * step end
		if string.find(fmt, "%%d") then v = math.floor(v + 0.5) end
		set(math.clamp(v, min, max))
		paint()
	end
	_Z.track(hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then _Z.activeDrag = drag drag() end
	end))
	paint()
	return paint
end
function _Z.slider(card, text, key, min, max, fmt, step, get, set)
	local r = _Z.row(card, 38, text)
	local paint = _Z.sliderRaw(r, text, min, max, fmt, step,
		get or function() return _Z.S[key] end,
		set or function(v) _Z.S[key] = v end)
	_Z.refreshers[#_Z.refreshers + 1] = paint
end

local function chevron(parent)
	local c = _Z.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 10, 0, 6), BackgroundTransparency = 1 }, parent)
	_Z.box(c, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.new(0, 6, 0, 1), Rotation = 42 }, "muted")
	_Z.box(c, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.new(0, 6, 0, 1), Rotation = -42 }, "muted")
end
local function optionList(anchor, options, isOn, pick, keepOpen)
	local h = math.min(#options, 9) * 26 + 8
	local f = _Z.openPopup(anchor, 190, h)
	local sc = _Z.new("ScrollingFrame", { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.new(0, 4, 0, 4), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, CanvasSize = UDim2.new(0, 0, 0, #options * 26) }, f)
	_Z.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, sc)
	for i, o in ipairs(options) do
		local b = _Z.btnBase(sc, { Size = UDim2.new(1, 0, 0, 26), LayoutOrder = i }, "card", 6)
		local t = _Z.label(b, o, UDim2.new(1, -16, 1, 0), UDim2.new(0, 8, 0, 0), 11)
		local function paint()
			t.TextColor3 = _Z.Skin.cur[isOn(o) and "accent" or "text"]
		end
		paint()
		_Z.track(b.MouseButton1Click:Connect(function()
			pick(o)
			if keepOpen then paint() else _Z.closeModal() end
		end))
	end
end
local function dropBase(card, text)
	local r = _Z.row(card, 30, text)
	local b = _Z.btnBase(r, { Size = UDim2.new(1, 0, 1, 0) }, "ctrl", 7)
	_Z.label(b, text, UDim2.new(0.5, 0, 1, 0), UDim2.new(0, 10, 0, 0), 11, "muted")
	local v = _Z.label(b, "", UDim2.new(0.55, -30, 1, 0), UDim2.new(0.45, 4, 0, 0), 11, "text", FM, Enum.TextXAlignment.Right)
	chevron(b)
	return b, v
end
function _Z.drop(card, text, key, options, cb)
	local b, v = dropBase(card, text)
	_Z.reg(function() v.Text = tostring(_Z.S[key]) end)
	_Z.track(b.MouseButton1Click:Connect(function()
		optionList(b, options, function(o) return _Z.S[key] == o end, function(o)
			_Z.S[key] = o
			v.Text = o
			if cb then cb(o) end
		end)
	end))
end
function _Z.multi(card, text, key, options)
	local b, v = dropBase(card, text)
	local function paint()
		local n = #_Z.S[key]
		v.Text = (n == 1) and _Z.S[key][1] or (n .. " selected")
	end
	_Z.reg(paint)
	_Z.track(b.MouseButton1Click:Connect(function()
		optionList(b, options, function(o) return table.find(_Z.S[key], o) ~= nil end, function(o)
			local i = table.find(_Z.S[key], o)
			if i then table.remove(_Z.S[key], i) else table.insert(_Z.S[key], o) end
			paint()
		end, true)
	end))
end

function _Z.keyRow(card, text, key)
	local r = _Z.row(card, 28, text)
	_Z.label(r, text, UDim2.new(1, -110, 1, 0))
	local chip = _Z.btnBase(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X, TextSize = 11, Font = FM }, "ctrl", 6)
	_Z.pad(chip, 10, 10, 0, 0)
	local function show()
		chip.Text = _Z.bindText(_Z.S[key])
		chip.TextColor3 = _Z.Skin.cur[_Z.S[key] and "text" or "muted"]
	end
	_Z.reg(show)
	_Z.track(chip.MouseButton1Click:Connect(function()
		if _Z.listening then _Z.listening.show() end
		chip.Text = "Press a key"
		chip.TextColor3 = _Z.Skin.cur.accent
		_Z.listening = { key = key, show = show }
	end))
	-- right click clears the key
	_Z.track(chip.MouseButton2Click:Connect(function()
		if key ~= "menuBind" then _Z.S[key] = false end
		_Z.listening = nil
		show()
	end))
end

function _Z.button(card, text, cb, primary)
	local r = _Z.row(card, 30, text)
	local b = _Z.btnBase(r, { Size = UDim2.new(1, 0, 1, 0), Text = text, TextSize = 11, Font = FB }, primary and "accent" or "ctrl", 7)
	_Z.skin(b, "TextColor3", primary and "ink" or "text")
	_Z.press(b)
	_Z.track(b.MouseButton1Click:Connect(function() cb(b) end))
	return b
end
function _Z.input(card, placeholder)
	local r = _Z.row(card, 30, placeholder)
	local t = _Z.new("TextBox", { Size = UDim2.new(1, 0, 1, 0), BorderSizePixel = 0, ClearTextOnFocus = false, Text = "", PlaceholderText = placeholder,
		TextSize = 11, Font = FM, TextXAlignment = Enum.TextXAlignment.Left }, r)
	_Z.skin(t, "BackgroundColor3", "ctrl")
	_Z.skin(t, "TextColor3", "text")
	_Z.skin(t, "PlaceholderColor3", "muted")
	_Z.corner(t, 7)
	_Z.pad(t, 10, 10, 0, 0)
	return t
end

----------------------------------------------------------------
-- Colour picker: presets + RGB sliders
----------------------------------------------------------------
function _Z.openColorPicker(anchor, key)
	local f = _Z.openPopup(anchor, 210, 186)
	local presets = { { 255, 255, 255 }, { 255, 85, 95 }, { 240, 188, 104 }, { 120, 220, 140 }, { 90, 200, 255 }, { 150, 130, 255 }, { 255, 130, 200 } }
	local paints = {}
	local function apply()
		anchor.BackgroundColor3 = _Z.col(_Z.S[key])
	end
	for i, c in ipairs(presets) do
		local b = _Z.new("TextButton", { Size = UDim2.new(0, 22, 0, 18), Position = UDim2.new(0, 10 + (i - 1) * 28, 0, 10), Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = _Z.col(c) }, f)
		_Z.corner(b, 4)
		_Z.track(b.MouseButton1Click:Connect(function()
			_Z.S[key] = { c[1], c[2], c[3] }
			for _, p in ipairs(paints) do p() end
			apply()
		end))
	end
	for i, name in ipairs({ "Red", "Green", "Blue" }) do
		local r = _Z.new("Frame", { Size = UDim2.new(1, -20, 0, 38), Position = UDim2.new(0, 10, 0, 36 + (i - 1) * 48), BackgroundTransparency = 1 }, f)
		paints[#paints + 1] = _Z.sliderRaw(r, name, 0, 255, "%d", 1, function() return _Z.S[key][i] end, function(v)
			local c = { _Z.S[key][1], _Z.S[key][2], _Z.S[key][3] }
			c[i] = v
			_Z.S[key] = c
			apply()
		end)
	end
end

----------------------------------------------------------------
-- Notifications (stacked)
----------------------------------------------------------------
do
	local host = _Z.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 270, 1, -32) }, _Z.layer)
	local layout = _Z.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, host)
	local live, n = {}, 0
	_Z.placeToasts = function()
		local pos = _Z.S.toastPos
		local right, bottom, center = pos:find("Right") ~= nil, pos:find("Bottom") ~= nil, pos:find("Center") ~= nil
		host.AnchorPoint = Vector2.new(center and 0.5 or (right and 1 or 0), bottom and 1 or 0)
		host.Position = UDim2.new(center and 0.5 or (right and 1 or 0), center and 0 or (right and -16 or 16), bottom and 1 or 0, bottom and -16 or 16)
		layout.VerticalAlignment = bottom and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
	end
	_Z.placeToasts()
	local function dismiss(t)
		if t.dead then return end
		t.dead = true
		local i = table.find(live, t)
		if i then table.remove(live, i) end
		_Z.tw(t.card, { GroupTransparency = 1 }, 0.2)
		task.delay(0.22, function() t.card:Destroy() end)
	end
	toast = function(title, kind, body, force)
		if killed or (not _Z.S.toasts and not force) then return end
		while #live >= 4 do dismiss(live[1]) end
		n += 1
		local card = _Z.new("CanvasGroup", { Size = UDim2.new(1, 0, 0, body and 48 or 36), BorderSizePixel = 0, GroupTransparency = 1, LayoutOrder = n }, host)
		_Z.skin(card, "BackgroundColor3", "card")
		_Z.corner(card, 8)
		_Z.stroke(card, "line", 1)
		local role = (kind == "off" and "muted") or ((kind == "error" or kind == "warn") and "bad") or "accent"
		_Z.box(card, { Size = UDim2.new(0, 3, 1, -16), Position = UDim2.new(0, 9, 0, 8) }, role, 2)
		_Z.label(card, title, UDim2.new(1, -30, 0, 15), UDim2.new(0, 21, 0, body and 8 or 10), 12, "text", FB)
		if body then _Z.label(card, body, UDim2.new(1, -30, 0, 14), UDim2.new(0, 21, 0, 25), 11, "muted") end
		local bar = _Z.box(card, { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2) }, role)
		local close = _Z.btnBase(card, { Size = UDim2.new(1, 0, 1, 0) })
		local t = { card = card }
		live[#live + 1] = t
		_Z.tw(card, { GroupTransparency = 0 }, 0.2)
		_Z.tw(bar, { Size = UDim2.new(0, 0, 0, 2) }, _Z.S.toastDur, ES.Linear)
		_Z.track(close.MouseButton1Click:Connect(function() dismiss(t) end))
		task.delay(_Z.S.toastDur, function() dismiss(t) end)
	end
end
flag = function(name, on) toast(name, on and "on" or "off", on and "Enabled" or "Disabled") end

 _Z.trig = { seenAt = nil, last = 0, holding = false, pressing = false }
 _Z.aim = { locked = false, target = nil, holding = false, hit = nil }
_Z.silent = { target = nil, holding = false }
 
 _Z.loc = { wsHold = false, jpHold = false, hum = nil, ws = nil, jp = nil, jh = nil }

----------------------------------------------------------------
-- Pages
----------------------------------------------------------------

----------------------------------------------------------------
-- FOV circle + ESP
----------------------------------------------------------------
-- two independent circles: Aimbot FOV (fov*) and Silent FOV (sfov*), each with its own radius/color/spin
local fovDraw, fovFrame, fovStroke, fovStrokeGrad, fovSpinDraw
local sfovDraw, sfovFrame, sfovStroke, sfovStrokeGrad, sfovSpinDraw
if _Z.hasDrawing then
	pcall(function()
		fovDraw = Drawing.new("Circle")
		fovDraw.Thickness, fovDraw.NumSides, fovDraw.Filled, fovDraw.Visible = 1.5, 64, false, false
		fovSpinDraw = Drawing.new("Line")
		fovSpinDraw.Thickness, fovSpinDraw.Visible = 2, false
		sfovDraw = Drawing.new("Circle")
		sfovDraw.Thickness, sfovDraw.NumSides, sfovDraw.Filled, sfovDraw.Visible = 1.5, 64, false, false
		sfovSpinDraw = Drawing.new("Line")
		sfovSpinDraw.Thickness, sfovSpinDraw.Visible = 2, false
	end)
end
if not fovDraw then
	fovFrame = _Z.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, _Z.gui)
	_Z.new("UICorner", { CornerRadius = UDim.new(1, 0) }, fovFrame)
	fovStroke = _Z.new("UIStroke", { Thickness = 1.5, Color = WHITE }, fovFrame)
	fovStrokeGrad = _Z.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 0.85) }) }, fovStroke)
	sfovFrame = _Z.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, _Z.gui)
	_Z.new("UICorner", { CornerRadius = UDim.new(1, 0) }, sfovFrame)
	sfovStroke = _Z.new("UIStroke", { Thickness = 1.5, Color = WHITE }, sfovFrame)
	sfovStrokeGrad = _Z.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 0.85) }) }, sfovStroke)
end
local function fovColor()
	if _Z.S.fovTbColor then
		local active = _Z.S.trigOn and (not _Z.S.trigHold or _Z.trig.holding)
		return active and _Z.Skin.cur.good or _Z.Skin.cur.bad
	end
	return _Z.col(_Z.S.fovColor)
end
 _Z.dummyMT = { __newindex = function() end }
function  _Z.mkDraw(class, props)
	if _Z.hasDrawing then
		local ok, d = pcall(Drawing.new, class)
		if ok and d then
			for k, v in pairs(props) do pcall(function() d[k] = v end) end
			return d
		end
	end
	return setmetatable({ Remove = function() end }, _Z.dummyMT)
end
 _Z.ESP = { ents = {}, frame = 0 }
 _Z.R15_BONES = { { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" }, { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" },
	{ "LeftLowerArm", "LeftHand" }, { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" } }
 _Z.R6_BONES = { { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" } }
function _Z.ESP.get(p)
	local e = _Z.ESP.ents[p]
	if not e then e = { d = {}, f = {} } _Z.ESP.ents[p] = e end
	return e
end
function  _Z.dobj(e, key, class, props)
	local d = e.d[key]
	if not d then d = _Z.mkDraw(class, props) e.d[key] = d end
	e.f[key] = _Z.ESP.frame
	return d
end
function  _Z.dline(e, key, a, b, color, thick)
	local l = _Z.dobj(e, key, "Line", { Thickness = thick or 1.5 })
	l.From, l.To, l.Color, l.Thickness, l.Visible = a, b, color, thick or 1.5, not _Z.Auth.panicHide
end
function  _Z.dtext(e, key, str, pos, color, size)
	local t = _Z.dobj(e, key, "Text", { Center = true, Outline = true })
	t.Text, t.Position, t.Color, t.Size, t.Visible = str, pos, color, size, not _Z.Auth.panicHide
end
function  _Z.dsquare(e, key, pos, size, color, filled, alpha, thick)
	local s = _Z.dobj(e, key, "Square", { Thickness = thick or 1.5 })
	s.Position, s.Size, s.Color, s.Filled, s.Transparency, s.Visible = pos, size, color, filled, alpha or 1, not _Z.Auth.panicHide
end
function _Z.ESP.hideUnused(e)
	for k, d in pairs(e.d) do if e.f[k] ~= _Z.ESP.frame and d.Visible then d.Visible = false end end
end
function _Z.ESP.chams(e, ch, on)
	pcall(function()
		if on and not _Z.Auth.panicHide then
			if not e.h or not e.h.Parent then e.h = _Z.new("Highlight", { DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, FillTransparency = 0.55, OutlineTransparency = 0 }, _Z.gui) end
			if e.h.Adornee ~= ch then e.h.Adornee = ch end
			e.h.FillColor, e.h.OutlineColor, e.h.Enabled = _Z.col(_Z.S.espChamFill), _Z.col(_Z.S.espChamOutline), true
		elseif e.h then
			e.h.Enabled = false
		end
	end)
end
function _Z.ESP.remove(p)
	local e = _Z.ESP.ents[p]
	if not e then return end
	for _, d in pairs(e.d) do pcall(function() d:Remove() end) end
	if e.h then pcall(function() e.h:Destroy() end) end
	_Z.ESP.ents[p] = nil
end
function  _Z.updateEsp()
	_Z.ESP.frame += 1
	local c, lr = _Z.cam(), _Z.localRoot()
	local vs, mouse = c.ViewportSize, _Z.UIS:GetMouseLocation()
	for _, p in ipairs(_Z.Players:GetPlayers()) do
		if p ~= _Z.lp then
			local e = _Z.ESP.get(p)
			local ch = p.Character
			local cham = false
			if _Z.S.espOn and not _Z.Auth.panicHide and not _Z.isWhitelisted(p) and _Z.aliveChar(ch) and not (_Z.S.espTeamCheck and p.Team ~= nil and p.Team == _Z.lp.Team) then
				local root = ch.HumanoidRootPart
				local dist = lr and (root.Position - lr.Position).Magnitude or 0
				if dist <= _Z.S.espMaxDist then
					cham = _Z.S.espChams
					local head = ch:FindFirstChild("Head") or root
					local top, v1 = c:WorldToViewportPoint(head.Position + Vector3.new(0, 0.9, 0))
					local bot, v2 = c:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
					if v1 and v2 and top.Z > 0 and bot.Z > 0 then
						local h = math.max(8, math.abs(bot.Y - top.Y))
						local w = h * 0.55
						local cx, ty = (top.X + bot.X) / 2, math.min(top.Y, bot.Y)
						local x0 = cx - w / 2
						local teamC = (_Z.S.espTeamColor and p.Team ~= nil) and p.TeamColor.Color or nil
						local boxC = teamC or _Z.col(_Z.S.espBoxColor)
						local size = _Z.S.espTextSize
						if _Z.S.espFill then _Z.dsquare(e, "fill", Vector2.new(x0, ty), Vector2.new(w, h), boxC, true, _Z.S.espFillAlpha, 1) end
						if _Z.S.espBoxStyle == "Full" then
							_Z.dsquare(e, "box", Vector2.new(x0, ty), Vector2.new(w, h), boxC, false, 1, 1.5)
						elseif _Z.S.espBoxStyle == "Corner" then
							local len = math.max(4, math.min(w, h) * 0.28)
							local x1, y1 = x0 + w, ty + h
							_Z.dline(e, "c1", Vector2.new(x0, ty), Vector2.new(x0 + len, ty), boxC)
							_Z.dline(e, "c2", Vector2.new(x0, ty), Vector2.new(x0, ty + len), boxC)
							_Z.dline(e, "c3", Vector2.new(x1, ty), Vector2.new(x1 - len, ty), boxC)
							_Z.dline(e, "c4", Vector2.new(x1, ty), Vector2.new(x1, ty + len), boxC)
							_Z.dline(e, "c5", Vector2.new(x0, y1), Vector2.new(x0 + len, y1), boxC)
							_Z.dline(e, "c6", Vector2.new(x0, y1), Vector2.new(x0, y1 - len), boxC)
							_Z.dline(e, "c7", Vector2.new(x1, y1), Vector2.new(x1 - len, y1), boxC)
							_Z.dline(e, "c8", Vector2.new(x1, y1), Vector2.new(x1, y1 - len), boxC)
						end
						if _Z.S.espName then _Z.dtext(e, "name", (p.DisplayName ~= "" and p.DisplayName) or p.Name, Vector2.new(cx, ty - size - 4), _Z.col(_Z.S.espNameColor), size) end
						local ly = ty + h + 2
						if _Z.S.espDist then
							_Z.dtext(e, "dist", math.floor(dist + 0.5) .. " studs", Vector2.new(cx, ly), _Z.col(_Z.S.espDistColor), size - 1)
							ly += size
						end
						if _Z.S.espTool then
							local tool = ch:FindFirstChildOfClass("Tool")
							if tool then _Z.dtext(e, "tool", tool.Name, Vector2.new(cx, ly), _Z.col(_Z.S.espNameColor), size - 1) end
						end
						local hum = ch:FindFirstChildOfClass("Humanoid")
						if _Z.S.espHealth and hum and hum.MaxHealth > 0 then
							local f = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
							local hc = Color3.fromRGB(255, 70, 70):Lerp(Color3.fromRGB(70, 255, 110), f)
							_Z.dsquare(e, "hpbg", Vector2.new(x0 - 7, ty - 1), Vector2.new(4, h + 2), BLACK, true, 0.6, 1)
							_Z.dsquare(e, "hp", Vector2.new(x0 - 6, ty + h * (1 - f)), Vector2.new(2, h * f), hc, true, 1, 1)
							if _Z.S.espHpText then _Z.dtext(e, "hptxt", tostring(math.floor(hum.Health + 0.5)), Vector2.new(x0 - 18, ty + h * (1 - f) - size / 2), hc, size - 2) end
						end
						if _Z.S.espTracer then
							local from = _Z.S.espTracerFrom == "Center" and Vector2.new(vs.X / 2, vs.Y / 2) or _Z.S.espTracerFrom == "Mouse" and mouse or Vector2.new(vs.X / 2, vs.Y)
							_Z.dline(e, "tracer", from, Vector2.new(cx, ty + h), teamC or _Z.col(_Z.S.espTracerColor), 1)
						end
						if _Z.S.espSkeleton then
							local bones = ch:FindFirstChild("UpperTorso") and _Z.R15_BONES or _Z.R6_BONES
							for bi, pair in ipairs(bones) do
								local a, b = ch:FindFirstChild(pair[1]), ch:FindFirstChild(pair[2])
								if a and b then
									local pa, oa = c:WorldToViewportPoint(a.Position)
									local pb, ob = c:WorldToViewportPoint(b.Position)
									if oa and ob and pa.Z > 0 and pb.Z > 0 then _Z.dline(e, "s" .. bi, Vector2.new(pa.X, pa.Y), Vector2.new(pb.X, pb.Y), _Z.col(_Z.S.espSkelColor), 1.2) end
								end
							end
						end
					end
				end
			end
			_Z.ESP.chams(e, ch, cham)
			_Z.ESP.hideUnused(e)
		end
	end
end

----------------------------------------------------------------
-- Aimlock, click, Triggerbot, HBE, Local
----------------------------------------------------------------
local mouseMoveWarned = false
local function mouseMoveToward(dx, dy)
	if type(mousemoverel) == "function" then
		pcall(mousemoverel, dx, dy)
		return true
	end
	return false
end
-- yaw/pitch of a look-direction vector, used so Camera Smoothing X/Y can ease at two different rates
-- instead of one shared CFrame:Lerp alpha, which only has a single speed for every axis at once
local function lookAngles(v)
	return Vector2.new(math.atan2(v.X, -v.Z), math.asin(math.clamp(v.Y, -1, 1)))
end

function  _Z.stepAim(dt)
	if killed or not _Z.Auth.ok then return end
	local c = _Z.cam()
	if not _Z.aliveChar(_Z.lp.Character) then _Z.aim.locked, _Z.aim.target, _Z.aim.hit = false, nil, nil return end
	local active = _Z.S.aimEnabled and ((_Z.S.aimMode == "Toggle" and _Z.aim.locked) or (_Z.S.aimMode == "Hold" and _Z.aim.holding))
	if not active then _Z.aim.target, _Z.aim.hit = nil, nil return end

	if _Z.aim.target then
		local p = _Z.Players:GetPlayerFromCharacter(_Z.aim.target)
		local lr = _Z.localRoot()
		local tooFar = lr and (_Z.aim.target.HumanoidRootPart.Position - lr.Position).Magnitude > _Z.S.aimDistance
		local invalid = not _Z.validTarget(p) or tooFar
		if invalid or not _Z.S.aimSticky then
			if invalid and p and _Z.aliveChar(_Z.aim.target) and _Z.S.knockCheck and _Z.isKnocked(_Z.aim.target, _Z.S.knockStates) then toast("Aimbot", "warn", "Target knocked") end
			_Z.aim.target, _Z.aim.hit = nil, nil
			if invalid and _Z.S.aimMode == "Toggle" then _Z.aim.locked = false return end
		end
	end
	if not _Z.aim.target then
		local tgt = _Z.acquire()
		if not tgt then if _Z.S.aimMode == "Toggle" then _Z.aim.locked = false end return end
		_Z.aim.target, _Z.aim.hit = tgt, nil
	end
	if _Z.aim.hit == nil then _Z.aim.hit = _Z.rollHit("aimHitChance") end
	if not _Z.aim.hit then return end -- this lock rolled a miss: hold the lock but don't move the view/mouse

	local m = _Z.UIS:GetMouseLocation()
	local part = _Z.partFor(_Z.aim.target, _Z.S.aimPart, m)
	if not part then return end
	if _Z.S.aimWallCheck and not _Z.visibleFromCam(part, _Z.aim.target) then return end

	local pos = part.Position
	if _Z.S.aimPredict then
		local root = _Z.aim.target:FindFirstChild("HumanoidRootPart")
		if root then
			local v = root.AssemblyLinearVelocity
			if _Z.S.aimAutoPredict then
				local dist = (pos - c.CFrame.Position).Magnitude
				pos = pos + v * (dist / _Z.CONST.AUTO_PROJECTILE_SPEED)
			else
				pos = pos + Vector3.new(v.X * _Z.S.aimPredictX, v.Y * _Z.S.aimPredictY, v.Z * _Z.S.aimPredictZ)
			end
		end
	end

	if _Z.S.fovConstrain and _Z.S.fovOn then
		local sp, on = c:WorldToViewportPoint(pos)
		if on and sp.Z > 0 then
			local clamped = _Z.fovClampPoint(Vector2.new(sp.X, sp.Y), m, _Z.S.fovRadius)
			if clamped.X ~= sp.X or clamped.Y ~= sp.Y then
				local ray = c:ViewportPointToRay(clamped.X, clamped.Y)
				pos = ray.Origin + ray.Direction.Unit * (pos - c.CFrame.Position).Magnitude
			end
		end
	end

	if _Z.S.aimType == "Mouse" then
		local sp, on = c:WorldToViewportPoint(pos)
		if on and sp.Z > 0 then
			local center = c.ViewportSize * 0.5
			local dx, dy = sp.X - center.X, sp.Y - center.Y
			local fx = math.clamp(1 - _Z.S.aimMouseSmoothX, 0.02, 1)
			local fy = math.clamp(1 - _Z.S.aimMouseSmoothY, 0.02, 1)
			if not mouseMoveToward(dx * fx * _Z.S.aimMouseSens, dy * fy * _Z.S.aimMouseSens) and not mouseMoveWarned then
				mouseMoveWarned = true
				toast("Aimbot", "warn", "mousemoverel isn't available here - Mouse aim type can't move your view on this executor")
			end
		end
	else
		local want = CFrame.new(c.CFrame.Position, pos)
		if math.abs(_Z.S.aimCamSmoothX - _Z.S.aimCamSmoothY) < 0.01 then
			if _Z.S.aimCamSmoothX <= 0.01 then
				c.CFrame = want
			else
				local speed = math.max(2, (1.02 - _Z.S.aimCamSmoothX) * 32)
				c.CFrame = c.CFrame:Lerp(want, 1 - math.exp(-speed * math.min(dt, 0.1)))
			end
		else
			local curPos = c.CFrame.Position
			local curA, wantA = lookAngles(c.CFrame.LookVector), lookAngles((pos - curPos).Unit)
			local sx = math.max(2, (1.02 - _Z.S.aimCamSmoothX) * 32)
			local sy = math.max(2, (1.02 - _Z.S.aimCamSmoothY) * 32)
			local ax = curA.X + (wantA.X - curA.X) * (1 - math.exp(-sx * math.min(dt, 0.1)))
			local ay = curA.Y + (wantA.Y - curA.Y) * (1 - math.exp(-sy * math.min(dt, 0.1)))
			local dir = Vector3.new(math.sin(ax) * math.cos(ay), math.sin(ay), -math.cos(ax) * math.cos(ay))
			c.CFrame = CFrame.new(curPos, curPos + dir)
		end
	end
end
_Z.RunService:BindToRenderStep("SiriusAim", Enum.RenderPriority.Camera.Value + 1, _Z.stepAim)

function  _Z.stepSilent(dt)
	if killed or not _Z.Auth.ok then _Z.silent.target = nil return end
	if not _Z.S.saOn or not _Z.silent.holding then _Z.silent.target = nil return end
	if not _Z.aliveChar(_Z.lp.Character) then _Z.silent.target = nil return end
	local tgt = _Z.silent.target
	if tgt then
		local p = _Z.Players:GetPlayerFromCharacter(tgt)
		if not _Z.validTarget(p) or not _Z.S.saSticky then tgt = nil end
	end
	if not tgt then tgt = _Z.acquireSilent() end
	_Z.silent.target = tgt
end
_Z.RunService:BindToRenderStep("SiriusSilent", Enum.RenderPriority.Camera.Value + 1, _Z.stepSilent)


 _Z.menuShown = false
-- always tries the fastest path first and falls through automatically; nothing to pick, nothing to misconfigure
function  _Z.click(m)
	if type(mouse1press) == "function" and type(mouse1release) == "function" then
		_Z.trig.pressing = true
		pcall(mouse1press)
		task.delay(0.015, function() pcall(mouse1release) _Z.trig.pressing = false end)
		return true
	end
	if type(mouse1click) == "function" then
		if pcall(mouse1click) then return true end
	end
	if _Z.VIM then
		_Z.trig.pressing = true
		pcall(function() _Z.VIM:SendMouseButtonEvent(m.X, m.Y, 0, true, game, 1) end)
		task.delay(0.015, function()
			pcall(function() _Z.VIM:SendMouseButtonEvent(m.X, m.Y, 0, false, game, 1) end)
			_Z.trig.pressing = false
		end)
		return true
	end
	return false
end

 _Z.HBE = { store = {} }
function _Z.HBE.parts(ch)
	local sel = _Z.S.hbePart
	if sel == "Auto" then sel = _Z.S.trigPart end
	if sel == "Any Part" then sel = "HumanoidRootPart" end
	local out = {}
	for _, d in ipairs(ch:GetChildren()) do if d:IsA("BasePart") and _Z.TRIG.match(sel, d.Name) then out[#out + 1] = d end end
	return out
end
function _Z.HBE.restore(part)
	local o = _Z.HBE.store[part]
	if not o then return end
	_Z.HBE.store[part] = nil
	if o.box then pcall(function() o.box:Destroy() end) end
	if part.Parent then pcall(function() part.Size, part.Transparency, part.CanCollide, part.Massless, part.Color = o.size, o.t, o.c, o.m, o.col end) end
end
function _Z.HBE.restoreAll() for part in pairs(_Z.HBE.store) do _Z.HBE.restore(part) end end
function _Z.HBE.step()
	if killed or not _Z.Auth.ok or not _Z.S.hbeOn then
		if next(_Z.HBE.store) then _Z.HBE.restoreAll() end
		return
	end
	local want = {}
	local lr = _Z.localRoot()
	local sz = Vector3.new(_Z.S.hbeSize, _Z.S.hbeSize, _Z.S.hbeSize)
	local tint = _Z.col(_Z.S.hbeColor)
	for _, p in ipairs(_Z.Players:GetPlayers()) do
		local ch = p.Character
		if _Z.validTarget(p) and not _Z.isKnocked(ch, _Z.S.knockStates) then
			local root = ch:FindFirstChild("HumanoidRootPart")
			if root and (not lr or (root.Position - lr.Position).Magnitude <= _Z.S.hbeDist) then
				for _, part in ipairs(_Z.HBE.parts(ch)) do
					want[part] = true
					local o = _Z.HBE.store[part]
					if not o then o = { size = part.Size, t = part.Transparency, c = part.CanCollide, m = part.Massless, col = part.Color } _Z.HBE.store[part] = o end
					if part.Size ~= sz then part.Size = sz end
					if part.Transparency ~= _Z.S.hbeTransp then part.Transparency = _Z.S.hbeTransp end
					if part.CanCollide then part.CanCollide = false end
					if not part.Massless then part.Massless = true end
					if _Z.S.hbeTint then
						if part.Color ~= tint then part.Color = tint end
					elseif part.Color ~= o.col then
						part.Color = o.col
					end
					if _Z.S.hbeOutline then
						if not o.box then o.box = _Z.new("SelectionBox", { Adornee = part, LineThickness = 0.04, SurfaceTransparency = 1, Color3 = tint }, _Z.gui)
						elseif o.box.Color3 ~= tint then o.box.Color3 = tint end
					elseif o.box then
						o.box:Destroy()
						o.box = nil
					end
				end
			end
		end
	end
	for part in pairs(_Z.HBE.store) do if not want[part] or not part.Parent then _Z.HBE.restore(part) end end
end
_Z.track(_Z.RunService.Heartbeat:Connect(function() _Z.HBE.step() end))

local holdsKnife, trigAllowed
do
	holdsKnife = function(ch)
		if not ch then return false end
		for _, o in ipairs(ch:GetChildren()) do if o:IsA("Tool") and o.Name:lower():find("knife", 1, true) then return true end end
		return false
	end
	trigAllowed = function(p, model)
		if _Z.S.trigTeamCheck and p.Team ~= nil and p.Team == _Z.lp.Team then return false end
		if _Z.S.trigFFCheck and model:FindFirstChildOfClass("ForceField") then return false end
		if _Z.S.trigDownCheck and _Z.isKnocked(model, true) then return false end
		if _Z.S.trigKnifeMode == _Z.KN.SKIP and holdsKnife(model) then return false end
		return true
	end
end
 
do
	local function playerOf(inst)
		local o = inst
		while o and o ~= _Z.Workspace do
			if o:IsA("Model") then
				local p = _Z.Players:GetPlayerFromCharacter(o)
				if p then return p, o end
			end
			o = o.Parent
		end
		return nil
	end
	local function trigCast(c, m)
		local ray = c:ViewportPointToRay(m.X, m.Y)
		local root = _Z.localRoot()
		local reach = _Z.S.trigDist + (root and (ray.Origin - root.Position).Magnitude or 0)
		local dir = ray.Direction * reach
		local rp = RaycastParams.new()
		if _Z.S.trigWallCheck then
			rp.FilterType = Enum.RaycastFilterType.Exclude
			local ignore = { _Z.lp.Character }
			rp.FilterDescendantsInstances = ignore
			for _ = 1, 10 do
				local res = _Z.Workspace:Raycast(ray.Origin, dir, rp)
				if not res then return nil end
				local inst = res.Instance
				local par = inst.Parent
				local p, model = playerOf(inst)
				local isGear = par and (par:IsA("Accessory") or par:IsA("Tool"))
				if p and not isGear then return p, model, inst, nil, res.Position end
				if isGear or (inst:IsA("BasePart") and inst.Transparency >= 0.9) then
					ignore[#ignore + 1] = inst
					rp.FilterDescendantsInstances = ignore
				else
					return nil, nil, nil, inst
				end
			end
			return nil
		end
		rp.FilterType = Enum.RaycastFilterType.Include
		local inc = {}
		for _, pl in ipairs(_Z.Players:GetPlayers()) do
			if pl ~= _Z.lp and pl.Character then for _, d in ipairs(pl.Character:GetChildren()) do if d:IsA("BasePart") then inc[#inc + 1] = d end end end
		end
		rp.FilterDescendantsInstances = inc
		local res = _Z.Workspace:Raycast(ray.Origin, dir, rp)
		if not res then return nil end
		local p, model = playerOf(res.Instance)
		if p then return p, model, res.Instance, nil, res.Position end
		return nil
	end
	local function skipReason(p)
		if _Z.isWhitelisted(p) then return "WHITELISTED" end
		if _Z.S.ignoreFriends and _Z.friendCache[p.UserId] then return "FRIEND" end
		if _Z.S.teamCheck and p.Team ~= nil and p.Team == _Z.lp.Team then return "TEAMMATE" end
		if not _Z.aliveChar(p.Character) then return "DEAD" end
		if _Z.S.knockCheck and _Z.isKnocked(p.Character, _Z.S.knockStates) then return "KNOCKED" end
		return nil
	end
	local GROUP = { Head = "Head", Torso = "Torso", Arms = "Arms (both)", Legs = "Legs (both)", Root = "HumanoidRootPart" }
	function _Z.trigMatch(partName)
		for _, n in ipairs(_Z.S.trigHit) do if _Z.TRIG.match(GROUP[n], partName) then return true end end
		return false
	end
	local function st(key, text, role) if _Z.TS then _Z.TS.set(key, text, role) end end
	_Z.stepTrigger = function(dt)
		if killed or not _Z.Auth.ok then return end
		if not _Z.S.trigOn then _Z.trig.seenAt = nil st("off", "OFF") return end
		if _Z.S.trigHold and not _Z.trig.holding then _Z.trig.seenAt = nil st("hold", "HOLD " .. _Z.bindText(_Z.S.trigBind)) return end
		if not _Z.aliveChar(_Z.lp.Character) then _Z.trig.seenAt = nil st("dead", "DEAD", "bad") return end
		if _Z.UIS:GetFocusedTextBox() then _Z.trig.seenAt = nil st("typing", "TYPING") return end
		if _Z.menuShown and _Z.overMain() then _Z.trig.seenAt = nil st("menu", "CURSOR ON MENU") return end
		if _Z.S.trigKnifeMode == _Z.KN.PAUSE and holdsKnife(_Z.lp.Character) then _Z.trig.seenAt = nil st("knife", "KNIFE", "warn") return end
		local c, m = _Z.cam(), _Z.UIS:GetMouseLocation()
		local p, model, part, blockedBy, hitPos = trigCast(c, m)
		if not p then
			_Z.trig.seenAt = nil
			if blockedBy then st("blocked", "BLOCKED", "warn") else st("armed", "ARMED", "accent") end
			return
		end
		local why = skipReason(p)
		if why then _Z.trig.seenAt = nil st("why" .. why, why, "warn") return end
		if not trigAllowed(p, model) then _Z.trig.seenAt = nil st("checks", "SKIPPED", "warn") return end
		if not _Z.trigMatch(part.Name) then _Z.trig.seenAt = nil st("part", "WRONG PART", "warn") return end
		local root = _Z.localRoot()
		if root and hitPos and (hitPos - root.Position).Magnitude > _Z.S.trigDist then _Z.trig.seenAt = nil st("range", "OUT OF RANGE", "warn") return end
		st("fire", "FIRING", "good")
		local now = os.clock()
		_Z.trig.seenAt = _Z.trig.seenAt or now
		if now - _Z.trig.seenAt + dt >= _Z.S.trigDelay / 1000 and now - _Z.trig.last >= _Z.S.trigRate / 1000 then
			_Z.trig.last = now
			_Z.click(m)
		end
	end
end
_Z.RunService:BindToRenderStep("SiriusTrig", Enum.RenderPriority.Camera.Value + 2, _Z.stepTrigger)

function  _Z.stepLocal()
	local ch = _Z.lp.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if _Z.loc.hum ~= hum then _Z.loc.hum, _Z.loc.ws, _Z.loc.jp, _Z.loc.jh = hum, nil, nil, nil end
	local wsActive = _Z.S.wsOn and (_Z.S.wsMode == "Toggle" or _Z.loc.wsHold)
	if wsActive then
		if not _Z.loc.ws then _Z.loc.ws = hum.WalkSpeed end
		if hum.WalkSpeed ~= _Z.S.wsValue then hum.WalkSpeed = _Z.S.wsValue end
	elseif _Z.loc.ws then
		hum.WalkSpeed = _Z.loc.ws
		_Z.loc.ws = nil
	end
	local jpActive = _Z.S.jpOn and (_Z.S.jpMode == "Toggle" or _Z.loc.jpHold)
	if jpActive then
		if hum.UseJumpPower then
			if not _Z.loc.jp then _Z.loc.jp = hum.JumpPower end
			if hum.JumpPower ~= _Z.S.jpValue then hum.JumpPower = _Z.S.jpValue end
		else
			if not _Z.loc.jh then _Z.loc.jh = hum.JumpHeight end
			hum.JumpHeight = _Z.S.jpValue ^ 2 / (2 * _Z.Workspace.Gravity)
		end
	else
		if _Z.loc.jp then hum.JumpPower = _Z.loc.jp _Z.loc.jp = nil end
		if _Z.loc.jh then hum.JumpHeight = _Z.loc.jh _Z.loc.jh = nil end
	end
end

----------------------------------------------------------------
-- Rage: Fly, Orbit, Bullet TP
----------------------------------------------------------------
_Z.Rage = { flyHold = false, orbitHold = false, orbitTarget = nil, orbitAng = 0, bv = nil, bg = nil, hum = nil, autoRot = nil, btpBusy = false }
function _Z.Rage.flyOff()
	local R = _Z.Rage
	if R.bv then pcall(function() R.bv:Destroy() end) R.bv = nil end
	if R.bg then pcall(function() R.bg:Destroy() end) R.bg = nil end
	if R.hum and R.autoRot ~= nil then pcall(function() R.hum.AutoRotate = R.autoRot end) end
	R.hum, R.autoRot = nil, nil
end
function _Z.Rage.step(dt)
	if killed or not _Z.Auth.ok then return end
	local R, S = _Z.Rage, _Z.S
	local ch = _Z.lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) then R.flyOff() R.orbitTarget = nil return end
	local c = _Z.cam()
	local orbitActive = S.orbitOn and (S.orbitMode == "Toggle" or R.orbitHold)
	local flyActive = S.flyOn and (S.flyMode == "Toggle" or R.flyHold) and not orbitActive
	if flyActive then
		if not R.bv or R.bv.Parent ~= root then
			R.flyOff()
			R.bv = Instance.new("BodyVelocity")
			R.bv.MaxForce, R.bv.Velocity = Vector3.new(1e9, 1e9, 1e9), Vector3.zero
			R.bv.Parent = root
			R.bg = Instance.new("BodyGyro")
			R.bg.MaxTorque, R.bg.P, R.bg.CFrame = Vector3.new(1e9, 1e9, 1e9), 9e4, c.CFrame
			R.bg.Parent = root
			R.hum, R.autoRot = hum, hum.AutoRotate
			hum.AutoRotate = false
		end
		local UIS, cf, mv = _Z.UIS, c.CFrame, Vector3.zero
		if not UIS:GetFocusedTextBox() then
			if UIS:IsKeyDown(Enum.KeyCode.W) then mv += cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.S) then mv -= cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.D) then mv += cf.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.A) then mv -= cf.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.Space) then mv += Vector3.yAxis end
			if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.LeftControl) then mv -= Vector3.yAxis end
		end
		R.bv.Velocity = (mv.Magnitude > 0.01) and (mv.Unit * S.flySpeed) or Vector3.zero
		R.bg.CFrame = cf
	else
		R.flyOff()
	end
	if orbitActive then
		local tgt = R.orbitTarget
		local p = tgt and _Z.Players:GetPlayerFromCharacter(tgt)
		if not (tgt and _Z.validTarget(p)) then
			R.orbitTarget = _Z.acquireFor("orbitDist", "orbitFovOnly", "orbitPart")
			tgt = R.orbitTarget
		end
		if tgt then
			local part = _Z.partFor(tgt, S.orbitPart, _Z.UIS:GetMouseLocation())
			if part then
				-- irregular motion so a tracking aimlock (or a person eyeballing it) has a much harder time
				-- predicting where you'll be next: the direction flips at random short intervals and the
				-- radius/height wobble on top of the base circle instead of being a perfect, steady loop.
				R.orbitDir = R.orbitDir or 1
				if not R.orbitFlipAt or os.clock() >= R.orbitFlipAt then
					R.orbitDir = (math.random() < 0.5) and 1 or -1
					R.orbitFlipAt = os.clock() + 0.35 + math.random() * 0.75
				end
				R.orbitAng = (R.orbitAng + S.orbitSpeed * dt * R.orbitDir) % (math.pi * 2)
				local t = os.clock()
				local radius = S.orbitRadius + math.sin(t * 9) * (S.orbitRadius * 0.22)
				local height = S.orbitHeight + math.sin(t * 13 + 1.7) * 1.4
				local center = part.Position
				local pos = center + Vector3.new(math.cos(R.orbitAng) * radius, height, math.sin(R.orbitAng) * radius)
				root.CFrame = CFrame.new(pos, center)
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end
	else
		R.orbitTarget = nil
		R.orbitFlipAt = nil
	end
end
table.insert(_Z.Hooks.list, _Z.Rage.step)
-- Bullet TP now pulls the TARGET to you instead of moving you to the target, and has no distance
-- gate: it looks for the closest valid enemy on screen in any range, same as the other Rage tools
-- but without the *Dist setting. It is still client-side only: it moves the target's HumanoidRootPart
-- for one short window so a local/clientside hit check lands, then restores them; it cannot force a
-- hit the server itself resolves.
function _Z.Rage.bullet()
	local R, S = _Z.Rage, _Z.S
	if killed or not _Z.Auth.ok or not S.btpOn or R.btpBusy then return end
	local ch = _Z.lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (root and _Z.aliveChar(ch)) then return end
	local tgtChar = _Z.acquireAny(S.btpFovOnly, S.btpPart)
	if not tgtChar then return end
	local tRoot = tgtChar:FindFirstChild("HumanoidRootPart")
	if not tRoot then return end
	R.btpBusy = true
	task.spawn(function()
		local saved = tRoot.CFrame
		local savedVel = tRoot.AssemblyLinearVelocity
		local pos = root.Position + root.CFrame.LookVector * S.btpOffset
		tRoot.CFrame = CFrame.new(pos, root.Position)
		tRoot.AssemblyLinearVelocity = Vector3.zero
		task.wait(S.btpTime / 1000)
		if tRoot.Parent then
			tRoot.CFrame = saved
			tRoot.AssemblyLinearVelocity = savedVel
		end
		R.btpBusy = false
	end)
end
----------------------------------------------------------------
-- Header
----------------------------------------------------------------
_Z.header = _Z.new("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, Active = true }, _Z.main)
_Z.logo(_Z.header, 34, UDim2.new(0, 20, 0, 18))
do
	local name = _Z.label(_Z.header, "", UDim2.new(0, 160, 0, 20), UDim2.new(0, 64, 0, 16), 19, "text", FB)
	name.RichText = true
	_Z.skinText(name, function(P) return 'sir<font color="' .. _Z.hex(P.accent) .. '">ius</font>' end)
end
_Z.subtitle = _Z.label(_Z.header, "Aim assistance", UDim2.new(0, 200, 0, 14), UDim2.new(0, 64, 0, 37), 12, "muted")
do
	local bar = _Z.box(_Z.header, { Size = UDim2.new(0, 214, 0, 34), Position = UDim2.new(1, -296, 0, 20) }, "ctrl", 8)
	_Z.icon(bar, "search", UDim2.new(0, 18, 0.5, 0), "muted")
	_Z.search = _Z.new("TextBox", { Size = UDim2.new(1, -86, 1, 0), Position = UDim2.new(0, 32, 0, 0), BackgroundTransparency = 1, ClearTextOnFocus = false,
		Text = "", PlaceholderText = "Search features", TextSize = 12, Font = FM, TextXAlignment = Enum.TextXAlignment.Left }, bar)
	_Z.skin(_Z.search, "TextColor3", "text")
	_Z.skin(_Z.search, "PlaceholderColor3", "muted")
	local hint = _Z.box(bar, { Size = UDim2.new(0, 42, 0, 20), Position = UDim2.new(1, -48, 0.5, -10) }, "ctrlHi", 5)
	_Z.label(hint, "Ctrl F", UDim2.new(1, 0, 1, 0), nil, 10, "muted", FM, Enum.TextXAlignment.Center)
	_Z.gearBtn = _Z.btnBase(_Z.header, { Position = UDim2.new(1, -72, 0, 24), Size = UDim2.new(0, 28, 0, 26) })
	_Z.icon(_Z.gearBtn, "sliders", UDim2.new(0.5, 0, 0.5, 0), "text")
	_Z.closeBtn = _Z.btnBase(_Z.header, { Position = UDim2.new(1, -40, 0, 24), Size = UDim2.new(0, 26, 0, 26) })
	_Z.icon(_Z.closeBtn, "close", UDim2.new(0.5, 0, 0.5, 0), "muted")
end

----------------------------------------------------------------
-- Icon rail
----------------------------------------------------------------
_Z.TABS = { "Aim", "Rage", "World", "Players", "Visuals", "Movement", "Configs", "Settings" }
_Z.TABINFO = {
	Aim = { "crosshair", "Aim assistance" }, Rage = { "bolt", "Rage features" }, World = { "brush", "World and camera" },
	Players = { "person", "Players and targeting" }, Visuals = { "eye", "Visuals" }, Movement = { "forward", "Movement" },
	Configs = { "folder", "Saved profiles" }, Settings = { "sliders", "Menu settings" },
}
_Z.pageHolder = _Z.new("Frame", { Position = UDim2.new(0, 76, 0, 72), Size = UDim2.new(1, -86, 1, -82), BackgroundTransparency = 1, ClipsDescendants = true }, _Z.main)
_Z.rail = _Z.box(_Z.main, { Position = UDim2.new(0, 14, 0, 74), Size = UDim2.new(0, 52, 1, -86) }, "rail", 12)
_Z.pages, _Z.rails = {}, {}
for i, name in ipairs(_Z.TABS) do
	local sc = _Z.new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false }, _Z.pageHolder)
	_Z.skin(sc, "ScrollBarImageColor3", "ctrlHi")
	local page = { scroll = sc, cards = {}, cols = {} }
	for c = 1, 2 do
		local col = _Z.new("Frame", { Position = UDim2.new((c - 1) * 0.5, c == 1 and 1 or 3, 0, 1), Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, sc)
		_Z.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, col)
		page.cols[c] = col
	end
	_Z.pages[name] = page
	if name ~= "Settings" then
		local b = _Z.btnBase(_Z.rail, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8 + (i - 1) * 50), Size = UDim2.new(0, 40, 0, 40) }, "accent", 9)
		local onHolder = _Z.icon(b, _Z.TABINFO[name][1], UDim2.new(0.5, 0, 0.5, 0), "ink")
		local offHolder = _Z.icon(b, _Z.TABINFO[name][1], UDim2.new(0.5, 0, 0.5, 0), "muted")
		_Z.rails[name] = { btn = b, on = onHolder, off = offHolder }
		_Z.track(b.MouseButton1Click:Connect(function() setTab(name) end))
	end
end
do
	_Z.box(_Z.rail, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -56), Size = UDim2.new(0, 28, 0, 1) }, "line")
	local av = _Z.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -44), Size = UDim2.new(0, 34, 0, 34), BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. _Z.lp.UserId .. "&w=150&h=150" }, _Z.rail)
	_Z.skin(av, "BackgroundColor3", "ctrl")
	_Z.corner(av, 17)
end

setTab = function(name)
	_Z.closeModal()
	_Z.listening = nil
	_Z.currentTab = name
	for n, p in pairs(_Z.pages) do p.scroll.Visible = n == name end
	for n, r in pairs(_Z.rails) do
		local on = n == name
		r.btn.BackgroundTransparency = on and 0 or 1
		r.on.Visible, r.off.Visible = on, not on
	end
	_Z.subtitle.Text = _Z.TABINFO[name][2]
	_Z.pages[name].scroll.CanvasPosition = Vector2.new(0, 0)
	if name == "Players" then rebuildPlayers() elseif name == "Configs" then rebuildCfgs() end
end
_Z.track(_Z.gearBtn.MouseButton1Click:Connect(function() setTab("Settings") end))

----------------------------------------------------------------
-- World + camera (originals are remembered and restored)
----------------------------------------------------------------
_Z.World = { lighting = game:GetService("Lighting"), saved = {}, fov = nil }
function _Z.World.hold(prop, on, value)
	local W = _Z.World
	if on then
		if W.saved[prop] == nil then W.saved[prop] = W.lighting[prop] end
		W.lighting[prop] = value
	elseif W.saved[prop] ~= nil then
		W.lighting[prop] = W.saved[prop]
		W.saved[prop] = nil
	end
end
function _Z.World.step()
	local W, S = _Z.World, _Z.S
	W.hold("FogEnd", S.fogOn, S.fogEnd)
	W.hold("FogStart", S.fogOn, 0)
	W.hold("FogColor", S.fogOn, _Z.col(S.fogColor))
	W.hold("Brightness", S.lightOn, S.brightness)
	W.hold("ExposureCompensation", S.lightOn, S.exposure)
	W.hold("ClockTime", S.lightOn, S.clockTime)
	local cam = _Z.cam()
	if not cam then return end
	if S.camFovOn then
		W.fov = W.fov or cam.FieldOfView
		cam.FieldOfView = S.camFov
	elseif W.fov then
		cam.FieldOfView = W.fov
		W.fov = nil
	end
end
function _Z.World.restore()
	_Z.S.fogOn, _Z.S.lightOn, _Z.S.camFovOn = false, false, false
	_Z.World.step()
end

-- ring drawn on the locked target
_Z.marker = _Z.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 18, 0, 18), BackgroundTransparency = 1, Visible = false }, _Z.layer)
_Z.corner(_Z.marker, 9)
_Z.stroke(_Z.marker, "accent", 2)
function _Z.stepMarker()
	local t = _Z.aim.target or _Z.silent.target
	if _Z.S.aimMarker and _Z.Auth.ok and t and t.Parent then
		local part = _Z.partFor(t, _Z.S.aimPart, _Z.UIS:GetMouseLocation())
		if part then
			local sp, on = _Z.cam():WorldToViewportPoint(part.Position)
			if on and sp.Z > 0 then
				_Z.marker.Position = UDim2.new(0, sp.X, 0, sp.Y)
				_Z.marker.Visible = true
				return
			end
		end
	end
	_Z.marker.Visible = false
end

----------------------------------------------------------------
-- Pages
----------------------------------------------------------------
local P = _Z.pages
do
	local c = _Z.section(P.Aim, "Aimbot", "Camera and mouse lock", 1, "aimEnabled", function(on) if not on then _Z.aim.locked, _Z.aim.target = false, nil end end)
	_Z.keyRow(c, "Aim key", "aimBind")
	_Z.keyRow(c, "Second aim key", "aimBind2")
	_Z.slider(c, "FOV size", "fovRadius", 20, 600, "%d px", 1)
	_Z.slider(c, "Smoothing", nil, 0, 100, "%d", 1, function() return math.floor(_Z.S.aimCamSmoothX * 100 + 0.5) end, function(v)
		local n = v / 100
		_Z.S.aimCamSmoothX, _Z.S.aimCamSmoothY, _Z.S.aimMouseSmoothX, _Z.S.aimMouseSmoothY = n, n, n, n
	end)

	local t = _Z.section(P.Aim, "Triggerbot", "Fires when on target", 1, "trigOn")
	_Z.keyRow(t, "Trigger key", "trigBind")
	_Z.multi(t, "Hitboxes", "trigHit", { "Head", "Torso", "Arms", "Legs", "Root" })
	_Z.slider(t, "Delay", "trigDelay", 0, 300, "%d ms", 1)

	local tt = _Z.section(P.Aim, "Trigger tuning", "Range and speed", 1)
	_Z.slider(tt, "Range", "trigDist", 10, 1500, "%d m", 5)
	_Z.slider(tt, "Fire rate", "trigRate", 1, 500, "%d ms", 1)
	_Z.check(tt, "Hold key to fire", "trigHold")
	_Z.check(tt, "Wall check", "trigWallCheck")

	local g = _Z.section(P.Aim, "Target", "What gets picked", 2)
	_Z.drop(g, "Hitboxes", "aimPart", _Z.BODY_PARTS)
	_Z.drop(g, "Priority", "aimPriority", _Z.PRIORITY)
	_Z.slider(g, "Max distance", "aimDistance", 20, 2000, "%d m", 5)

	local k = _Z.section(P.Aim, "Checks", "Filters and helpers", 2)
	_Z.check(k, "Visible check", "aimWallCheck")
	_Z.check(k, "Team check", "teamCheck")
	_Z.check(k, "Ignore knocked", "knockCheck")
	_Z.check(k, "Prediction", "aimPredict")
	_Z.check(k, "Target marker", "aimMarker")

	local a = _Z.section(P.Aim, "Tuning", "Lock behaviour", 2)
	_Z.drop(a, "Key mode", "aimMode", { "Hold", "Toggle" }, function() _Z.aim.locked, _Z.aim.holding, _Z.aim.target = false, false, nil end)
	_Z.drop(a, "Aim type", "aimType", { "Camera", "Mouse" })
	_Z.check(a, "Show FOV circle", "fovOn", nil, "fovColor")
	_Z.check(a, "Only inside FOV", "aimFovOnly")
	_Z.check(a, "Sticky aim", "aimSticky")
	_Z.check(a, "Auto prediction", "aimAutoPredict")
	_Z.slider(a, "Hit chance", "aimHitChance", 1, 100, "%d%%", 1)
	_Z.slider(a, "Mouse sensitivity", "aimMouseSens", 0.1, 4, "%.2f", 0.05)
	_Z.slider(a, "Prediction X", "aimPredictX", 0, 1, "%.3f", 0.005)
	_Z.slider(a, "Prediction Y", "aimPredictY", 0, 1, "%.3f", 0.005)
	_Z.slider(a, "Prediction Z", "aimPredictZ", 0, 1, "%.3f", 0.005)

	local s = _Z.section(P.Aim, "Silent aim", "No camera movement", 1, "saOn", function(on) if not on then _Z.silent.target, _Z.silent.holding = nil, false end end)
	_Z.keyRow(s, "Silent key", "saBind")
	_Z.drop(s, "Hitboxes", "saPart", _Z.BODY_PARTS)
	_Z.slider(s, "FOV size", "saFovRadius", 20, 600, "%d px", 1)
	_Z.slider(s, "Hit chance", "saHitChance", 1, 100, "%d%%", 1)
	_Z.check(s, "Sticky aim", "saSticky")
	_Z.check(s, "Spoof mouse", "saSpoofMouse")
	_Z.check(s, "Only inside FOV", "saFovOnly")
end
do
	local f = _Z.section(P.Rage, "Fly", "Free movement", 1, "flyOn")
	_Z.keyRow(f, "Fly key", "flyBind")
	_Z.drop(f, "Key mode", "flyMode", { "Toggle", "Hold" })
	_Z.slider(f, "Speed", "flySpeed", 10, 500, "%d", 5)

	local b = _Z.section(P.Rage, "Bullet TP", "Pulls target to you", 1, "btpOn")
	_Z.keyRow(b, "Bullet TP key", "btpBind")
	_Z.drop(b, "Hitboxes", "btpPart", _Z.BODY_PARTS)
	_Z.slider(b, "Offset", "btpOffset", 2, 30, "%d m", 1)
	_Z.slider(b, "Hold time", "btpTime", 40, 600, "%d ms", 10)
	_Z.check(b, "Only inside FOV", "btpFovOnly")

	local o = _Z.section(P.Rage, "Orbit", "Circle the target", 2, "orbitOn")
	_Z.keyRow(o, "Orbit key", "orbitBind")
	_Z.drop(o, "Key mode", "orbitMode", { "Toggle", "Hold" })
	_Z.slider(o, "Radius", "orbitRadius", 3, 60, "%d m", 1)
	_Z.slider(o, "Speed", "orbitSpeed", 0.2, 12, "%.1f", 0.1)
	_Z.slider(o, "Height", "orbitHeight", -10, 30, "%d m", 1)
	_Z.slider(o, "Range", "orbitDist", 20, 2000, "%d m", 10)
	_Z.check(o, "Only inside FOV", "orbitFovOnly")

	local h = _Z.section(P.Rage, "Hitbox expander", "Bigger enemy parts", 2, "hbeOn", function(on) if not on then _Z.HBE.restoreAll() end end)
	_Z.drop(h, "Part", "hbePart", _Z.HBE_PARTS)
	_Z.slider(h, "Size", "hbeSize", 2, 40, "%d", 1)
	_Z.slider(h, "Transparency", "hbeTransp", 0, 1, "%.2f", 0.05)
	_Z.slider(h, "Range", "hbeDist", 50, 1500, "%d m", 10)
	_Z.check(h, "Outline", "hbeOutline", nil, "hbeColor")
	_Z.check(h, "Tint part", "hbeTint")
end
do
	local f = _Z.section(P.World, "Fog", "Distance haze", 1, "fogOn")
	_Z.slider(f, "Distance", "fogEnd", 50, 5000, "%d m", 10)
	_Z.colorRow(f, "Fog color", "fogColor")
	local l = _Z.section(P.World, "Lighting", "Client-side only", 2, "lightOn")
	_Z.slider(l, "Brightness", "brightness", 0, 10, "%.1f", 0.1)
	_Z.slider(l, "Exposure", "exposure", -3, 3, "%.1f", 0.1)
	_Z.slider(l, "Time of day", "clockTime", 0, 24, "%.1f", 0.1)
	local c = _Z.section(P.World, "Camera", "Field of view", 1, "camFovOn")
	_Z.slider(c, "Camera FOV", "camFov", 40, 120, "%d", 1)
end
do
	local c = _Z.section(P.Visuals, "Player ESP", "Boxes and names", 1, "espOn")
	_Z.keyRow(c, "ESP key", "espBind")
	_Z.drop(c, "Box style", "espBoxStyle", _Z.BOX_STYLES)
	_Z.check(c, "Filled box", "espFill", nil, "espBoxColor")
	_Z.check(c, "Name", "espName", nil, "espNameColor")
	_Z.check(c, "Distance", "espDist", nil, "espDistColor")
	_Z.check(c, "Skeleton", "espSkeleton", nil, "espSkelColor")
	_Z.check(c, "Snaplines", "espTracer", nil, "espTracerColor")
	_Z.drop(c, "Snapline from", "espTracerFrom", _Z.TRACER_FROM)
	local b = _Z.section(P.Visuals, "Bars and info", "Extra labels", 2)
	_Z.check(b, "Health bar", "espHealth")
	_Z.check(b, "Health number", "espHpText")
	_Z.check(b, "Held tool", "espTool")
	_Z.slider(b, "Text size", "espTextSize", 10, 20, "%d", 1)
	local h = _Z.section(P.Visuals, "Chams", "Through walls", 2, "espChams")
	_Z.colorRow(h, "Fill color", "espChamFill")
	_Z.colorRow(h, "Outline color", "espChamOutline")
	_Z.slider(h, "Fill opacity", "espFillAlpha", 0, 1, "%.2f", 0.01)
	local k = _Z.section(P.Visuals, "Filters", "Who is drawn", 2)
	_Z.check(k, "Hide teammates", "espTeamCheck")
	_Z.check(k, "Team color", "espTeamColor")
	_Z.slider(k, "Render distance", "espMaxDist", 100, 3000, "%d m", 50)
end
do
	local w = _Z.section(P.Movement, "Walkspeed", "Run faster", 1, "wsOn")
	_Z.keyRow(w, "Walkspeed key", "wsBind")
	_Z.drop(w, "Key mode", "wsMode", { "Toggle", "Hold" })
	_Z.slider(w, "Speed", "wsValue", 16, 300, "%d", 1)
	local j = _Z.section(P.Movement, "Jump power", "Jump higher", 2, "jpOn")
	_Z.keyRow(j, "Jump key", "jpBind")
	_Z.drop(j, "Key mode", "jpMode", { "Toggle", "Hold" })
	_Z.slider(j, "Power", "jpValue", 50, 500, "%d", 5)
	local u = _Z.section(P.Movement, "Utility", "Small helpers", 1)
	_Z.check(u, "Anti AFK", "afkOn")
end

----------------------------------------------------------------
-- Players: whitelist + targeting
----------------------------------------------------------------
do
	local w = _Z.section(P.Players, "Whitelist", "Never targeted", 1)
	local filter = _Z.input(w, "Search players...")
	local list = _Z.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = _Z.ord() }, w.body)
	_Z.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	rebuildPlayers = function()
		for _, ch in ipairs(list:GetChildren()) do if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end end
		local q = filter.Text:lower()
		local shown = 0
		for _, p in ipairs(_Z.Players:GetPlayers()) do
			if p ~= _Z.lp and (q == "" or p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
				shown += 1
				local r = _Z.box(list, { Size = UDim2.new(1, 0, 0, 42), LayoutOrder = shown }, "ctrl", 7)
				local av = _Z.new("ImageLabel", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0, 6, 0, 6), BorderSizePixel = 0, Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150" }, r)
				_Z.corner(av, 15)
				_Z.label(r, p.DisplayName, UDim2.new(1, -120, 0, 15), UDim2.new(0, 44, 0, 6), 12, "text", FB)
				_Z.label(r, "@" .. p.Name, UDim2.new(1, -120, 0, 14), UDim2.new(0, 44, 0, 22), 10, "muted")
				local b = _Z.btnBase(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.new(0, 68, 0, 24), TextSize = 10, Font = FB }, "card", 6)
				local id = tostring(p.UserId)
				local function style()
					local on = _Z.S.whitelist[id]
					b.Text = on and "Listed" or "Add"
					b.BackgroundColor3 = _Z.Skin.cur[on and "accent" or "card"]
					b.TextColor3 = _Z.Skin.cur[on and "ink" or "text"]
				end
				style()
				_Z.track(b.MouseButton1Click:Connect(function()
					if _Z.S.whitelist[id] then _Z.S.whitelist[id] = nil else _Z.S.whitelist[id] = true end
					style()
					if _Z.S.whitelist[id] and _Z.aim.target and _Z.Players:GetPlayerFromCharacter(_Z.aim.target) == p then _Z.aim.target, _Z.aim.locked = nil, false end
					toast(p.DisplayName, _Z.S.whitelist[id] and "on" or "off", _Z.S.whitelist[id] and "Added to whitelist" or "Removed from whitelist")
				end))
			end
		end
		if shown == 0 then _Z.label(list, "No players found", UDim2.new(1, 0, 0, 24), nil, 11, "muted") end
	end
	_Z.track(filter:GetPropertyChangedSignal("Text"):Connect(function() rebuildPlayers() end))
	_Z.button(w, "Clear whitelist", function() _Z.S.whitelist = {} rebuildPlayers() toast("Whitelist cleared", "off") end)

	local t = _Z.section(P.Players, "Targeting", "Applies to all aim", 2)
	_Z.check(t, "Ignore friends", "ignoreFriends")
	_Z.check(t, "Team check", "teamCheck")
	_Z.check(t, "Ignore knocked", "knockCheck")
	_Z.check(t, "Ragdoll counts as knocked", "knockStates")
	_Z.check(t, "Skip forcefield", "trigFFCheck")
	_Z.drop(t, "Knife check", "trigKnifeMode", _Z.KN.LIST)
end

----------------------------------------------------------------
-- Configs
----------------------------------------------------------------
do
	local c = _Z.section(P.Configs, "Create profile", "Save current setup", 1)
	local nameBox = _Z.input(c, "Profile name...")
	local listCard = _Z.section(P.Configs, "Profiles", "Load, save or delete", 2)
	local list = _Z.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = _Z.ord() }, listCard.body)
	_Z.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local function save(n)
		if not _Z.hasFS then toast("Not saved", "error", "No file functions here") return false end
		_Z.ensureFolder()
		local ok = pcall(writefile, _Z.cfgPath(n), _Z.HttpService:JSONEncode(_Z.snapshot()))
		toast(ok and "Saved" or "Not saved", ok and "on" or "error", n)
		return ok
	end
	local function load(n)
		local ok, raw = pcall(readfile, _Z.cfgPath(n))
		local ok2, dec = false, nil
		if ok then ok2, dec = pcall(function() return _Z.HttpService:JSONDecode(raw) end) end
		if ok2 and type(dec) == "table" then
			_Z.applyCfg(dec)
			refreshAll()
			toast("Loaded", "on", n)
		else
			toast("Could not load", "error", n)
		end
	end
	rebuildCfgs = function()
		for _, ch in ipairs(list:GetChildren()) do if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end end
		local names = _Z.listCfgs()
		if #names == 0 then _Z.label(list, "No saved profiles", UDim2.new(1, 0, 0, 24), nil, 11, "muted") end
		for i, n in ipairs(names) do
			local r = _Z.box(list, { Size = UDim2.new(1, 0, 0, 34), LayoutOrder = i }, "ctrl", 7)
			_Z.label(r, n, UDim2.new(1, -140, 1, 0), UDim2.new(0, 10, 0, 0), 11, "text", FB)
			local function mini(text, x, role, cb)
				local b = _Z.btnBase(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.new(0, 40, 0, 24), Text = text, TextSize = 10, Font = FB }, role, 6)
				_Z.skin(b, "TextColor3", role == "accent" and "ink" or "text")
				_Z.track(b.MouseButton1Click:Connect(function() cb(b) end))
			end
			mini("Load", -94, "accent", function() load(n) end)
			mini("Save", -50, "ctrlHi", function() save(n) end)
			local armed = 0
			mini("Del", -6, "ctrlHi", function(b)
				if os.clock() - armed < 2 then
					if type(delfile) == "function" then pcall(delfile, _Z.cfgPath(n)) end
					rebuildCfgs()
				else
					armed = os.clock()
					b.Text = "Sure?"
					task.delay(2, function() if b.Parent then b.Text = "Del" end end)
				end
			end)
		end
	end
	_Z.button(c, "Create profile", function()
		local n = _Z.sanitize(nameBox.Text)
		if n == "" then toast("Type a name first", "error") return end
		if save(n) then nameBox.Text = "" rebuildCfgs() end
	end, true)
	local sh = _Z.section(P.Configs, "Share", "Copy or paste text", 1)
	local paste = _Z.input(sh, "Paste profile text...")
	_Z.button(sh, "Copy current", function()
		local raw = _Z.HttpService:JSONEncode(_Z.snapshot())
		if type(setclipboard) == "function" then pcall(setclipboard, raw) toast("Copied", "on") else paste.Text = raw end
	end)
	_Z.button(sh, "Import text", function()
		local ok, dec = pcall(function() return _Z.HttpService:JSONDecode(paste.Text) end)
		if ok and type(dec) == "table" then _Z.applyCfg(dec) refreshAll() toast("Imported", "on") else toast("Invalid text", "error") end
	end)
	_Z.button(sh, "Reset to defaults", function() _Z.applyCfg(_Z.DEFAULTS_COPY()) refreshAll() toast("Settings reset", "on") end)
end

----------------------------------------------------------------
-- Settings
----------------------------------------------------------------
do
	local w = _Z.section(P.Settings, "Window", "Menu behaviour", 1)
	_Z.keyRow(w, "Menu key", "menuBind")
	_Z.check(w, "Lock position", "lockUi")
	_Z.button(w, "Reset position", function() _Z.tgtXY(0, 0) end)
	local n = _Z.section(P.Settings, "Notifications", "Stacked alerts", 2, "toasts")
	_Z.drop(n, "Position", "toastPos", _Z.TOAST_POS, function() _Z.placeToasts() toast("Alerts appear here", "on", nil, true) end)
	_Z.slider(n, "Duration", "toastDur", 1, 8, "%d s", 1)
	_Z.button(n, "Test notification", function() toast("Test notification", "on", "Looking good", true) end)
	local s = _Z.section(P.Settings, "Session", "Close the script", 1)
	local armed = 0
	_Z.button(s, "Unload Sirius", function(b)
		if os.clock() - armed < 3 then unload() return end
		armed = os.clock()
		b.Text = "Click again to confirm"
		task.delay(3, function() if b.Parent then b.Text = "Unload Sirius" end end)
	end)
end

refreshAll = function()
	for _, f in ipairs(_Z.refreshers) do f() end
	_Z.placeToasts()
	rebuildPlayers()
end

----------------------------------------------------------------
-- Search (Ctrl F)
----------------------------------------------------------------
local function filterPage(page, q)
	local any = false
	for _, card in ipairs(page.cards) do
		local titleHit = card.title:find(q, 1, true) ~= nil
		local shown = q == "" or titleHit
		for _, row in ipairs(card.rows) do
			local hit = q == "" or titleHit or row.q:find(q, 1, true) ~= nil
			row.frame.Visible = hit
			if hit then shown = true end
		end
		card.frame.Visible = shown
		if shown then any = true end
	end
	return any
end
_Z.track(_Z.search:GetPropertyChangedSignal("Text"):Connect(function()
	local q = _Z.search.Text:lower()
	local found = {}
	for _, name in ipairs(_Z.TABS) do found[name] = filterPage(_Z.pages[name], q) end
	if q ~= "" and not found[_Z.currentTab] then
		for _, name in ipairs(_Z.TABS) do
			if found[name] then setTab(name) break end
		end
	end
end))

----------------------------------------------------------------
-- Show / hide, drag, keys
----------------------------------------------------------------
_Z.pill = _Z.btnBase(_Z.layer, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.new(0, 104, 0, 32), Visible = false }, "a", 16)
_Z.stroke(_Z.pill, "line", 1)
_Z.logo(_Z.pill, 20, UDim2.new(0, 12, 0, 6))
_Z.label(_Z.pill, "sirius", UDim2.new(0, 60, 1, 0), UDim2.new(0, 40, 0, 0), 13, "text", FB)

local posX, posY, tgtX, tgtY = 0, 0, 0, 0
_Z.tgtXY = function(x, y) tgtX, tgtY = x, y end
_Z.moveShell = function(dt)
	local a = 1 - math.exp(-16 * dt)
	posX, posY = posX + (tgtX - posX) * a, posY + (tgtY - posY) * a
	_Z.shell.Position = UDim2.new(0.5, posX, 0.5, posY)
end
_Z.menuTok = 0
showMenu = function(show)
	_Z.menuShown = show
	_Z.menuTok += 1
	local tok = _Z.menuTok
	_Z.closeModal()
	_Z.listening = nil
	if show then
		_Z.pill.Visible = false
		_Z.main.Visible = true
		for _, g in ipairs(_Z.glows) do g.Visible = true end
		_Z.shellScale.Scale = _Z.fitK() * 0.94
		_Z.tw(_Z.shellScale, { Scale = _Z.fitK() }, 0.3, ES.Back)
		_Z.tw(_Z.main, { GroupTransparency = 0 }, 0.22)
	else
		for _, g in ipairs(_Z.glows) do g.Visible = false end
		_Z.tw(_Z.shellScale, { Scale = _Z.fitK() * 0.94 }, 0.18)
		_Z.tw(_Z.main, { GroupTransparency = 1 }, 0.18)
		task.delay(0.2, function()
			if _Z.menuTok ~= tok then return end
			_Z.main.Visible = false
			_Z.pill.Visible = true
		end)
	end
end
_Z.track(_Z.closeBtn.MouseButton1Click:Connect(function() showMenu(false) end))
_Z.track(_Z.pill.MouseButton1Click:Connect(function() if _Z.Auth.ok then showMenu(true) end end))
_Z.drag = nil
_Z.track(_Z.header.InputBegan:Connect(function(i)
	if _Z.S.lockUi or not _Z.Auth.ok then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		local m = _Z.UIS:GetMouseLocation()
		_Z.drag = { mx = m.X, my = m.Y, x0 = tgtX, y0 = tgtY }
	end
end))

local function isAimKey(s) return s == _Z.S.aimBind or s == _Z.S.aimBind2 end
_Z.track(_Z.UIS.InputBegan:Connect(function(i, gp)
	if killed or not _Z.Auth.ok then return end
	local s = _Z.serialize(i)
	if _Z.listening then
		if i.KeyCode == Enum.KeyCode.Escape then
			_Z.listening.show()
		else
			if not s then return end
			_Z.S[_Z.listening.key] = s
			_Z.listening.show()
		end
		_Z.listening = nil
		return
	end
	if not s then return end
	if i.KeyCode == Enum.KeyCode.F and _Z.menuShown and _Z.UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
		task.defer(function() _Z.search:CaptureFocus() end)
		return
	end
	if _Z.UIS:GetFocusedTextBox() then return end
	if s == _Z.S.menuBind then showMenu(not _Z.menuShown) return end
	-- keyboard binds ignore gameProcessed (games often swallow keys); mouse binds never fire from our own menu
	local isMouse = s:sub(1, 6) == "Mouse:"
	if isMouse and (gp or (_Z.menuShown and _Z.overMain())) then return end
	if s == "Mouse:1" and _Z.S.saOn and _Z.silent.holding and _Z.silent.target and _Z.S.saSpoofMouse and _Z.VIM then
		local part = _Z.partFor(_Z.silent.target, _Z.S.saPart, _Z.UIS:GetMouseLocation())
		if part and _Z.rollHit("saHitChance") then
			local sp, on = _Z.cam():WorldToViewportPoint(part.Position)
			if on and sp.Z > 0 then
				local cur = _Z.UIS:GetMouseLocation()
				pcall(function() _Z.VIM:SendMouseMoveEvent(sp.X, sp.Y, game) end)
				task.delay(0.03, function() pcall(function() _Z.VIM:SendMouseMoveEvent(cur.X, cur.Y, game) end) end)
			end
		end
	end
	local changed = false
	local function toggle(key, name)
		_Z.S[key] = not _Z.S[key]
		changed = true
		flag(name, _Z.S[key])
	end
	if s == _Z.S.espBind then toggle("espOn", "ESP") end
	if isAimKey(s) and _Z.S.aimEnabled then
		if _Z.S.aimMode == "Hold" then
			_Z.aim.holding = true
		elseif _Z.aim.locked then
			_Z.aim.locked, _Z.aim.target = false, nil
			flag("Aimbot", false)
		elseif _Z.aliveChar(_Z.lp.Character) then
			_Z.aim.target, _Z.aim.hit = _Z.acquire(), nil
			_Z.aim.locked = _Z.aim.target ~= nil
			if _Z.aim.locked then flag("Aimbot", true) else toast("Aimbot", "warn", "No target found") end
		end
	end
	if s == _Z.S.saBind and _Z.S.saOn then _Z.silent.holding = true end
	if s == _Z.S.trigBind then
		if _Z.S.trigHold then _Z.trig.holding = true else toggle("trigOn", "Triggerbot") end
	end
	if s == _Z.S.wsBind then if _Z.S.wsMode == "Hold" then _Z.loc.wsHold = true else toggle("wsOn", "Walkspeed") end end
	if s == _Z.S.jpBind then if _Z.S.jpMode == "Hold" then _Z.loc.jpHold = true else toggle("jpOn", "Jump power") end end
	if s == _Z.S.flyBind then if _Z.S.flyMode == "Hold" then _Z.Rage.flyHold = true else toggle("flyOn", "Fly") end end
	if s == _Z.S.orbitBind then if _Z.S.orbitMode == "Hold" then _Z.Rage.orbitHold = true else toggle("orbitOn", "Orbit") end end
	if s == _Z.S.btpBind then toggle("btpOn", "Bullet TP") end
	if s == "Mouse:1" then _Z.Rage.bullet() end
	if changed then refreshAll() end
end))
_Z.track(_Z.UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		_Z.drag, _Z.activeDrag = nil, nil
	end
	local s = _Z.serialize(i)
	if not s then return end
	if isAimKey(s) then _Z.aim.holding = false if _Z.S.aimMode == "Hold" then _Z.aim.target = nil end end
	if s == _Z.S.saBind then _Z.silent.holding, _Z.silent.target = false, nil end
	if s == _Z.S.trigBind then _Z.trig.holding = false end
	if s == _Z.S.wsBind then _Z.loc.wsHold = false end
	if s == _Z.S.jpBind then _Z.loc.jpHold = false end
	if s == _Z.S.flyBind then _Z.Rage.flyHold = false end
	if s == _Z.S.orbitBind then _Z.Rage.orbitHold = false end
end))
_Z.track(_Z.UIS.WindowFocusReleased:Connect(function()
	_Z.aim.holding, _Z.trig.holding, _Z.drag, _Z.activeDrag = false, false, nil, nil
	_Z.loc.wsHold, _Z.loc.jpHold, _Z.Rage.flyHold, _Z.Rage.orbitHold, _Z.silent.holding = false, false, false, false, false
end))
_Z.track(_Z.Players.PlayerAdded:Connect(function(p) _Z.queryFriend(p) rebuildPlayers() end))
_Z.track(_Z.Players.PlayerRemoving:Connect(function(p) _Z.ESP.remove(p) task.defer(rebuildPlayers) end))
for _, p in ipairs(_Z.Players:GetPlayers()) do _Z.queryFriend(p) end

pcall(function()
	local VU = game:GetService("VirtualUser")
	_Z.track(_Z.lp.Idled:Connect(function()
		if _Z.S.afkOn then pcall(function() VU:CaptureController() VU:ClickButton2(Vector2.new(0, 0)) end) end
	end))
end)

----------------------------------------------------------------
-- Frame loop
----------------------------------------------------------------
_Z.track(_Z.RunService.RenderStepped:Connect(function(dt)
	if killed then return end
	local sdt = math.min(dt, 0.1)
	if _Z.drag and not _Z.S.lockUi then
		local m = _Z.UIS:GetMouseLocation()
		_Z.tgtXY(_Z.drag.x0 + (m.X - _Z.drag.mx), _Z.drag.y0 + (m.Y - _Z.drag.my))
	end
	_Z.moveShell(sdt)
	if _Z.activeDrag then _Z.activeDrag() end
	for _, f in ipairs(_Z.Hooks.list) do f(sdt) end
	local m = _Z.UIS:GetMouseLocation()
	local fc = fovColor()
	local spinAng = (os.clock() * 220) % 360
	local showFov = _Z.S.fovOn and _Z.Auth.ok and not _Z.Auth.panicHide
	local showSfov = _Z.S.saOn and _Z.silent.holding and _Z.Auth.ok and not _Z.Auth.panicHide
	local sfc = _Z.Skin.cur.bad
	if fovDraw then
		pcall(function()
			fovDraw.Visible = showFov
			if showFov then fovDraw.Color, fovDraw.Position, fovDraw.Radius = fc, m, _Z.S.fovRadius end
			fovSpinDraw.Visible = showFov and _Z.S.fovSpin
			if showFov and _Z.S.fovSpin then
				local rad = math.rad(spinAng)
				fovSpinDraw.Color, fovSpinDraw.From, fovSpinDraw.To = fc, m, m + Vector2.new(math.cos(rad), math.sin(rad)) * _Z.S.fovRadius
			end
			sfovDraw.Visible = showSfov
			if showSfov then sfovDraw.Color, sfovDraw.Position, sfovDraw.Radius = sfc, m, _Z.S.saFovRadius end
			sfovSpinDraw.Visible = showSfov and _Z.S.saFovSpin
			if showSfov and _Z.S.saFovSpin then
				local rad = math.rad(-spinAng)
				sfovSpinDraw.Color, sfovSpinDraw.From, sfovSpinDraw.To = sfc, m, m + Vector2.new(math.cos(rad), math.sin(rad)) * _Z.S.saFovRadius
			end
		end)
	end
	if fovFrame then
		fovFrame.Visible = showFov
		if showFov then
			fovStroke.Color = fc
			fovFrame.Size = UDim2.new(0, _Z.S.fovRadius * 2, 0, _Z.S.fovRadius * 2)
			fovFrame.Position = UDim2.new(0, m.X, 0, m.Y)
			fovStrokeGrad.Rotation = _Z.S.fovSpin and spinAng or 0
		end
		sfovFrame.Visible = showSfov
		if showSfov then
			sfovStroke.Color = sfc
			sfovFrame.Size = UDim2.new(0, _Z.S.saFovRadius * 2, 0, _Z.S.saFovRadius * 2)
			sfovFrame.Position = UDim2.new(0, m.X, 0, m.Y)
			sfovStrokeGrad.Rotation = _Z.S.saFovSpin and -spinAng or 0
		end
	end
	if _Z.Auth.ok then
		_Z.updateEsp()
		_Z.stepLocal()
		_Z.World.step()
	end
	_Z.stepMarker()
end))

----------------------------------------------------------------
-- Unload
----------------------------------------------------------------
unload = function()
	if killed then return end
	_Z.S.wsOn, _Z.S.jpOn = false, false
	pcall(_Z.stepLocal)
	pcall(_Z.World.restore)
	pcall(_Z.HBE.restoreAll)
	pcall(_Z.Rage.flyOff)
	if _Z.trig.pressing and type(mouse1release) == "function" then pcall(mouse1release) end
	killed = true
	pcall(function() _Z.RunService:UnbindFromRenderStep("SiriusAim") end)
	pcall(function() _Z.RunService:UnbindFromRenderStep("SiriusTrig") end)
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
	for p in pairs(_Z.ESP.ents) do _Z.ESP.remove(p) end
	for _, d in ipairs({ fovDraw or false, fovSpinDraw or false, sfovDraw or false, sfovSpinDraw or false }) do
		if d then pcall(function() d.Visible = false d:Remove() end) end
	end
	pcall(function() _Z.gui:Destroy() end)
	if _Z.env.SiriusUnload == unload then _Z.env.SiriusUnload = nil end
end
_Z.env.SiriusUnload = unload

----------------------------------------------------------------
-- Startup: short loading screen, then the menu
----------------------------------------------------------------
setTab("Aim")
task.spawn(function()
	local over = _Z.new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 260, 0, 170), BorderSizePixel = 0, GroupTransparency = 1 }, _Z.layer)
	_Z.skin(over, "BackgroundColor3", "a")
	_Z.corner(over, 16)
	_Z.stroke(over, "line", 1)
	_Z.logo(over, 56, UDim2.new(0.5, -28, 0, 28))
	_Z.label(over, "sirius", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 94), 20, "text", FB, Enum.TextXAlignment.Center)
	local track = _Z.box(over, { Position = UDim2.new(0.5, -80, 0, 134), Size = UDim2.new(0, 160, 0, 3) }, "ctrlHi", 2)
	local fill = _Z.box(track, { Size = UDim2.new(0, 0, 1, 0) }, "accent", 2)
	_Z.tw(over, { GroupTransparency = 0 }, 0.25)
	_Z.tw(fill, { Size = UDim2.new(1, 0, 1, 0) }, 1.3, ES.Quad)
	task.wait(1.4)
	if killed then return end
	_Z.tw(over, { GroupTransparency = 1 }, 0.2)
	task.wait(0.22)
	over:Destroy()
	if killed then return end
	_Z.Auth.ok = true
	showMenu(true)
	toast("Welcome, " .. (_Z.lp.DisplayName ~= "" and _Z.lp.DisplayName or _Z.lp.Name), "on", "Press " .. _Z.bindText(_Z.S.menuBind) .. " to hide the menu")
end)
