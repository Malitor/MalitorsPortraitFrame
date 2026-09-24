local strAddonName, tblNamespace = ...

-- Added: Consumer-owned namespace for manually vendored Greymaulkin Suite
-- modules. No Suite control is used during the bootstrap-only migration step.
tblNamespace.tblControls = tblNamespace.tblControls or {}
tblNamespace.tblCore = tblNamespace.tblCore or {}

if type(tblNamespace.tblCore.ReportError) ~= "function" then
	-- Added: The vendored Tooltip Helper reports a protected builder failure
	-- through the Suite core contract. Portrait Frame preserves its existing
	-- error-handler path without replacing its own Core namespace.
	function tblNamespace.tblCore.ReportError(_strContext, _valError)
		local blnConverted, strError = pcall(tostring, _valError)
		if not blnConverted then
			strError = "Error value could not be converted to text."
		end

		local strMessage = "[" .. strAddonName .. "] " .. _strContext .. ": " .. strError
		local blnReported = pcall(function()
			if type(geterrorhandler) == "function" then
				geterrorhandler()(strMessage)
			else
				print(strMessage)
			end
		end)

		if not blnReported then
			pcall(print, strMessage)
		end
	end
end
