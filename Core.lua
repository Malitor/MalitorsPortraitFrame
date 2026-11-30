local strAddonName, tblNamespace = ...

local tblConstants = tblNamespace.Constants
local tblHelpers = tblNamespace.Helpers
local tblCore = tblNamespace.Core
local tblOptions = tblNamespace.Options
local tblState = tblNamespace.State
local tblControls = tblNamespace.tblControls

--========================================================
-- Runtime Portrait Frames
--========================================================
local function IsRuntimeCurrent(_tblRuntime)
	return _tblRuntime and tblState.tblPortraitFramesByID[_tblRuntime.strFrameID] == _tblRuntime
end

function tblCore.GetRuntimeFrame(_strFrameID)
	return tblState.tblPortraitFramesByID[_strFrameID]
end

function tblCore.ApplyModelView(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	local frmModel = _tblRuntime.frmModel
	if not frmModel or not frmModel._desiredUnit or not frmModel._applyToken then return end

	local tblFrame = tblHelpers.GetPortraitFrame(_tblRuntime.strFrameID)
	if not tblFrame then return end
	if frmModel.SetPortraitZoom then
		frmModel:SetPortraitZoom(tblHelpers.GetModelZoom(tblFrame))
	end
	if frmModel.SetCamDistanceScale then
		frmModel:SetCamDistanceScale(tblHelpers.GetCamDistance(tblFrame))
	end
	if frmModel.SetFacing then
		frmModel:SetFacing(tblHelpers.GetModelRotation(tblFrame) * math.pi / 180)
	end
end

function tblCore.RequestApplyModelView(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) or _tblRuntime.blnApplyQueued then return end
	_tblRuntime.blnApplyQueued = true
	local function Apply()
		if not IsRuntimeCurrent(_tblRuntime) then return end
		_tblRuntime.blnApplyQueued = false
		tblCore.ApplyModelView(_tblRuntime)
	end
	if C_Timer and C_Timer.After then C_Timer.After(0, Apply) else Apply() end
end

function tblCore.ReapplyAfterDelay(_tblRuntime, _intToken, _fltDelay)
	if not C_Timer or not C_Timer.After then return end
	C_Timer.After(_fltDelay, function()
		if not IsRuntimeCurrent(_tblRuntime) then return end
		if _tblRuntime.frmModel._applyToken ~= _intToken then return end
		tblCore.ApplyModelView(_tblRuntime)
	end)
end

function tblCore.ApplyModelViewOnceForToken(_tblRuntime, _intToken)
	if not IsRuntimeCurrent(_tblRuntime) or not _intToken then return end
	local frmModel = _tblRuntime.frmModel
	if frmModel._appliedToken == _intToken then return end
	frmModel._appliedToken = _intToken
	tblCore.ApplyModelView(_tblRuntime)
end

function tblCore.UpdateResizeBounds(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	local tblFrame = tblHelpers.GetPortraitFrame(_tblRuntime.strFrameID)
	local intBorderWidth = tblHelpers.GetBorderWidth(tblFrame)
	local intMinSize = math.max(tblConstants.intFrameMinBase, intBorderWidth * 3)
	local frmMain = _tblRuntime.frmMain
	if frmMain.SetResizeBounds then
		frmMain:SetResizeBounds(intMinSize, intMinSize, tblConstants.intFrameMax, tblConstants.intFrameMax)
	else
		frmMain:SetMinResize(intMinSize, intMinSize)
		frmMain:SetMaxResize(tblConstants.intFrameMax, tblConstants.intFrameMax)
	end
end

function tblCore.ApplyBackdrop(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	local tblFrame = tblHelpers.GetPortraitFrame(_tblRuntime.strFrameID)
	if not tblFrame then return end
	local frmMain, frmBorder, frmModel = _tblRuntime.frmMain, _tblRuntime.frmBorder, _tblRuntime.frmModel
	local strEdgeFile, strBgFile = tblHelpers.FetchMedia(tblFrame)
	local intBorderWidth = tblHelpers.GetBorderWidth(tblFrame)

	tblCore.UpdateResizeBounds(_tblRuntime)
	local intFrameWidth, intFrameHeight = frmMain:GetSize()
	local intPadding = math.min(intBorderWidth, math.max(0, math.floor(math.min(intFrameWidth, intFrameHeight) / 2) - 1))

	frmMain:SetBackdrop({
		bgFile = strBgFile, edgeFile = nil, tile = true, tileSize = 32, edgeSize = 0,
		insets = { left = 0, right = 0, top = 0, bottom = 0 },
	})
	frmMain:SetBackdropColor(0, 0, 0, 0.8)
	frmBorder:SetBackdrop({
		bgFile = nil, edgeFile = strEdgeFile, tile = false, tileSize = 0, edgeSize = intBorderWidth,
		insets = { left = intPadding, right = intPadding, top = intPadding, bottom = intPadding },
	})
	local fltRed, fltGreen, fltBlue, fltAlpha = tblHelpers.GetBorderColor(tblFrame)
	frmBorder:SetBackdropBorderColor(fltRed, fltGreen, fltBlue, fltAlpha)

	frmModel:ClearAllPoints()
	frmModel:SetPoint("TOPLEFT", frmMain, "TOPLEFT", intPadding, -intPadding)
	frmModel:SetPoint("BOTTOMRIGHT", frmMain, "BOTTOMRIGHT", -intPadding, intPadding)
	frmModel:SetFrameLevel(frmMain:GetFrameLevel() + 1)
	frmBorder:SetFrameLevel(frmMain:GetFrameLevel() + 20)
	_tblRuntime.frmResizeButton:SetFrameLevel(frmBorder:GetFrameLevel() + 10)
end

function tblCore.ApplySavedLayout(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	local tblFrame = tblHelpers.GetPortraitFrame(_tblRuntime.strFrameID) or tblConstants.tblDefaultPortraitFrame
	local tblDefaults = tblConstants.tblDefaultPortraitFrame
	local frmMain = _tblRuntime.frmMain
	frmMain:ClearAllPoints()
	frmMain:SetPoint(tblFrame.point or tblDefaults.point, UIParent, tblFrame.relativePoint or tblDefaults.relativePoint, tblFrame.x or tblDefaults.x, tblFrame.y or tblDefaults.y)
	frmMain:SetSize(tblFrame.width or tblDefaults.width, tblFrame.height or tblDefaults.height)
end

function tblCore.ApplyLockState(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	if _tblRuntime.tblFrameInteraction then _tblRuntime.tblFrameInteraction:Refresh() end
	if tblHelpers.GetDB() and tblHelpers.GetDB().locked and _tblRuntime.frmPositionNudger then
		_tblRuntime.frmPositionNudger:Hide()
	end
	if not (tblHelpers.GetDB() and tblHelpers.GetDB().locked) then
		_tblRuntime.frmResizeButton:SetFrameLevel(_tblRuntime.frmBorder:GetFrameLevel() + 10)
	end
	tblCore.UpdateFrameControlButtons(_tblRuntime)
end

function tblCore.ApplyAllLockStates()
	for _, tblRuntime in pairs(tblState.tblPortraitFramesByID) do
		tblCore.ApplyLockState(tblRuntime)
	end
end

function tblCore.SetFrameControlButtonsShown(_tblRuntime, _blnShown)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	if _blnShown then
		_tblRuntime.frmGearButton:Show()
		_tblRuntime.frmLockButton:Show()
	else
		_tblRuntime.frmGearButton:Hide()
		_tblRuntime.frmLockButton:Hide()
	end
end

function tblCore.UpdateFrameControlButtons(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) or not _tblRuntime.frmLockButton then return end
	local blnLocked = tblHelpers.GetDB() and tblHelpers.GetDB().locked
	local strMediaPath = "Interface\\AddOns\\MalitorsPortraitFrame\\images\\"
	if blnLocked then
		_tblRuntime.frmLockButton.tblIconTextures.normal = strMediaPath .. "Icon_Lock_Active.png"
		_tblRuntime.frmLockButton.tblIconTextures.hover = strMediaPath .. "Icon_Lock_Hover.png"
	else
		_tblRuntime.frmLockButton.tblIconTextures.normal = strMediaPath .. "Icon_Lock_Closed_Active.png"
		_tblRuntime.frmLockButton.tblIconTextures.hover = strMediaPath .. "Icon_Lock_Closed_Hover.png"
	end
	_tblRuntime.frmLockButton:RefreshSuiteIconAppearance()
	_tblRuntime.frmGearButton:SetFrameLevel(_tblRuntime.frmBorder:GetFrameLevel() + 20)
	_tblRuntime.frmLockButton:SetFrameLevel(_tblRuntime.frmBorder:GetFrameLevel() + 20)
end

function tblCore.ResolvePortraitUnit(_tblRuntime)
	if not IsRuntimeCurrent(_tblRuntime) then return nil end
	local tblFrame = tblHelpers.GetPortraitFrame(_tblRuntime.strFrameID)
	if not tblFrame then return nil end
	local strSource = tblFrame.unitSource or tblConstants.tblDefaultPortraitFrame.unitSource
	if UnitExists(strSource) then
		_tblRuntime.blnHasResolvedUnit = true
		_tblRuntime.frmMain:Show()
		return strSource
	end

	local strBehavior = tblFrame.unavailableBehavior or tblConstants.tblDefaultPortraitFrame.unavailableBehavior
	if strBehavior == "hide" then
		_tblRuntime.frmMain:Hide()
		return nil
	end
	if strBehavior == "keep" and _tblRuntime.blnHasResolvedUnit then
		return nil
	end

	-- The initial and legacy fallback remains the player portrait.
	_tblRuntime.frmMain:Show()
	return "player"
end

function tblCore.SetModelUnit(_tblRuntime, _strUnit)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	local frmModel = _tblRuntime.frmModel
	frmModel:ClearModel()
	local function SetUnit()
		if not IsRuntimeCurrent(_tblRuntime) then return end
		_tblRuntime.frmModel:SetUnit(_strUnit)
	end
	if C_Timer and C_Timer.After then C_Timer.After(0, SetUnit) else SetUnit() end
end

function tblCore.UpdateFrameUnit(_tblRuntime, _blnForce)
	if not IsRuntimeCurrent(_tblRuntime) then return end
	local strUnit = tblCore.ResolvePortraitUnit(_tblRuntime)
	if not strUnit then return end
	local frmModel = _tblRuntime.frmModel
	-- Unit events are often broadcast more broadly than the source that changed.
	-- Do not clear/rebuild an unchanged model: it causes visible blinking. Unit
	-- GUIDs are secret values on current Mainline clients and cannot safely be
	-- compared from addon-tainted event handlers; Events.lua forces the specific
	-- portrait source whenever its represented unit can change identity.
	if not _blnForce and frmModel._lastUnit == strUnit then return end
	_tblRuntime.intModelApplyToken = (_tblRuntime.intModelApplyToken or 0) + 1
	frmModel._applyToken = _tblRuntime.intModelApplyToken
	frmModel._desiredUnit = strUnit
	if frmModel._lastUnit ~= frmModel._desiredUnit then frmModel._needsHardReset = true end
	frmModel._lastUnit = frmModel._desiredUnit
	tblCore.SetModelUnit(_tblRuntime, strUnit)

	local intToken = frmModel._applyToken
	if C_Timer and C_Timer.After then
		C_Timer.After(0.05, function()
			if not IsRuntimeCurrent(_tblRuntime) or _tblRuntime.frmModel._applyToken ~= intToken then return end
			if _tblRuntime.frmModel._modelLoadedToken ~= intToken then
				tblCore.ApplyModelViewOnceForToken(_tblRuntime, intToken)
				tblCore.ReapplyAfterDelay(_tblRuntime, intToken, 0.15)
			end
		end)
	end
end

function tblCore.CreateRuntimeFrame(_strFrameID)
	if tblState.tblPortraitFramesByID[_strFrameID] then return tblState.tblPortraitFramesByID[_strFrameID] end
	local tblFrame = tblHelpers.GetPortraitFrame(_strFrameID)
	if not tblFrame then return nil end

	local tblRuntime = { strFrameID = _strFrameID, intModelApplyToken = 0 }
	tblState.tblPortraitFramesByID[_strFrameID] = tblRuntime
	-- Preserve the historical global name for the migrated default frame, but
	-- never try to create that global a second time after it has been deleted.
	local strFrameName = (_strFrameID == "frame1" and not _G.MalitorsPortraitFrameMainFrame) and "MalitorsPortraitFrameMainFrame" or nil
	local frmMain = CreateFrame("Frame", strFrameName, UIParent, "BackdropTemplate")
	tblRuntime.frmMain = frmMain
	frmMain:SetMovable(true)
	frmMain:SetResizable(true)
	frmMain:SetClampedToScreen(true)
	frmMain:EnableMouse(true)
	frmMain:RegisterForDrag("LeftButton")
	frmMain:SetFrameStrata("MEDIUM")

	local frmBorder = CreateFrame("Frame", nil, frmMain, "BackdropTemplate")
	tblRuntime.frmBorder = frmBorder
	frmBorder:SetAllPoints(frmMain)
	frmBorder:EnableMouse(false)
	frmBorder:SetFrameLevel(frmMain:GetFrameLevel() + 20)

	local frmModel = CreateFrame("PlayerModel", nil, frmMain)
	tblRuntime.frmModel = frmModel
	frmModel:SetFrameStrata(frmMain:GetFrameStrata())
	frmModel._needsHardReset = false
	if frmModel.SetCamera then frmModel:SetCamera(1) end
	frmModel:SetScript("OnModelLoaded", function()
		if not IsRuntimeCurrent(tblRuntime) then return end
		local intToken = frmModel._applyToken
		if not intToken then return end
		frmModel._modelLoadedToken = intToken
		if frmModel._needsHardReset then
			if frmModel.SetPosition then frmModel:SetPosition(0, 0, 0) end
			frmModel._needsHardReset = false
		end
		tblCore.ApplyModelViewOnceForToken(tblRuntime, intToken)
		tblCore.ReapplyAfterDelay(tblRuntime, intToken, 0.03)
		tblCore.ReapplyAfterDelay(tblRuntime, intToken, 0.10)
	end)

	local frmResizeButton = CreateFrame("Button", nil, frmMain)
	tblRuntime.frmResizeButton = frmResizeButton
	frmResizeButton:SetSize(16, 16)
	frmResizeButton:SetPoint("BOTTOMRIGHT", -5, 5)
	frmResizeButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	frmResizeButton:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	frmResizeButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")

	local strMediaPath = "Interface\\AddOns\\MalitorsPortraitFrame\\images\\"
	local frmGearButton = tblControls.CreateIconButton(frmMain, {
		intSize = 22,
		strNormalTexture = strMediaPath .. "icon_Gear_Active.png",
		strHoverTexture = strMediaPath .. "icon_Gear_Hover.png",
		strTooltipTitle = "Open Portrait Frame Editor",
		fnOnClick = function()
			if tblOptions and tblOptions.OpenPortraitEditor then tblOptions.OpenPortraitEditor(_strFrameID) end
		end,
	})
	tblRuntime.frmGearButton = frmGearButton
	frmGearButton:SetPoint("TOPLEFT", frmMain, "TOPLEFT", 4, -4)

	local frmLockButton = tblControls.CreateIconButton(frmMain, {
		intSize = 22,
		strNormalTexture = strMediaPath .. "Icon_Lock_Closed_Active.png",
		strHoverTexture = strMediaPath .. "Icon_Lock_Closed_Hover.png",
		strTooltipTitle = "Lock/Unlock all Portrait Frames.",
		fnOnClick = function()
			local tblDatabase = tblHelpers.GetDB()
			if not tblDatabase then return end
			tblDatabase.locked = not tblDatabase.locked
			tblCore.ApplyAllLockStates()
			if tblOptions and tblOptions.RefreshAllOptionsControls then tblOptions.RefreshAllOptionsControls() end
		end,
	})
	tblRuntime.frmLockButton = frmLockButton
	frmLockButton:SetPoint("TOPLEFT", frmGearButton, "BOTTOMLEFT", 0, -3)

	local function ShowFrameControls()
		tblCore.SetFrameControlButtonsShown(tblRuntime, true)
	end
	local function HideFrameControlsWhenSafe()
		if not C_Timer or not C_Timer.After then
			tblCore.SetFrameControlButtonsShown(tblRuntime, false)
			return
		end
		C_Timer.After(0, function()
			if not IsRuntimeCurrent(tblRuntime) then return end
			if tblRuntime.frmMain:IsMouseOver() or tblRuntime.frmGearButton:IsMouseOver() or tblRuntime.frmLockButton:IsMouseOver() then return end
			tblCore.SetFrameControlButtonsShown(tblRuntime, false)
		end)
	end
	frmMain:HookScript("OnEnter", ShowFrameControls)
	frmMain:HookScript("OnLeave", HideFrameControlsWhenSafe)
	frmGearButton:HookScript("OnEnter", ShowFrameControls)
	frmGearButton:HookScript("OnLeave", HideFrameControlsWhenSafe)
	frmLockButton:HookScript("OnEnter", ShowFrameControls)
	frmLockButton:HookScript("OnLeave", HideFrameControlsWhenSafe)
	tblCore.SetFrameControlButtonsShown(tblRuntime, false)

	assert(type(tblControls.CreatePositionNudger) == "function", "Greymaulkin Suite position controls are unavailable")
	tblRuntime.frmPositionNudger = tblControls.CreatePositionNudger(frmMain, {
		fnCanMove = function() return IsRuntimeCurrent(tblRuntime) and not (tblHelpers.GetDB() and tblHelpers.GetDB().locked) end,
		fnSavePosition = function(_frmTarget)
			local tblSavedFrame = tblHelpers.GetPortraitFrame(_strFrameID)
			if tblSavedFrame then tblSavedFrame.point, _, tblSavedFrame.relativePoint, tblSavedFrame.x, tblSavedFrame.y = _frmTarget:GetPoint() end
		end,
		fnGetSizeBounds = function()
			local tblSavedFrame = tblHelpers.GetPortraitFrame(_strFrameID)
			local intMinSize = math.max(tblConstants.intFrameMinBase, tblHelpers.GetBorderWidth(tblSavedFrame) * 3)
			return intMinSize, intMinSize, tblConstants.intFrameMax, tblConstants.intFrameMax
		end,
		fnSaveSize = function(_frmTarget)
			local tblSavedFrame = tblHelpers.GetPortraitFrame(_strFrameID)
			if tblSavedFrame then tblSavedFrame.width, tblSavedFrame.height = _frmTarget:GetWidth(), _frmTarget:GetHeight() end
		end,
		fnAfterResize = function() tblCore.ApplyBackdrop(tblRuntime) end,
	})
	-- Keep the selection indicator inside the portrait, independently of the
	-- user-selected border art. Anchors make it follow moves and resizing.
	local frmSelection = CreateFrame("Frame", nil, frmMain)
	frmSelection:SetAllPoints(frmMain)
	frmSelection:SetFrameLevel(frmBorder:GetFrameLevel() + 1)
	frmSelection:EnableMouse(false)
	local function CreateSelectionEdge(_strFirst, _strSecond, _intX1, _intY1, _intX2, _intY2, _blnHorizontal)
		local objEdge = frmSelection:CreateTexture(nil, "OVERLAY")
		objEdge:SetColorTexture(1, 0.82, 0.2, 1)
		objEdge:SetPoint(_strFirst, frmSelection, _strFirst, _intX1, _intY1)
		objEdge:SetPoint(_strSecond, frmSelection, _strSecond, _intX2, _intY2)
		if _blnHorizontal then objEdge:SetHeight(1) else objEdge:SetWidth(1) end
	end
	CreateSelectionEdge("TOPLEFT", "TOPRIGHT", 1, -1, -1, -1, true)
	CreateSelectionEdge("BOTTOMLEFT", "BOTTOMRIGHT", 1, 1, -1, 1, true)
	CreateSelectionEdge("TOPLEFT", "BOTTOMLEFT", 1, -1, 1, 1, false)
	CreateSelectionEdge("TOPRIGHT", "BOTTOMRIGHT", -1, -1, -1, 1, false)
	frmSelection:Hide()
	tblRuntime.frmPositionNudger:HookScript("OnShow", function() frmSelection:Show() end)
	tblRuntime.frmPositionNudger:HookScript("OnHide", function() frmSelection:Hide() end)
	frmMain:HookScript("OnMouseDown", function(_, _strButton)
		if _strButton == "LeftButton" then tblRuntime.blnPositionSelectionDragged = false end
	end)
	frmMain:HookScript("OnDragStart", function() tblRuntime.blnPositionSelectionDragged = true end)
	frmMain:HookScript("OnMouseUp", function(_, _strButton)
		if _strButton ~= "LeftButton" or tblRuntime.blnPositionSelectionDragged or (tblHelpers.GetDB() and tblHelpers.GetDB().locked) then return end
		local blnShow = not tblRuntime.frmPositionNudger:IsShown()
		for _, tblOther in pairs(tblState.tblPortraitFramesByID) do
			if tblOther.frmPositionNudger then tblOther.frmPositionNudger:Hide() end
		end
		if blnShow then tblRuntime.frmPositionNudger:Show() end
	end)

	tblRuntime.tblFrameInteraction = tblControls.AttachFrameInteraction(frmMain, frmResizeButton, {
		fnIsLocked = function() return tblHelpers.GetDB() and tblHelpers.GetDB().locked end,
		fnSavePosition = function(_frmMain)
			local tblSavedFrame = tblHelpers.GetPortraitFrame(_strFrameID)
			if not tblSavedFrame then return end
			tblSavedFrame.point, _, tblSavedFrame.relativePoint, tblSavedFrame.x, tblSavedFrame.y = _frmMain:GetPoint()
		end,
		fnSaveSize = function(_frmMain)
			local tblSavedFrame = tblHelpers.GetPortraitFrame(_strFrameID)
			if not tblSavedFrame then return end
			tblSavedFrame.width, tblSavedFrame.height = _frmMain:GetWidth(), _frmMain:GetHeight()
		end,
		fnApplyResizeBounds = function() tblCore.UpdateResizeBounds(tblRuntime) end,
		fnAfterResize = function() tblCore.ApplyBackdrop(tblRuntime) end,
	})

	tblCore.ApplySavedLayout(tblRuntime)
	tblCore.ApplyBackdrop(tblRuntime)
	tblCore.ApplyLockState(tblRuntime)
	if IsLoggedIn and IsLoggedIn() then
		tblCore.UpdateFrameUnit(tblRuntime)
	end
	return tblRuntime
end

function tblCore.DestroyRuntimeFrame(_strFrameID)
	local tblRuntime = tblState.tblPortraitFramesByID[_strFrameID]
	if not tblRuntime then return end
	if tblRuntime.frmPositionNudger then tblRuntime.frmPositionNudger:Hide() end
	tblState.tblPortraitFramesByID[_strFrameID] = nil
	tblRuntime.frmMain:Hide()
end

function tblCore.RefreshAllPortraitFrames()
	local _, tblOrder = tblHelpers.EnsurePortraitFrames()
	local tblExpected = {}
	for _, strFrameID in ipairs(tblOrder) do
		tblExpected[strFrameID] = true
		local tblRuntime = tblCore.CreateRuntimeFrame(strFrameID)
		if tblRuntime then
			tblCore.ApplySavedLayout(tblRuntime)
			tblCore.ApplyBackdrop(tblRuntime)
			tblCore.ApplyLockState(tblRuntime)
			tblCore.RequestApplyModelView(tblRuntime)
		end
	end
	for strFrameID in pairs(tblState.tblPortraitFramesByID) do
		if not tblExpected[strFrameID] then tblCore.DestroyRuntimeFrame(strFrameID) end
	end
end

function tblCore.RefreshPortraitFrame(_strFrameID)
	local tblRuntime = tblCore.CreateRuntimeFrame(_strFrameID)
	if not tblRuntime then return end
	tblCore.ApplySavedLayout(tblRuntime)
	tblCore.ApplyBackdrop(tblRuntime)
	tblCore.ApplyLockState(tblRuntime)
	tblCore.RequestApplyModelView(tblRuntime)
end

function tblCore.RefreshFromDatabase()
	tblHelpers.SyncDebugLevelFromProfile()
	tblCore.RefreshAllPortraitFrames()
end
