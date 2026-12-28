import Component from '@glimmer/component';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { service } from '@ember/service';

export default class TrackTableHeadComponent extends Component {
  @service track;

  sortOf = (slug) => {
    const { sort } = this.track.view;
    if (sort === slug) return 'ascending';
    return sort === `-${slug}` ? 'descending' : 'none';
  };

  markOf = (slug) =>
    ({ ascending: '↑', descending: '↓' })[this.sortOf(slug)] ?? '';

  <template>
    <thead>
      <tr>
        <th scope="col" class="sheet-id" aria-sort={{this.sortOf "id"}}>
          <button type="button" {{on "click" (fn this.track.sortBy "id")}}>ID
            {{this.markOf "id"}}</button>
        </th>
        {{#each @fields key="input_slug" as |field|}}
          <th
            scope="col"
            class={{if field.input_primary "sheet-primary"}}
            aria-sort={{this.sortOf field.input_slug}}
          >
            {{#if field.list_sortable}}
              <button
                type="button"
                {{on "click" (fn this.track.sortBy field.input_slug)}}
              >{{field.input_slug}} {{this.markOf field.input_slug}}</button>
            {{else}}
              {{field.input_slug}}
            {{/if}}
          </th>
        {{/each}}
      </tr>
    </thead>
  </template>
}
