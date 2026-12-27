const SECOND_LEVEL = /^(ac|co|com|edu|firm|gen|gov|ind|ne|net|or|org)$/;

function hostOf(value) {
  const v = (value ?? '').trim();
  if (!v) return '';
  try {
    return new URL(/^[a-z]+:\/\//i.test(v) ? v : `https://${v}`).hostname;
  } catch {
    return '';
  }
}

export default function sameSite(first, second) {
  const [a, b] = [hostOf(first), hostOf(second)];
  if (!a || !b) return true;
  if (a === b) return true;
  const [x, y] = [a, b].map((host) => host.split('.').reverse());
  let shared = 0;
  while (shared < Math.min(x.length, y.length) && x[shared] === y[shared])
    shared++;
  return shared >= (x[0].length === 2 && SECOND_LEVEL.test(x[1]) ? 3 : 2);
}
