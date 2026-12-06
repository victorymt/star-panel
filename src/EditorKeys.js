// Pure text transformations for the shared Emacs-style editing shortcuts.

var KEY_A = 0x41;
var KEY_B = 0x42;
var KEY_E = 0x45;
var KEY_F = 0x46;
var KEY_K = 0x4b;
var KEY_U = 0x55;

function lineStart(value, position) {
    if (position <= 0) return 0;
    var prev = value.lastIndexOf("\n", position - 1);
    return prev >= 0 ? prev + 1 : 0;
}

function lineEnd(value, position) {
    var next = value.indexOf("\n", position);
    return next >= 0 ? next : value.length;
}

function apply(text, cursor, key) {
    var value = text === undefined || text === null ? "" : String(text);
    var position = Math.max(0, Math.min(value.length, Number(cursor) || 0));

    if (key === KEY_A) return result(true, value, lineStart(value, position));
    if (key === KEY_E) return result(true, value, lineEnd(value, position));
    if (key === KEY_B) return result(true, value, Math.max(0, position - 1));
    if (key === KEY_F) return result(true, value, Math.min(value.length, position + 1));
    if (key === KEY_K) {
        var end = lineEnd(value, position);
        var next = value.slice(0, position) + value.slice(end);
        return result(true, next, position, position, end);
    }
    if (key === KEY_U) {
        var start = lineStart(value, position);
        var endPos = lineEnd(value, position);
        var removed = value.slice(0, start) + value.slice(endPos);
        return result(true, removed, start, start, endPos);
    }
    return result(false, value, position);
}

function result(handled, text, cursor, removeStart, removeEnd) {
    var payload = { handled: handled, text: text, cursor: cursor };
    if (removeStart !== undefined && removeEnd !== undefined) {
        payload.removeStart = removeStart;
        payload.removeEnd = removeEnd;
    }
    return payload;
}

if (typeof module !== "undefined") {
    module.exports = {
        KEY_A: KEY_A,
        KEY_B: KEY_B,
        KEY_E: KEY_E,
        KEY_F: KEY_F,
        KEY_K: KEY_K,
        KEY_U: KEY_U,
        apply: apply
    };
}
