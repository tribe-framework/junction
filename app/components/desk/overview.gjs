import Component from '@glimmer/component';
import { service } from '@ember/service';
import Objects from './objects.gjs';
import Start from './start.gjs';
import Visitors from './visitors.gjs';

export default class DeskOverviewComponent extends Component {
  @service tray;
  @service types;

  <template>
    {{#unless this.tray.isBuildOpen}}
      <div class="desk-overview">
        <Visitors />
        {{#if this.types.hasTracks}}
          <Objects />
        {{else}}
          <Start />
        {{/if}}
      </div>
    {{/unless}}
  </template>
}
