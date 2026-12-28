-- NebulaLoader - loads script in parts, XOR-decoded, runs it
return function(key)
    local HttpService = game:GetService("HttpService")
    local BASE = "https://nebula.zerostudio.bond"

    local function mask32(x) return x & 0xFFFFFFFF end

    local function seedFrom(s)
        local seed = 0
        for i = 1, #s do
            seed = mask32(seed * 31 + string.byte(s, i))
        end
        return seed
    end

    local function keystream(k, idx, n)
        local x = seedFrom(k .. ":" .. tostring(idx))
        local out = {}
        for _ = 1, n do
            x = mask32(x * 1103515245 + 12345)
            x = x & 0x7FFFFFFF
            out[#out + 1] = string.char((x >> 16) & 0xFF)
        end
        return table.concat(out)
    end

    local function xorBytes(data, k, idx)
        local ks = keystream(k, idx, #data)
        local t = {}
        for i = 1, #data do
            t[#t + 1] = string.char(string.byte(data, i) ~ string.byte(ks, i))
        end
        return table.concat(t)
    end

    -- fetch meta
    local metaRaw = game:HttpGet(BASE .. "/api/loader/meta?key=" .. key)
    local meta = HttpService:JSONDecode(metaRaw)
    if not meta.ok then
        error("Nebula: invalid key (" .. tostring(meta.msg or "?") .. ")")
    end

    -- fetch parts and decode (BLOCK YOU NEED)
    local parts = {}
    for i = 0, meta.parts - 1 do
        local url = BASE .. "/api/loader/part?key=" .. key .. "&i=" .. i
        local b64 = game:HttpGet(url)
        local raw = HttpService:Base64Decode(b64)
        parts[#parts + 1] = xorBytes(raw, key, i)
    end

    -- assemble and run
    local code = table.concat(parts, "")
    local fn, err = loadstring(code)
    if not fn then
        error("Nebula: script compile error: " .. tostring(err))
    end
    fn()
end
