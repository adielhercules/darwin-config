#!/usr/bin/env node
// Rebuilds react-grab.js from the published npm package, with the outside
// requests removed:
//   - the Google Fonts @import in the overlay's stylesheet
//   - the version check against react-grab.com (react-grab calls it telemetry)
// Every patch must match exactly once, so a new release that changes these
// spots fails loudly here instead of shipping unpatched.
//
//   node update-react-grab.mjs [version]     (default: latest)
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const version = process.argv[2] || "latest";
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "react-grab-"));
try {
  const packed = execFileSync("npm", ["pack", `react-grab@${version}`, "--silent"], { cwd: tmp, encoding: "utf8" }).trim();
  execFileSync("tar", ["xzf", packed], { cwd: tmp });
  const pkg = JSON.parse(fs.readFileSync(path.join(tmp, "package", "package.json"), "utf8"));
  let source = fs.readFileSync(path.join(tmp, "package", "dist", "index.global.js"), "utf8");

  const patches = [
    ['@import url("https://fonts.googleapis.com/css2?family=Geist:wght@500&display=swap");\\n', ""],
    ["e&&navigator.onLine&&!Eh()&&fetch(`https://www.react-grab.com/api/version", "!1&&fetch(`https://www.react-grab.com/api/version"],
    ["Dh(t.telemetry!==!1)", "Dh(!1)"],
  ];
  for (const [from, to] of patches) {
    const count = source.split(from).length - 1;
    if (count !== 1) throw new Error(`patch matched ${count} times (want 1): ${from.slice(0, 60)}`);
    source = source.replace(from, () => to);
  }
  const header =
    `// react-grab ${pkg.version} (MIT, https://github.com/aidenybai/react-grab), patched by update-react-grab.mjs:\n` +
    `// no Google Fonts import, no version check. Do not edit by hand.\n`;
  fs.writeFileSync(path.join(HERE, "react-grab.js"), header + source);
  console.log(`react-grab ${pkg.version}: wrote react-grab.js (${source.length} bytes)`);
} finally {
  fs.rmSync(tmp, { recursive: true, force: true });
}
