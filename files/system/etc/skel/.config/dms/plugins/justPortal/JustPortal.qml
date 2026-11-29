import QtQuick
import Quickshell
import Quickshell.Io

// Just Portal: lists the public recipes of ~/justfile in the DMS launcher
// (type "j " to activate) and runs the chosen one in Ghostty.
QtObject {
    id: root

    property var pluginService: null
    property string trigger: "j "

    property var _recipes: []
    property real _lastLoad: 0

    signal itemsChanged

    Component.onCompleted: reload()

    // Re-read the justfile in the background when the launcher asks for items,
    // so new recipes show up without restarting DMS.
    function reload() {
        if (loadProcess.running)
            return;
        _lastLoad = Date.now();
        loadProcess.running = true;
    }

    function parseRecipes(text) {
        const recipes = JSON.parse(text).recipes || {};
        const list = [];
        for (const name in recipes) {
            const r = recipes[name];
            // _-prefixed recipes are kept (shown only for a "_" query); other
            // private ones, like default, stay out entirely.
            if (r.private && !name.startsWith("_"))
                continue;
            const groups = (r.attributes || []).filter(a => a && a.group).map(a => a.group);
            const params = (r.parameters || []).map(p => ({
                        name: p.name,
                        variadic: p.kind !== "singular"
                    }));
            list.push({
                name: name,
                doc: r.doc || "",
                group: groups.length ? groups[0] : "",
                hidden: r.private,
                params: params
            });
        }
        list.sort((a, b) => a.name.localeCompare(b.name));
        _recipes = list;
        itemsChanged();
        // DMS 2.0 no longer listens to itemsChanged; the launcher re-queries on this.
        if (pluginService)
            pluginService.requestLauncherUpdate("justPortal");
    }

    function getItems(query) {
        if (Date.now() - _lastLoad > 3000)
            reload();

        let q = query ? query.toLowerCase().trim() : "";
        // Hidden (_-prefixed) recipes show up only, and exclusively, for a "_" query.
        const hidden = q.startsWith("_");
        // A first word that names a group ("security tpm") limits results to that
        // group and searches the rest; anything else is a plain text search.
        let group = "";
        const first = q.split(/\s+/)[0];
        if (first && _recipes.some(r => r.group.toLowerCase() === first)) {
            group = first;
            q = q.slice(first.length).trim();
        }
        const results = [];
        for (const r of _recipes) {
            if (r.hidden !== hidden || (group && r.group.toLowerCase() !== group))
                continue;
            const hay = (r.name + " " + r.doc + " " + r.group).toLowerCase();
            if (q && !hay.includes(q))
                continue;
            const usage = r.params.map(p => p.variadic ? "*" + p.name : p.name).join(" ");
            let comment = r.doc || "No description";
            if (r.group)
                comment = "[" + r.group + "] " + comment;
            results.push({
                name: usage ? r.name + " " + usage : r.name,
                icon: "material:terminal",
                comment: comment,
                action: "just:" + r.name,
                categories: ["Just Portal"],
                _recipe: r
            });
        }
        return results;
    }

    function executeItem(item) {
        const r = item?._recipe;
        if (!r)
            return;
        // Recipe name and parameter names go in as positional args, so nothing
        // needs quoting; the script asks for each parameter before running.
        const script = 'cd ~ || exit 1; r=$1; shift; args=(); '
            + 'for p in "$@"; do read -r -p "$p: " v; [ -n "$v" ] && args+=($v); done; '
            + 'just "$r" "${args[@]}"; echo; read -r -p "Done, press Enter to close" _';
        Quickshell.execDetached(["ghostty", "-e", "bash", "-c", script, "just-portal", r.name].concat(r.params.map(p => p.name)));
    }

    property Process loadProcess: Process {
        command: ["sh", "-c", "cd ~ && just --dump --dump-format json"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.parseRecipes(text);
                } catch (e) {
                    console.warn("[JustPortal] Failed to parse just --dump:", e);
                }
            }
        }

        onExited: exitCode => {
            if (exitCode !== 0)
                console.warn("[JustPortal] just --dump failed with code", exitCode);
        }
    }
}
