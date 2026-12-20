--[[ ============================================================
     AZURJ LOADER — bản rút gọn phát cho khách
     Khách chỉ cần dán 1 dòng này vào executor:

       loadstring(game:HttpGet("https://raw.githubusercontent.com/<user>/<repo>/main/loader.lua"))()

     Loader có 3 việc:
       1. Cache script chính trong máy (load lần 2 nhanh hơn nhiều)
       2. Tải bản mới khi cache cũ / khi bạn bump version
       3. Chạy script chính (script chính tự lo phần key)
============================================================ ]]

local MAIN_URL = "https://raw.githubusercontent.com/USER/REPO/main/AzurJ-PVP.lua"
local FALLBACK = "https://cdn.jsdelivr.net/gh/USER/REPO@main/AzurJ-PVP.lua"

local CACHE_FILE = "azurj_main.lua"
local CACHE_TTL  = 6 * 60 * 60          -- 6 tiếng thì tự tải lại
local STAMP_FILE = "azurj_main.stamp"   -- lưu thời điểm tải

-- đổi số này mỗi lần bạn update script => mọi máy tải lại ngay
local BUILD = "1.0.0"

local function readfileSafe(p)
    if not (isfile and readfile) then return nil end
    local ok, exists = pcall(isfile, p)
    if not (ok and exists) then return nil end
    local ok2, data = pcall(readfile, p)
    return ok2 and data or nil
end

local function writefileSafe(p, data)
    if not writefile then return false end
    return (pcall(writefile, p, data))
end

local function fetch(url)
    local ok, body = pcall(function()
        return game:HttpGet(url, true)
    end)
    if ok and type(body) == "string" and #body > 500 then return body end
    return nil
end

local force = getgenv().AzurJForceUpdate == true
local cached = readfileSafe(CACHE_FILE)
local stampRaw = readfileSafe(STAMP_FILE)
local stamp = tonumber(stampRaw) or 0
local stampOk = stampRaw == BUILD

local needDownload = force or not cached or not stampOk or (os.time() - stamp) > CACHE_TTL

local code = cached

if needDownload then
    local body = fetch(MAIN_URL .. "?v=" .. BUILD)

    if not body then
        body = fetch(FALLBACK .. "?v=" .. BUILD)
    end

    if body then
        code = body
        writefileSafe(CACHE_FILE, body)
        writefileSafe(STAMP_FILE, BUILD)
    end
end

if not code then
    -- không có cache, không tải được => báo lỗi rõ ràng
    local msg = Instance.new("Message")
    msg.Text = "AzurJ: không tải được script. Kiểm tra mạng rồi thử lại."
    msg.Parent = workspace
    task.delay(6, function() msg:Destroy() end)
    return
end

local fn, err = loadstring(code)
if not fn then
    -- cache hỏng -> xoá và bắt buộc tải lại ở lần sau
    if delfile then pcall(delfile, CACHE_FILE) end
    warn("[AzurJ] cache lỗi: " .. tostring(err))
    return
end

getgenv().AzurJLoadedAt = os.time()
fn()
