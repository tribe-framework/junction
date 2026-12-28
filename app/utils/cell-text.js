const strip = (html) => String(html).replace(/<\/?[^>]+(>|$)/g, '');

const nameOf = (url) => String(url).split('/').pop();

export default function cellText(value) {
  if (value === null || value === undefined) return '';
  if (typeof value === 'boolean') return value ? 'Yes' : 'No';
  if (Array.isArray(value)) return value.map(cellText).join(', ');
  if (typeof value !== 'object') return String(value);
  if (Array.isArray(value.blocks)) {
    return value.blocks
      .map(({ data }) => strip(data?.text ?? data?.caption ?? ''))
      .filter(Boolean)
      .join(' ');
  }
  if (value.url) return value.name ?? nameOf(value.url);
  return JSON.stringify(value);
}

export function linkKeys(value) {
  const list = Array.isArray(value) ? value : String(value ?? '').split(',');
  return list.map((item) => String(item).trim()).filter(Boolean);
}
