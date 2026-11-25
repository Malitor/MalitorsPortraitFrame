local strAddonName, tblNamespace = ...

local tblHelpers = tblNamespace.Helpers
local tblCore = tblNamespace.Core
local tblOptions = tblNamespace.Options
local tblEvents = tblNamespace.Events
local tblState = tblNamespace.State

--========================================================
-- Events
--========================================================
function tblEvents.OnAddonLoaded()
	tblHelpers.EnsureDB()
	tblCore.RefreshFromDatabase()
	tblOptions.RegisterProfileCallbacks()
	tblOptions.ApplyProfileToUI()
end

function tblEvents.ForEachRuntimeFrame(_fnApply)
	for _, tblRuntime in pairs(tblState.tblPortraitFramesByID) do
		_fnApply(tblRuntime)
	end
end

function tblEvents.RefreshPortraitUnits(_fnShouldRefresh, _blnForce)
	tblEvents.ForEachRuntimeFrame(function(_tblRuntime)
		if not _fnShouldRefresh or _fnShouldRefresh(_tblRuntime) then
			tblCore.UpdateFrameUnit(_tblRuntime, _blnForce)
		end
	end)
end

function tblEvents.QueueWorldPortraitModelRefreshes()
	if not C_Timer or not C_Timer.After then return end

	-- PLAYER_ENTERING_WORLD also fires after zone and instance transfers. A
	-- PlayerModel can accept SetUnit before the new character scene is usable,
	-- leaving a blank model unless it is reapplied once the scene settles. Token
	-- callbacks so a rapid second transfer makes earlier retry batches harmless.
	tblState.intWorldModelRefreshToken = (tonumber(tblState.intWorldModelRefreshToken) or 0) + 1
	local intToken = tblState.intWorldModelRefreshToken
	for _, fltDelay in ipairs({ 0.25, 1.00, 2.50, 4.00 }) do
		C_Timer.After(fltDelay, function()
			if tblState.intWorldModelRefreshToken ~= intToken then return end
			tblCore.RefreshAllPortraitFrames()
			tblEvents.RefreshPortraitUnits(nil, true)
		end)
	end
end

function tblEvents.ShouldRefreshForEvent(_tblRuntime, _strEvent, _strUnit)
	local tblFrame = tblHelpers.GetPortraitFrame(_tblRuntime.strFrameID)
	if not tblFrame then return false end
	local strSource = tblFrame.unitSource or "target"

	if _strEvent == "UPDATE_MOUSEOVER_UNIT" then
		return strSource == "mouseover"
	elseif _strEvent == "PLAYER_TARGET_CHANGED" then
		return strSource == "target" or strSource == "targettarget" or strSource == "targetpet"
	elseif _strEvent == "PLAYER_FOCUS_CHANGED" then
		return strSource == "focus" or strSource == "focustarget"
	elseif _strEvent == "GROUP_ROSTER_UPDATE" or _strEvent == "RAID_ROSTER_UPDATE" then
		return strSource:match("^party[1-4]$") ~= nil
	elseif _strEvent == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
		return strSource:match("^boss[1-5]$") ~= nil
	elseif _strEvent == "ARENA_OPPONENT_UPDATE" then
		return strSource:match("^arena[1-5]$") ~= nil
	elseif _strEvent == "UNIT_TARGET" then
		return (_strUnit == "target" and strSource == "targettarget")
			or (_strUnit == "focus" and strSource == "focustarget")
	elseif _strEvent == "UNIT_PET" then
		return (_strUnit == "player" and strSource == "pet")
			or (_strUnit == "target" and strSource == "targetpet")
	elseif _strEvent == "PLAYER_EQUIPMENT_CHANGED" then
		-- Equipment swaps do not reliably generate UNIT_MODEL_CHANGED. Refresh
		-- the player-sourced model explicitly after the paper doll updates.
		return strSource == "player"
	elseif _strEvent == "UNIT_MODEL_CHANGED" then
		-- This also catches frames currently using the player fallback.
		return strSource == _strUnit or (_tblRuntime.frmModel and _tblRuntime.frmModel._desiredUnit == _strUnit)
	elseif _strEvent == "UNIT_ENTERED_VEHICLE" or _strEvent == "UNIT_EXITED_VEHICLE" then
		return strSource == "vehicle"
	end

	return false
