const plugins = Object.values(
  import.meta.glob('../plugins/*.js', { eager: true, import: 'default' }),
);

export const tools = plugins.flatMap((plugin) => plugin.tools ?? []);

export const placeTools = (list) =>
  tools.reduce((all, tool) => {
    const at = all.findIndex(({ route }) =>
      [tool.before].flat().includes(route),
    );
    return at === -1
      ? [...all, tool]
      : [...all.slice(0, at), tool, ...all.slice(at)];
  }, list);

export const indexParts = plugins.flatMap((plugin) => plugin.index ?? []);

export const tabs = Object.assign({}, ...plugins.map((plugin) => plugin.tabs));

export const titles = Object.assign(
  {},
  ...plugins.map((plugin) => plugin.titles),
);

export function addRoutes(map, key) {
  plugins.forEach((plugin) => plugin[key]?.call(map));
}
