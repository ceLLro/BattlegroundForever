/* Generate the wheel atlas. Run with Node.js from any directory. */
const { writeFileSync } = require("node:fs");
const path = require("node:path");

const tile = 128;
const columns = 4;
const size = tile * columns;
const radius = 44;
const header = Buffer.alloc(18);
header[2] = 2;  // Uncompressed true color.
header.writeUInt16LE(size, 12);
header.writeUInt16LE(size, 14);
header[16] = 32;
header[17] = 8;  // Bottom-left origin and 8 bits of alpha.

const pixels = Buffer.alloc(size * size * 4, 255);
for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
        const segments = Math.floor(y / tile) * columns + Math.floor(x / tile) + 1;
        const dx = x % tile + 0.5 - tile / 2;
        const dy = tile / 2 - (y % tile + 0.5);
        const distance = Math.hypot(dx, dy);

        // Reserve the first tile for the center disk.
        let edge = radius - distance;
        if (segments > 1) {
            const angle = Math.atan2(Math.abs(dx), dy);
            const boundary = distance * Math.sin(Math.PI / segments - angle) - 0.55;
            edge = Math.min(edge, angle > Math.PI / segments ? -1 : boundary);
        }
        const pixel = (size - 1 - y) * size + x;
        pixels[pixel * 4 + 3] = Math.round(255 * Math.max(0, Math.min(1, edge + 0.5)));
    }
}

writeFileSync(path.join(__dirname, "Wheel.tga"), Buffer.concat([header, pixels]));
