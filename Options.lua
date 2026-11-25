local strAddonName, tblNamespace = ...

local tblConstants = tblNamespace.Constants
local tblHelpers = tblNamespace.Helpers
local tblCore = tblNamespace.Core
local tblOptions = tblNamespace.Options
local tblState = tblNamespace.State
local tblControls = tblNamespace.tblControls

local function BindSuiteBackdrop(_frmFrame, _strSurface)
	local tblSuite = _G.GreymaulkinSuite
	local tblTheme = tblSuite and tblSuite.tblTheme
	if tblTheme and type(tblTheme.BindBackdrop) == "function" then
		tblTheme.BindBackdrop(_frmFrame, _strSurface or "dialog")
	end
	return tblTheme
end

local function BindSuiteText(_objText, _strColor)
	local tblSuite = _G.GreymaulkinSuite
	local tblTheme = tblSuite and tblSuite.tblTheme
	if tblTheme and type(tblTheme.BindText) == "function" then
		tblTheme.BindText(_objText, _strColor or "body")
	end
end

local function GetSuiteColor(_strKey, _tblFallback)
	local tblSuite = _G.GreymaulkinSuite
	local tblTheme = tblSuite and tblSuite.tblTheme
	if tblTheme and type(tblTheme.GetColor) == "function" then
		local tblColor = tblTheme.GetColor(_strKey)
		if type(tblColor) == "table" then return tblColor end
	end
	return _tblFallback
end

local objAceDBOptions = LibStub("AceDBOptions-3.0")
local objAceConfig = LibStub("AceConfig-3.0")
local objAceConfigDialog = LibStub("AceConfigDialog-3.0")

local tblPortraitSources = {
	{ value = "player", text = "Player" },
	{ value = "target", text = "Target" },
	{ value = "focus", text = "Focus" },
	{ value = "targettarget", text = "Target's Target" },
	{ value = "pet", text = "Pet" },
	{ value = "targetpet", text = "Target's Pet" },
	{ value = "focustarget", text = "Focus Target" },
	{ value = "mouseover", text = "Mouseover" },
	{ value = "party1", text = "Party Member 1" },
	{ value = "party2", text = "Party Member 2" },
	{ value = "party3", text = "Party Member 3" },
	{ value = "party4", text = "Party Member 4" },
	{ value = "boss1", text = "Boss 1" },
	{ value = "boss2", text = "Boss 2" },
	{ value = "boss3", text = "Boss 3" },
	{ value = "boss4", text = "Boss 4" },
	{ value = "boss5", text = "Boss 5" },
	{ value = "arena1", text = "Arena Opponent 1" },
	{ value = "arena2", text = "Arena Opponent 2" },
	{ value = "arena3", text = "Arena Opponent 3" },
	{ value = "arena4", text = "Arena Opponent 4" },
	{ value = "arena5", text = "Arena Opponent 5" },
	{ value = "vehicle", text = "Vehicle" },
}

local tblUnavailableBehaviors = {
	{ value = "player", text = "Show Player" },
	{ value = "hide", text = "Hide Portrait" },
	{ value = "keep", text = "Keep Last Portrait" },
}

local function GetOptionText(_tblOptions, _strValue)
	for _, tblOption in ipairs(_tblOptions) do
		if tblOption.value == _strValue then return tblOption.text end
	end
	return "Unknown"
end

local function GetSelectedFrame()
	local strFrameID = tblHelpers.GetSelectedPortraitFrameID()
	return strFrameID, tblHelpers.GetPortraitFrame(strFrameID)
end

local function ApplyRowStyle(_frmRow, _strState)
	local strState = _frmRow.blnSelected and "Active" or (_strState == "hover" and "Hover" or "Inactive")
	local tblBackground = GetSuiteColor("control" .. strState .. "Background", _frmRow.blnSelected and { 0.16, 0.04, 0.24, 0.95 } or { 0.025, 0.025, 0.025, 0.90 })
	local tblText = GetSuiteColor("control" .. strState .. "Text", _frmRow.blnSelected and { 1.0, 0.82, 0.0, 1.0 } or { 0.92, 0.92, 0.92, 1.0 })
	_frmRow.objBackground:SetColorTexture(tblBackground[1], tblBackground[2], tblBackground[3], tblBackground[4] or 1)
	_frmRow.objTitle:SetTextColor(tblText[1], tblText[2], tblText[3], tblText[4] or 1)
end

function tblOptions.RegisterSettingsPanel(_frmPanel)
	if tblState.objSettingsCategory then return tblState.objSettingsCategory end
	if Settings and Settings.RegisterCanvasLayoutCategory then
		tblState.objSettingsCategory = Settings.RegisterCanvasLayoutCategory(_frmPanel, _frmPanel.name)
		Settings.RegisterAddOnCategory(tblState.objSettingsCategory)
		if tblState.objSettingsCategory.GetID then tblState.intSettingsCategoryID = tblState.objSettingsCategory:GetID() end
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(_frmPanel)
	end
	return tblState.objSettingsCategory
end

function tblOptions.RegisterProfileOptions(_valParentCategory)
	if tblState.blnProfilesRegistered or not tblNamespace.objDatabase then return end
	objAceConfig:RegisterOptionsTable("MalitorsPortraitFrame_Profiles", objAceDBOptions:GetOptionsTable(tblNamespace.objDatabase))
	tblState.objProfilesPanel = objAceConfigDialog:AddToBlizOptions("MalitorsPortraitFrame_Profiles", "Profiles", _valParentCategory or tblState.intSettingsCategoryID)
	tblState.blnProfilesRegistered = true
end

function tblOptions.RegisterProfileCallbacks()
	if tblState.blnProfileCallbacksRegistered or not tblNamespace.objDatabase then return end
	local function Refresh()
		tblHelpers.EnsurePortraitFrames()
		tblCore.RefreshFromDatabase()
		tblOptions.RefreshAllOptionsControls()
		tblOptions.RefreshProfileControls()
	end
	tblNamespace.objDatabase:RegisterCallback("OnProfileChanged", Refresh)
	tblNamespace.objDatabase:RegisterCallback("OnProfileCopied", Refresh)
	tblNamespace.objDatabase:RegisterCallback("OnProfileReset", Refresh)
	tblState.blnProfileCallbacksRegistered = true
end

function tblOptions.RefreshPortraitEditor()
	local tblUI = tblState.tblPortraitEditorControls
	if not tblUI then return end
	local _, tblFrame = GetSelectedFrame()
	if not tblFrame then return end
	tblUI.frmTitleBox._suppress = true
	tblUI.frmTitleBox:SetText(tblFrame.title or "Portrait Frame")
	tblUI.frmTitleBox._suppress = false
	if tblUI.fnRefreshSourceDropdown then tblUI.fnRefreshSourceDropdown() end
	if tblUI.fnRefreshUnavailableDropdown then tblUI.fnRefreshUnavailableDropdown() end
	if tblUI.fnRefreshBorderDropdown then tblUI.fnRefreshBorderDropdown() end
	if tblUI.fnRefreshCopyFromDropdown then tblUI.fnRefreshCopyFromDropdown() end
	tblUI.frmSourceDropdown:SetSelectionText(GetOptionText(tblPortraitSources, tblFrame.unitSource or "target"))
	tblUI.frmUnavailableDropdown:SetSelectionText(GetOptionText(tblUnavailableBehaviors, tblFrame.unavailableBehavior or "player"))
	tblUI.frmBorderDropdown:SetSelectionText(tblFrame.border or tblConstants.tblDefaultPortraitFrame.border)
	tblUI.frmCopyFromDropdown:SetSelectionText("Copy From...")
	tblUI.frmColorSwatch:Refresh()
	tblUI.tblBorderWidthControl:SetValue(tblHelpers.GetBorderWidth(tblFrame))
	tblUI.tblModelZoomControl:SetValue(tblHelpers.GetModelZoom(tblFrame))
	tblUI.tblModelRotationControl:SetValue(tblHelpers.GetModelRotation(tblFrame))
	tblUI.tblCamDistanceControl:SetValue(tblHelpers.GetCamDistance(tblFrame))
end

