import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';

export default class StartComponent extends Component {
  @service blueprints;
  @service types;

  <template>
    <section aria-labelledby="start-title">
      <div class="section-head">
        <h2 id="start-title" class="section-title">Start here</h2>
        <div class="choices">
          {{#if this.types.json.modules.file_record}}
            <LinkTo
              @route="desk.track.index"
              @model="file_record"
              class="choice"
            >Uploads</LinkTo>
          {{/if}}
          {{#if this.types.json.modules.deleted_record}}
            <LinkTo
              @route="desk.track.index"
              @model="deleted_record"
              class="choice"
            >Trash</LinkTo>
          {{/if}}
        </div>
      </div>
      <p class="muted">A track holds one kind of record, for example articles.
        Add a track yourself, paste a blueprint, or use a saved blueprint.</p>
      <div class="actions">
        <LinkTo @route="desk.new-track" class="button">New track</LinkTo>
        <LinkTo @route="desk.paste-blueprint" class="button button-quiet">Paste
          a blueprint</LinkTo>
      </div>
      {{#if this.blueprints.myBlueprints.length}}
        <h3 class="label">Saved blueprints</h3>
        {{#each this.blueprints.myBlueprints key="id" as |blueprint|}}
          <button
            type="button"
            class="row"
            {{on "click" (fn this.blueprints.changeBlueprint blueprint)}}
          >
            <span class="row-title">{{blueprint.modules.title}}</span>
            <span class="muted">Use</span>
          </button>
        {{/each}}
        <button
          type="button"
          class="text-button"
          {{on "click" this.blueprints.clearBlueprint}}
        >Reset the blueprint</button>
      {{/if}}
    </section>
  </template>
}
