local original = AssetsTweakData._init_gage_assets
function AssetsTweakData:_init_gage_assets(...)
    original(self, ...)
    local n = #self.gage_assignment.exclude_stages
    self.gage_assignment.exclude_stages[n + 1] = "hvh"
    self.gage_assignment.exclude_stages[n + 2] = "nmh"
end
