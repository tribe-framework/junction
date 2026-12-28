import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import junctionName from '../../utils/junction-name.js';
import Full from '../logo/full.gjs';

export default class DeskHeaderComponent extends Component {
  @service auth;
  @service lights;
  @service types;

  <template>
    <header class="gutter header">
      <LinkTo @route="desk.index" class="header-mark" aria-label={{junctionName}}>
        <Full @width="160" />
      </LinkTo>
      <LinkTo @route="desk.settings" class="header-project text-button">
        {{this.types.webapp.name}}
      </LinkTo>
      <nav class="header-nav" aria-label="Project">
        <button
          type="button"
          class="text-button"
          aria-pressed="{{this.lights.isDim}}"
          {{on "click" this.lights.toggle}}
        >{{if this.lights.isDim "Lights on" "Dim"}}</button>
        <button
          type="button"
          class="text-button"
          {{on "click" this.auth.logout}}
        >Log out</button>
      </nav>
    </header>
  </template>
}
