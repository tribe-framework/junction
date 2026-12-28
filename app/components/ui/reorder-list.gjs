import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import sortable from '../../modifiers/sortable.js';
import AsyncButton from './async-button.gjs';

export default class ReorderListComponent extends Component {
  @service tray;

  @tracked order = null;
  @tracked version = [0];

  get isMoved() {
    return this.order !== null;
  }

  @action
  move(order) {
    this.order = order;
    this.tray.markUnsaved();
  }

  finish() {
    this.order = null;
    this.version = [this.version[0] + 1];
    this.tray.markSaved();
  }

  @action
  async save() {
    await this.args.onSave(this.order);
    this.finish();
  }

  @action
  ignore() {
    this.finish();
  }

  <template>
    {{#each this.version key="@identity"}}
      <div {{sortable this.move}}>{{yield}}</div>
    {{/each}}
    {{#if this.isMoved}}
      <div class="notice actions" role="status">
        <span>The order has changed.</span>
        <AsyncButton class="button" @onClick={{this.save}}>Save the order</AsyncButton>
        <button type="button" class="text-button" {{on "click" this.ignore}}>Do
          not save</button>
      </div>
    {{/if}}
  </template>
}