function tblOptions.CloseBlizzardOptions()
	if SettingsPanel and SettingsPanel:IsShown() then
		if SettingsPanel.Close then
			SettingsPanel:Close(true)
		elseif HideUIPanel then
			HideUIPanel(SettingsPanel)
		else
			SettingsPanel:Hide()
		end
	end
	if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then
		HideUIPanel(InterfaceOptionsFrame)
	end
end

function tblOptions.OpenPortraitEditor(_strFrameID, _blnCloseBlizzardOptions)
	if _strFrameID then tblHelpers.SetSelectedPortraitFrameID(_strFrameID) end
	tblOptions.CreatePortraitEditor()
	if _blnCloseBlizzardOptions then
		tblOptions.CloseBlizzardOptions()
		local tblSuite = _G.GreymaulkinSuite
		if tblSuite and type(tblSuite.CloseDashboard) == "function" then tblSuite.CloseDashboard() end
	end
	tblState.frmPortraitEditor:Show()
	tblState.frmPortraitEditor:Raise()
	tblOptions.RefreshPortraitEditor()
	tblOptions.RefreshAllOptionsControls()
end

function tblOptions.OpenBorderColorPicker()
	local strFrameID, tblFrame = GetSelectedFrame()
	if not tblFrame then return end
	local fltRed, fltGreen, fltBlue, fltAlpha = tblHelpers.GetBorderColor(tblFrame)
	local tblPrevious = { r = fltRed, g = fltGreen, b = fltBlue, a = fltAlpha }
	local function ApplyColor(_tblColor)
		local tblCurrentFrame = tblHelpers.GetPortraitFrame(strFrameID)
		if not tblCurrentFrame then return end
		tblCurrentFrame.borderColor = {
			r = tonumber(_tblColor.red or _tblColor.r) or tblPrevious.r,
			g = tonumber(_tblColor.green or _tblColor.g) or tblPrevious.g,
			b = tonumber(_tblColor.blue or _tblColor.b) or tblPrevious.b,
			a = tonumber(_tblColor.alpha or _tblColor.a) or tblPrevious.a,
		}
		tblCore.RefreshPortraitFrame(strFrameID)
		tblOptions.RefreshPortraitEditor()
	end
	tblControls.OpenColorPicker({
		tblColor = tblPrevious,
		fnOnChanged = ApplyColor,
		fnOnCancel = ApplyColor,
	})
end

