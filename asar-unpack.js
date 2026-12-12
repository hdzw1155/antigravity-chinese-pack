"use strict";

const fs = require("fs");
const path = require("path");

function unpackAsar(asarPath, destDir) {
  const buf = fs.readFileSync(asarPath);
  const headerPayloadSize = buf.readUInt32LE(4);
  const jsonLen = buf.readUInt32LE(12);
  const baseOffset = 8 + headerPayloadSize;
  const header = JSON.parse(buf.subarray(16, 16 + jsonLen).toString("utf8"));

  let fileCount = 0;

  function extractDir(node, currentDest) {
    if (!node || !node.files) return;
    fs.mkdirSync(currentDest, { recursive: true });
    for (const [name, entry] of Object.entries(node.files)) {
      const targetPath = path.join(currentDest, name);
      if (entry.files) {
        extractDir(entry, targetPath);
      } else if (!entry.unpacked) {
        const offset = baseOffset + Number(entry.offset || 0);
        const size = Number(entry.size || 0);
        fs.writeFileSync(targetPath, buf.subarray(offset, offset + size));
        fileCount++;
      }
    }
  }

  extractDir(header, destDir);
  return fileCount;
}

if (require.main === module) {
  const [, , asarPath, destDir] = process.argv;
  if (!asarPath || !destDir) {
    console.error("Usage: node asar-unpack.js <app.asar> <destDir>");
    process.exit(1);
  }
  const count = unpackAsar(asarPath, destDir);
  console.log(`Unpacked ${count} files from ${asarPath} -> ${destDir}`);
}

module.exports = { unpackAsar };
