// Add reproducible, local facial morphs to the approved 50-bone GLB.
// Usage: node tools/build-kim-expressions.cjs <unmodified PR15 GLB> <output GLB>
// The base geometry, skin, materials and animations are preserved verbatim.
const fs = require('fs');
const [input, output] = process.argv.slice(2);
if (!input || !output) throw Error('Expected input and output GLB paths');
const file = fs.readFileSync(input), jsonSize = file.readUInt32LE(12);
const gltf = JSON.parse(file.subarray(20, 20 + jsonSize));
const binary = file.subarray(28 + jsonSize, 28 + jsonSize + gltf.buffers[0].byteLength);
const chunks = [binary];
let offset = binary.length;
function read(id) {
  const a = gltf.accessors[id], v = gltf.bufferViews[a.bufferView];
  const size = {5126: 4, 5123: 2, 5125: 4}[a.componentType];
  const width = {SCALAR: 1, VEC3: 3, VEC4: 4}[a.type];
  return Array.from({length: a.count}, (_, i) => Array.from({length: width}, (_, k) => {
    const p = (v.byteOffset || 0) + (a.byteOffset || 0) + i * (v.byteStride || size * width) + k * size;
    return a.componentType === 5126 ? binary.readFloatLE(p) : size === 4 ? binary.readUInt32LE(p) : binary.readUInt16LE(p);
  }));
}
function append(data) {
  const pad = (4 - offset % 4) % 4;
  if (pad) { chunks.push(Buffer.alloc(pad)); offset += pad; }
  const bytes = Buffer.alloc(data.length * 12);
  data.forEach((p, i) => p.forEach((x, k) => bytes.writeFloatLE(x, i * 12 + k * 4)));
  const view = gltf.bufferViews.push({buffer: 0, byteOffset: offset, byteLength: bytes.length}) - 1;
  chunks.push(bytes); offset += bytes.length;
  return gltf.accessors.push({bufferView: view, componentType: 5126, count: data.length, type: 'VEC3',
    min: [0,1,2].map(k => Math.min(...data.map(p => p[k]))),
    max: [0,1,2].map(k => Math.max(...data.map(p => p[k])))}) - 1;
}
const names = ['Speak', 'Startle', 'Blink', 'Gaze'];
const report = [];
for (const mesh of gltf.meshes) {
  if (mesh.weights || mesh.primitives.some(p => p.targets)) throw Error('Input already has morph targets');
  for (const p of mesh.primitives) {
    const positions = read(p.attributes.POSITION), ids = read(p.indices).flat();
    const parents = positions.map((_, i) => i);
    function root(i) { return parents[i] === i ? i : parents[i] = root(parents[i]); }
    for (let i = 0; i < ids.length; i += 3) {
      parents[root(ids[i+1])] = root(ids[i]); parents[root(ids[i+2])] = root(ids[i]);
    }
    const groups = new Map();
    positions.forEach((_, i) => { const r = root(i); if (!groups.has(r)) groups.set(r, []); groups.get(r).push(i); });
    const targets = names.map(() => positions.map(() => [0,0,0]));
    const material = gltf.materials[p.material].name;
    for (const group of groups.values()) {
      const min = [0,1,2].map(k => Math.min(...group.map(i => positions[i][k])));
      const max = [0,1,2].map(k => Math.max(...group.map(i => positions[i][k])));
      const center = min.map((x,k) => (x + max[k]) / 2);
      // Topology islands distinguish the eyelids and eyebrows from the head/hair.
      const lip = material === 'Skin and hair' && min[1] > 1.77 && max[1] < 1.83 && min[2] > .23;
      const brow = material === 'Skin and hair' && min[1] > 1.97 && max[1] > 2.04 && min[2] > .10;
      const eye = min[1] > 1.92 && max[1] < 2.03 && min[2] > .10;
      const pupil = eye && material === 'Leather and eyes' && max[0] - min[0] < .05;
      for (const i of group) {
        const [x,y,z] = positions[i];
        if (lip) {
          // Translate the lip down; scaling its arched topology upward makes
          // a detached moustache-shaped line above the mouth at strong hits.
          targets[0][i] = [(center[0]-x)*.10, -.018, .002];
          targets[1][i] = [(center[0]-x)*.12, -.012, .002];
        }
        if (brow) targets[1][i][1] = .035 + (x-center[0]) * (center[0] < 0 ? .10 : -.10);
        if (eye) {
          targets[1][i][1] = (y-center[1])*.70;
          targets[2][i][1] = (center[1]-y)*.94;
        }
        if (pupil) targets[3][i][0] = .012;
      }
      if (lip || brow || eye) report.push({material, vertices: group.length, lip, brow, eye, pupil});
    }
    p.targets = targets.map(t => ({POSITION: append(t)}));
  }
  mesh.weights = names.map(() => 0);
  mesh.extras = {...mesh.extras, targetNames: names};
}
gltf.buffers[0].byteLength = offset;
let json = Buffer.from(JSON.stringify(gltf));
json = Buffer.concat([json, Buffer.alloc((4-json.length%4)%4, 32)]);
let bin = Buffer.concat(chunks); bin = Buffer.concat([bin, Buffer.alloc((4-bin.length%4)%4)]);
const header = Buffer.alloc(12), jh = Buffer.alloc(8), bh = Buffer.alloc(8);
header.writeUInt32LE(0x46546c67); header.writeUInt32LE(2,4); header.writeUInt32LE(28+json.length+bin.length,8);
jh.writeUInt32LE(json.length); jh.writeUInt32LE(0x4e4f534a,4);
bh.writeUInt32LE(bin.length); bh.writeUInt32LE(0x004e4942,4);
fs.writeFileSync(output, Buffer.concat([header,jh,json,bh,bin]));
console.log(JSON.stringify({targets:names, islands:report},null,2));
