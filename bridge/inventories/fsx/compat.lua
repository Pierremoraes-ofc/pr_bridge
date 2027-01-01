-- FSX Core defines item catalogs statically in fsx.toml.
-- Runtime item-definition mutations (AddItems/RefreshItems) are intentionally unsupported.
return function(I)
    local N = {}
    N.AddItems = function()
        return nil, "fsx_core items are defined statically in fsx.toml"
    end
    N.RefreshItems = function()
        return nil, "fsx_core items are defined statically in fsx.toml"
    end
    return N
end
