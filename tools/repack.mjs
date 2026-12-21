// Overlay the editable text resources on the 0.4.0 Godot 4 PCKs.
// The release contains the original textures, audio, animation and import metadata.
import { createHash } from 'node:crypto'
import { strict as assert } from 'node:assert'
import { readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = fileURLToPath(new URL('../', import.meta.url))
const md5 = bytes => createHash('md5').update(bytes).digest()
const align = size => Math.ceil(size / 32) * 32

function repack(id) {
  const source = join(root, 'godot', id)
  const input = readFileSync(join(root, 'build', 'base', id + '.pck'))
  assert.equal(input.toString('ascii', 0, 4), 'GDPC')
  assert.equal(input.readUInt32LE(4), 3, 'PCK v3 required')
  assert.equal(input.readUInt32LE(20), 2, 'Expected relative offsets')
  const base = Number(input.readBigUInt64LE(24))
  const header = Buffer.from(input.subarray(0, base))
  let pos = Number(header.readBigUInt64LE(32))
  const count = header.readUInt32LE(pos)
  pos += 4
  let size = 0, changed = 0
  const entries = []
  const editable = new Set()
  for (let i = 0; i < count; i++) {
    const length = header.readUInt32LE(pos)
    pos += 4
    const name = header.toString('utf8', pos, pos + length).replace(/\0+$/, '')
    assert(/^res:\/\/[\w./-]+$/.test(name) && !name.includes('..'), name)
    pos += length
    const offset = base + Number(header.readBigUInt64LE(pos))
    const end = offset + Number(header.readBigUInt64LE(pos + 8))
    assert(end <= input.length && header.readUInt32LE(pos + 32) === 0, name)
    let data = input.subarray(offset, end)
    if (/\.(gd|gdshader|tscn|json)$/.test(name)) {
      const rel = name.slice(6)
      editable.add(rel)
      const next = readFileSync(join(source, rel))
      assert(next.length > 0, rel)
      if (rel.endsWith('.json')) JSON.parse(next.toString('utf8').replace(/^\uFEFF/, ''))
      if (!data.equals(next)) {
        data = next
        md5(data).copy(header, pos + 16)
        changed++
      }
    }
    header.writeBigUInt64LE(BigInt(size), pos)
    header.writeBigUInt64LE(BigInt(data.length), pos + 8)
    entries.push({ offset: base + size, data })
    size += align(data.length)
    pos += 36
  }

  // Adding new resources requires extending the PCK directory, not just copying a file.
  for (const rel of readdirSync(source, { recursive: true })) {
    if (/\.(gd|gdshader|tscn|json)$/.test(rel)) {
      assert(editable.has(rel.replaceAll('\\', '/')), 'Unknown resource: ' + rel)
    }
  }
  const output = Buffer.alloc(base + size)
  header.copy(output)
  for (const { offset, data } of entries) data.copy(output, offset)
  if (!changed) assert(input.equals(output), id + ' failed the PCK round-trip check')
  writeFileSync(join(root, 'build', 'mods', id, id + '.pck'), output)
  console.log(id, editable.size, 'editable resources,', changed, 'changed')
}

for (const id of ['AstraRegent', 'AstraRegentCards', 'AstraRegentIcons', 'AstraRegentText']) {
  repack(id)
}
