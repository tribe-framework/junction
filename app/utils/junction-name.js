import ENV from 'junction/config/environment';

export default (ENV.JUNCTION_SLUG || 'junction')
  .split(/[-_]+/)
  .filter(Boolean)
  .map((word) => word[0].toUpperCase() + word.slice(1))
  .join(' ');