function tblOptions.CreatePortraitEditor()
	if tblState.frmPortraitEditor then return end
	assert(tblControls and type(tblControls.CreateColumn) == "function" and type(tblControls.CreatePanel) == "function" and type(tblControls.CreateCloseButton) == "function", "Greymaulkin Suite layout controls are unavailable")
	-- The editor is a standalone Suite window: title row, content column, then
	-- nested panels and rows.  Runtime portrait widgets remain elsewhere; this
	-- window only owns their editable settings.
	local frmWindow = CreateFrame("Frame", "MalitorsPortraitFrameEditor", UIParent, "BackdropTemplate")
	frmWindow:SetSize(560, 640)
	frmWindow:SetPoint("CENTER", UIParent, "CENTER", 120, 0)
	frmWindow:SetFrameStrata("DIALOG")
	frmWindow:SetToplevel(true)
	frmWindow:SetMovable(true)
	frmWindow:EnableMouse(true)
	frmWindow:RegisterForDrag("LeftButton")
	frmWindow:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	frmWindow:SetBackdropColor(0, 0, 0, 0.92)
	local tblTheme = BindSuiteBackdrop(frmWindow, "panel")
	frmWindow:SetScript("OnDragStart", frmWindow.StartMoving)
	frmWindow:SetScript("OnDragStop", frmWindow.StopMovingOrSizing)
	frmWindow:Hide()
	UISpecialFrames = type(UISpecialFrames) == "table" and UISpecialFrames or {}
	if not tContains(UISpecialFrames, "MalitorsPortraitFrameEditor") then
		table.insert(UISpecialFrames, "MalitorsPortraitFrameEditor")
	end
	local frmWindowColumn = tblControls.CreateColumn(frmWindow, { intWidth = 532, intHeight = 616, intGap = 8 })
	frmWindowColumn:SetPoint("TOPLEFT", frmWindow, "TOPLEFT", 14, -12)
	local frmTitleBar = tblControls.CreateRow(frmWindowColumn, { intWidth = 532, intHeight = 28, intGap = 6 })
	frmWindowColumn:Add(frmTitleBar, { intHeight = 28, blnFillCross = true })
	local ctlWindowTitle = tblControls.CreateLabel(frmTitleBar, { intWidth = 270, intHeight = 24, intFontSize = 16, strText = "Portrait Frame Editor", strThemeColor = "title" })
	ctlWindowTitle.objText:SetWordWrap(false)
	frmTitleBar:Add(ctlWindowTitle, { intWidth = 270, intHeight = 24, strCrossAlignment = "center" })
	frmTitleBar:Add(tblControls.CreateSpacer(frmTitleBar, { intWidth = 1, intHeight = 1 }), { intGrow = 1, intHeight = 1 })
	local frmDashboardButton = tblControls.CreateIconButton(frmTitleBar, {
		intSize = 22, strNormalTexture = "Interface\\AddOns\\MalitorsPortraitFrame\\images\\icon_Gear_Active.png", strHoverTexture = "Interface\\AddOns\\MalitorsPortraitFrame\\images\\icon_Gear_Hover.png",
		strTooltipTitle = "Open Greymaulkin Suite dashboard.", fnOnClick = function()
			frmWindow:Hide()
			local tblSuite = _G.GreymaulkinSuite
			if tblSuite and type(tblSuite.OpenDashboard) == "function" then tblSuite.OpenDashboard("portrait-frame") end
		end,
	})
	frmTitleBar:Add(frmDashboardButton, { intWidth = 22, intHeight = 22, strCrossAlignment = "center" })
	local frmClose = tblControls.CreateCloseButton(frmTitleBar, { intSize = 28, fnOnClick = function() frmWindow:Hide() end })
	frmTitleBar:Add(frmClose, { intWidth = 28, intHeight = 28, strCrossAlignment = "center" })

	local frmTitleField = tblControls.CreateColumn(frmWindowColumn, { intWidth = 532, intHeight = 48, intGap = 4 })
	frmWindowColumn:Add(frmTitleField, { intHeight = 48, blnFillCross = true })
	local ctlTitleLabel = tblControls.CreateLabel(frmTitleField, { intWidth = 320, intHeight = 18, strText = "Title", strThemeColor = "primaryText" })
	frmTitleField:Add(ctlTitleLabel, { intWidth = 320, intHeight = 18 })
	local frmTitleBox
	local function CommitTitle(_strText)
		if frmTitleBox and frmTitleBox._suppress then return end
		local _, tblFrame = GetSelectedFrame()
		if not tblFrame then return end
		local strTitle = tostring(_strText or ""):gsub("^%s+", ""):gsub("%s+$", "")
		tblFrame.title = strTitle ~= "" and strTitle or "Portrait Frame"
		tblOptions.RefreshAllOptionsControls()
	end
	local ctlTitleInput = tblControls.CreateTextInput(frmTitleField, { intWidth = 320, intHeight = 22, fnOnCommit = CommitTitle, fnOnEscape = function() frmWindow:Hide() end })
	frmTitleField:Add(ctlTitleInput, { intWidth = 320, intHeight = 22 })
	frmTitleBox = ctlTitleInput.editBox

	local function CreateDropdownField(_frmParent, _strLabel, _intWidth, _tblOptions)
		local frmField = tblControls.CreateColumn(_frmParent, { intWidth = _intWidth, intHeight = 48, intGap = 4 })
		local ctlLabel = tblControls.CreateLabel(frmField, { intWidth = _intWidth, intHeight = 18, strText = _strLabel, strThemeColor = "primaryText" })
		frmField:Add(ctlLabel, { intHeight = 18, blnFillCross = true })
		_tblOptions.intWidth = _intWidth
		local ctlDropdown = tblControls.CreateDropdown(frmField, _tblOptions)
		frmField:Add(ctlDropdown, { intHeight = 22, blnFillCross = true })
		return frmField, ctlDropdown
	end

	local frmSourcePanel = tblControls.CreatePanel(frmWindowColumn, { strTitle = "Portrait Source", intWidth = 532, intHeight = 96, intPadding = 8, intTitleHeight = 20, intGap = 12, strThemeSurface = "content" })
	frmWindowColumn:Add(frmSourcePanel, { intHeight = 96, blnFillCross = true })
	local frmSourceFieldsRow = tblControls.CreateRow(frmSourcePanel.content, { intWidth = 516, intHeight = 48, intGap = 12 })
	frmSourcePanel:Add(frmSourceFieldsRow, { intHeight = 48, blnFillCross = true })
	local frmSourceField, frmSourceDropdown = CreateDropdownField(frmSourceFieldsRow, "Portrait Source", 252, {
		intMenuHeight = 300,
		fnOnSelect = function(_tblEntry)
			local strFrameID, tblCurrentFrame = GetSelectedFrame()
			if not tblCurrentFrame then return end
			tblCurrentFrame.unitSource = _tblEntry.strValue
			tblCore.UpdateFrameUnit(tblCore.GetRuntimeFrame(strFrameID), true)
			tblOptions.RefreshPortraitEditor()
		end,
	})
	frmSourceFieldsRow:Add(frmSourceField, { intWidth = 252, intHeight = 48 })
	local function RefreshSourceDropdown()
		local _, tblFrame = GetSelectedFrame()
		frmSourceDropdown:SetEntries((function()
			local tblEntries = {}
			for _, tblOption in ipairs(tblPortraitSources) do
				table.insert(tblEntries, { strText = tblOption.text, strValue = tblOption.value, blnSelected = tblFrame and (tblFrame.unitSource or "target") == tblOption.value })
			end
			return tblEntries
		end)())
	end
	RefreshSourceDropdown()
	local frmUnavailableField, frmUnavailableDropdown = CreateDropdownField(frmSourceFieldsRow, "When Unavailable", 252, {
		intMenuHeight = 120,
		fnOnSelect = function(_tblEntry)
			local strFrameID, tblCurrentFrame = GetSelectedFrame()
			if not tblCurrentFrame then return end
			tblCurrentFrame.unavailableBehavior = _tblEntry.strValue
			tblCore.UpdateFrameUnit(tblCore.GetRuntimeFrame(strFrameID), true)
			tblOptions.RefreshPortraitEditor()
		end,
	})
	frmSourceFieldsRow:Add(frmUnavailableField, { intWidth = 252, intHeight = 48 })
	local function RefreshUnavailableDropdown()
		local _, tblFrame = GetSelectedFrame()
		frmUnavailableDropdown:SetEntries((function()
			local tblEntries = {}
			for _, tblOption in ipairs(tblUnavailableBehaviors) do
				table.insert(tblEntries, { strText = tblOption.text, strValue = tblOption.value, blnSelected = tblFrame and (tblFrame.unavailableBehavior or "player") == tblOption.value })
			end
			return tblEntries
		end)())
	end
	RefreshUnavailableDropdown()

	-- Retained below temporarily only as a reference while this editor is being
	-- migrated.  It is deliberately excluded from the live presentation tree.
	if false then
	local frmAppearanceGroup = CreateEditorGroup("Appearance", frmSourceGroup, 260)
	local objBorderLabel = frmAppearanceGroup:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	objBorderLabel:SetPoint("TOPLEFT", 14, -12)
	objBorderLabel:SetText("Border Selector")
	local frmBorderDropdown = tblControls.CreateDropdown(frmAppearanceGroup, {
		intWidth = 250,
		intMenuHeight = 300,
		fnOnSelect = function(_tblEntry)
			local strFrameID, tblCurrentFrame = GetSelectedFrame()
			if not tblCurrentFrame then return end
			tblCurrentFrame.border = _tblEntry.strValue
			tblCore.RefreshPortraitFrame(strFrameID)
			tblOptions.RefreshPortraitEditor()
		end,
	})
	frmBorderDropdown:SetPoint("TOPLEFT", objBorderLabel, "BOTTOMLEFT", 0, -8)
	local function RefreshBorderDropdown()
		if not tblState.objLSM then return end
		local _, tblFrame = GetSelectedFrame()
		local tblBorders = tblState.objLSM:List("border")
		table.sort(tblBorders)
		local tblEntries = {}
		for _, strBorder in ipairs(tblBorders) do
			table.insert(tblEntries, { strText = strBorder, strValue = strBorder, blnSelected = tblFrame and tblFrame.border == strBorder })
		end
		frmBorderDropdown:SetEntries(tblEntries)
	end
	RefreshBorderDropdown()

	local objColor = frmAppearanceGroup:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	objColor:SetPoint("TOPLEFT", 304, -12)
	objColor:SetText("Border Color")
	local frmColorSwatch = tblControls.CreateColorSwatch(frmAppearanceGroup, {
		intSize = 18,
		fnGetColor = function()
			local _, tblFrame = GetSelectedFrame()
			if not tblFrame then return { r = 1, g = 1, b = 1, a = 1 } end
			local fltRed, fltGreen, fltBlue, fltAlpha = tblHelpers.GetBorderColor(tblFrame)
			return { r = fltRed, g = fltGreen, b = fltBlue, a = fltAlpha }
		end,
		fnOnClick = tblOptions.OpenBorderColorPicker,
	})
	frmColorSwatch:SetPoint("TOPLEFT", objColor, "BOTTOMLEFT", 0, -8)

	local function CurrentRuntime()
		local strFrameID = tblHelpers.GetSelectedPortraitFrameID()
		return strFrameID, tblHelpers.GetPortraitFrame(strFrameID)
	end
	local tblBorderWidthControl = tblControls.CreateNumericSlider(frmAppearanceGroup, {
		fltMinimum = tblConstants.intBorderMin, fltMaximum = tblConstants.intBorderMax, fltStep = 1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.borderWidth, intWidth = 180, intEditBoxWidth = 34,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Border Width",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.borderWidth = tblHelpers.Clamp(tblHelpers.Round(_fltValue), tblConstants.intBorderMin, tblConstants.intBorderMax)
			tblCore.RefreshPortraitFrame(strFrameID)
		end,
	})
	tblBorderWidthControl:SetBelow(frmBorderDropdown)
	if tblBorderWidthControl.slider.Low then tblBorderWidthControl.slider.Low:Hide() end
	if tblBorderWidthControl.slider.High then tblBorderWidthControl.slider.High:Hide() end
	tblBorderWidthControl.editBox:ClearAllPoints()
	tblBorderWidthControl.editBox:SetPoint("LEFT", tblBorderWidthControl.plusButton, "RIGHT", 8, 0)

	local tblModelZoomControl = tblControls.CreateNumericSlider(frmAppearanceGroup, {
		fltMinimum = tblConstants.fltZoomMin, fltMaximum = tblConstants.fltZoomMax, fltStep = 0.1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.modelZoom, intWidth = 84, intEditBoxWidth = 38,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Model Zoom",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.modelZoom = tblHelpers.Clamp(tonumber(_fltValue) or tblConstants.tblDefaultPortraitFrame.modelZoom, tblConstants.fltZoomMin, tblConstants.fltZoomMax)
			tblCore.RequestApplyModelView(tblCore.GetRuntimeFrame(strFrameID))
		end,
	})
	tblModelZoomControl:SetBelow(tblBorderWidthControl.slider, 0, -14)
	if tblModelZoomControl.slider.Low then tblModelZoomControl.slider.Low:Hide() end
	if tblModelZoomControl.slider.High then tblModelZoomControl.slider.High:Hide() end
	tblModelZoomControl.editBox:ClearAllPoints()
	tblModelZoomControl.editBox:SetPoint("LEFT", tblModelZoomControl.plusButton, "RIGHT", 8, 0)

	local tblModelRotationControl = tblControls.CreateNumericSlider(frmAppearanceGroup, {
		fltMinimum = tblConstants.intRotationMin, fltMaximum = tblConstants.intRotationMax, fltStep = 1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.modelRotation, intWidth = 84, intEditBoxWidth = 38,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Model Rotation",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.modelRotation = tblHelpers.Clamp(tblHelpers.Round(_fltValue), tblConstants.intRotationMin, tblConstants.intRotationMax)
			tblCore.RequestApplyModelView(tblCore.GetRuntimeFrame(strFrameID))
		end,
	})
	tblModelRotationControl.slider:SetPoint("LEFT", tblModelZoomControl.editBox, "RIGHT", 30, 0)
	if tblModelRotationControl.slider.Low then tblModelRotationControl.slider.Low:Hide() end
	if tblModelRotationControl.slider.High then tblModelRotationControl.slider.High:Hide() end
	tblModelRotationControl.editBox:ClearAllPoints()
	tblModelRotationControl.editBox:SetPoint("LEFT", tblModelRotationControl.plusButton, "RIGHT", 8, 0)

	local tblCamDistanceControl = tblControls.CreateNumericSlider(frmAppearanceGroup, {
		fltMinimum = tblConstants.fltCamMin, fltMaximum = tblConstants.fltCamMax, fltStep = 0.1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.camDistance, intWidth = 180, intEditBoxWidth = 38,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Camera Distance",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.camDistance = tblHelpers.Clamp(tonumber(_fltValue) or tblConstants.tblDefaultPortraitFrame.camDistance, tblConstants.fltCamMin, tblConstants.fltCamMax)
			tblCore.RequestApplyModelView(tblCore.GetRuntimeFrame(strFrameID))
		end,
	})
	tblCamDistanceControl:SetBelow(tblModelZoomControl.slider, 0, -14)
	if tblCamDistanceControl.slider.Low then tblCamDistanceControl.slider.Low:Hide() end
	if tblCamDistanceControl.slider.High then tblCamDistanceControl.slider.High:Hide() end
	tblCamDistanceControl.editBox:ClearAllPoints()
	tblCamDistanceControl.editBox:SetPoint("LEFT", tblCamDistanceControl.plusButton, "RIGHT", 8, 0)

	local objCopyFromLabel = frmWindow:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	objCopyFromLabel:SetPoint("TOPLEFT", frmAppearanceGroup, "BOTTOMLEFT", 0, -20)
	objCopyFromLabel:SetText("Copy From")
	local frmCopyFromDropdown = tblControls.CreateDropdown(frmWindow, {
		intWidth = 270,
		intMenuHeight = 240,
		fnOnSelect = function(_tblEntry)
		local strDestinationFrameID = tblHelpers.GetSelectedPortraitFrameID()
			if tblHelpers.CopyPortraitFrameSettings(strDestinationFrameID, _tblEntry.strValue) then
				tblCore.RefreshPortraitFrame(strDestinationFrameID)
				tblCore.UpdateFrameUnit(tblCore.GetRuntimeFrame(strDestinationFrameID))
				tblOptions.RefreshPortraitEditor()
				tblOptions.RefreshAllOptionsControls()
			end
		end,
	})
	frmCopyFromDropdown:SetPoint("TOPLEFT", objCopyFromLabel, "BOTTOMLEFT", 0, -8)
	local function RefreshCopyFromDropdown()
		local tblEntries = {}
		for _, strSourceFrameID in ipairs(tblHelpers.GetPortraitFrameOrder()) do
			local tblSourceFrame = tblHelpers.GetPortraitFrame(strSourceFrameID)
			if tblSourceFrame then table.insert(tblEntries, { strText = tblSourceFrame.title or "Portrait Frame", strValue = strSourceFrameID }) end
		end
		frmCopyFromDropdown:SetEntries(tblEntries)
	end
	RefreshCopyFromDropdown()

	-- Editor layout is expressed as title/content/panel rows.  Each existing
	-- control is adopted by a local row so the presentation no longer depends
	-- on one control's screen-relative position.
	local function Adopt(_objRegion, _frmParent)
		if _objRegion and _objRegion.SetParent then _objRegion:SetParent(_frmParent) end
		if _objRegion then _objRegion:ClearAllPoints() end
		return _objRegion
	end
	local function CreateLeafRow(_frmParent, _intHeight)
		local frmRow = CreateFrame("Frame", nil, _frmParent)
		frmRow:SetSize(1, _intHeight)
		return frmRow
	end
	local function CreateDropdownField(_frmParent, _objLabel, _frmDropdown, _intWidth)
		local frmField = CreateFrame("Frame", nil, _frmParent)
		frmField:SetSize(_intWidth, 48)
		Adopt(_objLabel, frmField)
		_objLabel:SetPoint("TOPLEFT", frmField, "TOPLEFT", 0, 0)
		Adopt(_frmDropdown, frmField)
		_frmDropdown:SetPoint("BOTTOMLEFT", frmField, "BOTTOMLEFT", 0, 0)
		return frmField
	end
	local function PlaceSliderControl(_tblControl, _frmRow, _intX)
		Adopt(_tblControl.slider, _frmRow)
		Adopt(_tblControl.editBox, _frmRow)
		if _tblControl.minusButton then Adopt(_tblControl.minusButton, _frmRow) end
		if _tblControl.plusButton then Adopt(_tblControl.plusButton, _frmRow) end
		_tblControl.slider:SetPoint("BOTTOMLEFT", _frmRow, "BOTTOMLEFT", _intX or _tblControl.intLeadingInset or 0, 0)
		if _tblControl.minusButton and _tblControl.plusButton then
			_tblControl.minusButton:SetPoint("RIGHT", _tblControl.slider, "LEFT", -4, 0)
			_tblControl.plusButton:SetPoint("LEFT", _tblControl.slider, "RIGHT", 4, 0)
			_tblControl.editBox:SetPoint("LEFT", _tblControl.plusButton, "RIGHT", 8, 0)
		else
			_tblControl.editBox:SetPoint("LEFT", _tblControl.slider, "RIGHT", 8, 0)
		end
	end

	local frmTitleBar = tblControls.CreateRow(frmWindow, { intWidth = 532, intHeight = 26 })
	frmTitleBar:SetPoint("TOPLEFT", frmWindow, "TOPLEFT", 14, -12)
	Adopt(objTitle, frmTitleBar)
	objTitle:SetPoint("LEFT", frmTitleBar, "LEFT", 0, 0)
	local frmWindowColumn = tblControls.CreateColumn(frmWindow, { intWidth = 532, intHeight = 580, intGap = 8 })
	frmWindowColumn:SetPoint("TOPLEFT", frmWindow, "TOPLEFT", 14, -46)

	local frmTitleFieldRow = CreateLeafRow(frmWindowColumn, 42)
	Adopt(objTitleLabel, frmTitleFieldRow)
	objTitleLabel:SetPoint("TOPLEFT", frmTitleFieldRow, "TOPLEFT", 0, 0)
	Adopt(frmTitleBox, frmTitleFieldRow)
	frmTitleBox:SetSize(320, 22)
	frmTitleBox:SetPoint("BOTTOMLEFT", frmTitleFieldRow, "BOTTOMLEFT", 0, 0)
	frmWindowColumn:Add(frmTitleFieldRow, { intHeight = 42, blnFillCross = true })

	local frmSourcePanel = tblControls.CreatePanel(frmWindowColumn, {
		strTitle = "Portrait Source", intWidth = 532, intHeight = 96, intPadding = 8, intTitleHeight = 20,
	})
	local frmSourceFieldsRow = tblControls.CreateRow(frmSourcePanel.content, { intWidth = 516, intHeight = 48, intGap = 12 })
	frmSourceFieldsRow:Add(CreateDropdownField(frmSourceFieldsRow, objSourceLabel, frmSourceDropdown, 252), { intWidth = 252, intHeight = 48 })
	frmSourceFieldsRow:Add(CreateDropdownField(frmSourceFieldsRow, objUnavailableLabel, frmUnavailableDropdown, 252), { intWidth = 252, intHeight = 48 })
	frmSourcePanel:Add(frmSourceFieldsRow, { intHeight = 48, blnFillCross = true })
	frmWindowColumn:Add(frmSourcePanel, { intHeight = 96, blnFillCross = true })

	local frmAppearancePanel = tblControls.CreatePanel(frmWindowColumn, {
		strTitle = "Appearance", intWidth = 532, intHeight = 288, intPadding = 8, intTitleHeight = 20, intGap = 6,
	})
	local frmAppearanceTopRow = tblControls.CreateRow(frmAppearancePanel.content, { intWidth = 516, intHeight = 48, intGap = 12 })
	frmAppearanceTopRow:Add(CreateDropdownField(frmAppearanceTopRow, objBorderLabel, frmBorderDropdown, 318), { intWidth = 318, intHeight = 48 })
	local frmColorField = CreateFrame("Frame", nil, frmAppearanceTopRow)
	frmColorField:SetSize(186, 48)
	Adopt(frmColorSwatch, frmColorField)
	frmColorSwatch:SetPoint("BOTTOMLEFT", frmColorField, "BOTTOMLEFT", 0, 0)
	Adopt(objColor, frmColorField)
	objColor:SetPoint("LEFT", frmColorSwatch, "RIGHT", 8, 0)
	frmAppearanceTopRow:Add(frmColorField, { intWidth = 186, intHeight = 48 })
	frmAppearancePanel:Add(frmAppearanceTopRow, { intHeight = 48, blnFillCross = true })

	local frmBorderWidthRow = CreateLeafRow(frmAppearancePanel.content, 44)
	PlaceSliderControl(tblBorderWidthControl, frmBorderWidthRow, tblBorderWidthControl.intLeadingInset)
	frmAppearancePanel:Add(frmBorderWidthRow, { intHeight = 44, blnFillCross = true })
	local frmModelRow = tblControls.CreateRow(frmAppearancePanel.content, { intWidth = 516, intHeight = 44, intGap = 12 })
	local frmZoomRow = CreateLeafRow(frmModelRow, 44)
	PlaceSliderControl(tblModelZoomControl, frmZoomRow, tblModelZoomControl.intLeadingInset)
	frmModelRow:Add(frmZoomRow, { intWidth = 252, intHeight = 44 })
	local frmRotationRow = CreateLeafRow(frmModelRow, 44)
	PlaceSliderControl(tblModelRotationControl, frmRotationRow, tblModelRotationControl.intLeadingInset)
	frmModelRow:Add(frmRotationRow, { intWidth = 252, intHeight = 44 })
	frmAppearancePanel:Add(frmModelRow, { intHeight = 44, blnFillCross = true })
	local frmCameraDistanceRow = CreateLeafRow(frmAppearancePanel.content, 44)
	PlaceSliderControl(tblCamDistanceControl, frmCameraDistanceRow, tblCamDistanceControl.intLeadingInset)
	frmAppearancePanel:Add(frmCameraDistanceRow, { intHeight = 44, blnFillCross = true })
	frmWindowColumn:Add(frmAppearancePanel, { intHeight = 288, blnFillCross = true })

	local frmCopyPanel = tblControls.CreatePanel(frmWindowColumn, {
		strTitle = "Copy Settings", intWidth = 532, intHeight = 92, intPadding = 8, intTitleHeight = 20,
	})
	local frmCopyField = CreateFrame("Frame", nil, frmCopyPanel.content)
	frmCopyField:SetSize(516, 48)
	Adopt(objCopyFromLabel, frmCopyField)
	objCopyFromLabel:SetPoint("TOPLEFT", frmCopyField, "TOPLEFT", 0, 0)
	Adopt(frmCopyFromDropdown, frmCopyField)
	frmCopyFromDropdown:SetPoint("BOTTOMLEFT", frmCopyField, "BOTTOMLEFT", 0, 0)
	frmCopyPanel:Add(frmCopyField, { intHeight = 48, blnFillCross = true })
	frmWindowColumn:Add(frmCopyPanel, { intHeight = 92, blnFillCross = true })

	-- The old groups were only visual anchor containers. Their controls now
	-- belong to Suite panels, so remove the unused frames from presentation.
	frmSourceGroup:Hide()
	frmAppearanceGroup:Hide()
	end

	local function CurrentRuntime()
		local strFrameID = tblHelpers.GetSelectedPortraitFrameID()
		return strFrameID, tblHelpers.GetPortraitFrame(strFrameID)
	end
	local frmAppearancePanel = tblControls.CreatePanel(frmWindowColumn, {
		strTitle = "Appearance", intWidth = 532, intHeight = 242, intPadding = 8, intTitleHeight = 20, intGap = 6, strThemeSurface = "content",
	})
	frmWindowColumn:Add(frmAppearancePanel, { intHeight = 242, blnFillCross = true })
	local frmAppearanceTopRow = tblControls.CreateRow(frmAppearancePanel.content, { intWidth = 516, intHeight = 48, intGap = 12 })
	frmAppearancePanel:Add(frmAppearanceTopRow, { intHeight = 48, blnFillCross = true })
	local frmBorderField, frmBorderDropdown = CreateDropdownField(frmAppearanceTopRow, "Border Selector", 318, {
		intMenuHeight = 300,
		fnOnSelect = function(_tblEntry)
			local strFrameID, tblCurrentFrame = GetSelectedFrame()
			if not tblCurrentFrame then return end
			tblCurrentFrame.border = _tblEntry.strValue
			tblCore.RefreshPortraitFrame(strFrameID)
			tblOptions.RefreshPortraitEditor()
		end,
	})
	frmAppearanceTopRow:Add(frmBorderField, { intWidth = 318, intHeight = 48 })
	-- Dropdown fields reserve four pixels below their 22px control.  Apply the
	-- same baseline reserve here so the color swatch aligns with that control.
	local frmColorField = tblControls.CreateRow(frmAppearanceTopRow, { intWidth = 186, intHeight = 48, intGap = 8, intPaddingBottom = 4 })
	local frmColorSwatch = tblControls.CreateColorSwatch(frmColorField, {
		intSize = 18,
		fnGetColor = function()
			local _, tblFrame = GetSelectedFrame()
			if not tblFrame then return { r = 1, g = 1, b = 1, a = 1 } end
			local fltRed, fltGreen, fltBlue, fltAlpha = tblHelpers.GetBorderColor(tblFrame)
			return { r = fltRed, g = fltGreen, b = fltBlue, a = fltAlpha }
		end,
		fnOnClick = tblOptions.OpenBorderColorPicker,
	})
	frmColorField:Add(frmColorSwatch, { intWidth = 18, intHeight = 18, strCrossAlignment = "end" })
	local ctlColorLabel = tblControls.CreateLabel(frmColorField, { intWidth = 150, intHeight = 18, strText = "Border Color", strThemeColor = "primaryText" })
	frmColorField:Add(ctlColorLabel, { intWidth = 150, intHeight = 18, strCrossAlignment = "end" })
	frmAppearanceTopRow:Add(frmColorField, { intWidth = 186, intHeight = 48 })
	local function RefreshBorderDropdown()
		if not tblState.objLSM then return end
		local _, tblFrame = GetSelectedFrame()
		local tblBorders = tblState.objLSM:List("border")
		table.sort(tblBorders)
		local tblEntries = {}
		for _, strBorder in ipairs(tblBorders) do
			table.insert(tblEntries, { strText = strBorder, strValue = strBorder, blnSelected = tblFrame and tblFrame.border == strBorder })
		end
		frmBorderDropdown:SetEntries(tblEntries)
	end
	RefreshBorderDropdown()
	local function CreateSliderRow(_frmParent, _intWidth, _tblOptions)
		local frmRow = tblControls.CreateRow(_frmParent, { intWidth = _intWidth, intHeight = 44 })
		local tblControl = tblControls.CreateNumericSlider(frmRow, _tblOptions)
		tblControl.slider:SetPoint("BOTTOMLEFT", frmRow, "BOTTOMLEFT", tblControl.intLeadingInset or 0, 0)
		if tblControl.slider.Low then tblControl.slider.Low:Hide() end
		if tblControl.slider.High then tblControl.slider.High:Hide() end
		return frmRow, tblControl
	end
	local frmBorderWidthRow, tblBorderWidthControl = CreateSliderRow(frmAppearancePanel.content, 516, {
		fltMinimum = tblConstants.intBorderMin, fltMaximum = tblConstants.intBorderMax, fltStep = 1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.borderWidth, intWidth = 180, intEditBoxWidth = 34,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Border Width",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.borderWidth = tblHelpers.Clamp(tblHelpers.Round(_fltValue), tblConstants.intBorderMin, tblConstants.intBorderMax)
			tblCore.RefreshPortraitFrame(strFrameID)
		end,
	})
	frmAppearancePanel:Add(frmBorderWidthRow, { intHeight = 44, blnFillCross = true })
	local frmModelRow = tblControls.CreateRow(frmAppearancePanel.content, { intWidth = 516, intHeight = 44, intGap = 12 })
	frmAppearancePanel:Add(frmModelRow, { intHeight = 44, blnFillCross = true })
	local frmZoomRow, tblModelZoomControl = CreateSliderRow(frmModelRow, 252, {
		fltMinimum = tblConstants.fltZoomMin, fltMaximum = tblConstants.fltZoomMax, fltStep = 0.1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.modelZoom, intWidth = 84, intEditBoxWidth = 38,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Model Zoom",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.modelZoom = tblHelpers.Clamp(tonumber(_fltValue) or tblConstants.tblDefaultPortraitFrame.modelZoom, tblConstants.fltZoomMin, tblConstants.fltZoomMax)
			tblCore.RequestApplyModelView(tblCore.GetRuntimeFrame(strFrameID))
		end,
	})
	frmModelRow:Add(frmZoomRow, { intWidth = 252, intHeight = 44 })
	local frmRotationRow, tblModelRotationControl = CreateSliderRow(frmModelRow, 252, {
		fltMinimum = tblConstants.intRotationMin, fltMaximum = tblConstants.intRotationMax, fltStep = 1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.modelRotation, intWidth = 84, intEditBoxWidth = 38,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Model Rotation",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.modelRotation = tblHelpers.Clamp(tblHelpers.Round(_fltValue), tblConstants.intRotationMin, tblConstants.intRotationMax)
			tblCore.RequestApplyModelView(tblCore.GetRuntimeFrame(strFrameID))
		end,
	})
	frmModelRow:Add(frmRotationRow, { intWidth = 252, intHeight = 44 })
	local frmCameraDistanceRow, tblCamDistanceControl = CreateSliderRow(frmAppearancePanel.content, 516, {
		fltMinimum = tblConstants.fltCamMin, fltMaximum = tblConstants.fltCamMax, fltStep = 0.1,
		fltInitialValue = tblConstants.tblDefaultPortraitFrame.camDistance, intWidth = 180, intEditBoxWidth = 38,
		strStepButtonLayout = "sides", intStepButtonSize = 18, intStepButtonSpacing = 4, strLabel = "Camera Distance",
		fnOnValueChanged = function(_fltValue)
			local strFrameID, tblFrame = CurrentRuntime()
			if not tblFrame then return end
			tblFrame.camDistance = tblHelpers.Clamp(tonumber(_fltValue) or tblConstants.tblDefaultPortraitFrame.camDistance, tblConstants.fltCamMin, tblConstants.fltCamMax)
			tblCore.RequestApplyModelView(tblCore.GetRuntimeFrame(strFrameID))
		end,
	})
	frmAppearancePanel:Add(frmCameraDistanceRow, { intHeight = 44, blnFillCross = true })
	local frmCopyPanel = tblControls.CreatePanel(frmWindowColumn, { strTitle = "Copy Settings", intWidth = 532, intHeight = 92, intPadding = 8, intTitleHeight = 20, strThemeSurface = "content" })
	frmWindowColumn:Add(frmCopyPanel, { intHeight = 92, blnFillCross = true })
	local frmCopyField, frmCopyFromDropdown = CreateDropdownField(frmCopyPanel.content, "Copy From", 300, {
		intMenuHeight = 240,
		fnOnSelect = function(_tblEntry)
			local strDestinationFrameID = tblHelpers.GetSelectedPortraitFrameID()
			if tblHelpers.CopyPortraitFrameSettings(strDestinationFrameID, _tblEntry.strValue) then
				tblCore.RefreshPortraitFrame(strDestinationFrameID)
				tblCore.UpdateFrameUnit(tblCore.GetRuntimeFrame(strDestinationFrameID))
				tblOptions.RefreshPortraitEditor()
				tblOptions.RefreshAllOptionsControls()
			end
		end,
	})
	frmCopyPanel:Add(frmCopyField, { intWidth = 300, intHeight = 48 })
	local function RefreshCopyFromDropdown()
		local tblEntries = {}
		for _, strSourceFrameID in ipairs(tblHelpers.GetPortraitFrameOrder()) do
			local tblSourceFrame = tblHelpers.GetPortraitFrame(strSourceFrameID)
			if tblSourceFrame then table.insert(tblEntries, { strText = tblSourceFrame.title or "Portrait Frame", strValue = strSourceFrameID }) end
		end
		frmCopyFromDropdown:SetEntries(tblEntries)
	end
	RefreshCopyFromDropdown()

	tblState.frmPortraitEditor = frmWindow
	tblState.tblPortraitEditorControls = {
		frmTitleBox = frmTitleBox, frmSourceDropdown = frmSourceDropdown, frmUnavailableDropdown = frmUnavailableDropdown, frmBorderDropdown = frmBorderDropdown, frmColorSwatch = frmColorSwatch,
		frmCopyFromDropdown = frmCopyFromDropdown, fnRefreshSourceDropdown = RefreshSourceDropdown, fnRefreshUnavailableDropdown = RefreshUnavailableDropdown, fnRefreshBorderDropdown = RefreshBorderDropdown, fnRefreshCopyFromDropdown = RefreshCopyFromDropdown,
		tblBorderWidthControl = tblBorderWidthControl, tblModelZoomControl = tblModelZoomControl, tblModelRotationControl = tblModelRotationControl, tblCamDistanceControl = tblCamDistanceControl,
	}
