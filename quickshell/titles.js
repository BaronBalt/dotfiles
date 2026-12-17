.pragma library

// Tidies up media titles for the bar and the media dropdown (Media.qml,
// MediaPanel.qml). Each rule is [pattern, replacement], applied in order.
// To add one, copy a line: "$1" keeps the part in brackets.
const rules = [
    // Rive's web player: "Rive | Watch | The Goonies" -> "The Goonies"
    [/^Rive \| Watch \| (.+)$/, "$1"],
];

function clean(title) {
    let t = title || "";
    for (const [pattern, to] of rules)
        t = t.replace(pattern, to);
    return t.trim() || title || "";
}
