import { modifier } from 'ember-modifier';

export default modifier((handle, [onGrab]) => {
  handle.addEventListener('pointerdown', onGrab);
  return () => handle.removeEventListener('pointerdown', onGrab);
});
