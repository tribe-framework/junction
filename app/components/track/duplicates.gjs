import Component from '@glimmer/component';
import { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn, get } from '@ember/helper';
import eq from 'ember-truth-helpers/helpers/eq';
import gt from 'ember-truth-helpers/helpers/gt';
import not from 'ember-truth-helpers/helpers/not';
import add from 'ember-math-helpers/helpers/add';
import cellText from '../../utils/cell-text.js';
import JsonView from '../object/json-view.gjs';
import AsyncButton from '../ui/async-button.gjs';
import TrackPage from './page.gjs';

export default class TrackDuplicatesComponent extends Component {
  @service object;
  @service store;
  @service track;

  @tracked selectedFields = [];

  @tracked duplicateGroups = [];

  @tracked hasScanned = false;

  @tracked scanning = false;

  @tracked expandedRecordId = null;

  @tracked currentPage = 0;
  pageSize = 5;

  get comparableModules() {
    const current = this.track.current;
    if (!current || !current.modules) return [];

    return current.modules.filter((m) => {
      return (
        m.input_type !== 'file_uploader' &&
        m.input_type !== 'single-file' &&
        m.input_type !== 'csv-file' &&
        m.input_type !== 'html-file' &&
        m.input_type !== 'md-file' &&
        m.input_type !== 'editorjs' &&
        m.var_type !== 'array' &&
        m.input_slug !== 'updated_on' &&
        m.input_slug !== 'created_on'
      );
    });
  }

  get totalDuplicateObjects() {
    return this.duplicateGroups.reduce((sum, group) => sum + group.length, 0);
  }

  get totalPages() {
    return Math.ceil(this.duplicateGroups.length / this.pageSize);
  }

  get paginatedGroups() {
    const start = this.currentPage * this.pageSize;
    return this.duplicateGroups.slice(start, start + this.pageSize);
  }

  get paginatedGroupOffset() {
    return this.currentPage * this.pageSize;
  }

  get hasPrevPage() {
    return this.currentPage > 0;
  }

  get hasNextPage() {
    return this.currentPage < this.totalPages - 1;
  }

  get noDuplicatesFound() {
    return this.hasScanned && this.duplicateGroups.length === 0;
  }

  get detailColspan() {
    return this.selectedFields.length + 2;
  }

  isFieldSelected = (slug) => {
    return this.selectedFields.includes(slug);
  };

  @action
  toggleField(slug) {
    if (this.selectedFields.includes(slug)) {
      this.selectedFields = this.selectedFields.filter((f) => f !== slug);
    } else {
      this.selectedFields = [...this.selectedFields, slug];
    }
    this.hasScanned = false;
    this.duplicateGroups = [];
    this.currentPage = 0;
  }

  @action
  selectAllFields() {
    this.selectedFields = this.comparableModules.map((m) => m.input_slug);
    this.hasScanned = false;
    this.duplicateGroups = [];
    this.currentPage = 0;
  }

  @action
  clearAllFields() {
    this.selectedFields = [];
    this.hasScanned = false;
    this.duplicateGroups = [];
    this.currentPage = 0;
  }

  @action
  async runScan() {
    if (this.selectedFields.length === 0) return;

    this.scanning = true;
    this.duplicateGroups = [];
    this.hasScanned = false;

    const allRecords = await this.store.query(this.track.slug, {
      sort: '-id',
      show_public_objects_only: false,
      page: { limit: -1, offset: 0 },
    });

    const snapshots = allRecords.map((record) => ({
      id: record.id,
      modules: Object.assign({}, record.modules),
    }));

    const groups = new Map();

    snapshots.forEach((snap) => {
      const fingerprint = this.selectedFields
        .map((slug) => {
          const val = snap.modules[slug];
          if (val === null || val === undefined) return '';
          if (typeof val === 'object') return JSON.stringify(val);
          return String(val).trim().toLowerCase();
        })
        .join('|||');

      if (!groups.has(fingerprint)) {
        groups.set(fingerprint, []);
      }
      groups.get(fingerprint).push(snap);
    });

    const dupes = [];
    groups.forEach((snaps) => {
      if (snaps.length > 1) {
        dupes.push(snaps);
      }
    });

    dupes.sort((a, b) => b.length - a.length);

    this.duplicateGroups = dupes;
    this.hasScanned = true;
    this.scanning = false;
    this.currentPage = 0;
  }

  @action
  toggleDetails(recordId) {
    this.expandedRecordId =
      this.expandedRecordId === recordId ? null : recordId;
  }

