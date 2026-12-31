import ENV from 'junction/config/environment';

export const READ_ONLY_ENDING =
  'This access is read-only. Then ask me what I want to know.';

export const withToken = (url, username, token) =>
  url.replace(/^(https?:\/\/)/i, `$1${username}:${token}@`);

export const promptFor = (url, ending, token) =>
  `Clone this repository, read its AGENTS.md fully and follow it. ${ending}\n\ngit clone --single-branch ${withToken(url, ENV.JUNCTION_SLUG, token)}`;

export const isPlainHttp = (url) =>
  /^http:/i.test(url) && !/^http:\/\/(localhost|127\.0\.0\.1)[:/]/i.test(url);
