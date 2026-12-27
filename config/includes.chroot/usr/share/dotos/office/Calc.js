.pragma library
// Formulas for Sheets: =A1+B2*3, =SUM(A1:A9), AVERAGE, MIN, MAX, COUNT, ROUND, IF, ABS, SQRT, POWER, CONCAT.

function colName(c) { let s = ""; c++; while (c > 0) { const m = (c - 1) % 26; s = String.fromCharCode(65 + m) + s; c = Math.floor((c - 1) / 26); } return s; }
function colNum(s) { let n = 0; for (let i = 0; i < s.length; i++) n = n * 26 + (s.charCodeAt(i) - 64); return n - 1; }
function key(r, c) { return colName(c) + (r + 1); }
function parseKey(k) { const m = /^([A-Z]+)(\d+)$/.exec(k); return m ? { r: Number(m[2]) - 1, c: colNum(m[1]) } : null; }

var F = {
    SUM: a => flat(a).reduce((s, x) => s + num(x), 0),
    AVERAGE: a => { const L = flat(a).filter(x => x !== ""); return L.length ? L.reduce((s, x) => s + num(x), 0) / L.length : 0; },
    MIN: a => Math.min.apply(null, flat(a).filter(x => x !== "").map(num)),
    MAX: a => Math.max.apply(null, flat(a).filter(x => x !== "").map(num)),
    COUNT: a => flat(a).filter(x => x !== "" && !isNaN(Number(x))).length,
    ROUND: (x, d) => { const p = Math.pow(10, d || 0); return Math.round(num(x) * p) / p; },
    IF: (c, a, b) => c ? a : (b === undefined ? "" : b),
    ABS: x => Math.abs(num(x)),
    SQRT: x => Math.sqrt(num(x)),
    POWER: (x, y) => Math.pow(num(x), num(y)),
    CONCAT: function () { return flat(Array.prototype.slice.call(arguments)).join(""); }
};
function flat(a) { return [].concat.apply([], (Array.isArray(a) ? a : [a]).map(x => Array.isArray(x) ? flat(x) : [x])); }
function num(x) { const n = Number(x); return isNaN(n) ? 0 : n; }

// value of a cell: cells maps "A1" to what was typed
function value(cells, k, depth) {
    const raw = cells[k];
    if (raw === undefined || raw === "") return "";
    const s = String(raw);
    if (s[0] !== "=") { const n = Number(s.replace(",", ".")); return s.trim() !== "" && !isNaN(n) && /^[\s\d.,+-]+$/.test(s) ? n : s; }
    if ((depth || 0) > 40) return "#LOOP";
    try {
        let e = s.slice(1).split('"').map((part, i) => i % 2 ? part : part.toUpperCase()).join('"');
        let bad = "";
        e = e.replace(/([A-Z]+\d+):([A-Z]+\d+)/g, (m, a, b) => {
            const p = parseKey(a), q = parseKey(b), out = [];
            for (let r = Math.min(p.r, q.r); r <= Math.max(p.r, q.r); r++)
                for (let c = Math.min(p.c, q.c); c <= Math.max(p.c, q.c); c++) { const v = value(cells, key(r, c), (depth || 0) + 1); if (String(v)[0] === "#") bad = String(v); out.push(JSON.stringify(v)); }
            return "[" + out.join(",") + "]";
        });
        e = e.replace(/\b([A-Z]+\d+)\b/g, (m) => { const v = value(cells, m, (depth || 0) + 1); if (String(v)[0] === "#") bad = String(v); return typeof v === "number" ? String(v) : JSON.stringify(v); });
        if (bad) return bad;
        e = e.replace(/<>/g, "!=").replace(/(^|[^<>!=])=([^=])/g, "$1==$2");
        if (/[^0-9A-Z_.,+\-*/()%<>=!"\[\]\s&]/.test(e.replace(/"[^"]*"/g, ""))) return "#ERROR";
        e = e.replace(/&/g, "+").replace(/\b([A-Z]+)\(/g, (m, f) => F[f] ? "F." + f + "(" : "BAD(");
        const v = (new Function("F", "BAD", "return (" + e + ");"))(F, () => { throw 1; });
        if (typeof v === "number") return isFinite(v) ? Math.round(v * 1e10) / 1e10 : "#DIV/0";
        return v === true ? "TRUE" : v === false ? "FALSE" : v;
    } catch (err) { return "#ERROR"; }
}
function show(v) {
    if (typeof v !== "number") return String(v);
    return Math.abs(v) >= 1e12 || (Math.abs(v) < 1e-6 && v !== 0) ? v.toExponential(4) : String(v);
}
