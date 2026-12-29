import Component from '@glimmer/component';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import { htmlSafe } from '@ember/template';
import grabbable from '../../modifiers/grabbable.js';
import not from 'ember-truth-helpers/helpers/not';

const STICK_DISTANCE = 10;

const focusWhenOpened = modifier((element, [isOpen]) => {
  if (isOpen) element.focus({ preventScroll: true });
});

export default class TrayShellComponent extends Component {
  @service tray;

  get style() {
    const { width } = this.tray;
    return width === null ? null : htmlSafe(`--tray-width: ${width}vw`);
  }

  grab = (event) => {
    if (event.button || !event.isPrimary) return;
    const handle = event.currentTarget;
    const startWidth = handle.closest('.tray').offsetWidth;
    const widthBefore = this.tray.width;
    const startX = event.clientX;
    const listeners = new AbortController();
    const { signal } = listeners;
    let width = null;

    const move = ({ clientX }) => {
      width = ((startWidth + startX - clientX) / window.innerWidth) * 100;
      width = Math.max(0, Math.min(100, width));
      this.tray.width = width;
    };

    const drop = () => {
      listeners.abort();
      if (width === null) return;
      if (width >= 100 - STICK_DISTANCE) this.tray.width = 100;
      else if (width <= STICK_DISTANCE)
        this.tray.close().catch(() => (this.tray.width = widthBefore));
    };

    handle.setPointerCapture(event.pointerId);
    handle.addEventListener('pointermove', move, { signal });
    handle.addEventListener('pointerup', drop, { signal });
    handle.addEventListener('pointercancel', drop, { signal });
  };

  <template>
    <aside
      class="ui tray"
      style={{this.style}}
      aria-label="Tray"
      tabindex="-1"
      hidden={{not this.tray.isOpen}}
      {{focusWhenOpened this.tray.isOpen}}
      {{on "click" this.tray.continueTrail capture=true}}
    >
      <div class="tray-edge" {{grabbable this.grab}}></div>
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
