import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import ReorderList from '../ui/reorder-list.gjs';
import TrayPage from '../tray/page.gjs';

export default class BlueprintOverviewComponent extends Component {
  @service blueprints;
  @service types;

  linksOf = (track) => {
    const linked = track.modules
      .map((field) => this.types.json.modules[this.types.linkedTypeOf(field)])
      .filter(Boolean)
      .map(({ plural }) => plural);
    return [...new Set(linked)].join(', ');
  };

  @action
  reorder(slugs) {
    return this.types.reorder(slugs);
  }

  <template>
    <TrayPage @kind="Every track in this project" @title="Blueprint">
      <:default>
        <ReorderList @onSave={{this.reorder}}>
          {{#each this.types.tracks key="slug" as |track|}}
            <div class="row row-line" data-slug={{track.slug}}>
              <span
                class="drag-handle"
                title="Drag to reorder"
                aria-hidden="true"
              ></span>
              <LinkTo
                @route="desk.track.fields"
                @model={{track.slug}}
                class="row-title row-name"
              >{{this.types.pluralOf track}}</LinkTo>
              <span class="muted">{{this.linksOf track}}</span>
              <LinkTo
                @route="desk.track.index"
                @model={{track.slug}}
                class="text-button link"
              >Table</LinkTo>
            </div>
          {{else}}
            <p class="muted">No tracks yet.</p>
          {{/each}}
        </ReorderList>

        <section class="block">
          <div class="block-head">
            <h2 class="section-title">Saved blueprints</h2>
            <LinkTo
              @route="desk.track.index"
              @model="blueprint_record"
              class="text-button link"
            >View all</LinkTo>
          </div>
          {{#each this.blueprints.myBlueprints key="id" as |blueprint|}}
            <div class="row row-line">
              <span class="row-title">{{blueprint.modules.title}}</span>
              <button
                type="button"
                class="text-button"
                {{on "click" (fn this.blueprints.download blueprint)}}
              >Download</button>
              <button
                type="button"
                class="text-button link"
                {{on "click" (fn this.blueprints.changeBlueprint blueprint)}}
              >Use</button>
            </div>
          {{else}}
            <p class="muted">No saved blueprints.</p>
          {{/each}}
        </section>
      </:default>
      <:foot>
        <LinkTo @route="desk.new-track" class="button">New track</LinkTo>
        <LinkTo @route="desk.paste-blueprint" class="text-button">Paste</LinkTo>
        <button
          type="button"
          class="text-button"
          {{on "click" this.blueprints.downloadCurrent}}
        >Download</button>
        <button
          type="button"
          class="text-button"
          {{on "click" this.blueprints.downloadSimplified}}
        >Download simplified</button>
        <button
          type="button"
          class="text-button danger"
          {{on "click" this.blueprints.clearBlueprint}}
        >Reset</button>
      </:foot>
    </TrayPage>
  </template>
}
