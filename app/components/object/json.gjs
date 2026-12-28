import Component from '@glimmer/component';
import { service } from '@ember/service';
import ENV from 'junction/config/environment';
import CopyButton from '../ui/copy-button.gjs';
import TrayPage from '../tray/page.gjs';
import JsonView from './json-view.gjs';

const formatDate = (seconds) =>
  new Date(seconds * 1000).toLocaleString(undefined, {
    dateStyle: 'medium',
    timeStyle: 'medium',
  });

export default class ObjectJsonComponent extends Component {
  @service object;
  @service types;

  get track() {
    return this.types.json.modules[this.args.type];
  }

  get json() {
    return JSON.stringify(this.args.record.modules, null, '\t');
  }

  get url() {
    const { record, type } = this.args;
    return `${ENV.TribeENV.API_URL}/api.php/${type}/${record.id}`;
  }

  <template>
    <TrayPage @title={{this.object.titleOf @record}}>
      <:kind>{{this.track.name}}
        #{{@record.id}}, updated
        {{formatDate @record.modules.updated_on}}, created
        {{formatDate @record.modules.created_on}}</:kind>
      <:default><JsonView @modules={{@record.modules}} /></:default>
      <:foot>
        <CopyButton class="button" @text={{this.json}} @label="Copy JSON" />
        <CopyButton @text={{this.url}} @label="Copy API URL" />
      </:foot>
    </TrayPage>
  </template>
}
