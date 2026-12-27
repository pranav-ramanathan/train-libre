#!/usr/bin/env node
// Fails when a vendored file differs from the pinned copy. "--write" records a new pin after a deliberate update.
import { createHash } from "node:crypto";
import { existsSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const folder = "vendor";
const lock = "vendor/manifest.json";
const walk = (path) =>
  readdirSync(path, { withFileTypes: true }).flatMap((entry) =>
    entry.isDirectory() ? walk(join(path, entry.name)) : [join(path, entry.name)],
  );
const actual = Object.fromEntries(
  (existsSync(folder) ? walk(folder) : [])
    .filter((file) => file !== lock && !file.endsWith(".DS_Store"))
    .sort()
    .map((file) => [file, createHash("sha256").update(readFileSync(file)).digest("hex")]),
);
if (process.argv.includes("--write")) {
  writeFileSync(lock, `${JSON.stringify(actual, null, 1)}\n`);
  console.log(`recorded ${Object.keys(actual).length} files`);
  process.exit(0);
}
const pinned = existsSync(lock) ? JSON.parse(readFileSync(lock, "utf8")) : {};
const problems = [...new Set([...Object.keys(pinned), ...Object.keys(actual)])]
  .filter((file) => pinned[file] !== actual[file])
  .map(
    (file) =>
      `${file}: ${!actual[file] ? "missing" : !pinned[file] ? "not in the manifest" : "changed"}`,
  );
console.log(
  problems.length
    ? problems.join("\n")
    : `${Object.keys(actual).length} vendored files match the manifest`,
);
process.exit(problems.length ? 1 : 0);