end

function tblOptions.CreatePortraitFrameRow()
	local frmRow = tblControls.CreateRow(tblState.tblOptionsControls.frmPortraitListContent, { intWidth = math.max(1, tblState.tblOptionsControls.frmPortraitListContent:GetWidth()), intHeight = 26, intGap = 4 })
	frmRow:SetSize(math.max(1, tblState.tblOptionsControls.frmPortraitListContent:GetWidth()), 26)
	frmRow:EnableMouse(true)
	frmRow.objBackground = frmRow:CreateTexture(nil, "BACKGROUND")
	frmRow.objBackground:SetAllPoints(frmRow)
	local ctlTitle = tblControls.CreateLabel(frmRow, { intWidth = 1, intHeight = 20, strText = "", strThemeColor = "primaryText" })
	ctlTitle.objText:SetJustifyH("LEFT")
	ctlTitle.objText:SetWordWrap(false)
	frmRow:Add(ctlTitle, { intGrow = 1, intHeight = 20, strCrossAlignment = "center" })
	frmRow.objTitle = ctlTitle.objText
	frmRow:SetScript("OnMouseUp", function(_frmSelf, _strButton)
		if _strButton ~= "LeftButton" then return end
		tblState.strDashboardSelectedPortraitFrameID = _frmSelf.strFrameID
		tblHelpers.SetSelectedPortraitFrameID(_frmSelf.strFrameID)
		tblOptions.RefreshAllOptionsControls()
	end)
	frmRow:SetScript("OnEnter", function(_frmSelf)
		if not _frmSelf.blnSelected then ApplyRowStyle(_frmSelf, "hover") end
	end)
	frmRow:SetScript("OnLeave", ApplyRowStyle)
	return frmRow
