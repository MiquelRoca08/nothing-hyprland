-- Autostart — https://wiki.hypr.land/Configuring/Basics/Autostart/

hl.on("hyprland.start", function ()
    -- "Login" screen: the session starts with autologin (greetd) and locks at once
    -- with the shell's lock screen (~/.local/bin/lock-screen; if the shell does not load, hyprlock)
    hl.exec_cmd("lock-screen")
    -- Own shell (bar, notifications, OSD, power menu): ~/.config/quickshell/
    hl.exec_cmd("qs")
    -- Lock on suspend / idle: ~/.config/hypr/hypridle.conf
    hl.exec_cmd("hypridle")
    -- Walker + elephant (user services). With the uwsm session graphical-session.target
    -- already starts them; with the plain "Hyprland" session it does not. If they are
    -- running, systemctl start does nothing. PATH is passed so walker finds the scripts
    -- in ~/.local/bin, and MOZ_DRM_DEVICE so Firefox started from walker decodes on the iGPU
    -- (both set in env.lua).
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP PATH MOZ_DRM_DEVICE && systemctl --user start elephant.service walker.service")

    -- Your own apps (steam, discord…): conf/autostart-local.lua (not in git), a list of commands.
    -- install.sh fills it with the autostart apps of the Hyprland config you had before; add yours there
    local ok, own = pcall(require, "conf.autostart-local")
    if ok and type(own) == "table" then
        for _, cmd in ipairs(own) do hl.exec_cmd(cmd) end
    end
end)
