-- Namespace
local strAddonName, tblNamespace = ...

tblNamespace.strAddonName = strAddonName

-- Sub-namespaces
tblNamespace.Constants = {}
tblNamespace.Helpers = {}
tblNamespace.Core = {}
tblNamespace.Options = {}
tblNamespace.Events = {}
tblNamespace.State = {}

-- AceDB object
tblNamespace.objDatabase = nil
tblNamespace.State.objProfilesPanel = nil
tblNamespace.State.blnProfilesRegistered = false

-- LibSharedMedia
tblNamespace.State.objLSM = LibStub and LibStub("LibSharedMedia-3.0", true)
if tblNamespace.State.objLSM then
	-- LibSharedMedia does not guarantee a tintable plain border entry.  Register
	-- Blizzard's white 8x8 texture so portrait borders can use any chosen color.
	tblNamespace.State.objLSM:Register("border", "Solid", "Interface\\Buttons\\WHITE8x8")
end

-- Settings category handles
tblNamespace.State.objSettingsCategory = nil
tblNamespace.State.intSettingsCategoryID = nil

-- Shared runtime state.  Each saved portrait owns one runtime frame bundle.
tblNamespace.State.tblPortraitFramesByID = {}
tblNamespace.State.strSelectedPortraitFrameID = nil

-- Debug level
-- 0 = off
-- 1 = important lifecycle events
-- 2 = verbose camera/apply spam
tblNamespace.State.intDebugModel = 0

tblNamespace.State.blnProfileCallbacksRegistered = false
tblNamespace.State.fnRefreshOptionsControls = nil
