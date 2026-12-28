import Component from '@glimmer/component';
import { service } from '@ember/service';
import { concat, fn } from '@ember/helper';
import { on } from '@ember/modifier';
import Setting from '../tray/setting.gjs';

export default class FieldOptionsComponent extends Component {
  @service field;

  <template>
    <Setting
      @name="Options"
      @help="An option without a value takes its value from its title."
    >
      {{#each this.field.options key="@identity" as |option index|}}
        <div class="inline">
          <input
            type="text"
            class="field"
            placeholder="Title"
            aria-label={{concat "Title of option " index}}
            value={{option.title}}
            {{on "input" (fn this.field.changeOption index "title")}}
          />
          <input
            type="text"
            class="field"
            placeholder="Value"
            aria-label={{concat "Value of option " index}}
            value={{option.slug}}
            {{on "input" (fn this.field.changeOption index "slug")}}
          />
          <button
            type="button"
            class="text-button danger"
            {{on "click" (fn this.field.removeOption index)}}
          >Remove</button>
        </div>
      {{/each}}
      <button
        type="button"
        class="text-button link"
        {{on "click" this.field.addOption}}
      >Add an option</button>
    </Setting>
  </template>
}
