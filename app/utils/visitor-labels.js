const monthOf = (date) => date.toLocaleDateString('en-US', { month: 'short' });
const dayOf = (date) => `${date.getDate()} ${monthOf(date)}`;

export default function labelsOf(range, value) {
  if (range === 'Realtime') {
    const label = `${-value} min ago`;
    return { label, tick: label };
  }
  if (range === 'Hours') {
    const label = value.slice(11, 16);
    return { label, tick: label };
  }
  const date = new Date(`${value}T00:00`);
  if (range === 'Months') {
    const tick = monthOf(date);
    return { label: `${tick} ${date.getFullYear()}`, tick };
  }
  const tick = dayOf(date);
  return { label: range === 'Weeks' ? `Week of ${tick}` : tick, tick };
}
