import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array, fn } from '@ember/helper';
import { on } from '@ember/modifier';
import RowOptionsHook from '../hooks/row-options.gjs';
import Cell from './cell.gjs';
import RowActions from './row-actions.gjs';

export default class TrackTableRowComponent extends Component {
  @service object;
  @service track;

  get isSelected() {
    return this.track.selection.includes(this.args.object.id);
  }

  get canOpen() {
    const { readonly, editable } = this.args.track;
    return !readonly && editable !== false;
  }

  <template>
    <tr class={{if this.isSelected "sheet-selected"}}>
      <th scope="row" class="sheet-id">
        <label class="check"><input
            type="checkbox"
            checked={{this.isSelected}}
            {{on "change" (fn this.track.toggleSelected @object.id)}}
          />
          {{@object.id}}</label>
      </th>
      {{#each @fields key="input_slug" as |field|}}
        {{#if field.input_primary}}
          <td class="sheet-primary">
            <LinkTo
              @route={{if this.canOpen "desk.object" "desk.object-json"}}
              @models={{array @track.slug @object.id}}
              class="sheet-open"
            >{{this.object.titleOf @object}}</LinkTo>
            <span class="sheet-actions">
              <RowOptionsHook
                @object={{@object}}
                @type={{@track}}
                @module={{field}}
              />
              <RowActions
                @object={{@object}}
                @track={{@track}}
                @field={{field}}
              />
            </span>
          </td>
        {{else}}
          <td><div class="sheet-cell"><Cell
                @object={{@object}}
                @field={{field}}
              /></div></td>
        {{/if}}
      {{/each}}
    </tr>
  </template>
}