  @action
  async deleteRecord(snap) {
    const confirmed = window.confirm(
      `Delete ${this.track.current.name} #${snap.id}?`,
    );
    if (!confirmed) return;

    await this.object.remove(this.track.slug, [snap.id]);
    this.track.load();

    this.duplicateGroups = this.duplicateGroups
      .map((group) => group.filter((s) => s.id !== snap.id))
      .filter((group) => group.length > 1);

    if (this.expandedRecordId === snap.id) {
      this.expandedRecordId = null;
    }
  }

  @action
  prevPage() {
    if (this.hasPrevPage) this.currentPage -= 1;
  }

  @action
  nextPage() {
    if (this.hasNextPage) this.currentPage += 1;
  }

  <template>
    <TrackPage>
      <:default>
        <p>Choose the fields to compare. Records are duplicates when every
          chosen field matches exactly.</p>

        <div class="actions">
          <button
            type="button"
            class="text-button"
            {{on "click" this.selectAllFields}}
          >Select all</button>
          <button
            type="button"
            class="text-button"
            {{on "click" this.clearAllFields}}
          >Clear</button>
        </div>
        <div class="checks">
          {{#each this.comparableModules key="input_slug" as |field|}}
            <label class="check"><input
                type="checkbox"
                checked={{this.isFieldSelected field.input_slug}}
                {{on "change" (fn this.toggleField field.input_slug)}}
              />
              {{field.input_slug}}
              <span class="muted">{{if
                  field.input_primary
                  "primary"
                  field.input_type
                }}</span></label>
          {{else}}
            <p class="muted">This track has no fields that can be compared.</p>
          {{/each}}
        </div>

        <div aria-live="polite">
          {{#if this.scanning}}
            <p class="muted">Comparing every record</p>
          {{else if this.noDuplicatesFound}}
            <p class="notice">No duplicates found.</p>
          {{else if this.hasScanned}}
            <p class="notice">{{this.duplicateGroups.length}}
              {{if (eq this.duplicateGroups.length 1) "group" "groups"}}, with
              {{this.totalDuplicateObjects}}
              records.</p>
          {{/if}}
        </div>

        {{#each this.paginatedGroups as |group index|}}
          <section class="block">
            <h2 class="section-title">Group
              {{add (add index this.paginatedGroupOffset) 1}}
              <span class="muted">{{group.length}} records</span></h2>
            <div class="sheet-scroll">
              <table class="sheet">
                <thead>
                  <tr>
                    <th scope="col">ID</th>
                    {{#each this.selectedFields as |field|}}
                      <th scope="col">{{field}}</th>
                    {{/each}}
                    <th scope="col"><span
                        class="visually-hidden"
                      >Actions</span></th>
                  </tr>
                </thead>
                <tbody>
                  {{#each group key="id" as |snap|}}
                    <tr>
                      <th scope="row">{{snap.id}}</th>
                      {{#each this.selectedFields as |field|}}
                        <td><div class="sheet-cell">{{cellText
                              (get snap.modules field)
                            }}</div></td>
                      {{/each}}
                      <td class="sheet-buttons">
                        <button
                          type="button"
                          class="text-button"
                          aria-expanded="{{eq this.expandedRecordId snap.id}}"
                          {{on "click" (fn this.toggleDetails snap.id)}}
                        >JSON</button>
                        <button
                          type="button"
                          class="text-button danger"
                          {{on "click" (fn this.deleteRecord snap)}}
                        >Delete</button>
                      </td>
                    </tr>
                    {{#if (eq this.expandedRecordId snap.id)}}
                      <tr>
                        <td colspan={{this.detailColspan}}><JsonView
                            @modules={{snap.modules}}
                          /></td>
                      </tr>
                    {{/if}}
                  {{/each}}
                </tbody>
              </table>
            </div>
          </section>
        {{/each}}

        {{#if (gt this.totalPages 1)}}
          <div class="pager">
            <button
              type="button"
              class="text-button"
              disabled={{not this.hasPrevPage}}
              {{on "click" this.prevPage}}
            >Previous</button>
            <span class="muted">Page
              {{add this.currentPage 1}}
              of
              {{this.totalPages}}</span>
            <button
              type="button"
              class="text-button"
              disabled={{not this.hasNextPage}}
              {{on "click" this.nextPage}}
            >Next</button>
          </div>
        {{/if}}
      </:default>
      <:foot>
        <AsyncButton
          class="button"
          @onClick={{this.runScan}}
          @disabled={{eq this.selectedFields.length 0}}
        >Find duplicates</AsyncButton>
      </:foot>
    </TrackPage>
  </template>
}
