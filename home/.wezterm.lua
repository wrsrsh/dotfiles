local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- General
config.font_size = 16
config.line_height = 1.2
config.font = wezterm.font("Geist Mono")
config.color_scheme = "Catppuccin Mocha"

config.window_background_opacity = 0.92
config.macos_window_background_blur = 30

-- Window
config.window_decorations = "RESIZE"
config.enable_tab_bar = false


-- Key bindings
config.keys = {
	{
		key = "w",
		mods = "CMD",
		action = wezterm.action.CloseCurrentPane({ confirm = false }),
	},
	-- {
	-- 	key = "d",
	-- 	mods = "CMD",
	-- 	action = wezterm.action.SplitHorizontal({ domain = "CurrentPaneDomain" }),
	-- },
	-- {
	-- 	key = "d",
	-- 	mods = "CMD|SHIFT",
	-- 	action = wezterm.action.SplitVertical({ domain = "CurrentPaneDomain" }),
	-- },
	{
		key = "Backspace",
		mods = "CMD",
		action = wezterm.action.SendKey({
			key = "u",
			mods = "CTRL",
		}),
	},
  -- {
  --   key = "s",
  --   mods = "CMD|CTRL|SHIFT|ALT",
  --   action = wezterm.action.ActivatePaneDirection("Next"),
  -- },
  --

    -- disable new tab
    {key="t", mods="CMD", action=wezterm.action.DisableDefaultAssignment},
    --
    -- -- disable split panes
    -- {key='"', mods="CMD|SHIFT", action=wezterm.action.DisableDefaultAssignment},
    -- {key="%", mods="CMD|SHIFT", action=wezterm.action.DisableDefaultAssignment},
    -- {key="d", mods="CMD", action=wezterm.action.DisableDefaultAssignment},
}

return config
