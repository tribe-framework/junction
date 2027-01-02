const plugins = Object.values(
  import.meta.glob('../plugins/*.js', { eager: true, import: 'default' }),
);

export const tools = plugins.flatMap((plugin) => plugin.tools ?? []);

export const titles = Object.assign(
  {},
  ...plugins.map((plugin) => plugin.titles),
);

export function addRoutes(map, key) {
  plugins.forEach((plugin) => plugin[key]?.call(map));
}
