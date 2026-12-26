-- =============================================================================
-- Hyprland Lua Helper Library
-- =============================================================================

HOME = os.getenv("HOME")

--- Return true if a file exists and can be opened for reading.
function is_file_exists(name)
    local f = io.open(name, "r")
    if f ~= nil then
        io.close(f)
        return true
    end
    return false
end

--- Create an empty user-override Lua stub at `path` if it does not already exist.
function create_if_not_exists(path)
    if is_file_exists(path) then
        return false
    end
    os.execute('mkdir -p "$(dirname "' .. path .. '")"')
    os.execute(
        'echo \'-- This file will not be overwritten across dots-hyprland updates.\n'
        .. '-- The file name is for the sake of organization and does not matter\n'
        .. '-- See the corresponding files in ~/.config/hypr/hyprland for examples\' > "' .. path .. '"'
    )
    return true
end

--- Map a 1-based slot index `i` (1..workspaceGroupSize) to the current workspace group.
function workspace_in_group(i)
    local curr = hl.get_active_workspace().id
    return math.floor((curr - 1) / workspaceGroupSize) * workspaceGroupSize + i
end
