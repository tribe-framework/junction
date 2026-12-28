import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { get } from '@ember/helper';
import { on } from '@ember/modifier';
import Repeated from './repeated.gjs';

const INPUT_MODES = { password: 'text', number: 'numeric' };

export default class TextFieldComponent extends Component {
  @service object;

  get slug() {
    return this.args.field.input_slug;
  }

  get inputType() {
    const { input_type: type } = this.args.field;
    return type === 'number' ? 'text' : type;
  }

  get inputMode() {
    const { input_type: type } = this.args.field;
    return INPUT_MODES[type] ?? type;
  }

  get canGenerate() {
    return (
      this.args.field.input_primary &&
      !this.object.viaPublicForm &&
      !(this.args.values[this.slug] && this.args.id !== 'new')
    );
  }

  @action
  update(event) {
    this.args.onChange(this.slug, event.target.value);
  }

  @action
  async generate() {
    this.args.onChange(this.slug, await window.Passphrase.generate(36));
  }

  <template>
    {{#if @field.input_multiple}}
      <Repeated
        @field={{@field}}
        @values={{@values}}
        @inputType={{this.inputType}}
        @onChange={{@onChange}}
      />
    {{else}}
      <div class="inline">
        <input
          id={{@inputId}}
          type={{this.inputType}}
          class="field"
          autocomplete="off"
          inputmode={{this.inputMode}}
          min={{@field.input_min}}
          max={{@field.input_max}}
          value={{get @values @field.input_slug}}
          {{on "input" this.update}}
        />
        {{#if this.canGenerate}}
          <button
            type="button"
            class="text-button"
            {{on "click" this.generate}}
          >Generate</button>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
