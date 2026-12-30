.pragma library

// Tidies up media titles for the bar and the media dropdown (Media.qml,
// MediaPanel.qml). Each rule is [pattern, replacement], applied in order.
// To add one, copy a line: "$1" keeps the part in brackets.
const rules = [
    // Rive's web player: "Rive | Watch | The Goonies" -> "The Goonies"
    [/^Rive \| Watch \| (.+)$/, "$1"],
    [/^Prime Video: (.+)$/, "$1"],
];

// Sites whose web player puts its own name in the artist field
// (Viaplay sends title "Mulholland Drive", artist "Viaplay"); the artist
// is dropped for these so only the title shows. Matched case-insensitively.
const siteArtists = ["Viaplay"];

function clean(title) {
    let t = title || "";
    for (const [pattern, to] of rules)
        t = t.replace(pattern, to);
    return t.trim() || title || "";
}

function artist(name) {
    const a = (name || "").trim();
    return siteArtists.some(s => s.toLowerCase() === a.toLowerCase()) ? "" : a;
}
