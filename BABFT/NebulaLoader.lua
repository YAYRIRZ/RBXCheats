-- NebulaLoader - loads script in parts, XOR-decoded, runs it
return function(key)
    assert(type(key) == "string" and #key > 0, "Nebula: key is missing")

    local HttpService = game:GetService("HttpService")
    local BASE = "https://nebula.zerostudio.bond"

    local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local b64lookup = {}
    for i = 1, #b64chars do
        b64lookup[string.byte(b64chars, i)] = i - 1
    end

    local function b64Decode(data)
        if crypt and crypt.base64decode then
            return crypt.base64decode(data)
        elseif base64_decode then
            return base64_decode(data)
        end
        data = string.gsub(data, "[^" .. b64chars .. "=]", "")
        local out = {}
        for i = 1, #data, 4 do
            local a = b64lookup[string.byte(data, i)] or 0
            local b = b64lookup[string.byte(data, i + 1)] or 0
            local c = b64lookup[string.byte(data, i + 2)]
            local d = b64lookup[string.byte(data, i + 3)]

            local n = bit32.bor(
                bit32.lshift(a, 18),
                bit32.lshift(b, 12),
                bit32.lshift(c or 0, 6),
                d or 0
            )

            out[#out + 1] = string.char(bit32.band(bit32.rshift(n, 16), 0xFF))
            if c ~= nil then
                out[#out + 1] = string.char(bit32.band(bit32.rshift(n, 8), 0xFF))
            end
            if d ~= nil then
                out[#out + 1] = string.char(bit32.band(n, 0xFF))
            end
        end
        return table.concat(out)
    end

    local function mul32(a, b)
        a = bit32.band(a, 0xFFFFFFFF)
        b = bit32.band(b, 0xFFFFFFFF)
        local ah = bit32.rshift(a, 16)
        local al = bit32.band(a, 0xFFFF)
        local bh = bit32.rshift(b, 16)
        local bl = bit32.band(b, 0xFFFF)
        local mid = bit32.band(ah * bl + al * bh, 0xFFFF)
        return bit32.band(al * bl + bit32.lshift(mid, 16), 0xFFFFFFFF)
    end

    local function seedFrom(s)
        local seed = 0
        for i = 1, #s do
            seed = bit32.band(mul32(seed, 31) + string.byte(s, i), 0xFFFFFFFF)
        end
        return seed
    end

    local function keystream(k, idx, n)
        local x = seedFrom(k .. ":" .. tostring(idx))
        local out = {}
        for _ = 1, n do
            x = bit32.band(mul32(x, 1103515245) + 12345, 0xFFFFFFFF)
            x = bit32.band(x, 0x7FFFFFFF)
            out[#out + 1] = string.char(bit32.band(bit32.rshift(x, 16), 0xFF))
        end
        return table.concat(out)
    end

    local function xorBytes(data, k, idx)
        local ks = keystream(k, idx, #data)
        local t = {}
        for i = 1, #data do
            t[#t + 1] = string.char(bit32.bxor(string.byte(data, i), string.byte(ks, i)))
        end
        return table.concat(t)
    end

    -- fetch meta
    local metaRaw = game:HttpGet(BASE .. "/api/loader/meta?key=" .. key)
    local meta = HttpService:JSONDecode(metaRaw)
    if not meta.ok then
        error("Nebula: invalid key (" .. tostring(meta.msg or "?") .. ")")
    end

    -- fetch parts and decode
    local parts = {}
    for i = 0, meta.parts - 1 do
        local url = BASE .. "/api/loader/part?key=" .. key .. "&i=" .. i
        local resp = game:HttpGet(url)
        -- Если сервер отдаёт JSON {"ok":true,"data":"..."}, достаём поле data/part/chunk
        if string.sub(resp, 1, 1) == "{" then
            local parsed = HttpService:JSONDecode(resp)
            resp = parsed.data or parsed.part or parsed.chunk or resp
        end
        local raw = b64Decode(resp)
        parts[#parts + 1] = xorBytes(raw, key, i)
    end

    -- assemble and run
    local code = table.concat(parts, "")
    print("[Nebula] decoded len:", #code, "head:", string.sub(code, 1, 50))
    local fn, err = loadstring(code)
    if not fn then
        error("Nebula: script compile error: " .. tostring(err))
    end
    fn()
end
