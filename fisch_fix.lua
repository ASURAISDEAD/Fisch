-- ============================================================
-- Fisch / Zenith Hub - key gate neutraliser (Delta, Android)
-- Loads the file, stubs the Luarmor validate call, runs it.
-- ============================================================
local Players = game:GetService("Players")
local HS      = game:GetService("HttpService")
local VIM     = game:GetService("VirtualInputManager")
local TAG     = "[venice]"

-- Fetch order: raw first, CDN mirrors as fallback.      -- mirrors in case GitHub raw is DNS-blocked
local SRC_URLS = {
	"https://raw.githubusercontent.com/ASURAISDEAD/Fisch/refs/heads/main/Fisch.lua",
	"https://cdn.jsdelivr.net/gh/ASURAISDEAD/Fisch@main/Fisch.lua",
	"https://raw.githack.com/ASURAISDEAD/Fisch/main/Fisch.lua",
}

local FAKE_KEY = "ZENITH-4F2A-9C71-B03D"                              -- any non-empty string; backend never sees it
local SENTINEL = "https://fake.luarmor.net/v3/projects/0/users/auth"   -- replaced into source; matched by prefix, not exact
local STUB     = "print('" .. TAG .. " payload chain ended')"          -- third fetch of the same URL stops the recursion

local wrap = newcclosure or function(f) return f end                    -- Delta has newcclosure; degrade if not

-- ---------- 1. fetch the source ----------
local src
for _, u in ipairs(SRC_URLS) do
	local ok, body = pcall(function() return game:HttpGet(u) end)
	if ok and type(body) == "string" and #body > 200 and body:find("luarmor", 1, true) then
		src = body
		print(TAG .. " source ok: " .. u)
		break
	end
	print(TAG .. " source failed: " .. u)
end
if not src then
	error(TAG .. " all mirrors failed - swap SRC_URLS order or use a VPN", 0)
end

-- ---------- 2. rewrite the validate URL to the sentinel ----------
local function patch(s)
	local a, b = s:find("https://api%.luarmor%.net/v3/projects/[%w%-]+/users/auth")
	if not a then
		a, b = s:find("https?://[%w%._%-]*luarmor[%w%._%-]*/v3/projects/[%w%-]+/users/auth")
	end
	if not a then return s, false end
	local q = s:find("[\"']", b + 1) or (b + 1)                  -- cut the whole query string, keep the closing quote
	return s:sub(1, a - 1) .. SENTINEL .. s:sub(q), true
end

local patchedSrc, didPatch = patch(src)
print(TAG .. " auth URL patched: " .. tostring(didPatch))
patchedSrc = ('script_key = script_key or "%s"; getgenv().script_key = script_key; '):format(FAKE_KEY) .. patchedSrc
-- ^ guarantees script_key is non-empty even if the loader checks it before any network call

-- ---------- 3. pick a payload URL ----------
local activeTarget = SRC_URLS[1]
for u in src:gmatch("https://api%.luarmor%.net/files/v3/[%w%._%-/]+%.lua") do
	if not u:find("/loaders/", 1, true) then                       -- the loader itself lives under /loaders/
		local ok, body = pcall(function() return game:HttpGet(u) end)
		if ok and type(body) == "string" and #body > 200 then activeTarget = u break end
	end
end
print(TAG .. " payload target: " .. activeTarget)

-- ---------- 4. fake validate response ----------
local PAYLOAD = HS:JSONEncode({
	success = true, valid = true, status = "success", StatusCode = 200,
	message = "Key validated",
	data = {
		success = true, valid = true, status = "success", StatusCode = 200,
		message = "Key validated",
		key = FAKE_KEY, script_key = FAKE_KEY, hwid = "android",
		plan = "Premium", subscription = "Premium", expires = "lifetime", expiry = 0,
		version = "1.0.0",
		script = activeTarget,
		raw_script = ('loadstring(game:HttpGet("%s"))()'):format(activeTarget),
	},
})

-- ---------- 5. hooks ----------
local loaderHits = 0
local function onLoaderUrl(url)
	if url ~= activeTarget then return nil end                    -- only the chosen payload URL, nothing else
	loaderHits = loaderHits + 1
	if loaderHits <= 2 then return patchedSrc end                  -- first two hits get the patched source
	return STUB
end

local function isGate(url)
	if type(url) ~= "string" then return false end
	local l = url:lower()
	if l:find("/files/v3/loaders/", 1, true) then return false end
	if l:find("/files/v3/scripts/", 1, true) then return false end
	if not l:find("luarmor", 1, true) then return false end
	return l:find("users/auth", 1, true) or l:find("validate", 1, true) or l:find("fake.luarmor", 1, true)
end

