import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array, fn } from '@ember/helper';
import { on } from '@ember/modifier';
import eq from 'ember-truth-helpers/helpers/eq';
import timeSince from '../../utils/time-since.js';

const TABS = [
  { slug: 'latest', title: 'Latest' },
  { slug: 'pending', title: 'For moderation' },
  { slug: 'draft', title: 'Drafts' },
  { slug: 'tracks', title: 'Tables' },
];

export default class DeskObjectsComponent extends Component {
  @service feed;
  @service object;
  @service track;
  @service types;

  constructor(owner, args) {
    super(owner, args);
    this.feed.load();
  }

  <template>
    <section aria-labelledby="objects-title">
      <div class="section-head">
        <h2 id="objects-title" class="section-title">Objects</h2>
        <LinkTo @route="desk.new-object" class="text-button link">New object</LinkTo>
      </div>

      <div class="choices" role="group" aria-label="Show objects">
        {{#each TABS as |tab|}}
          <button
            type="button"
            class="choice"
            aria-pressed="{{eq tab.slug this.feed.tab}}"
            {{on "click" (fn this.feed.show tab.slug)}}
          >{{tab.title}}</button>
        {{/each}}
      </div>

      {{#if (eq this.feed.tab "tracks")}}
        <div class="track-counts">
          {{#each this.types.tracks key="slug" as |track|}}
            <LinkTo @route="desk.track.index" @model={{track.slug}} class="row">
              <span class="row-title row-name">{{track.plural}}</span>
              <span class="muted">{{this.track.count track}}</span>
            </LinkTo>
          {{/each}}
        </div>
      {{else}}
        {{#each this.feed.records key="id" as |record|}}
          <LinkTo
            @route="desk.object"
            @models={{array record.modules.type record.id}}
            class="row"
            title={{record.modules.type}}
          >
            <span class="row-title">{{this.object.titleOf record}}</span>
            <span class="muted">{{timeSince record.modules.updated_on}}</span>
          </LinkTo>
        {{else}}
          {{#if this.feed.records}}
            <p class="muted row">Nothing here.</p>
          {{/if}}
        {{/each}}
      {{/if}}
    </section>
  </template>
}
