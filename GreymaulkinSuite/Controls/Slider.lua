local strAddonName, tblNamespace = ...
local tblControls = tblNamespace.tblControls

local function GetDecimalPlaces(_fltStep)
	local strDecimals = tostring(_fltStep):match("%.(%d+)")
	return strDecimals and #strDecimals or 0
end

function tblControls.CreateNumericSlider(_frmParent, _tblOptions)
	assert(_frmParent and type(_tblOptions) == "table", "Slider parent and options are required")
	assert(type(_tblOptions.fltMinimum) == "number" and type(_tblOptions.fltMaximum) == "number" and _tblOptions.fltMaximum >= _tblOptions.fltMinimum, "Slider range is invalid")
	assert(type(_tblOptions.fltStep) == "number" and _tblOptions.fltStep > 0, "Slider fltStep must be positive")
	local strStepButtonLayout = _tblOptions.strStepButtonLayout or "below"
	assert(strStepButtonLayout == "below" or strStepButtonLayout == "sides" or strStepButtonLayout == "none", "Slider step-button layout is invalid")
	assert(_tblOptions.intStepButtonSize == nil or (type(_tblOptions.intStepButtonSize) == "number" and _tblOptions.intStepButtonSize > 0), "Slider step-button size is invalid")
	assert(_tblOptions.intStepButtonSpacing == nil or type(_tblOptions.intStepButtonSpacing) == "number", "Slider step-button spacing is invalid")
	assert(_tblOptions.strLabel == nil or type(_tblOptions.strLabel) == "string", "Slider label must be a string")
	assert(_tblOptions.strMinimumText == nil or type(_tblOptions.strMinimumText) == "string", "Slider minimum text must be a string")
	assert(_tblOptions.strMaximumText == nil or type(_tblOptions.strMaximumText) == "string", "Slider maximum text must be a string")
	local intDecimalPlaces = GetDecimalPlaces(_tblOptions.fltStep)
	local intStepButtonSize = _tblOptions.intStepButtonSize or 20
	local intStepButtonSpacing = _tblOptions.intStepButtonSpacing or 6
	local function NormalizeValue(_valValue)
		local fltValue = tonumber(_valValue) or _tblOptions.fltMinimum
		fltValue = math.max(_tblOptions.fltMinimum, math.min(_tblOptions.fltMaximum, fltValue))
		fltValue = _tblOptions.fltMinimum + math.floor(((fltValue - _tblOptions.fltMinimum) / _tblOptions.fltStep) + 0.5) * _tblOptions.fltStep
		return tonumber(string.format("%." .. intDecimalPlaces .. "f", math.max(_tblOptions.fltMinimum, math.min(_tblOptions.fltMaximum, fltValue))))
	end
	local tblControl = { fltValue = NormalizeValue(_tblOptions.fltInitialValue or _tblOptions.fltMinimum), blnRefreshing = false }
	tblControl.slider = CreateFrame("Slider", nil, _frmParent, _tblOptions.strSliderTemplate or "OptionsSliderTemplate")
	tblControl.slider:SetWidth(_tblOptions.intWidth or 180)
	tblControl.slider:SetMinMaxValues(_tblOptions.fltMinimum, _tblOptions.fltMaximum)
	tblControl.slider:SetValueStep(_tblOptions.fltStep)
	tblControl.slider:SetObeyStepOnDrag(true)
	tblControl.editBox = CreateFrame("EditBox", nil, _frmParent, _tblOptions.strEditBoxTemplate or "InputBoxTemplate")
	tblControl.editBox:SetSize(_tblOptions.intEditBoxWidth or 54, 20)
	tblControl.editBox:SetAutoFocus(false)
	tblControl.editBox:SetPoint("LEFT", tblControl.slider, "RIGHT", 8, 0)
	-- Added: Match the established OptionsSlider input presentation so a
	-- programmatically populated value is visible before the user focuses it.
	if tblControl.editBox.SetFontObject then
		tblControl.editBox:SetFontObject("GameFontHighlightSmall")
	end
	if tblControl.editBox.SetTextColor then
		tblControl.editBox:SetTextColor(1, 1, 1, 1)
	end
	if tblControl.editBox.SetJustifyH then
		tblControl.editBox:SetJustifyH("RIGHT")
	end
	if tblControl.editBox.SetTextInsets then
		tblControl.editBox:SetTextInsets(4, 4, 0, 0)
	end
	if intDecimalPlaces == 0 and tblControl.editBox.SetNumeric then
		tblControl.editBox:SetNumeric(true)
	end

	-- Added: Consumer-controlled native-style labels for layouts that use the
	-- standard slider presentation outside the Suite Demo.
	local function CreateSliderText(_strField, _strText, _strPoint, _strRelativePoint, _intX, _intY)
		if _strText == nil then
			return
		end

		local objText = tblControl.slider:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		objText:SetPoint(_strPoint, tblControl.slider, _strRelativePoint, _intX, _intY)
		objText:SetText(_strText)
		tblControl[_strField] = objText
	end

	CreateSliderText("label", _tblOptions.strLabel, "TOP", "TOP", 0, 20)
	CreateSliderText("minimumText", _tblOptions.strMinimumText, "TOPLEFT", "BOTTOMLEFT", 0, -4)
	CreateSliderText("maximumText", _tblOptions.strMaximumText, "TOPRIGHT", "BOTTOMRIGHT", 0, -4)

	-- Added: The historical lower-corner buttons remain the default. Side and
	-- none modes allow consumers to retain an established control layout.
	if strStepButtonLayout ~= "none" then
		local frmMinusButton = CreateFrame("Button", nil, _frmParent, _tblOptions.strStepButtonTemplate or "UIPanelButtonTemplate")
		frmMinusButton:SetSize(intStepButtonSize, intStepButtonSize)
		frmMinusButton:SetText("-")

		local frmPlusButton = CreateFrame("Button", nil, _frmParent, _tblOptions.strStepButtonTemplate or "UIPanelButtonTemplate")
		frmPlusButton:SetSize(intStepButtonSize, intStepButtonSize)
		frmPlusButton:SetText("+")

		if strStepButtonLayout == "sides" then
			frmMinusButton:SetPoint("RIGHT", tblControl.slider, "LEFT", -intStepButtonSpacing, 0)
			frmPlusButton:SetPoint("LEFT", tblControl.slider, "RIGHT", intStepButtonSpacing, 0)
		else
			frmMinusButton:SetPoint("BOTTOMLEFT", tblControl.slider, "BOTTOMLEFT", 0, -24)
			frmPlusButton:SetPoint("BOTTOMRIGHT", tblControl.slider, "BOTTOMRIGHT", 0, -24)
		end

		tblControl.minusButton = frmMinusButton
		tblControl.plusButton = frmPlusButton
	end
	function tblControl:Refresh()
		self.blnRefreshing = true
		self.slider:SetValue(self.fltValue)
		self.editBox:SetText(string.format("%." .. intDecimalPlaces .. "f", self.fltValue))
		if self.minusButton then
			self.minusButton:SetEnabled(self.fltValue > _tblOptions.fltMinimum)
		end
		if self.plusButton then
			self.plusButton:SetEnabled(self.fltValue < _tblOptions.fltMaximum)
		end
		self.blnRefreshing = false
	end
	function tblControl:GetValue() return self.fltValue end
	function tblControl:SetValue(_valValue) self.fltValue = NormalizeValue(_valValue) self:Refresh() end
	function tblControl:SetUserValue(_valValue, _strSource)
		local fltValue = NormalizeValue(_valValue)
		if fltValue == self.fltValue then self:Refresh() return false end
		self.fltValue = fltValue
		self:Refresh()
		if type(_tblOptions.fnOnValueChanged) == "function" then _tblOptions.fnOnValueChanged(fltValue, _strSource, self) end
		return true
	end
	local function CommitText()
		local fltValue = tonumber(tblControl.editBox:GetText())
		if fltValue == nil then tblControl:Refresh() else tblControl:SetUserValue(fltValue, "text") end
	end
	tblControl.slider:SetScript("OnValueChanged", function(_frmSlider, _fltValue) if not tblControl.blnRefreshing then tblControl:SetUserValue(_fltValue, "slider") end end)
	tblControl.editBox:SetScript("OnEnterPressed", function(_frmEditBox) CommitText() _frmEditBox:ClearFocus() end)
	tblControl.editBox:SetScript("OnEditFocusLost", CommitText)
	tblControl.editBox:SetScript("OnEscapePressed", function(_frmEditBox) tblControl:Refresh() _frmEditBox:ClearFocus() end)
	if tblControl.minusButton then
		tblControl.minusButton:SetScript("OnClick", function() tblControl:SetUserValue(tblControl.fltValue - _tblOptions.fltStep, "minus") end)
	end
	if tblControl.plusButton then
		tblControl.plusButton:SetScript("OnClick", function() tblControl:SetUserValue(tblControl.fltValue + _tblOptions.fltStep, "plus") end)
	end
	-- Added: Settings panels can create controls while hidden. Refresh again when
	-- either visible component is shown so the numeric field displays its value.
	tblControl.slider:HookScript("OnShow", function()
		tblControl:Refresh()
	end)
	tblControl.editBox:HookScript("OnShow", function()
		tblControl:Refresh()

		-- Added: Match the prior Portrait Frame input's explicit text invalidation.
		-- Blizzard Settings can retain an invisible cached text render after a
		-- hidden input becomes visible, even though GetText returns the value.
		local strCurrentText = tblControl.editBox:GetText()
		tblControl.editBox:SetText("")
		tblControl.editBox:SetText(strCurrentText or "")
		if tblControl.editBox.SetCursorPosition then
			tblControl.editBox:SetCursorPosition(0)
		end
	end)
	tblControl:Refresh()
	tblControl.editBox:ClearFocus()
	return tblControl
end
