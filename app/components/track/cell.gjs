import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array } from '@ember/helper';
import cellText, { linkKeys } from '../../utils/cell-text.js';

export default class TrackCellComponent extends Component {
  @service object;
  @service types;

  get value() {
    return this.args.object.modules[this.args.field.input_slug];
  }

  get linkedType() {
    return this.types.linkedTypeOf(this.args.field);
  }

  get links() {
    const { linkedType } = this;
    return linkKeys(this.value).map((key) => {
      const record = this.object.peek(linkedType, key);
      return {
        id: record?.id ?? key,
        title: record ? this.object.titleOf(record) : key,
      };
    });
  }

  <template>
    {{#if this.linkedType}}
      {{#each this.links key="id" as |link|}}
        <LinkTo
          @route="desk.object"
          @models={{array this.linkedType link.id}}
          class="sheet-link"
        >{{link.title}}</LinkTo>
      {{/each}}
    {{else}}
      {{cellText this.value}}
    {{/if}}
  </template>
}
