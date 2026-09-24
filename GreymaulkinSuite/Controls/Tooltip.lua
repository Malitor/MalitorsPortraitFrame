local strAddonName, tblNamespace = ...
local tblControls = tblNamespace.tblControls
local tblActiveAttachment = nil

local function ReportBuilderError(_valError)
	tblNamespace.tblCore.ReportError("Tooltip.Builder", _valError)
end

local function GetModifierState()
	local blnShift = type(IsShiftKeyDown) == "function" and IsShiftKeyDown() or false
	local blnControl = type(IsControlKeyDown) == "function" and IsControlKeyDown() or false
	local blnAlt = type(IsAltKeyDown) == "function" and IsAltKeyDown() or false
	return (blnShift and "1" or "0") .. (blnControl and "1" or "0") .. (blnAlt and "1" or "0")
end

function tblControls.HideTooltip()
	if tblActiveAttachment then
		tblActiveAttachment = nil
		GameTooltip:Hide()
	end
end

function tblControls.AttachTooltip(_frmFrame, _tblOptions)
	assert(_frmFrame and type(_frmFrame.HookScript) == "function", "Tooltip frame must support HookScript")
	assert(type(_tblOptions) == "table", "Tooltip options are required")
	assert(type(_tblOptions.fnBuild) == "function", "Tooltip builder is required")
	assert(_tblOptions.strAnchor == nil or type(_tblOptions.strAnchor) == "string", "Tooltip anchor must be a string")

	local tblAttachment = { blnActive = true }
	local strAnchor = _tblOptions.strAnchor or "ANCHOR_RIGHT"

	function tblAttachment:Show()
		if not self.blnActive then
			return false
		end
		GameTooltip:SetOwner(_frmFrame, strAnchor)
		local blnSucceeded, valError = xpcall(function()
			_tblOptions.fnBuild(GameTooltip, _frmFrame)
		end, function(_valError)
			return _valError
		end)
		if not blnSucceeded then
			ReportBuilderError(valError)
			tblActiveAttachment = nil
			GameTooltip:Hide()
			return false
		end
		self.strModifierState = GetModifierState()
		tblActiveAttachment = self
		GameTooltip:Show()
		return true
	end

	function tblAttachment:Hide()
		if tblActiveAttachment == self then
			tblActiveAttachment = nil
			GameTooltip:Hide()
		end
	end

	function tblAttachment:Detach()
		if not self.blnActive then
			return false
		end
		self.blnActive = false
		self:Hide()
		return true
	end

	_frmFrame:HookScript("OnEnter", function()
		tblAttachment:Show()
	end)
	_frmFrame:HookScript("OnLeave", function()
		tblAttachment:Hide()
	end)
	_frmFrame:HookScript("OnHide", function()
		tblAttachment:Hide()
	end)
	_frmFrame:HookScript("OnUpdate", function()
		if tblActiveAttachment ~= tblAttachment then
			return
		end
		if tblAttachment.strModifierState ~= GetModifierState() then
			tblAttachment:Show()
		end
	end)
	return tblAttachment
end
