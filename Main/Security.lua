-- Security.lua -- AES-256 Encryption Engine and Hybrid Security Manager
local addonName, AML = ...
AML.Security = {}
local band, bor, bxor, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift

local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local b64dec = {}
for i = 1, 64 do b64dec[string.byte(b64chars, i)] = i - 1 end

local function ToBase64(data)
    return ((data:gsub('.', function(x) 
        local r, b = "", x:byte()
        for i = 8, 1, -1 do r = r .. (band(rshift(b, i-1), 1)) end return r
    end) .. '0000'):gsub('%d%d%d?%d?%d?%d?', function(x)
        if (#x < 6) then return '' end
        local c = 0
        for i = 1, 6 do c = c + lshift(tonumber(x:sub(i,i)), 6-i) end
        return string.char(b64chars:byte(c+1))
    end) .. ({ '', '==', '=' })[#data%3+1])
end

local function FromBase64(data)
    data = string.gsub(data, '[^'..b64chars..'=]', '')
    return (data:gsub('.', function(x)
        if (x == '=') then return '' end
        local r, f = "", (b64dec[x:byte()])
        for i = 6, 1, -1 do r = r .. (band(rshift(f, i-1), 1)) end return r
    end):gsub('%d%d%d?%d?%d?%d?%d?%d?', function(x)
        if (#x ~= 8) then return '' end
        local c = 0
        for i = 1, 8 do c = c + lshift(tonumber(x:sub(i,i)), 8-i) end
        return string.char(c)
    end))
end

local SBox = {
    [0]=0x63, 0x7c, 0x77, 0x7b, 0xf2, 0x6b, 0x6f, 0xc5, 0x30, 0x01, 0x67, 0x2b, 0xfe, 0xd7, 0xab, 0x76,
    0xca, 0x82, 0xc9, 0x7d, 0xfa, 0x59, 0x47, 0xf0, 0xad, 0xd4, 0xa2, 0xaf, 0x9c, 0xa4, 0x72, 0xc0,
    0xb7, 0xfd, 0x93, 0x26, 0x36, 0x3f, 0xf7, 0xcc, 0x34, 0xa5, 0xe5, 0xf1, 0x71, 0xd8, 0x31, 0x15,
    0x04, 0xc7, 0x23, 0xc3, 0x18, 0x96, 0x05, 0x9a, 0x07, 0x12, 0x80, 0xe2, 0xeb, 0x27, 0xb2, 0x75,
    0x09, 0x83, 0x2c, 0x1a, 0x1b, 0x6e, 0x5a, 0xa0, 0x52, 0x3b, 0xd6, 0xb3, 0x29, 0xe3, 0x2f, 0x84,
    0x53, 0xd1, 0x00, 0xed, 0x20, 0xfc, 0xb1, 0x5b, 0x6a, 0xcb, 0xbe, 0x39, 0x4a, 0x4c, 0x58, 0xcf,
    0xd0, 0xef, 0xaa, 0xfb, 0x43, 0x4d, 0x33, 0x85, 0x45, 0xf9, 0x02, 0x7f, 0x50, 0x3c, 0x9f, 0xa8,
    0x51, 0xa3, 0x40, 0x8f, 0x92, 0x9d, 0x38, 0xf5, 0xbc, 0xb6, 0xda, 0x21, 0x10, 0xff, 0xf3, 0xd2,
    0xcd, 0x0c, 0x13, 0xec, 0x5f, 0x97, 0x44, 0x17, 0xc4, 0xa7, 0x7e, 0x3d, 0x64, 0x5d, 0x19, 0x73,
    0x60, 0x81, 0x4f, 0xdc, 0x22, 0x2a, 0x90, 0x88, 0x46, 0xee, 0xb8, 0x14, 0xde, 0x5e, 0x0b, 0xdb,
    0xe0, 0x32, 0x3a, 0x0a, 0x49, 0x06, 0x24, 0x5c, 0xc2, 0xd3, 0xac, 0x62, 0x91, 0x95, 0xe4, 0x79,
    0xe7, 0xc8, 0x37, 0x6d, 0x8d, 0xd5, 0x4e, 0xa9, 0x6c, 0x56, 0xf4, 0xea, 0x65, 0x7a, 0xae, 0x08,
    0xba, 0x78, 0x25, 0x2e, 0x1c, 0xa6, 0xb4, 0xc6, 0xe8, 0xdd, 0x74, 0x1f, 0x4b, 0xbd, 0x8b, 0x8a,
    0x70, 0x3e, 0xb5, 0x66, 0x48, 0x03, 0xf6, 0x0e, 0x61, 0x35, 0x57, 0xb9, 0x86, 0xc1, 0x1d, 0x9e,
    0xe1, 0xf8, 0x98, 0x11, 0x69, 0xd9, 0x8e, 0x94, 0x9b, 0x1e, 0x87, 0xe9, 0xce, 0x55, 0x28, 0xdf,
    0x8c, 0xa1, 0x89, 0x0d, 0xbf, 0xe6, 0x42, 0x68, 0x41, 0x99, 0x2d, 0x0f, 0xb0, 0x54, 0xbb, 0x16
}
local Rcon = { 0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40 }

local function gf_mul2(v)
    local res = lshift(v, 1)
    if band(v, 0x80) ~= 0 then res = bxor(res, 0x1b) end return band(res, 0xff)
end
local function gf_mul3(v) return bxor(gf_mul2(v), v) end

local function ExpandKey256(key)
    local w = {}
    for i = 0, 7 do w[i] = { string.byte(key, i*4 + 1, i*4 + 4) } end
    for i = 8, 59 do
        local temp = { unpack(w[i-1]) }
        if i % 8 == 0 then
            local t = temp[1]; temp[1], temp[2], temp[3], temp[4] = temp[2], temp[3], temp[4], t
            for j=1,4 do temp[j] = SBox[temp[j]] end
            temp[1] = bxor(temp[1], Rcon[i/8])
        elseif i % 8 == 4 then
            for j=1,4 do temp[j] = SBox[temp[j]] end
        end
        w[i] = {}
        for j=1,4 do w[i][j] = bxor(w[i-8][j], temp[j]) end
    end
    return w
end

local function AES_EncryptBlock(block, w)
    local state = {}
    for i=1,16 do state[i-1] = string.byte(block, i) end
    for c=0,3 do for r=0,3 do state[c*4+r] = bxor(state[c*4+r], w[c][r+1]) end end
    
    for round = 1, 13 do
        for i=0,15 do state[i] = SBox[state[i]] end
        local t = {}; for i=0,15 do t[i] = state[i] end
        state[1], state[5], state[9], state[13] = t[5], t[9], t[13], t[1]
        state[2], state[6], state[10], state[14] = t[10], t[14], t[2], t[6]
        state[3], state[7], state[11], state[15] = t[15], t[3], t[7], t[11]
        for c = 0, 3 do
            local col = c * 4; local s0, s1, s2, s3 = state[col], state[col+1], state[col+2], state[col+3]
            state[col]   = bxor(gf_mul2(s0), gf_mul3(s1), s2, s3)
            state[col+1] = bxor(s0, gf_mul2(s1), gf_mul3(s2), s3)
            state[col+2] = bxor(s0, s1, gf_mul2(s2), gf_mul3(s3))
            state[col+3] = bxor(gf_mul3(s0), s1, s2, gf_mul2(s3))
        end
        for c=0,3 do for r=0,3 do state[c*4+r] = bxor(state[c*4+r], w[round*4+c][r+1]) end end
    end
    for i=0,15 do state[i] = SBox[state[i]] end
    local t = {}; for i=0,15 do t[i] = state[i] end
    state[1], state[5], state[9], state[13] = t[5], t[9], t[13], t[1]
    state[2], state[6], state[10], state[14] = t[10], t[14], t[2], t[6]
    state[3], state[7], state[11], state[15] = t[15], t[3], t[7], t[11]
    for c=0,3 do for r=0,3 do state[c*4+r] = bxor(state[c*4+r], w[14*4+c][r+1]) end end
    local out = {}; for i=0,15 do out[i+1] = string.char(state[i]) end return table.concat(out)
end

local function AES256_CTR_Process(data, iv, key)
    local w = ExpandKey256(key)
    local out, counter = {}, {}
    for i=1,16 do counter[i] = string.byte(iv, i) end
    for i = 1, #data, 16 do
        local block = string.char(unpack(counter))
        local e_block = AES_EncryptBlock(block, w)
        local chunk = string.sub(data, i, i+15)
        local xor_chunk = {}
        for j=1,#chunk do xor_chunk[j] = string.char(bxor(string.byte(chunk, j), string.byte(e_block, j))) end
        table.insert(out, table.concat(xor_chunk))
        for c = 16, 1, -1 do
            counter[c] = counter[c] + 1
            if counter[c] <= 255 then break end
            counter[c] = 0
        end
    end
    return table.concat(out)
end

local function FastStreamCipher(data, key)
    local S = {}; for i = 0, 255 do S[i] = i end
    local j, keyLen = 0, #key
    for i = 0, 255 do
        j = band(j + S[i] + string.byte(key, (i % keyLen) + 1), 255)
        S[i], S[j] = S[j], S[i]
    end
    local i = 0; j = 0
    for drop = 1, 768 do
        i = band(i + 1, 255); j = band(j + S[i], 255); S[i], S[j] = S[j], S[i]
    end
    local out = {}
    for k = 1, #data do
        i = band(i + 1, 255); j = band(j + S[i], 255); S[i], S[j] = S[j], S[i]
        out[k] = string.char(bxor(string.byte(data, k), S[band(S[i] + S[j], 255)]))
    end
    return table.concat(out)
end

function AML.Security:GetSystemKey()
    if not _G["AML_GlobalDB"] then _G["AML_GlobalDB"] = {} end
    if not _G["AML_GlobalDB"].SystemKey then
        local newKey = ""
        for i = 1, 32 do newKey = newKey .. string.char(math.random(0, 255)) end
        _G["AML_GlobalDB"].SystemKey = ToBase64(newKey)
    end
    return FromBase64(_G["AML_GlobalDB"].SystemKey)
end

local function Serialize(val)
    local t = type(val)
    if t == "number" or t == "boolean" then return tostring(val)
    elseif t == "string" then return string.format("%q", val)
    elseif t == "table" then
        local res = "{"
        for k, v in pairs(val) do
            if type(k) == "string" then res = res .. string.format("[%q]=", k) .. Serialize(v) .. ","
            else res = res .. string.format("[%s]=", k) .. Serialize(v) .. "," end
        end return res .. "}"
    end
    return 'nil'
end

local function Deserialize(str)
    if type(str) ~= "string" or str == "" then return {} end
    local f = loadstring("return " .. str)
    if f then setfenv(f, {}); local success, result = pcall(f); if success then return result end end
    return {}
end

function AML.Security:EncryptCoreDB(dbTable)
    if not dbTable then return "" end
    local str = Serialize(dbTable)
    local key = self:GetSystemKey()
    local iv = ""
    for i=1,16 do iv = iv .. string.char(math.random(0,255)) end
    local encrypted = AES256_CTR_Process(str, iv, key)
    return "AML_AES:" .. ToBase64(iv .. encrypted)
end

function AML.Security:DecryptCoreDB(encryptedString)
    if type(encryptedString) ~= "string" or not string.find(encryptedString, "^AML_AES:") then return {} end
    local rawB64 = string.sub(encryptedString, 9)
    local decoded = FromBase64(rawB64)
    local iv = string.sub(decoded, 1, 16)
    local ciphertext = string.sub(decoded, 17)
    local key = self:GetSystemKey()
    local decryptedStr = AES256_CTR_Process(ciphertext, iv, key)
    return Deserialize(decryptedStr)
end

function AML.Security:EncryptLogDB(dbTable)
    if not dbTable then return "" end
    local str = Serialize(dbTable)
    local key = self:GetSystemKey()
    local encrypted = FastStreamCipher(str, key)
    return "AML_STM:" .. ToBase64(encrypted)
end

function AML.Security:DecryptLogDB(encryptedString)
    if type(encryptedString) ~= "string" or not string.find(encryptedString, "^AML_STM:") then return {} end
    local rawB64 = string.sub(encryptedString, 9)
    local decoded = FromBase64(rawB64)
    local key = self:GetSystemKey()
    local decryptedStr = FastStreamCipher(decoded, key)
    return Deserialize(decryptedStr)
end