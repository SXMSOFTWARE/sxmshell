#!/usr/bin/env node
// Writes assets/icons/cat/<name>.svg from components/icons/CatIcons.js.
//   node scripts/dev/gen-icons.js
"use strict";
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const root = path.join(__dirname, "..", "..");
const ctx = {};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(path.join(root, "components/icons/CatIcons.js"), "utf8").replace(".pragma library", ""), ctx);
const out = path.join(root, "assets/icons/cat");
fs.mkdirSync(out, { recursive: true });
for (const [name, d] of Object.entries(ctx.icons)) {
    fs.writeFileSync(path.join(out, name + ".svg"), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path fill="currentColor" fill-rule="nonzero" d="${d}"/></svg>\n`);
}
console.log(`wrote ${Object.keys(ctx.icons).length} icons to assets/icons/cat/`);
