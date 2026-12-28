const MINUTE = 60;
const HOUR = 60 * MINUTE;
const DAY = 24 * HOUR;

const count = (number, unit) => `${number} ${unit}${number === 1 ? '' : 's'}`;

export default function timeSince(seconds) {
  const time = Number(seconds);
  if (!time) return '';
  const age = Math.max(0, Date.now() / 1000 - time);
  if (age < MINUTE) return 'Now';
  if (age < HOUR) return `${Math.floor(age / MINUTE)} min`;
  if (age < DAY) return `${Math.floor(age / HOUR)} h`;
  if (age < 2 * DAY) return 'Yesterday';
  if (age < 7 * DAY) return count(Math.floor(age / DAY), 'day');
  if (age < 30 * DAY) return count(Math.floor(age / (7 * DAY)), 'week');
  if (age < 365 * DAY) return count(Math.floor(age / (30 * DAY)), 'month');
  return count(Math.floor(age / (365 * DAY)), 'year');
}
