const KEY = 'junction_recent_files';
const LENGTH = 8;

const read = () => {
  try {
    return JSON.parse(localStorage.getItem(KEY)) ?? {};
  } catch {
    return {};
  }
};

export const recentFiles = (workspace) => read()[workspace] ?? [];

export function rememberFile(workspace, path) {
  const files = [
    path,
    ...recentFiles(workspace).filter((other) => other !== path),
  ].slice(0, LENGTH);
  try {
    localStorage.setItem(
      KEY,
      JSON.stringify({ ...read(), [workspace]: files }),
    );
  } catch {
    return;
  }
}