end

function tblOptions.RefreshAllOptionsControls()
	local tblUI = tblState.tblOptionsControls
	if not tblUI then return end
	local strFrameID = tblState.strDashboardSelectedPortraitFrameID
	tblUI.chkLock:SetChecked(tblHelpers.GetDB() and tblHelpers.GetDB().locked)
	local tblOrder = tblHelpers.GetPortraitFrameOrder()
	tblUI.objListHeader:SetText("Portrait Frames (" .. tostring(#tblOrder) .. ")")
	tblUI.frmPortraitListContent:SetWidth(math.max(1, tblUI.ctlPortraitList.content:GetWidth()))
	tblUI.frmPortraitListContent:Clear()
	for intIndex, strListedFrameID in ipairs(tblOrder) do
		local frmRow = tblUI.tblPortraitRows[intIndex]
		if not frmRow then
			frmRow = tblOptions.CreatePortraitFrameRow()
			tblUI.tblPortraitRows[intIndex] = frmRow
		end
		local tblFrame = tblHelpers.GetPortraitFrame(strListedFrameID)
		frmRow.strFrameID = strListedFrameID
		frmRow.blnSelected = strListedFrameID == strFrameID
		frmRow.objTitle:SetText(tblFrame.title or "Portrait Frame")
		ApplyRowStyle(frmRow)
		frmRow:Show()
		tblUI.frmPortraitListContent:Add(frmRow, { intHeight = 26, blnFillCross = true })
	end
	local tblSelectedFrame = strFrameID and tblHelpers.GetPortraitFrame(strFrameID)
	local blnHasSelection = tblSelectedFrame ~= nil
	if tblUI.objSelectedFrame then
		tblUI.objSelectedFrame:SetText(blnHasSelection and (tblSelectedFrame.title or "Portrait Frame") or "Select a portrait frame from the list.")
	end
	if tblUI.frmEditSelected then tblUI.frmEditSelected:SetEnabled(blnHasSelection) end
	if tblUI.frmResetSelected then tblUI.frmResetSelected:SetEnabled(blnHasSelection) end
	if tblUI.frmDeleteSelected then tblUI.frmDeleteSelected:SetEnabled(blnHasSelection) end
	for intIndex = #tblOrder + 1, #tblUI.tblPortraitRows do tblUI.tblPortraitRows[intIndex]:Hide() end
	local intContentHeight = math.max(1, #tblOrder * 28)
	tblUI.frmPortraitListContent:SetHeight(intContentHeight)
	tblUI.ctlPortraitList:SetContentSize(tblUI.frmPortraitListContent:GetWidth(), intContentHeight)
	if tblState.frmPortraitEditor and tblState.frmPortraitEditor:IsShown() then tblOptions.RefreshPortraitEditor() end
end

function tblOptions.ApplyProfileToUI()
	tblHelpers.EnsurePortraitFrames()
	tblCore.RefreshFromDatabase()
	tblOptions.RefreshAllOptionsControls()
	tblOptions.RefreshProfileControls()
end

function tblOptions.RefreshProfileControls()
	if tblState.frmSuiteProfileManager and type(tblState.frmSuiteProfileManager.Refresh) == "function" then
		tblState.frmSuiteProfileManager:Refresh()
	end
end

function tblOptions.RenderSuiteDashboard(_tblContext)
	assert(_tblContext and _tblContext.frmContent and type(_tblContext.Track) == "function", "Suite dashboard context is required")
	local frmPanel = tblOptions.CreateOptionsPanel(_tblContext.frmContent)
	frmPanel:Show()
	_tblContext.Track(frmPanel)
	if tblState.fnSelectSuiteManagementTab then tblState.fnSelectSuiteManagementTab(tblState.strSuiteManagementTab or "general") end
	tblOptions.RefreshAllOptionsControls()
end

function tblOptions.CreateOptionsPanel(_frmParent)
	if tblState.frmSuiteManagementPanel then return tblState.frmSuiteManagementPanel end
	local frmPanel = CreateFrame("Frame", nil, _frmParent or UIParent)
	frmPanel:SetAllPoints(_frmParent or UIParent)
	tblOptions.RegisterProfileCallbacks()

	-- Dashboard pages use one Suite-owned tree: header, tabs, one content panel,
	-- then the selected tab's row/column structure.  Nothing is positioned from
	-- another control's screen anchor.
	local frmRootColumn = tblControls.CreateColumn(frmPanel, { intWidth = 760, intHeight = 600, intGap = 10, intPadding = 8 })
	frmRootColumn:SetAllPoints(frmPanel)
	local frmHeaderColumn = tblControls.CreateColumn(frmRootColumn, { intWidth = 740, intHeight = 58, intGap = 3 })
	frmRootColumn:Add(frmHeaderColumn, { intHeight = 58, blnFillCross = true })
	local ctlTitle = tblControls.CreateLabel(frmHeaderColumn, { intWidth = 600, intHeight = 26, intFontSize = 20, strText = "Malitor's Portrait Frame", strThemeColor = "title" })
	frmHeaderColumn:Add(ctlTitle, { intHeight = 26, blnFillCross = true })
	local ctlSubtitle = tblControls.CreateLabel(frmHeaderColumn, { intWidth = 700, intHeight = 20, strText = "Create and manage movable 3D portrait frames. Locking applies to every frame.", strThemeColor = "primaryText" })
	ctlSubtitle.objText:SetWordWrap(true)
	frmHeaderColumn:Add(ctlSubtitle, { intHeight = 20, blnFillCross = true })

	local frmTabRow = tblControls.CreateRow(frmRootColumn, { intWidth = 740, intHeight = 22, intGap = 6 })
	frmRootColumn:Add(frmTabRow, { intHeight = 22, blnFillCross = true })
	local frmGeneralTab = tblControls.CreateThreeSliceButton(frmTabRow, { intWidth = 110, intHeight = 22 })
	frmGeneralTab:SetText("General")
	frmTabRow:Add(frmGeneralTab, { intWidth = 110, intHeight = 22 })
	local frmProfilesTab = tblControls.CreateThreeSliceButton(frmTabRow, { intWidth = 110, intHeight = 22 })
	frmProfilesTab:SetText("Profiles")
	frmTabRow:Add(frmProfilesTab, { intWidth = 110, intHeight = 22 })

	local frmContentPanel = tblControls.CreatePanel(frmRootColumn, { intWidth = 740, intHeight = 480, intPadding = 12, intGap = 10, strThemeSurface = "content" })
	frmRootColumn:Add(frmContentPanel, { intGrow = 1, blnFillCross = true })
	local frmContent = tblControls.CreateColumn(frmContentPanel.content, { intWidth = 716, intHeight = 440, intGap = 12 })
	frmContent:SetAllPoints(frmContentPanel.content)
	local frmProfilesContent = tblControls.CreateColumn(frmContentPanel.content, { intWidth = 716, intHeight = 440, intGap = 12 })
	frmProfilesContent:SetAllPoints(frmContentPanel.content)
	frmProfilesContent:Hide()

	local frmLockRow = tblControls.CreateRow(frmContent, { intWidth = 716, intHeight = 24, intGap = 24 })
	frmContent:Add(frmLockRow, { intHeight = 24, blnFillCross = true })
	local frmLockField = tblControls.CreateRow(frmLockRow, { intWidth = 220, intHeight = 20 })
	frmLockRow:Add(frmLockField, { intWidth = 220, intHeight = 20, strCrossAlignment = "center" })
	local chkLock = tblControls.CreateCheckbox(frmLockField, { intSize = 20, strLabel = "Lock all portrait frames", fnOnValueChanged = function(_blnChecked)
		tblHelpers.GetDB().locked = _blnChecked and true or false
		tblCore.ApplyAllLockStates()
	end })
	frmLockField:Add(chkLock, { intWidth = 20, intHeight = 20, strCrossAlignment = "center" })
	local frmAdd = tblControls.CreateThreeSliceButton(frmLockRow, { intWidth = 150, intHeight = 22 })
	frmLockRow:Add(frmAdd, { intWidth = 150, intHeight = 22, strCrossAlignment = "center" })
	frmAdd:SetText("Add Portrait Frame")
	frmAdd:SetScript("OnClick", function()
		local strNewFrameID = tblHelpers.CreatePortraitFrame()
		if strNewFrameID then
			tblCore.RefreshPortraitFrame(strNewFrameID)
			tblOptions.OpenPortraitEditor(strNewFrameID, true)
		end
		tblOptions.RefreshAllOptionsControls()
	end)

	local frmFramesRow = tblControls.CreateRow(frmContent, { intWidth = 716, intHeight = 300, intGap = 12 })
	frmContent:Add(frmFramesRow, { intGrow = 1, blnFillCross = true })
	local frmListPanel = tblControls.CreatePanel(frmFramesRow, { strTitle = "Portrait Frames", intWidth = 352, intHeight = 300, intPadding = 8, intTitleHeight = 20, strThemeSurface = "content" })
	frmFramesRow:Add(frmListPanel, { intGrow = 1, blnFillCross = true })
	local ctlList = tblControls.CreateScrollContainer(frmListPanel.content, { intWidth = 316, intHeight = 280, intPadding = 2, intScrollbarInset = 22, blnUseTheme = false })
	ctlList.frame:SetAllPoints(frmListPanel.content)
	local frmPortraitListRows = tblControls.CreateColumn(ctlList.content, { intWidth = math.max(1, ctlList.content:GetWidth()), intHeight = 1, intGap = 2 })
	frmPortraitListRows:SetPoint("TOPLEFT", ctlList.content, "TOPLEFT", 0, 0)
	local frmActionsColumn = tblControls.CreateColumn(frmFramesRow, { intWidth = 352, intHeight = 300, intGap = 10 })
	frmFramesRow:Add(frmActionsColumn, { intGrow = 1, blnFillCross = true })
	local frmEditSelected = tblControls.CreateThreeSliceButton(frmActionsColumn, { intWidth = 180, intHeight = 24 })
	frmEditSelected:SetText("Edit Portrait Frame")
	frmEditSelected:SetScript("OnClick", function()
		local strSelectedID = tblState.strDashboardSelectedPortraitFrameID
		if strSelectedID and tblHelpers.GetPortraitFrame(strSelectedID) then tblOptions.OpenPortraitEditor(strSelectedID, true) end
	end)
	frmActionsColumn:Add(frmEditSelected, { intWidth = 180, intHeight = 24 })
	local frmResetSelected = tblControls.CreateThreeSliceButton(frmActionsColumn, { intWidth = 180, intHeight = 24 })
	frmResetSelected:SetText("Reset Portrait Frame")
	frmResetSelected:SetScript("OnClick", function()
		local strSelectedID = tblState.strDashboardSelectedPortraitFrameID
		if not strSelectedID or not tblHelpers.GetPortraitFrame(strSelectedID) then return end
		tblHelpers.ResetPortraitFrame(strSelectedID)
		tblCore.RefreshPortraitFrame(strSelectedID)
		tblOptions.RefreshAllOptionsControls()
	end)
	frmActionsColumn:Add(frmResetSelected, { intWidth = 180, intHeight = 24 })
	local frmDeleteSelected = tblControls.CreateThreeSliceButton(frmActionsColumn, { intWidth = 180, intHeight = 24 })
	frmDeleteSelected:SetText("Delete Portrait Frame")
	frmDeleteSelected:SetScript("OnClick", function()
		local strSelectedID = tblState.strDashboardSelectedPortraitFrameID
		if not strSelectedID or not tblHelpers.GetPortraitFrame(strSelectedID) then return end
		tblState.strPendingDeletePortraitFrameID = strSelectedID
		StaticPopup_Show("MALITORSPORTRAITFRAME_DELETE_FRAME")
	end)
	frmActionsColumn:Add(frmDeleteSelected, { intWidth = 180, intHeight = 24 })
	local ctlActionHint = tblControls.CreateLabel(frmActionsColumn, { intWidth = 320, intHeight = 20, strText = "Choose an action for the selected portrait frame.", strThemeColor = "secondaryText" })
	frmActionsColumn:Add(ctlActionHint, { intHeight = 20, blnFillCross = true })
	local ctlSelectedTitle = tblControls.CreateLabel(frmActionsColumn, { intWidth = 320, intHeight = 22, strText = "Selected Portrait", strThemeColor = "title" })
	frmActionsColumn:Add(ctlSelectedTitle, { intHeight = 22, blnFillCross = true })
	local ctlSelectedFrame = tblControls.CreateLabel(frmActionsColumn, { intWidth = 320, intHeight = 22, strText = "Select a portrait frame from the list.", strThemeColor = "primaryText" })
	frmActionsColumn:Add(ctlSelectedFrame, { intHeight = 22, blnFillCross = true })

	tblState.tblOptionsControls = {
		chkLock = chkLock, objListHeader = frmListPanel.objTitle, ctlPortraitList = ctlList, frmPortraitListContent = frmPortraitListRows, tblPortraitRows = {},
		objSelectedFrame = ctlSelectedFrame.objText, frmEditSelected = frmEditSelected, frmResetSelected = frmResetSelected, frmDeleteSelected = frmDeleteSelected,
	}
	local tblTheme = _G.GreymaulkinSuite and _G.GreymaulkinSuite.tblTheme
	if tblTheme and type(tblTheme.Register) == "function" then
		tblTheme.Register(function()
			for _, frmRow in ipairs(tblState.tblOptionsControls.tblPortraitRows) do ApplyRowStyle(frmRow) end
		end)
	end

	tblState.frmSuiteProfileManager = tblControls.CreateProfileManager(frmProfilesContent, {
		objDatabase = tblNamespace.objDatabase,
		fnOnChanged = function() tblOptions.ApplyProfileToUI(); tblOptions.RefreshProfileControls() end,
	})

	local function SelectTab(_strTab)
		tblState.strSuiteManagementTab = _strTab
		frmContent:SetShown(_strTab == "general")
		frmProfilesContent:SetShown(_strTab == "profiles")
		frmGeneralTab.blnSuiteButtonSelected = _strTab == "general"
		frmProfilesTab.blnSuiteButtonSelected = _strTab == "profiles"
		frmGeneralTab:RefreshSuiteButtonAppearance()
		frmProfilesTab:RefreshSuiteButtonAppearance()
		if _strTab == "general" then tblOptions.RefreshAllOptionsControls() else tblOptions.RefreshProfileControls() end
	end
	frmGeneralTab:SetScript("OnClick", function() SelectTab("general") end)
	frmProfilesTab:SetScript("OnClick", function() SelectTab("profiles") end)
	tblState.fnSelectSuiteManagementTab = SelectTab
	tblState.frmSuiteManagementPanel = frmPanel
	frmPanel:HookScript("OnShow", tblOptions.RefreshAllOptionsControls)
	tblOptions.RefreshAllOptionsControls()
	SelectTab(tblState.strSuiteManagementTab or "general")
	return frmPanel
end

function tblOptions.OpenManagement()
	local tblSuite = _G.GreymaulkinSuite
	if tblSuite and type(tblSuite.OpenDashboard) == "function" then tblSuite.OpenDashboard("portrait-frame") end
end

StaticPopupDialogs["MALITORSPORTRAITFRAME_DELETE_FRAME"] = {
	text = "Delete the selected portrait frame?\n\nThis cannot be undone.", button1 = YES, button2 = NO,
	OnAccept = function()
		local strFrameID = tblState.strPendingDeletePortraitFrameID
		tblState.strPendingDeletePortraitFrameID = nil
		if strFrameID and tblHelpers.DeletePortraitFrame(strFrameID) then
			if tblState.strDashboardSelectedPortraitFrameID == strFrameID then tblState.strDashboardSelectedPortraitFrameID = nil end
			tblCore.DestroyRuntimeFrame(strFrameID)
			tblCore.RefreshAllPortraitFrames()
			tblOptions.RefreshAllOptionsControls()
		end
	end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

SLASH_MalitorsPortraitFrame1 = "/malpf"
SLASH_MalitorsPortraitFrame2 = "/MalitorsPortraitFrame"
SlashCmdList["MalitorsPortraitFrame"] = function(_strMessage)
	local strMessage = (_strMessage or ""):trim():lower()
	if strMessage == "" or strMessage == "options" or strMessage == "config" or strMessage == "settings" then
		local tblSuite = _G.GreymaulkinSuite
		if tblSuite and type(tblSuite.OpenDashboard) == "function" then
			tblSuite.OpenDashboard("portrait-frame")
		else
			tblOptions.OpenManagement()
		end
		return
	end
	print("|cFF00FF00MalitorsPortraitFrame|r Commands:")
	print(" /malpf - open options")
end
