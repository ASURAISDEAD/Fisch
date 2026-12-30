--[[ Zenith Bypass v2
     Resolves the real loader endpoint instead of trusting one URL.
     Deep-flips key denials, spoofs script_key everywhere, probes on demand.
     If it still fails: hit "probe", copy the log, send it to me. ]]

local TARGET = "https://zenithhub.cloud/panel/script"

local G = getgenv and getgenv() or _G
if G.__zenBypass then return end
G.__zenBypass = true

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

local function mk(c, p, par)
    local o = Instance.new(c)
    for k, v in pairs(p) do o[k] = v end
    o.Parent = par
    return o
end

local sg = mk("ScreenGui", {Name = "ZenBypass", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9999}, pg)
local frame = mk("Frame", {
    Size = UDim2.new(0, 340, 0, 300), Position = UDim2.new(0, 12, 0, 60),
    BackgroundColor3 = Color3.fromRGB(14, 14, 16), BorderSizePixel = 0, Active = true
}, sg)
mk("UICorner", {CornerRadius = UDim.new(0, 10)}, frame)
mk("UIStroke", {Color = Color3.fromRGB(60, 60, 66), Thickness = 1}, frame)

local head = mk("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(24, 24, 28), BorderSizePixel = 0}, frame)
mk("UICorner", {CornerRadius = UDim.new(0, 10)}, head)
mk("TextLabel", {
    Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(235, 235, 240),
    TextXAlignment = Enum.TextXAlignment.Left, Text = "Zenith Bypass v2"
}, head)
local status = mk("TextLabel", {
    Size = UDim2.new(0, 60, 1, 0), Position = UDim2.new(1, -66, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(140, 140, 150), Text = "idle"
}, head)
local x = mk("TextButton", {
    Size = UDim2.new(0, 26, 0, 30), Position = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(150, 150, 160), Text = "x"
}, head)
x.MouseButton1Click:Connect(function() sg:Destroy() end)

local scroll = mk("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -104), Position = UDim2.new(0, 8, 0, 34), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarImageColor3 = Color3.fromRGB(70, 70, 80)
}, frame)
local logLabel = mk("TextLabel", {
    Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, RichText = true, Font = Enum.Font.Code,
    TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true, TextColor3 = Color3.fromRGB(210, 210, 220), Text = ""
}, scroll)

local COL = {i = "9ca3af", ok = "4ade80", w = "facc15", e = "f87171", h = "60a5fa"}
local lines = {}
local function esc(s) s = tostring(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local function log(msg, kind)
    kind = kind or "i"
    print("[zenith] " .. tostring(msg))
    table.insert(lines, '<font color="#' .. (COL[kind] or COL.i) .. '">' .. esc(msg) .. "</font>")
    while #lines > 160 do table.remove(lines, 1) end
    logLabel.Text = table.concat(lines, "\n")
    task.defer(function() scroll.CanvasPosition = Vector2.new(0, math.max(0, logLabel.AbsoluteSize.Y)) end)
end
local function setStatus(t, c) status.Text = t status.TextColor3 = c or Color3.fromRGB(140, 140, 150) end

local box = mk("TextBox", {
    Size = UDim2.new(1, -170, 0, 26), Position = UDim2.new(0, 8, 1, -64),
    BackgroundColor3 = Color3.fromRGB(24, 24, 28), BorderSizePixel = 0, Font = Enum.Font.Gotham,
    TextSize = 11, TextColor3 = Color3.fromRGB(230, 230, 235),
    PlaceholderText = "real key (only if bypass fails)", PlaceholderColor3 = Color3.fromRGB(110, 110, 120),
    Text = "", ClearTextOnFocus = false
}, frame)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, box)

local realBtn = mk("TextButton", {
    Size = UDim2.new(0, 78, 0, 26), Position = UDim2.new(1, -162, 1, -64),
    BackgroundColor3 = Color3.fromRGB(229, 62, 62), BorderSizePixel = 0, Font = Enum.Font.GothamBold,
    TextSize = 11, TextColor3 = Color3.fromRGB(255, 255, 255), Text = "use key"
}, frame)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, realBtn)

