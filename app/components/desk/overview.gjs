import Component from '@glimmer/component';
import { service } from '@ember/service';
import Objects from './objects.gjs';
import Start from './start.gjs';
import UploadBox from './upload-box.gjs';
import Visitors from './visitors.gjs';

export default class DeskOverviewComponent extends Component {
  @service types;

  <template>
    <div class="desk-overview">
      <Visitors />
      <div>
        {{#if this.types.hasTracks}}
          <Objects />
        {{else}}
          <Start />
        {{/if}}
        <UploadBox />
      </div>
    </div>
  </template>
}
