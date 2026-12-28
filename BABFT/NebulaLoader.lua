-- Универсальный Base64-декодер (использует нативный crypt или чистый Luau)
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