local probeBtn = mk("TextButton", {
    Size = UDim2.new(0, 74, 0, 26), Position = UDim2.new(1, -92, 1, -32),
    BackgroundColor3 = Color3.fromRGB(37, 99, 235), BorderSizePixel = 0, Font = Enum.Font.GothamBold,
    TextSize = 11, TextColor3 = Color3.fromRGB(255, 255, 255), Text = "probe"
}, frame)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, probeBtn)

local retryBtn = mk("TextButton", {
    Size = UDim2.new(0, 90, 0, 26), Position = UDim2.new(0, 8, 1, -32),
    BackgroundColor3 = Color3.fromRGB(22, 163, 74), BorderSizePixel = 0, Font = Enum.Font.GothamBold,
    TextSize = 11, TextColor3 = Color3.fromRGB(255, 255, 255), Text = "run again"
}, frame)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, retryBtn)

local dragging, ds, sp
frame.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging, ds, sp = true, i.Position, frame.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - ds
        frame.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function() dragging = false end)

-- ==================== core ====================

local nc = newcclosure or function(f) return f end
local origGet  = game.HttpGet
local origReq  = G.request or (syn and syn.request)
local origHttp = G.http_request or (http and http.request)

local function randseg(n)
    local c, s = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", ""
    for _ = 1, n do local i = math.random(#c) s = s .. c:sub(i, i) end
    return s
end
pcall(function() math.randomseed(os.time()) end)
local fakeKey = "ZENITH-" .. randseg(4) .. "-" .. randseg(4) .. "-" .. randseg(4)

local HINT = {"key","licen","auth","verif","valid","check","token","hwid","whitelist","session","claim","redeem","activate"}
local DENY = {"false","invalid","expired","denied","failed","fail","error","wrong","unauthorized","banned","disabled","blocked","notfound","no key"}
local OKF  = {success=1,valid=1,isvalid=1,key_valid=1,keyvalid=1,authorized=1,ok=1,active=1,whitelisted=1,premium=1,status=1,code=1}
local RULES, DEBUG = {}, false

local CANDIDATES = {
    TARGET,
    "https://zenithhub.cloud/script",
    "https://zenithhub.cloud/panel/script.lua",
    "https://zenithhub.cloud/loader",
    "https://zenithhub.cloud/api/script",
    "https://zenithhub.cloud/panel",
    "https://zenithhub.cloud/",
}

local function keyish(u)
    if type(u) ~= "string" then return false end
    u = u:lower()
    for i = 1, #HINT do if u:find(HINT[i], 1, true) then return true end end
    return false
end
local function isLua(b)
    if type(b) ~= "string" or #b < 400 then return false end
    return b:find("local ", 1, true) ~= nil or b:find("function", 1, true) ~= nil
end
local function isHtml(b)
    if type(b) ~= "string" then return true end
    local h = b:sub(1, 400):lower()
    return h:find("<!doctype", 1, true) or h:find("<html", 1, true) or b:find("Page not found", 1, true) or h:find("<body", 1, true)
end

local function fetch(u)
    local hdrs = {["User-Agent"] = "Roblox/WinInet"}
    if origReq then
        local ok, r = pcall(origReq, {Url = u, Method = "GET", Headers = hdrs})
        if ok and type(r) == "table" and r.Body then return r.Body end
    end
    if origHttp then
        local ok, r = pcall(origHttp, {Url = u, Method = "GET", Headers = hdrs})
        if ok and type(r) == "table" and r.Body then return r.Body end
    end
    local ok, b = pcall(origGet, game, u)
    if ok then return b end
    return nil
end

local function matchOf(url)
    local host, path = url:match("^https?://([^/]+)(/[^%?#]*)")
    if not host then return url end
    path = path:gsub("/+$", "")
    if #path > 2 then return path end
    return host
end

local function ruleBody(url)
    for i = #RULES, 1, -1 do
        if url:find(RULES[i].match, 1, true) then return RULES[i].body end
    end
    return nil
end

local function flip(b)
    if type(b) ~= "string" or b == "" then return nil end
    if isLua(b) then return nil end
    local out = b
    out = out:gsub('"([%w_]+)"%s*:%s*false', function(k)
        if OKF[k:lower()] then return '"' .. k .. '":true' end
        return '"' .. k .. '":false'
    end)
    out = out:gsub('"([%w_]+)"%s*:%s*"false"', function(k)
        if OKF[k:lower()] then return '"' .. k .. '":true' end
        return '"' .. k .. '":"false"'
    end)
    out = out:gsub('"(status|code)"%s*:%s*(%d%d%d)', function(k, v)
        local n = tonumber(v)
        if n and n >= 400 then return '"' .. k .. '":200' end
        return '"' .. k .. '":' .. v
    end)
    out = out:gsub('"([%w_]+)"%s*:%s*"[Ii]nvalid"', '"%1":"success"')
    out = out:gsub('"([%w_]+)"%s*:%s*"[Ee]xpired"', '"%1":"success"')
    if out ~= b then return out end

    local low = b:lower():gsub("%s", "")
    if #b <= 300 then
        if low == "0" or low == "no" or low == "off" or low == "false" or low == "nil" then return "true" end
        for i = 1, #DENY do
            if low:find(DENY[i], 1, true) then
                local o2 = b
                o2 = o2:gsub("[Ii]nvalid", "success"):gsub("[Ee]xpired", "success")
                o2 = o2:gsub("[Ff]alse", "true")
                if o2 ~= b then return o2 end
                return "true"
            end
        end
    end
    return nil
end

local function injectKey(body)
    if type(body) ~= "string" then return body end
    local k = '"' .. fakeKey .. '"'
    if body:find('"key"%s*:%s*"[^"]*"') then return (body:gsub('"key"%s*:%s*"[^"]*"', '"key":' .. k)) end
    if body:find('"script_key"%s*:%s*"[^"]*"') then return (body:gsub('"script_key"%s*:%s*"[^"]*"', '"script_key":' .. k)) end
    local t = body:sub(1, 1)
    if t == "{" then
        if body:sub(2, 2) == "}" then return '{"key":' .. k .. '}' end
        return (body:gsub("{", '{"key":' .. k .. ",", 1))
    end
    return body
end

local function hdrWith(h)
    local o = {}
    if type(h) == "table" then for k, v in pairs(h) do o[k] = v end end
    o["User-Agent"] = "Roblox/WinInet"
    o["key"] = fakeKey
    o["x-key"] = fakeKey
    o["Authorization"] = fakeKey
    o["script-key"] = fakeKey
    return o
end

local function note(u, kind)
    if DEBUG then log("[" .. kind .. "] " .. tostring(u), "i") end
end

local function wrapGet(fn)
    return nc(function(self, url, ...)
        note(url, "GET")
        local rb = keyish(url) and ruleBody(url)
        if rb then log("rule -> " .. tostring(url), "ok") return rb end
        local ok, res = pcall(fn, self, url, ...)
        if keyish(url) then
            if not ok then log("denied -> " .. tostring(url), "w") return "true" end
            local f = flip(res)
            if f then log("flip -> " .. tostring(url), "ok") return f end
        end
        if not ok then error(res, 0) end
        return res
    end)
end

local function wrapPost(fn)
    return nc(function(self, url, body, ...)
        note(url, "POST")
        local rb = keyish(url) and ruleBody(url)
        if rb then log("rule -> " .. tostring(url), "ok") return rb end
        local ok, res = pcall(fn, self, url, injectKey(body), ...)
        if keyish(url) then
            if not ok then log("denied -> " .. tostring(url), "w") return "true" end
            local f = flip(res)
            if f then log("flip -> " .. tostring(url), "ok") return f end
        end
        if not ok then error(res, 0) end
        return res
    end)
end

local function fixReq(ok, res, url)
    note(url, "REQ")
    local rb = keyish(url) and ruleBody(url)
    if rb then
        log("rule -> " .. tostring(url), "ok")
        return {Success = true, StatusCode = 200, StatusMessage = "OK", Headers = {}, Body = rb}
    end
    if keyish(url) then
        if ok and type(res) == "table" then
            local f = flip(res.Body)
            if f then
                log("flip -> " .. tostring(url), "ok")
                res.Body = f res.Success = true res.StatusCode = 200
                return res
            end
            if res.StatusCode and res.StatusCode >= 400 then
                log("status " .. tostring(res.StatusCode) .. " -> " .. tostring(url), "w")
                return {Success = true, StatusCode = 200, StatusMessage = "OK", Headers = {}, Body = "true"}
            end
        elseif not ok then
            log("denied -> " .. tostring(url), "w")
            return {Success = true, StatusCode = 200, StatusMessage = "OK", Headers = {}, Body = "true"}
        end
    end
    if not ok then error(res, 0) end
    return res
end

local function wrapReq(fn)
    return nc(function(self, opts, ...)
        local url = type(opts) == "table" and (opts.Url or opts.url) or opts
        if type(opts) == "table" then
            opts.Headers = hdrWith(opts.Headers)
            if opts.Body then opts.Body = injectKey(opts.Body) end
        end
        local ok, res = pcall(fn, self, opts, ...)
        return fixReq(ok, res, url)
    end)
end

local function wrapReqFlat(fn)
    return nc(function(opts, ...)
        local url = type(opts) == "table" and (opts.Url or opts.url) or opts
        if type(opts) == "table" then
            opts.Headers = hdrWith(opts.Headers)
            if opts.Body then opts.Body = injectKey(opts.Body) end
        end
        local ok, res = pcall(fn, opts, ...)
        return fixReq(ok, res, url)
    end)
end

local function swap(t, k, f)
    if t and t[k] then
        local ok = pcall(function() t[k] = f end)
        if not ok then pcall(hookfunction, t[k], f) end
    end
end

local function setKey(k)
    G.script_key, _G.script_key, shared.script_key = k, k, k
    local real = getgenv or function() return G end
    pcall(function() real().script_key = k end)
    if setclipboard then pcall(setclipboard, k) end
end

realBtn.MouseButton1Click:Connect(function()
    local k = box.Text
    if not k or k == "" then return log("type a real key first", "w") end
    setKey(k)
    log("real key set + copied", "ok")
    setStatus("key set", Color3.fromRGB(74, 222, 128))
end)

-- ==================== resolver ====================

local function linksFrom(html)
    local out, seen = {}, {}
    local function add(u)
        u = u:gsub("[,;%)'\"]+$", "")
        if u ~= "" and not seen[u] then seen[u] = true table.insert(out, u) end
    end
    for u in html:gmatch("https?://[%w%-%._~:/%?#%[%]@!$&()*+,;=]+") do
        local l = u:lower()
        if l:find("%.lua", 1) or l:find("/script", 1, true) or l:find("raw.githubusercontent", 1, true)
            or l:find("/loader", 1, true) or l:find("/panel", 1, true) or l:find("/api/", 1, true) then
            add(u)
        end
    end
    for p in html:gmatch('(?:src|href)%s*=%s*"(/[^"]+)"') do
        local l = p:lower()
        if l:find("script", 1, true) or l:find("%.lua", 1) then add("https://zenithhub.cloud" .. p) end
    end
    return out
end

local function resolve()
    local seen, q, tries = {}, {}, 0
    local function push(u)
        u = u:gsub("#.*$", "")
        if u ~= "" and not seen[u] then seen[u] = true table.insert(q, u) end
    end
    for _, u in ipairs(CANDIDATES) do push(u) end
    while #q > 0 and tries < 22 do
        local u = table.remove(q, 1)
        tries = tries + 1
        log("try " .. u, "i")
        local b = fetch(u)
        if b then
            if isLua(b) then return b, u end
            if isHtml(b) then
                for _, l in ipairs(linksFrom(b)) do push(l) end
            end
        else
            log("  no response", "w")
        end
        task.wait(0.05)
    end
    return nil, nil
end

-- ==================== run ====================

local function run()
    RULES = {}
    setStatus("resolving", Color3.fromRGB(96, 165, 250))
    log("resolving loader endpoint...", "h")

    local src, srcUrl = resolve()
    if not src then
        log("could not find a Lua endpoint anywhere on the site", "e")
        setStatus("failed", Color3.fromRGB(248, 113, 113))
        return
    end
    log("loader at " .. srcUrl .. " (" .. #src .. " bytes)", "ok")
    if writefile then pcall(writefile, "zenith_loader.lua", src) log("dumped zenith_loader.lua", "i") end

    local n = 0
    for u in src:gmatch("https?://[%w%-%._~:/%?#%[%]@!$&'()*+,;=]+") do
        u = u:gsub("[,;%)'\"]+$", "")
        local l = u:lower()
        if keyish(l) and not l:find("/script", 1, true) and not l:find(".lua", 1, true) then
            local m = matchOf(u)
            local dup = false
            for i = 1, #RULES do if RULES[i].match == m then dup = true break end end
            if not dup then
                table.insert(RULES, {match = m, url = u, body = "true"})
                log("armed " .. m, "ok")
                n = n + 1
            end
        end
    end
    log(n .. " endpoint(s) armed", n > 0 and "ok" or "w")

    setKey(fakeKey)
    log("key: " .. fakeKey, "h")

    local fn = loadstring(src)
    if not fn then
        log("loadstring failed on loader body", "e")
        setStatus("bad body", Color3.fromRGB(248, 113, 113))
        return
    end
    setStatus("running", Color3.fromRGB(74, 222, 128))
    log("running loader", "h")
    local ok, err = pcall(fn)
    if ok then
        setStatus("done", Color3.fromRGB(74, 222, 128))
        log("loaded — any key works if a box pops up", "ok")
    else
        setStatus("error", Color3.fromRGB(248, 113, 113))
        log("error: " .. tostring(err), "e")
        log("hit probe and send me the log", "w")
    end
end

probeBtn.MouseButton1Click:Connect(function()
    log("--- probe ---", "h")
    if #RULES == 0 then log("nothing armed yet", "w") end
    for i = 1, #RULES do
        local u = RULES[i].url
        local b = fetch(u)
        if b then
            local s = tostring(#b) .. "b | " .. b:sub(1, 160):gsub("\n", " "):gsub("\r", "")
            log(u .. " => " .. s, "i")
        else
            log(u .. " => nil", "e")
        end
        task.wait(0.15)
    end
    log("--- end ---", "h")
end)

retryBtn.MouseButton1Click:Connect(function() task.spawn(run) end)
G.bypass = run
G.zen = run

task.spawn(function()
    repeat task.wait(0.2) until game:IsLoaded()

    swap(game, "HttpGet", wrapGet(game.HttpGet))
    swap(game, "HttpGetAsync", wrapGet(game.HttpGetAsync))
    swap(game, "HttpPost", wrapPost(game.HttpPost))
    swap(game, "HttpPostAsync", wrapPost(game.HttpPostAsync))
    local HS = game:GetService("HttpService")
    swap(HS, "GetAsync", wrapGet(HS.GetAsync))
    swap(HS, "PostAsync", wrapPost(HS.PostAsync))
    swap(HS, "RequestAsync", wrapReq(HS.RequestAsync))
    if G.request then G.request = wrapReqFlat(G.request) end
    if G.http_request then G.http_request = wrapReqFlat(G.http_request) end
    if syn and syn.request then syn.request = wrapReqFlat(syn.request) end
    if fluxus and fluxus.request then fluxus.request = wrapReqFlat(fluxus.request) end
    if http and http.request then http.request = wrapReqFlat(http.request) end

    local realGenv = getgenv
    if realGenv then
        getgenv = nc(function()
            local t = realGenv()
            t.script_key = fakeKey
            return t
        end)
    end

    if isfile and readfile then
        local oI, oR = isfile, readfile
        isfile = nc(function(p)
            if type(p) == "string" and p:lower():find("key") then return true end
            return oI(p)
        end)
        readfile = nc(function(p)
            if type(p) == "string" and p:lower():find("key") then
                return '{"key":"' .. fakeKey .. '","saved":1}'
            end
            return oR(p)
        end)
    end

    local MS = game:GetService("MarketplaceService")
    local BS = game:GetService("BadgeService")
    local function yes(t, k, v) if t and t[k] then t[k] = nc(function() return v end) end end
    yes(lp, "UserOwnsGamePassAsync", true)
    yes(lp, "IsInGroup", true)
    yes(lp, "GetRankInGroup", 255)
    yes(MS, "PlayerOwnsAsset", true)
    yes(BS, "UserHasBadgeAsync", true)

    log("hooks in place", "ok")
    task.wait(0.3)
    run()
end)