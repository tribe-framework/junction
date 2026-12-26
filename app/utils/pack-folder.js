let crcTable = null;

export function entryToFile(entry) {
  return new Promise((res, rej) => entry.file(res, rej));
}

export async function collectEntries(entries, skip = () => false) {
  const files = [];
  const paths = [];

  const walk = async (entry, prefix = '') => {
    if (skip(prefix + entry.name)) return;
    if (entry.isFile) {
      const file = await entryToFile(entry);
      files.push(file);
      paths.push(prefix + entry.name);
    } else if (entry.isDirectory) {
      const reader = entry.createReader();
      const children = [];
      for (;;) {
        const batch = await new Promise((res, rej) =>
          reader.readEntries(res, rej),
        );
        if (!batch.length) break;
        children.push(...batch);
      }
      for (const child of children) {
        await walk(child, prefix + entry.name + '/');
      }
    }
  };

  for (const e of entries) await walk(e);
  return { files, paths };
}

export async function zipFiles(files, paths) {
  const table = (crcTable ??= Array.from({ length: 256 }, (_, n) => {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    return c >>> 0;
  }));
  const crc32 = (data) => {
    let c = 0xffffffff;
    for (let i = 0; i < data.length; i++) {
      c = table[(c ^ data[i]) & 0xff] ^ (c >>> 8);
    }
    return (c ^ 0xffffffff) >>> 0;
  };
  const deflate = async (data) => {
    if (typeof CompressionStream === 'undefined') return null;
    const stream = new Blob([data])
      .stream()
      .pipeThrough(new CompressionStream('deflate-raw'));
    return new Uint8Array(await new Response(stream).arrayBuffer());
  };
  const encoder = new TextEncoder();
  const parts = [];
  const central = [];
  let offset = 0;

  for (let i = 0; i < files.length; i++) {
    const path = (paths[i] ?? files[i].name).replace(/\\/g, '/');
    const base = path.split('/').pop();
    if (base === '.DS_Store' || path.split('/').includes('__MACOSX')) {
      continue;
    }

    const name = encoder.encode(path);
    const data = new Uint8Array(await files[i].arrayBuffer());
    const crc = crc32(data);
    const deflated = await deflate(data);
    const useDeflate = deflated && deflated.length < data.length;
    const body = useDeflate ? deflated : data;
    const method = useDeflate ? 8 : 0;

    const d = new Date(files[i].lastModified || Date.now());
    const dosTime =
      (d.getHours() << 11) | (d.getMinutes() << 5) | (d.getSeconds() >> 1);
    const dosDate =
      ((Math.max(d.getFullYear(), 1980) - 1980) << 9) |
      ((d.getMonth() + 1) << 5) |
      d.getDate();

    const local = new DataView(new ArrayBuffer(30));
    local.setUint32(0, 0x04034b50, true);
    local.setUint16(4, 20, true);
    local.setUint16(6, 0x0800, true);
    local.setUint16(8, method, true);
    local.setUint16(10, dosTime, true);
    local.setUint16(12, dosDate, true);
    local.setUint32(14, crc, true);
    local.setUint32(18, body.length, true);
    local.setUint32(22, data.length, true);
    local.setUint16(26, name.length, true);
    parts.push(local.buffer, name, body);

    const entry = new DataView(new ArrayBuffer(46));
    entry.setUint32(0, 0x02014b50, true);
    entry.setUint16(4, 20, true);
    entry.setUint16(6, 20, true);
    entry.setUint16(8, 0x0800, true);
    entry.setUint16(10, method, true);
    entry.setUint16(12, dosTime, true);
    entry.setUint16(14, dosDate, true);
    entry.setUint32(16, crc, true);
    entry.setUint32(20, body.length, true);
    entry.setUint32(24, data.length, true);
    entry.setUint16(28, name.length, true);
    entry.setUint32(42, offset, true);
    central.push(entry.buffer, name);

    offset += 30 + name.length + body.length;
  }

  const count = central.length / 2;
  const centralSize = central.reduce((n, b) => n + b.byteLength, 0);
  const end = new DataView(new ArrayBuffer(22));
  end.setUint32(0, 0x06054b50, true);
  end.setUint16(8, count, true);
  end.setUint16(10, count, true);
  end.setUint32(12, centralSize, true);
  end.setUint32(16, offset, true);

  return new Blob([...parts, ...central, end.buffer], {
    type: 'application/zip',
  });
}
