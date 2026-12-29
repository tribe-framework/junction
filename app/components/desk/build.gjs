import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';
import Attribution from './attribution.gjs';
import BuildSites from './build-sites.gjs';
import Ring from './ring.gjs';
import ToolLinks from './tool-links.gjs';

const OPEN_HEIGHT = 0.9;
const DRAG_START = 4;
const FLICK_SPEED = 0.5;
const FLICK_PAUSE = 100;

const grabbable = modifier((handle, [onGrab]) => {
  handle.addEventListener('pointerdown', onGrab);
  return () => handle.removeEventListener('pointerdown', onGrab);
});

export default class BuildComponent extends Component {
  @service tray;
  @service types;

  @tracked isPanelShown = this.tray.isBuildOpen;
  isDragged = false;

  toggle = ({ currentTarget }) => {
    if (this.isDragged) return;
    this.settle(currentTarget.closest('.build'), !this.tray.isBuildOpen);
  };

  settle = async (build, isOpen) => {
    if (isOpen) this.isPanelShown = true;
    if (isOpen !== this.tray.isBuildOpen) this.tray.toggleBuild();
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
    let speed = 0;
    let last = event;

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
      build.style.setProperty('--lift', lift);
      speed =
        (last.clientY - next.clientY) /
        Math.max(1, next.timeStamp - last.timeStamp);
      last = next;
    };

    const drop = ({ timeStamp }) => {
      listeners.abort();
      if (!this.isDragged) return;
      const isFlicked =
        Math.abs(speed) > FLICK_SPEED &&
        timeStamp - last.timeStamp < FLICK_PAUSE;
      build.toggleAttribute('data-dragged', false);
      build.style.removeProperty('--lift');
      setTimeout(() => (this.isDragged = false));
      this.settle(build, isFlicked ? speed > 0 : lift > 0.5);
    };

    handle.setPointerCapture(event.pointerId);
    handle.addEventListener('pointermove', move, { signal });
    handle.addEventListener('pointerup', drop, { signal });
    handle.addEventListener('pointercancel', drop, { signal });
  };

  <template>
    <section
      class="gutter build {{if this.tray.isBuildOpen 'build-open'}}"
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
