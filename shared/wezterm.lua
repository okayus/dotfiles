-- shared/wezterm.lua — Ubuntu / macOS 共用。dotfiles が ~/.wezterm.lua に配置する。
--
-- マシン固有の設定（起動時に開くワークスペース、フォントサイズの微調整など）は
-- ~/.wezterm.local.lua に置く。このファイルの最後で読み込む。
-- 例は dotfiles/mac-setup/local-examples/wezterm.local.lua.example 参照。

local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()

local is_mac = wezterm.target_triple:find("darwin") ~= nil

-- ---- shell ----
-- Linux は /usr/bin/zsh 固定でよいが、macOS は標準 /bin/zsh と Homebrew の
-- /opt/homebrew/bin/zsh がありうるので、存在する方を選ぶ。
if is_mac then
	local brew_zsh = "/opt/homebrew/bin/zsh"
	local f = io.open(brew_zsh, "r")
	if f then
		f:close()
		config.default_prog = { brew_zsh, "-l" }
	else
		config.default_prog = { "/bin/zsh", "-l" }
	end
else
	config.default_prog = { "/usr/bin/zsh", "-l" }
end

-- ---- look & feel ----
config.color_scheme = "Catppuccin Mocha"
config.font_size = 12.0
config.window_padding = { left = 8, right = 8, top = 6, bottom = 6 }
config.enable_scroll_bar = false
config.scrollback_lines = 50000
config.hide_tab_bar_if_only_one_tab = true
config.window_close_confirmation = "NeverPrompt"
config.window_background_opacity = 0.95
if is_mac then
	config.macos_window_background_blur = 20
end

-- ---- wayland (Linux のみ) ----
if not is_mac then
	config.enable_wayland = true
end

-- ステータスバー右に現在のワークスペース名を表示
wezterm.on("update-right-status", function(window)
	window:set_right_status(" [" .. window:active_workspace() .. "] ")
end)

-- ---- key bindings ----
-- macOS では CTRL より CMD が自然なキーもあるが、2台で持ち替えたときに
-- 迷わないよう意図的に両 OS 同じ割り当てにしてある。
config.keys = {
	-- タブ移動
	{ key = "Tab", mods = "CTRL", action = act.ActivateTabRelative(1) },
	{ key = "Tab", mods = "CTRL|SHIFT", action = act.ActivateTabRelative(-1) },
	-- タブ並べ替え (vi 風 h/l)
	{ key = "h", mods = "CTRL|SHIFT", action = act.MoveTabRelative(-1) },
	{ key = "l", mods = "CTRL|SHIFT", action = act.MoveTabRelative(1) },

	-- ---- workspaces (グループ) ----
	{ key = "s", mods = "CTRL|SHIFT", action = act.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }) },
	{ key = "[", mods = "CTRL|SHIFT", action = act.SwitchWorkspaceRelative(-1) },
	{ key = "]", mods = "CTRL|SHIFT", action = act.SwitchWorkspaceRelative(1) },
	-- 名前を入力 → そのグループへ切替（無ければ新規作成）
	{
		key = "n",
		mods = "CTRL|SHIFT",
		action = act.PromptInputLine({
			description = "切り替え/新規作成するグループ名:",
			action = wezterm.action_callback(function(window, pane, line)
				if line and line ~= "" then
					window:perform_action(act.SwitchToWorkspace({ name = line }), pane)
				end
			end),
		}),
	},
	-- 今のウィンドウを別グループへ移動
	{
		key = "m",
		mods = "CTRL|SHIFT",
		action = act.PromptInputLine({
			description = "このウィンドウを移動するグループ名:",
			action = wezterm.action_callback(function(window, pane, line)
				if line and line ~= "" then
					window:mux_window():set_workspace(line)
					window:perform_action(act.SwitchToWorkspace({ name = line }), pane)
				end
			end),
		}),
	},
}

-- ---- copy mode: y でコピーしても閉じない・最下部へ戻さない ----
-- 既定の y は CopyTo + ScrollToBottom + Close の3連なので、
-- その action をその場で置き換える（table.insert での追加では上書きされない）。
if wezterm.gui then
	local copy_mode = wezterm.gui.default_key_tables().copy_mode
	for _, m in ipairs(copy_mode) do
		-- default_key_tables() は文字キーを "mapped:y" に正規化するため両方を見る
		if m.key == "y" or m.key == "mapped:y" then
			m.action = act.Multiple({
				{ CopyTo = "ClipboardAndPrimarySelection" },
				{ CopyMode = "ClearSelectionMode" }, -- 選択解除のみ。ScrollToBottom / Close は含めない
			})
		end
	end
	config.key_tables = { copy_mode = copy_mode }
end

-- ---- マシン固有の設定 ----
-- ~/.wezterm.local.lua は `function(config, wezterm) ... end` を return する。
-- 起動時ワークスペース (gui-startup) はマシンごとにディレクトリ構成が違うため、
-- この共用ファイルには一切書かない。
local local_config = wezterm.home_dir .. "/.wezterm.local.lua"
local lf = io.open(local_config, "r")
if lf then
	lf:close()
	local ok, apply = pcall(dofile, local_config)
	if ok and type(apply) == "function" then
		apply(config, wezterm)
	elseif not ok then
		wezterm.log_error("~/.wezterm.local.lua の読み込みに失敗: " .. tostring(apply))
	end
end

return config
