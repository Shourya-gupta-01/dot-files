-- =============================================================================
-- Custom Config Bootstrapper
-- =============================================================================
-- Ensures user-editable override files exist under ~/.config/hypr/custom/ on startup.

require("hyprland/lib")

hl.on("hyprland.start", function()
    local home_dir = os.getenv("HOME")
    if not home_dir or string.len(home_dir) == 0 then
        return
    end

    local custom_dir = home_dir .. "/.config/hypr/custom"
    local override_files = {
        custom_dir .. "/env.lua",
        custom_dir .. "/execs.lua",
        custom_dir .. "/general.lua",
        custom_dir .. "/keybinds.lua",
        custom_dir .. "/rules.lua",
        custom_dir .. "/variables.lua",
    }

    local created_count = 0
    for _, file in ipairs(override_files) do
        if not is_file_exists(file) then
            create_if_not_exists(file)
            created_count = created_count + 1
        end
    end

    if created_count > 0 then
        -- hl.exec_cmd("notify-send 'Hyprland config' 'Created " .. created_count .. " custom Hyprland config files in " .. custom_dir .. "' -a 'Hyprland'")
        -- hl.exec_cmd("hyprctl reload")
    end
end)
