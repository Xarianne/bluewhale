-- DMS Window Rules — managed by Dux Shell
-- Do not edit manually; changes may be overwritten

-- DMS-RULE: id=wr_1791478419179508462, name=Battle.net
hl.window_rule({ match = { class = "^steam_app_bnet$", title = "Battle.net" }, float = true })

-- DMS-RULE: id=wr_1791487040778230843, name=ONLYOFFICE
hl.window_rule({ match = { class = "^ONLYOFFICE$" }, float = true })

-- DMS-RULE: id=wr_1791727667539852303, name=World of Warcraft
hl.window_rule({ match = { class = "^steam_app_bnet$", title = "World of Warcraft" }, fullscreen = true, monitor = "DP-1", workspace = "1" })

-- DMS-RULE: id=wr_1791730000000000001, name=battlenet_wine_helper
hl.window_rule({ match = { class = "^steam_app_bnet$", title = "^$" }, workspace = "special:minimized silent" })

-- DMS-RULE: id=wr_1792839888243459796, name=Steam
hl.window_rule({ match = { class = "^steam$" }, float = true, monitor = "DP-2" })

-- DMS-RULE: id=wr_1792905615843479133, name=dev.vencord.Vesktop
hl.window_rule({ match = { class = "^dev.vencord.Vesktop$" }, monitor = "DP-2" })

-- DMS-RULE: id=wr_1792936769550340822, name=ai.storyteller.effectcraft
hl.window_rule({ match = { class = "^ai.storyteller.effectcraft$" }, float = true })

-- DMS-RULE: id=wr_1792936861334503045, name=ai.storyteller.photocraft
hl.window_rule({ match = { class = "^ai.storyteller.photocraft$" }, float = true })

-- DMS-RULE: id=dms-floating-windows, name=DMS Floating Windows
hl.window_rule({ match = { class = "^(dev\\.duxlabs\\.shell|com\\.danklinux\\.dms)$" }, float = true })

-- DMS-RULE: id=wr_1793452503358967753, name=steam_app_4499200
hl.window_rule({ match = { class = "^steam_app_4499200$" }, float = true, fullscreen = true })

-- DMS-RULE: id=dms-window-opaque, name=DMS Window Opaque
hl.window_rule({ match = { class = "^(dev\\.duxlabs\\.shell|com\\.danklinux\\.dms)$" }, opaque = true })
