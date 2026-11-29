-- DMS user keybind overrides (edit via Control Center or dms; do not remove this header)

hl.unbind("SUPER + B")
hl.bind("SUPER + B", hl.dsp.exec_cmd("dms ipc call defaultApp browser"), { description = "Browser" })
hl.unbind("SUPER + D")
hl.bind("SUPER + D", hl.dsp.exec_cmd("dfiles open"), { description = "Files" })
hl.unbind("SUPER + T")
hl.bind("SUPER + T", hl.dsp.exec_cmd("xdg-terminal-exec"), { description = "Terminal" })

hl.bind("ALT + left", hl.dsp.focus({ monitor = "l" }), { description = "Focus monitor left" })
hl.bind("ALT + right", hl.dsp.focus({ monitor = "r" }), { description = "Focus monitor right" })
hl.bind("ALT + SHIFT + left", hl.dsp.window.move({ monitor = "l" }), { description = "Move window to monitor left" })
hl.bind("ALT + SHIFT + right", hl.dsp.window.move({ monitor = "r" }), { description = "Move window to monitor right" })
