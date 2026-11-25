local _, tblNamespace = ...

local tblSuite = assert(_G.GreymaulkinSuite, "Greymaulkin Suite is required by Malitor's Portrait Frame.")
local tblOptions = tblNamespace.Options

local blnRegistered, strReason = tblSuite.RegisterModule({
	strID = "portrait-frame",
	intMinimumAPIVersion = 5,
	strVersion = "12.0.12",
	fnOpenMain = function()
		tblSuite.OpenDashboard("portrait-frame")
	end,
	fnRenderDashboardPage = function(_tblContext)
		tblOptions.RenderSuiteDashboard(_tblContext)
	end,
})

if not blnRegistered then tblSuite.ReportError("PortraitFrame.ModuleRegistration", strReason) end
