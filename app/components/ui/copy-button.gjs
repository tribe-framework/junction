import Component from '@glimmer/component';
import { action } from '@ember/object';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';

export default class CopyButtonComponent extends Component {
  @tracked isCopied = false;

  willDestroy() {
    super.willDestroy(...arguments);
    clearTimeout(this.timer);
  }

  @action
  async copy() {
    await navigator.clipboard.writeText(this.args.text);
    this.isCopied = true;
    clearTimeout(this.timer);
    this.timer = setTimeout(() => (this.isCopied = false), 2000);
  }

  <template>
    <button
      type="button"
      class="text-button"
      ...attributes
      {{on "click" this.copy}}
    >
      {{if this.isCopied "Copied" @label}}
    </button>
  </template>
}
