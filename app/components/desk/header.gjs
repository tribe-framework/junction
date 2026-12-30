import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import junctionName from '../../utils/junction-name.js';
import Wordmark from '../logo/wordmark.gjs';
import UseWith from './use-with.gjs';

export default class DeskHeaderComponent extends Component {
  @service auth;
  @service lights;
  @service types;
  @service view;

  <template>
    <header class="gutter header">
      <LinkTo @route="desk.index" class="header-mark" aria-label={{junctionName}}>
        <Wordmark @width="140" @color="var(--ink)" />
      </LinkTo>
      <LinkTo @route="desk.settings" class="header-project text-button">
        {{this.types.webapp.name}}
      </LinkTo>
      <nav class="header-nav" aria-label="Project">
        <button
          type="button"
          class="text-button"
          {{on "click" this.view.toggle}}
        >{{if this.view.isOld "New view" "Old view"}}</button>
        <UseWith />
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