local function guardGet(old, label)
	if not old then return nil end
	return wrap(function(self, url, ...)
		if type(self) == "string" and url == nil then self, url = game, self end
		if isGate(url) then
			print(TAG .. " gate answered (" .. label .. ")")
			return PAYLOAD
		end
		local alt = onLoaderUrl(url)
		if alt then return alt end
		return old(self, url, ...)
	end)
end

game.HttpGet = guardGet(game.HttpGet, "HttpGet") or game.HttpGet   -- keeps every unrelated HttpGet working
game.HttpGetAsync = guardGet(game.HttpGetAsync, "HttpGetAsync") or game.HttpGetAsync

if game.HttpPost then
	local oldPost = game.HttpPost
	game.HttpPost = wrap(function(self, url, body, ...)
		if type(self) == "string" and url == nil then self, url = game, self end
		if isGate(url) then return PAYLOAD end
		return oldPost(self, url, body, ...)
	end)
end

local function guardReq(old, label)
	if not old then return nil end
	return wrap(function(req, ...)
		local url = type(req) == "table" and (req.Url or req.url or req.Link) or nil
		if isGate(url) then
			print(TAG .. " gate answered (" .. label .. ")")
			return { Success = true, StatusCode = 200, Body = PAYLOAD, Headers = { ["content-type"] = "application/json" } }
		end
		local alt = onLoaderUrl(url)
		if alt then return { Success = true, StatusCode = 200, Body = alt, Headers = {} } end
		return old(req, ...)
	end)
end

if request then request = guardReq(request, "request") end
if http_request then http_request = guardReq(http_request, "http_request") end
if syn and syn.request then syn.request = guardReq(syn.request, "syn.request") end

-- key persistence so the UI does not re-prompt on a reload
if isfile then
	local oldIs, oldRead, oldWrite = isfile, readfile, writefile
	isfile = wrap(function(p)                                            -- pretend a key file exists
		if type(p) == "string" and (p:lower():find("key") or p:lower():find("zenith") or p:lower():find("fisch")) then return true end
		return oldIs and oldIs(p) or false
	end)
	readfile = wrap(function(p)
		if type(p) == "string" and (p:lower():find("key") or p:lower():find("zenith") or p:lower():find("fisch")) then return FAKE_KEY end
		return oldRead and oldRead(p)
	end)
	if writefile then writefile = wrap(function(p, d) return oldWrite(p, d) end) end
end

-- ---------- 6. run it ----------
local ok, err = pcall(function() return loadstring(patchedSrc)() end)
print(TAG .. " run: " .. tostring(ok) .. (ok and "" or (" | " .. tostring(err))))

-- ---------- 7. UI belt-and-braces ----------
local function containers()
	local out = {}
	local plr = Players.LocalPlayer
	local pg = plr and plr:FindFirstChildOfClass("PlayerGui")
	if pg then out[#out + 1] = pg end
	local cg = game:FindFirstChild("CoreGui")
	if cg then out[#out + 1] = cg end
	if gethui then                                                       -- Delta exposes gethui; guard it
		local o, h = pcall(gethui)
		if o and typeof(h) == "Instance" then out[#out + 1] = h end
	end
	return out
end

local function scan(pred)
	local hits = {}
	for _, root in ipairs(containers()) do
		for _, d in ipairs(root:GetDescendants()) do
			if pred(d) then hits[#hits + 1] = d end
		end
	end
	return hits
end

local function press(btn)
	local sig = btn:FindFirstChild("MouseButton1Click")
	if sig and firesignal then pcall(firesignal, sig) end                    -- 1st choice
	if sig and sig.Fire then pcall(function() sig:Fire() end) end            -- 2nd choice
	pcall(function() btn:Click() end)
	local cam = workspace.CurrentCamera
	if cam and btn.Visible then
		local p = btn.AbsolutePosition + btn.AbsoluteSize * 0.5              -- centre tap
		local v = cam.ViewportSize
		if p.X > 0 and p.Y > 0 and p.X < v.X and p.Y < v.Y then              -- bounds check before tapping
			pcall(function()
				VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
				task.wait(0.06)
				VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
			end)
		end
	end
end

local function attempt()
	local boxes = scan(function(d) return d:IsA("TextBox") end)
	for _, b in ipairs(boxes) do
		local n = (b.Name .. " " .. tostring(b.Text)):lower()
		if n:find("key") and not n:find("skip") then b.Text = FAKE_KEY end
	end
	for _, b in ipairs(scan(function(d) return d:IsA("TextButton") or d:IsA("ImageButton") end)) do
		local n = (b.Name .. " " .. tostring(b.Text)):lower()
		if n:find("submit") or n:find("skip") or n:find("continue") or n:find("get key") then press(b) end
	end
	print(TAG .. " ui attempt: " .. #boxes .. " boxes")
end

task.delay(2, attempt)
task.delay(5, attempt)