import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import grabbable from '../../modifiers/grabbable.js';
import Attribution from './attribution.gjs';
import BuildSites from './build-sites.gjs';
import Ring from './ring.gjs';
import ToolLinks from './tool-links.gjs';

const OPEN_HEIGHT = 0.9;
const DRAG_START = 4;
const STICK_DISTANCE = 0.1;

export default class BuildComponent extends Component {
  @service tray;
  @service types;

  @tracked isPanelShown = this.tray.isBuildOpen;
  isDragged = false;

  get style() {
    return htmlSafe(`--lift: ${this.tray.buildLift}`);
  }

  get isPartlyOpen() {
    return this.tray.isBuildOpen && this.tray.buildLift < 1;
  }

  toggle = ({ currentTarget }) => {
    if (this.isDragged) return;
    this.settle(currentTarget.closest('.build'), this.tray.isBuildOpen ? 0 : 1);
  };

  settle = async (build, lift) => {
    if (lift) this.isPanelShown = true;
    this.tray.buildLift = lift;
    await new Promise(requestAnimationFrame);
    await Promise.allSettled(
      build.getAnimations().map(({ finished }) => finished),
    );
    if (
      !this.tray.isBuildOpen &&
      !build.hasAttribute('data-dragged') &&
      !build.getAnimations().length
    )
      this.isPanelShown = false;
  };

  grab = (event) => {
    if (event.button || !event.isPrimary) return;
    const handle = event.currentTarget;
    const build = handle.closest('.build');
    const travel = window.innerHeight * OPEN_HEIGHT - build.offsetHeight;
    const startY = event.clientY;
    const listeners = new AbortController();
    const { signal } = listeners;
    let startLift = 0;
    let lift = 0;

    const move = (next) => {
      if (!this.isDragged) {
        if (Math.abs(next.clientY - startY) < DRAG_START) return;
        const { transform } = getComputedStyle(build);
        startLift = -new DOMMatrix(transform).m42 / travel;
        this.isDragged = true;
        this.isPanelShown = true;
        build.toggleAttribute('data-dragged', true);
      }
      lift = startLift + (startY - next.clientY) / travel;
      lift = Math.max(0, Math.min(1, lift));
      this.tray.buildLift = lift;
    };

    const drop = () => {
      listeners.abort();
      if (!this.isDragged) return;
      const reach = (window.innerHeight * STICK_DISTANCE) / travel;
      if (lift <= reach) lift = 0;
      else if (lift >= 1 - reach) lift = 1;
      build.toggleAttribute('data-dragged', false);
      setTimeout(() => (this.isDragged = false));
      this.settle(build, lift);
    };

    handle.setPointerCapture(event.pointerId);
    handle.addEventListener('pointermove', move, { signal });
    handle.addEventListener('pointerup', drop, { signal });
    handle.addEventListener('pointercancel', drop, { signal });
  };

  <template>
    <section
      class="gutter build {{if this.isPartlyOpen 'build-partly-open'}}"
      style={{this.style}}
      aria-label="Build"
    >
      <div class="build-edge" {{grabbable this.grab}}></div>
      <button
        type="button"
        class="ring"
        aria-label={{if this.tray.isBuildOpen "Fold Build away" "Open Build"}}
        aria-expanded="{{this.tray.isBuildOpen}}"
        {{grabbable this.grab}}
        {{on "click" this.toggle}}
      ><Ring /></button>

      <div class="build-bar">
        <h2 class="build-title"><button
            type="button"
            class="text-button"
            {{on "click" this.toggle}}
          >Build</button></h2>
        <ToolLinks />
      </div>

      {{#if this.isPanelShown}}
        <div class="gutter build-panel">
          <div class="build-columns">
            <BuildSites />

            <section>
              <h3 class="label">Blueprint</h3>
              <div class="build-tracks">
                {{#each this.types.tracks key="slug" as |track|}}
                  <LinkTo
                    @route="desk.track.fields"
                    @model={{track.slug}}
                    class="text-button row-name"
                  >{{this.types.pluralOf track}}</LinkTo>
                {{/each}}
              </div>
              <LinkTo @route="desk.new-track" class="text-button link">New track</LinkTo>
            </section>
          </div>
          <Attribution />
        </div>
      {{/if}}
    </section>
  </template>
}
