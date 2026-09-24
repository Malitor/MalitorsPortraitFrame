local strAddonName, tblNamespace = ...
local tblControls = tblNamespace.tblControls

local function ReportError(_strContext, _valError)
	if tblNamespace.tblCore and type(tblNamespace.tblCore.ReportError) == "function" then
		tblNamespace.tblCore.ReportError(_strContext, _valError)
	end
end

local function CallConsumer(_strOperation, _fnCallback, ...)
	if type(_fnCallback) ~= "function" then
		return true
	end

	local intArgumentCount = select("#", ...)
	local tblArguments = { ... }
	local blnSucceeded, valError = xpcall(function()
		_fnCallback(unpack(tblArguments, 1, intArgumentCount))
	end, function(_valError)
		return _valError
	end)
	if not blnSucceeded then
		ReportError("WindowInteraction." .. _strOperation, valError)
	end
	return blnSucceeded
end

function tblControls.AttachFrameInteraction(_frmFrame, _frmResizeGrip, _tblOptions)
	assert(_frmFrame and type(_tblOptions) == "table", "Frame and options are required")
	assert(type(_tblOptions.fnIsLocked) == "function", "Window interaction lock getter is required")
	assert(_frmResizeGrip == nil or type(_frmResizeGrip) == "table", "Window interaction resize grip is invalid")
	assert(_tblOptions.fnSavePosition == nil or type(_tblOptions.fnSavePosition) == "function", "Window interaction position saver is invalid")
	assert(_tblOptions.fnSaveSize == nil or type(_tblOptions.fnSaveSize) == "function", "Window interaction size saver is invalid")
	assert(_tblOptions.fnApplyResizeBounds == nil or type(_tblOptions.fnApplyResizeBounds) == "function", "Window interaction resize-bound callback is invalid")
	assert(_tblOptions.fnAfterResize == nil or type(_tblOptions.fnAfterResize) == "function", "Window interaction resize callback is invalid")

	local tblInteraction = {}

	local function IsLocked()
		local blnSucceeded, valLocked = xpcall(function()
			return _tblOptions.fnIsLocked()
		end, function(_valError)
			return _valError
		end)
		if not blnSucceeded then
			ReportError("WindowInteraction.GetLockState", valLocked)
			return true
		end
		return valLocked and true or false
	end

	function tblInteraction:Refresh()
		CallConsumer("ApplyResizeBounds", _tblOptions.fnApplyResizeBounds, _frmFrame)

		local blnLocked = IsLocked()
		if blnLocked then
			_frmFrame:RegisterForDrag()
		else
			_frmFrame:RegisterForDrag("LeftButton")
		end
		_frmFrame:SetResizable(not blnLocked)

		if _frmResizeGrip then
			_frmResizeGrip:EnableMouse(not blnLocked)
			_frmResizeGrip:SetShown(not blnLocked)
		end
	end

	_frmFrame:SetScript("OnDragStart", function(_frmSelf)
		if IsLocked() then return end
		_frmSelf:StartMoving()
	end)
	_frmFrame:SetScript("OnDragStop", function(_frmSelf)
		_frmSelf:StopMovingOrSizing()
		CallConsumer("SavePosition", _tblOptions.fnSavePosition, _frmSelf)
	end)

	if _frmResizeGrip then
		_frmResizeGrip:SetScript("OnMouseDown", function(_frmSelf, _strButton)
			if _strButton ~= "LeftButton" or IsLocked() then return end
			_frmFrame:StartSizing("BOTTOMRIGHT")
			if _frmFrame.SetUserPlaced then
				_frmFrame:SetUserPlaced(true)
			end
		end)
		_frmResizeGrip:SetScript("OnMouseUp", function(_frmSelf, _strButton)
			if _strButton ~= "LeftButton" or IsLocked() then return end
			_frmFrame:StopMovingOrSizing()
			CallConsumer("SaveSize", _tblOptions.fnSaveSize, _frmFrame)
			CallConsumer("AfterResize", _tblOptions.fnAfterResize, _frmFrame)
		end)
	end

	tblInteraction:Refresh()
	return tblInteraction
end
