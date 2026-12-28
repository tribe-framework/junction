import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array, fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import eq from 'ember-truth-helpers/helpers/eq';
import fileUrl from '../../helpers/file-url.js';
import CopyButton from '../ui/copy-button.gjs';
import UploadDropzone from '../uploads/dropzone.gjs';
import timeSince from '../../utils/time-since.js';

const TABS = [
  { slug: 'latest', title: 'Latest' },
  { slug: 'pending', title: 'For moderation' },
  { slug: 'draft', title: 'Drafts' },
  { slug: 'tracks', title: 'Tables' },
  { slug: 'uploads', title: 'Uploads', track: 'file_record' },
  { slug: 'trash', title: 'Trash', track: 'deleted_record' },
];

const toJson = (file) => JSON.stringify(file, null, '\t');

export default class DeskObjectsComponent extends Component {
  @service feed;
  @service object;
  @service track;
  @service types;

  @tracked uploaded = [];

  constructor(owner, args) {
    super(owner, args);
    this.feed.load();
  }

  get tabs() {
    const { modules } = this.types.json;
    return TABS.filter(({ track }) => !track || modules[track]);
  }

  get source() {
    return this.types.json.modules[this.feed.source];
  }

  get route() {
    const { source } = this;
    return source?.readonly || source?.editable === false
      ? 'desk.object-json'
      : 'desk.object';
  }

  typeOf = (record) => this.feed.source ?? record.modules.type;

  @action
  showUploaded(file) {
    this.uploaded = [file, ...this.uploaded];
  }

  <template>
    <section aria-labelledby="objects-title">
      <div class="section-head">
        <h2 id="objects-title" class="section-title">Records</h2>
        <UploadDropzone @name="desk-uploads" @onUpload={{this.showUploaded}} />
        <LinkTo @route="desk.new-object" class="text-button link">New record</LinkTo>
        {{#if this.uploaded.length}}
          <div class="uploaded">
            {{#each this.uploaded as |file|}}
              <div class="row">
                <span class="row-title">{{file.name}}</span>
                <CopyButton @text={{fileUrl file.url}} @label="Copy link" />
                <CopyButton @text={{toJson file}} @label="Copy JSON" />
              </div>
            {{/each}}
          </div>
        {{/if}}
      </div>

      <div class="choices" role="group" aria-label="Show records">
        {{#each this.tabs as |tab|}}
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
              <span class="row-title row-name">{{this.types.pluralOf
                  track
                }}</span>
              <span class="muted">{{this.track.count track}}</span>
            </LinkTo>
          {{/each}}
        </div>
      {{else}}
        {{#each this.feed.records key="id" as |record|}}
          <LinkTo
            @route={{this.route}}
            @models={{array (this.typeOf record) record.id}}
            class="row"
            title={{this.typeOf record}}
          >
            <span class="row-title">{{this.object.titleOf record}}</span>
            <span class="muted">{{timeSince record.modules.updated_on}}</span>
          </LinkTo>
        {{else}}
          {{#if this.feed.records}}
            <p class="muted row">Nothing here.</p>
          {{/if}}
        {{/each}}
        {{#if this.source}}
          <LinkTo
            @route="desk.track.index"
            @model={{this.feed.source}}
            class="text-button link"
          >{{if
              (eq this.feed.source "file_record")
              "View all uploads"
              "View all trash"
            }}</LinkTo>
        {{/if}}
      {{/if}}
    </section>
  </template>
}
