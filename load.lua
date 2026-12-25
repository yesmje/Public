local payloadUrl = "https://raw.githubusercontent.com/yesmje/Public/4f92fd2/Unnamed%20Enhancements%20-%20honeybee%20%28PC%20fix%29.txt"

local source = game:HttpGet(payloadUrl)
local chunk, loadError = loadstring(source)

assert(chunk, loadError)
chunk()
