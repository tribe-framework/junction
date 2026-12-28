import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import Attribution from './attribution.gjs';
import BuildSites from './build-sites.gjs';
import Ring from './ring.gjs';
import ToolLinks from './tool-links.gjs';

export default class BuildComponent extends Component {
  @service tray;
  @service types;

  <template>
    <section class="gutter build" aria-label="Build">
      <button
        type="button"
        class="ring"
        aria-label={{if this.tray.isBuildOpen "Fold Build away" "Open Build"}}
        aria-expanded="{{this.tray.isBuildOpen}}"
        {{on "click" this.tray.toggleBuild}}
      ><Ring /></button>

      <div class="build-bar">
        <h2 class="build-title"><button
            type="button"
            class="text-button"
            {{on "click" this.tray.toggleBuild}}
          >Build</button></h2>
        <ToolLinks />
      </div>

      {{#if this.tray.isBuildOpen}}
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
      {{/if}}
    </section>
  </template>
}
