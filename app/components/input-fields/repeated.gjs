import Component from '@glimmer/component';
import { action } from '@ember/object';
import { concat, fn, get } from '@ember/helper';
import { on } from '@ember/modifier';

const removeAt = (list, index) => list.filter((_, other) => other !== index);

export default class RepeatedFieldComponent extends Component {
  get slug() {
    return this.args.field.input_slug;
  }

  get list() {
    return this.args.values[this.slug];
  }

  @action
  update(index, event) {
    this.list[index] = event.target.value;
  }

  @action
  add() {
    this.args.onChange(this.slug, [...this.list, '']);
  }

  @action
  remove(index) {
    this.args.onChange(this.slug, removeAt(this.list, index));
  }

  <template>
    {{#each (get @values @field.input_slug) as |value index|}}
      <div class="inline">
        {{#if @isTextarea}}
          <textarea
            class="field"
            rows="3"
            aria-label={{concat @field.input_slug " " index}}
            value={{value}}
            {{on "input" (fn this.update index)}}
          ></textarea>
        {{else}}
          <input
            type={{@inputType}}
            class="field"
            autocomplete="off"
            min={{@field.input_min}}
            max={{@field.input_max}}
            aria-label={{concat @field.input_slug " " index}}
            value={{value}}
            {{on "input" (fn this.update index)}}
          />
        {{/if}}
        <button
          type="button"
          class="text-button danger"
          {{on "click" (fn this.remove index)}}
        >Remove</button>
      </div>
    {{/each}}
    <button type="button" class="text-button link" {{on "click" this.add}}>Add
      another</button>
  </template>
}
