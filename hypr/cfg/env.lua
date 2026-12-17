-- Environment variables and permissions.
-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- Catppuccin Mocha mauve cursor (AUR catppuccin-cursors-mocha; has a hyprcursor
-- version too). Takes effect at the next login; also set in gtk-3.0/settings.ini.
hl.env("XCURSOR_THEME", "catppuccin-mocha-mauve-cursors")
hl.env("HYPRCURSOR_THEME", "catppuccin-mocha-mauve-cursors")
-- Qt apps read qt5ct/qt6ct (the qt6ct plugin answers to "qt5ct" too), which
-- use the Kvantum style with Catppuccin Mocha mauve (~/dotfiles/Kvantum)
hl.env("QT_QPA_PLATFORMTHEME", "qt5ct")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- NVIDIA
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")
