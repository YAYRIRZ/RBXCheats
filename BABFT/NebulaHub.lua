--[[
  NebulaLoader.lua
  Загружается с GitHub по короткому loadstring. По ключу докачивает основной
  скрипт ПО ЧАСТЯМ (чтобы нельзя было легко сдампить один файл) и собирает его.
  Версия на сервере проверяет ключ (жив 32ч) и подписку.
]]
return function(key)
    local ok, HttpService = pcall(function() return game:GetService("HttpService") end)
    if not ok then HttpService = game:GetService("HttpService") end

    local BASE = "https://nebula.zerostudio.bond"

    -- XOR-"поток", полностью совпадает с серверным (app/security.py).
    local function mask32(x) return x & 0xFFFFFFFF end
    local function seedFrom(s)
        local seed = 0
        for i = 1, #s do
            seed = mask32(seed * 31 + string.byte(s, i))
        end
        return seed
    end
    local function keystream(key, index, length)
        local x = seedFrom(key .. ":" .. tostring(index))
        local out = {}
        for _ = 1, length do
            x = mask32(x * 1103515245 + 12345)
            x = x & 0x7FFFFFFF
            out[#out + 1] = string.char((x >> 16) & 0xFF)
        end
        return table.concat(out)
    end
    local function xorBytes(data, key, index)
        local ks = keystream(key, index, #data)
        local t = {}
        for i = 1, #data do
            t[#t + 1] = string.char(string.byte(data, i) ~ string.byte(ks, i))
        end
        return table.concat(t)
    end

    -- 1) meta: сколько частей
    local metaRaw = game:HttpGet(BASE .. "/api/loader/meta?key=" .. key)
    local meta = HttpService:JSONDecode(metaRaw)
    if not meta.ok then
        error("Nebula: ключ недействителен (" .. tostring(meta.msg or "?") .. ")")
    end

    -- 2) качаем части, расшифровываем
    local parts = {}
    for i = 0, meta.parts - 1 do
        local url = BASE .. "/api/loader/part?key=" .. key .. "&i=" .. i
        local b64 = game:HttpGet(url)
        local raw = HttpService:Base64Decode(b64)
        parts[#parts + 1] = xorBytes(raw, key, i)
    end

    -- 3) собираем и запускаем
    local code = table.concat(parts, "")
    local fn, err = loadstring(code)
    if not fn then
        error("Nebula: ошибка сборки скрипта: " .. tostring(err))
    end
    fn()
end
