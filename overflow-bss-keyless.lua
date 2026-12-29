--[[
  OVERFLOW BSS — KEYLESS LOADER (FlowAuth key bypass)
  ---------------------------------------------------------------------
  What it does:
    1. pulls a FRESH flowauth loader for Overflow (fresh single-use
       launch_ticket every run — a saved copy would expire)
    2. flips the loader's own credential gate: keyless=false -> true
       so it never asks for / never needs a key
    3. runs it exactly like the normal one-liner

  Use it where you would paste the normal Overflow loader:
    loadstring(game:HttpGet("<this file's raw URL>"))()
]]

local LOADER_URL = "https://flowauth.net/v1/loaders/5938e6cec7cef68499c1c99f0d522a3f.lua"

local function fetch(url)
	local ok, res = pcall(function()
		return game:HttpGet(url)
	end)
	if (not ok or type(res) ~= "string" or #res < 200) and syn and syn.request then
		local ok2, r2 = pcall(function()
			return syn.request({ Url = url, Method = "GET" })
		end)
		if ok2 and type(r2) == "table" then
			res = r2.Body or r2.body
		end
	elseif (not ok or type(res) ~= "string" or #res < 200) and http_request then
		local ok2, r2 = pcall(function()
			return http_request({ Url = url, Method = "GET" })
		end)
		if ok2 and type(r2) == "table" then
			res = r2.Body or r2.body
		end
	end
	return res
end

local src = fetch(LOADER_URL)
if type(src) ~= "string" or #src < 500 then
	error("[OverflowBypass] could not fetch the FlowAuth loader (got " .. tostring(type(src)) .. ")")
end

-- 1) the loader's built-in keyless switch
local n
src, n = src:gsub("local%s+keyless%s*=%s*false", "local keyless=true", 1)
if n == 0 then
	-- wrapper changed wording: try any 'keyless ... false'
	src = src:gsub("(keyless[^\n]-)=%s*false", "%1=true", 1)
end

-- 2) belt & suspenders: give the runtime an empty script_key so the
--    console wrapper doesn't poke around for one before we run it
pcall(function()
	getgenv().script_key = ""
end)

local chunk, err = loadstring(src, "=OverflowKeyless")
if type(chunk) ~= "function" then
	error("[OverflowBypass] loader load failed: " .. tostring(err))
end

local ok, e = pcall(chunk)
if not ok then
	error("[OverflowBypass] loader errored: " .. tostring(e))
end
print("[OverflowBypass] keyless loader ran")
