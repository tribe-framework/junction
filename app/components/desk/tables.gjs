import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';

export default class DeskTablesComponent extends Component {
  @service types;

  <template>
    <nav class="actions" aria-label="Tables">
      {{#each this.types.tracks key="slug" as |track|}}
        <LinkTo
          @route="desk.track.index"
          @model={{track.slug}}
          class="button button-quiet"
        ><span class="row-name">{{this.types.pluralOf track}}</span></LinkTo>
      {{/each}}
    </nav>
  </template>
}
