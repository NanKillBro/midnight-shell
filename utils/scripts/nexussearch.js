function normalizeText(text) {
    if (text === null || text === undefined)
        return "";
    return String(text).toLowerCase().trim().replace(/\s+/g, " ");
}

function isBoundaryChar(ch) {
    return /[\s\-_/&›(),.]/.test(ch);
}

function acronymScore(text, needle) {
    if (!text || !needle || needle.length < 2)
        return 0;

    var initials = [];
    for (var i = 0; i < text.length; i++) {
        if (i === 0 || isBoundaryChar(text.charAt(i - 1))) {
            var ch = text.charAt(i);
            if (!isBoundaryChar(ch))
                initials.push(ch);
        }
    }

    var ii = 0;
    var ni = 0;
    while (ii < initials.length && ni < needle.length) {
        if (initials[ii] === needle.charAt(ni))
            ni++;
        ii++;
    }
    return ni === needle.length ? 30 : 0;
}

function fuzzyScore(text, needle) {
    if (!text || !needle || needle.length < 2 || needle.length > text.length)
        return 0;

    var acronym = acronymScore(text, needle);
    if (needle.length < 4)
        return acronym;

    var ti = 0;
    var ni = 0;
    var firstMatch = -1;
    var lastMatch = -1;
    var consecutive = 0;
    var boundaryHits = 0;

    while (ti < text.length && ni < needle.length) {
        if (text.charAt(ti) === needle.charAt(ni)) {
            if (firstMatch < 0)
                firstMatch = ti;
            if (lastMatch === ti - 1)
                consecutive++;
            if (ti === 0 || isBoundaryChar(text.charAt(ti - 1)))
                boundaryHits++;
            lastMatch = ti;
            ni++;
        }
        ti++;
    }

    if (ni < needle.length)
        return acronym;

    var span = lastMatch - firstMatch + 1;
    var density = needle.length / span;
    if (density < 0.5 && boundaryHits < 2)
        return acronym;

    var subseq = 15 + Math.round(density * 14) + Math.min(8, consecutive * 2) + Math.min(8, boundaryHits * 3);
    return Math.max(acronym, subseq);
}

function isBoundaryMatch(text, needle) {
    var idx = text.indexOf(needle);
    while (idx >= 0) {
        if (idx === 0 || isBoundaryChar(text.charAt(idx - 1)))
            return true;
        idx = text.indexOf(needle, idx + 1);
    }
    return false;
}

function scoreField(field, token) {
    if (!field || !token)
        return 0;
    if (field === token)
        return 120;
    if (field.indexOf(token) === 0)
        return 95;
    if (isBoundaryMatch(field, token))
        return 80;
    if (field.indexOf(token) >= 0)
        return 60;
    return fuzzyScore(field, token);
}

function entryKeywords(entry) {
    if (!entry || !entry.keywords)
        return "";
    if (Array.isArray(entry.keywords))
        return normalizeText(entry.keywords.join(" "));
    return normalizeText(entry.keywords);
}

function scoreEntry(entry, tokens, fullQuery) {
    if (!entry || !tokens || tokens.length === 0)
        return 0;

    var label = normalizeText(entry.label);
    var description = normalizeText(entry.description);
    var breadcrumb = normalizeText(entry.breadcrumb);
    var keywords = entryKeywords(entry);

    var total = 0;
    for (var i = 0; i < tokens.length; i++) {
        var tok = tokens[i];
        var best = Math.max(
            scoreField(label, tok),
            Math.round(scoreField(keywords, tok) * 0.72),
            Math.round(scoreField(description, tok) * 0.65),
            Math.round(scoreField(breadcrumb, tok) * 0.55)
        );
        if (best <= 0)
            return 0;
        total += best;
    }

    if (label === fullQuery)
        total += 200;
    else if (label.indexOf(fullQuery) === 0)
        total += 100;
    else if (isBoundaryMatch(label, fullQuery))
        total += 65;
    else if (label.indexOf(fullQuery) >= 0)
        total += 45;
    else {
        var combined = [label, breadcrumb, description, keywords].filter(function(part) {
            return part.length > 0;
        }).join(" ");
        if (combined.indexOf(fullQuery) >= 0)
            total += 20;
    }

    if (entry.kind === "page")
        total += 6;
    else if (entry.kind === "subpage")
        total += 3;

    return total;
}

function searchEntries(entries, query, developerMode, maxResults) {
    var fullQuery = normalizeText(query);
    if (!fullQuery || !entries || !entries.length)
        return [];

    var tokens = fullQuery.split(" ");
    var limit = maxResults === undefined || maxResults === null ? 40 : maxResults;
    var scored = [];

    for (var i = 0; i < entries.length; i++) {
        var entry = entries[i];
        if (!entry)
            continue;
        if (entry.developerOnly && !developerMode)
            continue;
        var score = scoreEntry(entry, tokens, fullQuery);
        if (score > 0)
            scored.push({ entry: entry, score: score, order: i });
    }

    scored.sort(function(a, b) {
        if (b.score !== a.score)
            return b.score - a.score;
        return a.order - b.order;
    });

    var count = limit > 0 ? Math.min(scored.length, limit) : scored.length;
    var results = [];
    for (var j = 0; j < count; j++)
        results.push(scored[j].entry);
    return results;
}

function stacksEqual(a, b) {
    var lenA = a ? a.length : 0;
    var lenB = b ? b.length : 0;
    if (lenA !== lenB)
        return false;
    for (var i = 0; i < lenA; i++) {
        if (a[i] !== b[i])
            return false;
    }
    return true;
}

function isActiveEntry(entry, currentPageIdx, subPageIdxStack) {
    if (!entry)
        return false;
    return entry.pageIdx === currentPageIdx && stacksEqual(entry.subPages, subPageIdxStack);
}
