local strAddonName, tblNamespace = ...

local tblConstants = tblNamespace.Constants
local tblHelpers = tblNamespace.Helpers
local tblState = tblNamespace.State

--========================================================
-- Helpers
--========================================================
function tblHelpers.Clamp(_valValue, _valMin, _valMax)
	if _valValue < _valMin then return _valMin end
	if _valValue > _valMax then return _valMax end
	return _valValue
end

function tblHelpers.Round(_valValue)
	return math.floor((_valValue or 0) + 0.5)
end

function tblHelpers.GetDB()
	if not tblNamespace.objDatabase then
		return nil
	end

	return tblNamespace.objDatabase.profile
end

function tblHelpers.CopyTable(_tblSource)
	local tblCopy = {}
	for valKey, valValue in pairs(_tblSource or {}) do
		if type(valValue) == "table" then
			tblCopy[valKey] = tblHelpers.CopyTable(valValue)
		else
			tblCopy[valKey] = valValue
		end
	end
	return tblCopy
end

function tblHelpers.ApplyPortraitFrameDefaults(_tblFrame)
	local tblDefaults = tblConstants.tblDefaultPortraitFrame
	_tblFrame = type(_tblFrame) == "table" and _tblFrame or {}
	for strKey, valDefault in pairs(tblDefaults) do
		if _tblFrame[strKey] == nil then
			_tblFrame[strKey] = type(valDefault) == "table" and tblHelpers.CopyTable(valDefault) or valDefault
		elseif type(valDefault) == "table" then
			if type(_tblFrame[strKey]) ~= "table" then
				_tblFrame[strKey] = tblHelpers.CopyTable(valDefault)
			end
			for strColorKey, valColorDefault in pairs(valDefault) do
				if _tblFrame[strKey][strColorKey] == nil then
					_tblFrame[strKey][strColorKey] = valColorDefault
				end
			end
		end
	end
	return _tblFrame
end

function tblHelpers.EnsurePortraitFrames()
	local tblProfile = tblHelpers.GetDB()
	if not tblProfile then return nil end

	tblProfile.tblPortraitFrames = type(tblProfile.tblPortraitFrames) == "table" and tblProfile.tblPortraitFrames or {}
	tblProfile.tblPortraitFrameOrder = type(tblProfile.tblPortraitFrameOrder) == "table" and tblProfile.tblPortraitFrameOrder or {}
	tblProfile.intNextPortraitFrameID = math.max(1, tonumber(tblProfile.intNextPortraitFrameID) or 1)

	if not next(tblProfile.tblPortraitFrames) then
		-- Migrate the pre-multiple-frame profile without changing its appearance.
		local tblFrame = tblHelpers.CopyTable(tblConstants.tblDefaultPortraitFrame)
		for _, strKey in ipairs({ "point", "relativePoint", "x", "y", "width", "height", "modelZoom", "camDistance", "border", "background", "borderWidth", "borderColor" }) do
			if tblProfile[strKey] ~= nil then
				tblFrame[strKey] = type(tblProfile[strKey]) == "table" and tblHelpers.CopyTable(tblProfile[strKey]) or tblProfile[strKey]
			end
		end
		tblFrame = tblHelpers.ApplyPortraitFrameDefaults(tblFrame)
		tblProfile.tblPortraitFrames.frame1 = tblFrame
		tblProfile.tblPortraitFrameOrder = { "frame1" }
		tblProfile.intNextPortraitFrameID = math.max(tblProfile.intNextPortraitFrameID, 2)
	end

	local tblSeen = {}
	local tblOrder = {}
	for _, strFrameID in ipairs(tblProfile.tblPortraitFrameOrder) do
		if type(strFrameID) == "string" and tblProfile.tblPortraitFrames[strFrameID] and not tblSeen[strFrameID] then
			tblProfile.tblPortraitFrames[strFrameID] = tblHelpers.ApplyPortraitFrameDefaults(tblProfile.tblPortraitFrames[strFrameID])
			table.insert(tblOrder, strFrameID)
			tblSeen[strFrameID] = true
		end
	end
	for strFrameID, tblFrame in pairs(tblProfile.tblPortraitFrames) do
		if not tblSeen[strFrameID] then
			tblProfile.tblPortraitFrames[strFrameID] = tblHelpers.ApplyPortraitFrameDefaults(tblFrame)
			table.insert(tblOrder, strFrameID)
		end
	end
	tblProfile.tblPortraitFrameOrder = tblOrder

	return tblProfile.tblPortraitFrames, tblOrder
