export const withToken = (url, username, token) =>
  url.replace(/^(https?:\/\/)/i, `$1${username}:${token}@`);

export const isPlainHttp = (url) =>
  /^http:/i.test(url) && !/^http:\/\/(localhost|127\.0\.0\.1)[:/]/i.test(url);
