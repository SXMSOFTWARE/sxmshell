#!/usr/bin/env node
// Writes assets/logo/sxm-cat.svg and sxm-cat-mono.svg from
// components/mascot/CatPaths.js (the single source of the cat's geometry).
//   node scripts/dev/gen-logo.js
"use strict";
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const root = path.join(__dirname, "..", "..");
const ctx = {};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(path.join(root, "components/mascot/CatPaths.js"), "utf8").replace(".pragma library", ""), ctx);
const { parts, pupilL, pupilR, viewBox } = ctx;

const body = [parts.earL, parts.earR, parts.head, parts.dripMain, parts.dripSide, parts.dripDot];
const holes = [parts.eyeL, parts.eyeR, parts.nose];
const ell = (p, fill) => `<ellipse cx="${p.cx}" cy="${p.cy}" rx="${p.rx}" ry="${p.ry}" fill="${fill}"/>`;
const vb = `0 0 ${viewBox.w} ${viewBox.h}`;

const full = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${vb}" width="${viewBox.w * 4}" height="${viewBox.h * 4}">
  <title>SxM cat</title>
${body.map(d => `  <path d="${d}" fill="#ffffff"/>`).join("\n")}
${holes.map(d => `  <path d="${d}" fill="#0b0710"/>`).join("\n")}
  ${ell(pupilL, "#ffffff")}
  ${ell(pupilR, "#ffffff")}
</svg>
`;

// Mono: one colour (currentColor), eyes and nose cut out so it works on any background.
const mono = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${vb}" width="${viewBox.w * 4}" height="${viewBox.h * 4}">
  <title>SxM cat (mono)</title>
  <defs>
    <mask id="cut" maskUnits="userSpaceOnUse" x="0" y="0" width="${viewBox.w}" height="${viewBox.h}">
${body.map(d => `      <path d="${d}" fill="#fff"/>`).join("\n")}
${holes.map(d => `      <path d="${d}" fill="#000"/>`).join("\n")}
      ${ell(pupilL, "#fff")}
      ${ell(pupilR, "#fff")}
    </mask>
  </defs>
  <rect width="${viewBox.w}" height="${viewBox.h}" fill="currentColor" mask="url(#cut)"/>
</svg>
`;

const out = path.join(root, "assets/logo");
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, "sxm-cat.svg"), full);
fs.writeFileSync(path.join(out, "sxm-cat-mono.svg"), mono);
console.log("wrote assets/logo/sxm-cat.svg, sxm-cat-mono.svg");
