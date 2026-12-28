import Component from '@glimmer/component';
import { action } from '@ember/object';
import { on } from '@ember/modifier';
import Repeated from './repeated.gjs';

export default class TextareaFieldComponent extends Component {
  get text() {
    const value = this.args.values[this.args.field.input_slug];
    return value && typeof value === 'object'
      ? JSON.stringify(value, null, 2)
      : value;
  }

  @action
  update(event) {
    this.args.onChange(this.args.field.input_slug, event.target.value);
  }

  <template>
    {{#if @field.input_multiple}}
      <Repeated
        @isTextarea={{true}}
        @field={{@field}}
        @values={{@values}}
        @onChange={{@onChange}}
      />
    {{else}}
      <textarea
        id={{@inputId}}
        class="field"
        rows="3"
        autocomplete="off"
        value={{this.text}}
        {{on "input" this.update}}
      ></textarea>
    {{/if}}
  </template>
}
