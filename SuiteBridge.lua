local _, tblNamespace = ...

local tblSuite = assert(_G.GreymaulkinSuite, "Greymaulkin Suite is required by Malitor's Portrait Frame.")
assert(type(tblSuite.GetAPIVersion) == "function" and tblSuite.GetAPIVersion() >= 5, "Malitor's Portrait Frame requires Greymaulkin Suite API 5 or later.")

-- Preserve the product's existing control references while sourcing them from
-- the standalone Suite rather than an embedded copy.
tblNamespace.tblControls = tblSuite.tblControls
tblNamespace.tblCore = tblSuite.tblCore
