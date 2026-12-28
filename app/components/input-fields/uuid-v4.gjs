import Component from '@glimmer/component';
import { action } from '@ember/object';
import { get } from '@ember/helper';
import { on } from '@ember/modifier';
import { v4 as uuidv4 } from 'uuid';
import Repeated from './repeated.gjs';

export default class UuidV4FieldComponent extends Component {
  @action
  update(event) {
    this.args.onChange(this.args.field.input_slug, event.target.value);
  }

  @action
  generate() {
    this.args.onChange(this.args.field.input_slug, uuidv4());
  }

  <template>
    {{#if @field.input_multiple}}
      <Repeated
        @field={{@field}}
        @values={{@values}}
        @inputType="text"
        @onChange={{@onChange}}
      />
    {{else}}
      <div class="inline">
        <input
          id={{@inputId}}
          type="text"
          class="field"
          autocomplete="off"
          value={{get @values @field.input_slug}}
          {{on "input" this.update}}
        />
        <button
          type="button"
          class="text-button"
          {{on "click" this.generate}}
        >Generate</button>
      </div>
    {{/if}}
  </template>
}
