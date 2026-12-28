import Modifier from 'ember-modifier';
import { untrack } from '@glimmer/validator';

export default class DidInsertModifier extends Modifier {
  installed = false;

  modify(element, [fn, ...args], named) {
    if (this.installed) return;
    this.installed = true;
    untrack(() => fn(element, args, named));
  }
}
