import { modifier } from 'ember-modifier';
import Sortable from 'sortablejs';

export default modifier((element, [onOrder]) => {
  const sortable = new Sortable(element, {
    handle: '.drag-handle',
    draggable: '[data-slug]',
    dataIdAttr: 'data-slug',
    animation: 150,
    ghostClass: 'is-dragged',
    onUpdate: () => onOrder(sortable.toArray()),
  });
  return () => sortable.destroy();
});
