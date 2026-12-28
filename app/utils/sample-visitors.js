const MONTHS = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const HOURS = [
  2, 1, 2, 4, 6, 9, 12, 14, 13, 10, 8, 9, 11, 12, 10, 9, 11, 12, 10, 8, 5, 3, 2,
  2,
];
const DAYS = [
  118, 74, 81, 96, 92, 104, 99, 90, 71, 78, 101, 108, 112, 106, 97, 80, 86, 110,
  119, 134, 121, 104, 83, 88, 109, 116, 98, 84, 79, 41,
];
const WEEKS = [530, 541, 528, 552, 574, 590, 566, 601, 628, 655, 688, 671];
const YEAR = [
  1420, 1510, 1390, 1720, 1880, 1760, 2050, 2210, 2140, 2380, 2490, 2930,
];

const dayBefore = (days) => {
  const date = new Date();
  date.setDate(date.getDate() - days);
  return `${date.getDate()} ${MONTHS[date.getMonth()]}`;
};

const monthBefore = (months) => {
  const date = new Date();
  date.setDate(1);
  date.setMonth(date.getMonth() - months);
  return { short: MONTHS[date.getMonth()], year: date.getFullYear() };
};

const series = (values, labelOf) =>
  values.map((value, index) => ({
    value,
    ...labelOf(values.length - 1 - index),
  }));

export default {
  Hours: series(HOURS, (ago) => {
    const hour = (new Date().getHours() - ago + 24) % 24;
    const label = `${String(hour).padStart(2, '0')}:00`;
    return { label, tick: label };
  }),
  Days: series(DAYS, (ago) => {
    const label = dayBefore(ago);
    return { label, tick: label };
  }),
  Weeks: series(WEEKS, (ago) => {
    const tick = dayBefore(ago * 7 + ((new Date().getDay() + 6) % 7));
    return { label: `Week of ${tick}`, tick };
  }),
  Months: series(YEAR, (ago) => {
    const { short, year } = monthBefore(ago);
    return { label: `${short} ${year}`, tick: short };
  }),
};