end

function tblEvents.OnEnteringWorld()
	tblCore.RefreshAllPortraitFrames()
	-- PlayerModel frames may have received their initial unit before the world model was ready.
	-- Retry every source once here; normal event updates remain de-duplicated.
	tblEvents.RefreshPortraitUnits(nil, true)
	tblEvents.QueueWorldPortraitModelRefreshes()
end

function tblEvents.OnEvent(_frmSelf, _strEvent, _valArgument1)
	if _strEvent == "ADDON_LOADED" and _valArgument1 == tblNamespace.strAddonName then
		tblEvents.OnAddonLoaded()
	elseif _strEvent == "PLAYER_LOGIN" then
		tblCore.RefreshAllPortraitFrames()
		tblEvents.RefreshPortraitUnits(nil, true)
	elseif _strEvent == "PLAYER_TARGET_CHANGED" or _strEvent == "PLAYER_FOCUS_CHANGED" or _strEvent == "UPDATE_MOUSEOVER_UNIT" or _strEvent == "GROUP_ROSTER_UPDATE" or _strEvent == "RAID_ROSTER_UPDATE" or _strEvent == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" or _strEvent == "ARENA_OPPONENT_UPDATE" or _strEvent == "UNIT_TARGET" or _strEvent == "UNIT_PET" or _strEvent == "PLAYER_EQUIPMENT_CHANGED" or _strEvent == "UNIT_ENTERED_VEHICLE" or _strEvent == "UNIT_EXITED_VEHICLE" then
		tblEvents.RefreshPortraitUnits(function(_tblRuntime)
			return tblEvents.ShouldRefreshForEvent(_tblRuntime, _strEvent, _valArgument1)
		end, true)
		if _strEvent == "PLAYER_EQUIPMENT_CHANGED" and C_Timer and C_Timer.After then
			C_Timer.After(0.10, function()
				tblEvents.RefreshPortraitUnits(function(_tblRuntime)
					return tblEvents.ShouldRefreshForEvent(_tblRuntime, _strEvent, _valArgument1)
				end, true)
			end)
		end
	elseif _strEvent == "UNIT_MODEL_CHANGED" then
		tblEvents.RefreshPortraitUnits(function(_tblRuntime)
			return tblEvents.ShouldRefreshForEvent(_tblRuntime, _strEvent, _valArgument1)
		end, true)
	elseif _strEvent == "PLAYER_MOUNT_DISPLAY_CHANGED" then
		-- A dismount changes the player's model without changing its unit or GUID.
		tblEvents.RefreshPortraitUnits(nil, true)
		if C_Timer and C_Timer.After then
			C_Timer.After(0.10, function() tblEvents.RefreshPortraitUnits(nil, true) end)
		end
	elseif _strEvent == "PLAYER_ENTERING_WORLD" then
		tblEvents.OnEnteringWorld()
	end
end

--========================================================
-- Boot
--========================================================
local frmEventFrame = CreateFrame("Frame")
frmEventFrame:RegisterEvent("ADDON_LOADED")
frmEventFrame:RegisterEvent("PLAYER_LOGIN")
frmEventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
frmEventFrame:RegisterEvent("PLAYER_FOCUS_CHANGED")
frmEventFrame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
frmEventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
frmEventFrame:RegisterEvent("RAID_ROSTER_UPDATE")
frmEventFrame:RegisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
frmEventFrame:RegisterEvent("ARENA_OPPONENT_UPDATE")
frmEventFrame:RegisterEvent("UNIT_TARGET")
frmEventFrame:RegisterEvent("UNIT_PET")
frmEventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
frmEventFrame:RegisterEvent("UNIT_MODEL_CHANGED")
frmEventFrame:RegisterEvent("UNIT_ENTERED_VEHICLE")
frmEventFrame:RegisterEvent("UNIT_EXITED_VEHICLE")
frmEventFrame:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
frmEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
frmEventFrame:SetScript("OnEvent", tblEvents.OnEvent)
