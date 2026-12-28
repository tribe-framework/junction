import Component from '@glimmer/component';
import { action } from '@ember/object';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import or from 'ember-truth-helpers/helpers/or';

export default class AsyncButtonComponent extends Component {
  @tracked isWorking = false;

  @action
  async run() {
    this.isWorking = true;
    try {
      await this.args.onClick();
    } catch (error) {
      alert(error.message || 'The request failed.');
    } finally {
      if (!this.isDestroying) this.isWorking = false;
    }
  }

  <template>
    <button
      type="button"
      disabled={{or this.isWorking @disabled}}
      aria-busy="{{this.isWorking}}"
      ...attributes
      {{on "click" this.run}}
    >{{yield}}</button>
  </template>
}
