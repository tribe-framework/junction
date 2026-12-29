import ENV from 'junction/config/environment';

export const nameFromSlug = (slug) =>
  slug
    .split(/[-_]+/)
    .filter(Boolean)
    .map((word) => word[0].toUpperCase() + word.slice(1))
    .join(' ');

export default nameFromSlug(ENV.JUNCTION_SLUG || 'junction');
