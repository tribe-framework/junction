import Component from '@glimmer/component';
import { service } from '@ember/service';
import TrayPage from '../tray/page.gjs';
import TrackTabs from './tabs.gjs';

export default class TrackPageComponent extends Component {
  @service track;
  @service types;

  <template>
    <TrayPage
      @kind={{this.track.current.description}}
      @title={{this.types.pluralOf this.track.current}}
      @isSheet={{@isSheet}}
      @isGuarded={{@isGuarded}}
      @hasFoot={{has-block "foot"}}
    >
      <:tabs><TrackTabs /></:tabs>
      <:default>{{yield}}</:default>
      <:foot>{{yield to="foot"}}</:foot>
    </TrayPage>
  </template>
}