end

function tblHelpers.GetPortraitFrame(_strFrameID)
	local tblFrames, tblOrder = tblHelpers.EnsurePortraitFrames()
	if not tblFrames then return nil end
	return tblFrames[_strFrameID or tblOrder[1]]
end

function tblHelpers.GetPortraitFrameOrder()
	local _, tblOrder = tblHelpers.EnsurePortraitFrames()
	return tblOrder or {}
end

function tblHelpers.GetSelectedPortraitFrameID()
	local tblFrames, tblOrder = tblHelpers.EnsurePortraitFrames()
	if not tblFrames then return nil end
	if not tblState.strSelectedPortraitFrameID or not tblFrames[tblState.strSelectedPortraitFrameID] then
		tblState.strSelectedPortraitFrameID = tblOrder[1]
	end
	return tblState.strSelectedPortraitFrameID
end

function tblHelpers.SetSelectedPortraitFrameID(_strFrameID)
	if tblHelpers.GetPortraitFrame(_strFrameID) then
		tblState.strSelectedPortraitFrameID = _strFrameID
	end
	return tblState.strSelectedPortraitFrameID
end

function tblHelpers.CreatePortraitFrame()
	local tblProfile = tblHelpers.GetDB()
	local tblFrames, tblOrder = tblHelpers.EnsurePortraitFrames()
	if not tblProfile or not tblFrames then return nil end

	local intID = math.max(1, tonumber(tblProfile.intNextPortraitFrameID) or 1)
	local strFrameID = "frame" .. intID
	while tblFrames[strFrameID] do
		intID = intID + 1
		strFrameID = "frame" .. intID
	end
	tblProfile.intNextPortraitFrameID = intID + 1

	local tblFrame = tblHelpers.CopyTable(tblConstants.tblDefaultPortraitFrame)
	tblFrame.title = "Portrait Frame " .. tostring(#tblOrder + 1)
	tblFrame.x = (tonumber(tblFrame.x) or 0) + ((#tblOrder) * 24)
	tblFrame.y = (tonumber(tblFrame.y) or 0) - ((#tblOrder) * 24)
	tblFrames[strFrameID] = tblFrame
	table.insert(tblOrder, strFrameID)
	tblState.strSelectedPortraitFrameID = strFrameID
	return strFrameID, tblFrame
end

function tblHelpers.ResetPortraitFrame(_strFrameID)
	local tblFrame = tblHelpers.GetPortraitFrame(_strFrameID)
	if not tblFrame then return end
	local strTitle = tblFrame.title
	for strKey in pairs(tblFrame) do
		tblFrame[strKey] = nil
	end
	for strKey, valDefault in pairs(tblConstants.tblDefaultPortraitFrame) do
		tblFrame[strKey] = type(valDefault) == "table" and tblHelpers.CopyTable(valDefault) or valDefault
	end
	tblFrame.title = strTitle and strTitle ~= "" and strTitle or tblConstants.tblDefaultPortraitFrame.title
end

function tblHelpers.CopyPortraitFrameSettings(_strDestinationFrameID, _strSourceFrameID)
	local tblDestinationFrame = tblHelpers.GetPortraitFrame(_strDestinationFrameID)
	local tblSourceFrame = tblHelpers.GetPortraitFrame(_strSourceFrameID)
	if not tblDestinationFrame or not tblSourceFrame or _strDestinationFrameID == _strSourceFrameID then return false end

	-- The destination remains its own named frame; all editable portrait settings come from the source.
	local strDestinationTitle = tblDestinationFrame.title
	for strKey in pairs(tblDestinationFrame) do
		if strKey ~= "title" then tblDestinationFrame[strKey] = nil end
	end
	for strKey, valValue in pairs(tblSourceFrame) do
		if strKey ~= "title" then
			tblDestinationFrame[strKey] = type(valValue) == "table" and tblHelpers.CopyTable(valValue) or valValue
		end
	end
	tblDestinationFrame.title = strDestinationTitle and strDestinationTitle ~= "" and strDestinationTitle or tblConstants.tblDefaultPortraitFrame.title
	tblHelpers.ApplyPortraitFrameDefaults(tblDestinationFrame)
	return true
end

function tblHelpers.DeletePortraitFrame(_strFrameID)
	local tblProfile = tblHelpers.GetDB()
	local tblFrames, tblOrder = tblHelpers.EnsurePortraitFrames()
	if not tblProfile or not tblFrames or not tblFrames[_strFrameID] then return false end
	tblFrames[_strFrameID] = nil
	for intIndex = #tblOrder, 1, -1 do
		if tblOrder[intIndex] == _strFrameID then
			table.remove(tblOrder, intIndex)
			break
		end
	end
	if tblState.strSelectedPortraitFrameID == _strFrameID then
		tblState.strSelectedPortraitFrameID = tblOrder[1]
	end
	return true
end

function tblHelpers.SyncDebugLevelFromProfile()
	local tblProfile = tblHelpers.GetDB()
	local intDebugLevel = (tblProfile and tonumber(tblProfile.debugLevel)) or tblConstants.tblDefaults.profile.debugLevel or 0

	if intDebugLevel < 0 then intDebugLevel = 0 end
	if intDebugLevel > 2 then intDebugLevel = 2 end

	tblState.intDebugModel = intDebugLevel

	return intDebugLevel
end

function tblHelpers.EnsureDB()
	if not tblNamespace.objDatabase then
		tblNamespace.objDatabase = LibStub("AceDB-3.0"):New("MalitorsPortraitFrameDB", tblConstants.tblDefaults, true)
	end

	if not tblNamespace.objDatabase or not tblNamespace.objDatabase.profile then
		tblState.intDebugModel = tblConstants.tblDefaults.profile.debugLevel or 0
		return nil
	end

	tblHelpers.SyncDebugLevelFromProfile()
	tblHelpers.EnsurePortraitFrames()

	return tblNamespace.objDatabase.profile
end

function tblHelpers.GetBorderWidth(_tblFrame)
	local intBorderWidth = (_tblFrame and _tblFrame.borderWidth) or tblConstants.tblDefaultPortraitFrame.borderWidth or tblConstants.intBorderMax
	intBorderWidth = tblHelpers.Round(intBorderWidth)
	intBorderWidth = tblHelpers.Clamp(intBorderWidth, tblConstants.intBorderMin, tblConstants.intBorderMax)
	return intBorderWidth
end

function tblHelpers.GetBorderColor(_tblFrame)
	local tblColor = (_tblFrame and _tblFrame.borderColor) or tblConstants.tblDefaultPortraitFrame.borderColor
	local function GetChannel(_strShortKey, _strLongKey, _fltDefault)
		local fltValue = tblColor[_strShortKey]
		if fltValue == nil then fltValue = tblColor[_strLongKey] end
		fltValue = tonumber(fltValue)
		return fltValue ~= nil and fltValue or _fltDefault
	end

	return GetChannel("r", "red", 1), GetChannel("g", "green", 1), GetChannel("b", "blue", 1), GetChannel("a", "alpha", 1)
end

function tblHelpers.GetModelZoom(_tblFrame)
	local fltModelZoom = (_tblFrame and _tblFrame.modelZoom) or tblConstants.tblDefaultPortraitFrame.modelZoom
	fltModelZoom = tonumber(fltModelZoom) or tblConstants.tblDefaultPortraitFrame.modelZoom
	return tblHelpers.Clamp(fltModelZoom, tblConstants.fltZoomMin, tblConstants.fltZoomMax)
end

function tblHelpers.GetModelRotation(_tblFrame)
	local intModelRotation = (_tblFrame and _tblFrame.modelRotation) or tblConstants.tblDefaultPortraitFrame.modelRotation
	intModelRotation = tonumber(intModelRotation) or tblConstants.tblDefaultPortraitFrame.modelRotation
	return tblHelpers.Clamp(tblHelpers.Round(intModelRotation), tblConstants.intRotationMin, tblConstants.intRotationMax)
end

function tblHelpers.GetCamDistance(_tblFrame)
	local fltCamDistance = (_tblFrame and _tblFrame.camDistance) or tblConstants.tblDefaultPortraitFrame.camDistance
	fltCamDistance = tonumber(fltCamDistance) or tblConstants.tblDefaultPortraitFrame.camDistance
	return tblHelpers.Clamp(fltCamDistance, tblConstants.fltCamMin, tblConstants.fltCamMax)
end

function tblHelpers.FetchMedia(_tblFrame)
	local strEdgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border"
	local strBgFile = "Interface\\DialogFrame\\UI-DialogBox-Background"
	local objLSM = tblState.objLSM

	if objLSM and _tblFrame then
		if _tblFrame.border then
			strEdgeFile = objLSM:Fetch("border", _tblFrame.border) or strEdgeFile
		end
		if _tblFrame.background then
			strBgFile = objLSM:Fetch("background", _tblFrame.background) or strBgFile
		end
	end

	return strEdgeFile, strBgFile
end

function tblHelpers.EnsureModelCamera()
	local frmModel = tblState.frmModel

	if not frmModel or not frmModel.SetCamera then return end
	if tblState.blnModelCameraInitialized then return end

	frmModel:SetCamera(1)
	tblState.blnModelCameraInitialized = true
end

function tblHelpers.DebugCall(_strTag, _strFunctionName, ...)
	local frmModel = tblState.frmModel

	if not frmModel or not frmModel[_strFunctionName] then
		if (tonumber(tblState.intDebugModel) or 0) >= 2 then
			print("|cffff5555DBG|r", _strTag, _strFunctionName, "missing")
		end
		return
	end

	local blnOk, valError = pcall(frmModel[_strFunctionName], frmModel, ...)

	if (tonumber(tblState.intDebugModel) or 0) >= 2 then
		if blnOk then
			print("|cff00ff00DBG|r", _strTag, _strFunctionName, "OK", ...)
		else
			print("|cffff5555DBG|r", _strTag, _strFunctionName, "ERR", tostring(valError))
		end
	end
end

function tblHelpers.SafeGetPosition()
	local frmModel = tblState.frmModel

	if not frmModel or not frmModel.GetPosition then return "n/a" end
	local blnOk, valA, valB, valC, valD = pcall(frmModel.GetPosition, frmModel)
	if not blnOk then return "ERR" end
	return string.format("%s,%s,%s,%s", tostring(valA), tostring(valB), tostring(valC), tostring(valD))
end

function tblHelpers.SafeGetFileID()
	local frmModel = tblState.frmModel

	if not frmModel or not frmModel.GetModelFileID then return "n/a" end
	local blnOk, valValue = pcall(frmModel.GetModelFileID, frmModel)
	if not blnOk then return "ERR" end
	return tostring(valValue)
end

function tblHelpers.SafeGetModelFile()
	local frmModel = tblState.frmModel

	if not frmModel or not frmModel.GetModelFile then return "n/a" end
	local blnOk, valValue = pcall(frmModel.GetModelFile, frmModel)
	if not blnOk then return "ERR" end
	return tostring(valValue)
end

function tblHelpers.SafeGetDisplayInfo()
	local frmModel = tblState.frmModel

	if not frmModel or not frmModel.GetDisplayInfo then return "n/a" end
	local blnOk, valValue = pcall(frmModel.GetDisplayInfo, frmModel)
	if not blnOk then return "ERR" end
	return tostring(valValue)
end

function tblHelpers.SafeGetUnit()
	local frmModel = tblState.frmModel

	if not frmModel or not frmModel.GetUnit then return "n/a" end
	local blnOk, valValue = pcall(frmModel.GetUnit, frmModel)
	if not blnOk then return "ERR" end
	return tostring(valValue)
end

function tblHelpers.DebugSnapshot(_strTag, _intToken)
	local frmModel = tblState.frmModel

	if (tonumber(tblState.intDebugModel) or 0) <= 0 then return end

	print("|cff00ff00DBG SNAP|r", _strTag,
		"token=", tostring(_intToken),
		"unit=", tostring(frmModel and frmModel._desiredUnit),
		"fileID=", tblHelpers.SafeGetFileID(),
		"displayInfo=", tblHelpers.SafeGetDisplayInfo(),
		"modelFile=", tblHelpers.SafeGetModelFile(),
		"GetUnit()=", tblHelpers.SafeGetUnit(),
		"pos=", tblHelpers.SafeGetPosition()
	)
end

function tblHelpers.PollModelIdentity(_intToken, _strLabel, _fltDuration, _fltInterval)
	local frmModel = tblState.frmModel

	if not (C_Timer and C_Timer.After) then return end
	_fltDuration = _fltDuration or 2.0
	_fltInterval = _fltInterval or 0.10

	local fltStartTime = GetTime and GetTime() or 0
	local strLastKey = nil

	local function Tick()
		if not tblState.frmModel then return end
		if tblState.frmModel._applyToken ~= _intToken then return end

		local fltCurrentTime = GetTime and GetTime() or 0
		if fltStartTime ~= 0 and (fltCurrentTime - fltStartTime) > _fltDuration then
			return
		end

		local strKey = tblHelpers.SafeGetFileID() .. "|" .. tblHelpers.SafeGetDisplayInfo() .. "|" .. tblHelpers.SafeGetModelFile() .. "|" .. tblHelpers.SafeGetUnit()

		if strKey ~= strLastKey then
			strLastKey = strKey
			tblHelpers.DebugSnapshot(_strLabel, _intToken)
		end

		C_Timer.After(_fltInterval, Tick)
	end

	C_Timer.After(_fltInterval, Tick)
end

function tblHelpers.Quantize(_valValue, _valStep, _intDecimals)
	local fltValue = tonumber(_valValue) or 0

	if _valStep and _valStep > 0 then
		fltValue = math.floor((fltValue / _valStep) + 0.5) * _valStep
	end

	if _intDecimals and _intDecimals > 0 then
		local intPower = 10 ^ _intDecimals
		fltValue = math.floor((fltValue * intPower) + 0.5) / intPower
	end

	return fltValue
end

function tblHelpers.SliderChangedGuard(_frmSlider, _valValue, _valStep, _intDecimals)
	local fltValue = tonumber(_valValue)
	if not fltValue then return nil end

	local valKey

	if _valStep and _valStep > 0 then
		valKey = math.floor((fltValue / _valStep) + 0.5)
		fltValue = valKey * _valStep
	elseif _intDecimals and _intDecimals > 0 then
		local intPower = 10 ^ _intDecimals
		valKey = math.floor((fltValue * intPower) + 0.5)
		fltValue = valKey / intPower
	else
		valKey = fltValue
	end

	if _frmSlider._lastAppliedKey ~= nil and valKey == _frmSlider._lastAppliedKey then
		return nil
	end

	_frmSlider._lastAppliedKey = valKey
	return fltValue
end
