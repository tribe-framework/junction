import Component from '@glimmer/component';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import not from 'ember-truth-helpers/helpers/not';

const focusWhenOpened = modifier((element, [isOpen]) => {
  if (isOpen) element.focus({ preventScroll: true });
});

export default class TrayShellComponent extends Component {
  @service tray;

  <template>
    <aside
      class="ui tray {{if this.tray.isWide 'tray-wide'}}"
      aria-label="Tray"
      tabindex="-1"
      hidden={{not this.tray.isOpen}}
      {{focusWhenOpened this.tray.isOpen}}
      {{on "click" this.tray.continueTrail capture=true}}
    >
      <div class="tray-bar">
        <nav class="trail" aria-label="Trail">
          {{#each this.tray.crumbs key="key" as |crumb|}}
            {{#if crumb.isLast}}
              <span class="muted" aria-current="page">{{crumb.title}}</span>
            {{else}}
              <button
                type="button"
                class="text-button link"
                {{on "click" (fn this.tray.goTo crumb.url)}}
              >{{crumb.title}}</button>
              <span class="muted" aria-hidden="true">/</span>
            {{/if}}
          {{/each}}
        </nav>
        <button
          type="button"
          class="text-button tray-widen"
          aria-pressed="{{this.tray.isWide}}"
          {{on "click" this.tray.toggleWide}}
        >{{if this.tray.isWide "Narrow" "Full width"}}</button>
        <button
          type="button"
          class="text-button"
          {{on "click" this.tray.close}}
        >Close</button>
      </div>
      {{yield}}
    </aside>
  </template>
}
