import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import Wordmark from '../logo/wordmark.gjs';

export default class DeskHeaderComponent extends Component {
  @service auth;
  @service lights;
  @service types;

  <template>
    <header class="gutter header">
      <LinkTo @route="desk.index" class="header-mark" aria-label="Junction">
        <Wordmark @width="140" @color="var(--ink)" />
      </LinkTo>
      <LinkTo @route="desk.settings" class="header-project text-button">
        {{this.types.webapp.name}}
      </LinkTo>
      {{yield}}
      <nav class="header-nav" aria-label="Project">
        <LinkTo @route="desk.docs" class="text-button">Docs</LinkTo>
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
