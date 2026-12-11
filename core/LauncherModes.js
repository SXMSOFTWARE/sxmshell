.pragma library

// Launcher prefixes:  =  calculator and units   :  emoji   /  files
// ?  web search   @  open windows   #  settings pages
// and the configurable command prefix (">" by default). "timer 10m" (or
// "zamanlayıcı 10") starts a timer.

function mode(query, prefixes) {
    const q = query || "";
    const cmd = prefixes && prefixes.command;
    if (cmd && q.startsWith(cmd))
        return { kind: "command", text: q.slice(cmd.length) };
    const t = /^(timer|zamanlay[ıi]c[ıi])(\s+|$)/i.exec(q);
    if (t)
        return { kind: "timer", text: q.slice(t[0].length).trim() };
    const kinds = { "=": "calc", ":": "emoji", "/": "files", "?": "web", "@": "windows", "#": "settings" };
    const k = kinds[q.charAt(0)];
    if (k)
        return { kind: k, text: q.slice(1).trim() };
    return { kind: "apps", text: q };
}

// --- calculator: a small recursive-descent parser, never eval --------------

const FUNCS = {
    sqrt: Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil, exp: Math.exp,
    sin: Math.sin, cos: Math.cos, tan: Math.tan, asin: Math.asin, acos: Math.acos, atan: Math.atan,
    ln: Math.log, log: x => Math.log10(x)
};
const CONSTS = { pi: Math.PI, e: Math.E };

function tokenize(s) {
    const tokens = [];
    let i = 0;
    while (i < s.length) {
        const c = s[i];
        if (/\s/.test(c)) {
            i++;
        } else if (/[0-9.,]/.test(c)) {
            let j = i;
            while (j < s.length && /[0-9.,]/.test(s[j]))
                j++;
            const n = Number(s.slice(i, j).replace(",", "."));
            if (!isFinite(n) || /[.,].*[.,]/.test(s.slice(i, j)))
                return null;
            tokens.push({ t: "num", v: n });
            i = j;
        } else if (/[a-zA-Z]/.test(c)) {
            let j = i;
            while (j < s.length && /[a-zA-Z]/.test(s[j]))
                j++;
            const w = s.slice(i, j).toLowerCase();
            tokens.push(w === "x" ? { t: "op", v: "*" } : { t: "id", v: w });
            i = j;
        } else if ("+-*/%^()×÷".indexOf(c) >= 0) {
            tokens.push({ t: "op", v: c === "×" ? "*" : c === "÷" ? "/" : c });
            i++;
        } else {
            return null;
        }
    }
    return tokens;
}

function calc(input) {
    const tokens = tokenize(String(input || ""));
    if (!tokens || !tokens.length)
        return NaN;
    let pos = 0;
    const peek = () => tokens[pos];
    const isOp = v => peek() && peek().t === "op" && peek().v === v;
    const fail = () => {
        throw new Error("syntax");
    };

    function primary() {
        const tok = tokens[pos++];
        if (!tok)
            fail();
        if (tok.t === "num")
            return tok.v;
        if (tok.t === "op" && tok.v === "(") {
            const v = expr();
            if (!isOp(")"))
                fail();
            pos++;
            return v;
        }
        if (tok.t === "id") {
            if (Object.prototype.hasOwnProperty.call(CONSTS, tok.v))
                return CONSTS[tok.v];
            if (Object.prototype.hasOwnProperty.call(FUNCS, tok.v) && isOp("(")) {
                pos++;
                const v = expr();
                if (!isOp(")"))
                    fail();
                pos++;
                return FUNCS[tok.v](v);
            }
        }
        fail();
    }
    // "50%" is a percentage when nothing that could be an operand follows.
    function postfix() {
        let v = primary();
        while (isOp("%")) {
            const next = tokens[pos + 1];
            if (next && (next.t === "num" || next.t === "id" || (next.t === "op" && next.v === "(")))
                break;
            pos++;
            v /= 100;
        }
        return v;
    }
    function power() {
        const base = postfix();
        if (isOp("^")) {
            pos++;
            return Math.pow(base, unary());
        }
        return base;
    }
    function unary() {
        if (isOp("-")) {
            pos++;
            return -unary();
        }
        if (isOp("+")) {
            pos++;
            return unary();
        }
        return power();
    }
    function term() {
        let v = unary();
        while (isOp("*") || isOp("/") || isOp("%")) {
            const op = tokens[pos++].v;
            const r = unary();
            v = op === "*" ? v * r : op === "/" ? v / r : v % r;
        }
        return v;
    }
    function expr() {
        let v = term();
        while (isOp("+") || isOp("-")) {
            const op = tokens[pos++].v;
            const r = term();
            v = op === "+" ? v + r : v - r;
        }
        return v;
    }

    try {
        const v = expr();
        if (pos !== tokens.length || !isFinite(v))
            return NaN;
        return v;
    } catch (e) {
        return NaN;
    }
}

function formatNumber(n) {
    if (!isFinite(n))
        return "";
    if (Number.isInteger(n))
        return String(n);
    return String(Number(n.toPrecision(10)));
}

// --- emoji -----------------------------------------------------------------

// /usr/share/unicode/emoji/emoji-test.txt -> [{ char, name }], fully
// qualified forms only.
function parseEmoji(text) {
    const out = [];
    const re = /^[0-9A-F ]+;\s*fully-qualified\s*#\s*(\S+)\s+E\d+\.\d+\s+(.+)$/;
    for (const line of String(text || "").split("\n")) {
        const m = re.exec(line.trim());
        if (m)
            out.push({ char: m[1], name: m[2].trim() });
    }
    return out;
}

// Every word must be in the name; exact names first, then names that
// start with the query, then the rest, in list order.
function searchEmoji(list, query, limit) {
    const q = (query || "").toLowerCase().trim();
    if (q === "")
        return list.slice(0, limit);
    const words = q.split(/\s+/);
    const hits = [];
    list.forEach((e, i) => {
        const name = e.name.toLowerCase();
        if (!words.every(w => name.indexOf(w) >= 0))
            return;
        const rank = name === q ? 0 : name.startsWith(q) ? 1 : (" " + name).indexOf(" " + words[0]) >= 0 ? 2 : 3;
        hits.push({ e: e, rank: rank, i: i });
    });
    hits.sort((a, b) => a.rank - b.rank || a.i - b.i);
    return hits.slice(0, limit).map(h => h.e);
}

// --- web search --------------------------------------------------------------

function webUrl(template, query) {
    const t = String(template || "");
    if (!/^https?:\/\//.test(t))
        return "";
    const q = encodeURIComponent(query);
    if (t.indexOf("%s") >= 0)
        return t.split("%s").join(q);
    return t + (t.indexOf("?") >= 0 ? "&" : "?") + "q=" + q;
}

// --- @ windows and # settings pages: a word filter over a few fields --------

// Items whose fields all together contain every word of `text`, in order
// of where the first word is found (title first). `fields` names the keys.
function filter(items, text, fields) {
    const words = String(text || "").toLowerCase().split(/\s+/).filter(w => w !== "");
    const out = [];
    for (const it of items || []) {
        const hay = fields.map(f => String(it[f] || "").toLowerCase()).join("\u0001");
        if (words.every(w => hay.indexOf(w) >= 0))
            out.push({ item: it, at: words.length ? hay.indexOf(words[0]) : 0 });
    }
    out.sort((a, b) => a.at - b.at);
    return out.map(o => o.item);
}
