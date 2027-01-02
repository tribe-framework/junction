import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { htmlSafe } from '@ember/template';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { array, fn } from '@ember/helper';
import and from 'ember-truth-helpers/helpers/and';
import eq from 'ember-truth-helpers/helpers/eq';
import not from 'ember-truth-helpers/helpers/not';
import fileUrl from '../../helpers/file-url.js';
import SearchGroup from './search-group.gjs';
import { indexParts } from '../../utils/plugins.js';

const PER_PAGE = 10;

const day = (seconds) =>
  seconds
    ? new Date(seconds * 1000).toLocaleDateString(undefined, {
        year: 'numeric',
        month: 'short',
        day: 'numeric',
      })
    : '';

const privacyOf = (hit) => hit.content_privacy || 'privacy not set';

export default class DeskSearchComponent extends Component {
  @service code;
  @service object;
  @service router;
  @service tools;
  @service track;
  @service types;

  @tracked query = this.args.query ?? '';
  @tracked groups = null;
  @tracked index = null;
  @tracked isLoading = false;
  @tracked errorMessage = null;
  request = 0;

  constructor(owner, args) {
    super(owner, args);
    if (this.query.trim()) this.load();
    this.stopListening = this.object.onChange(() => this.load());
  }

  willDestroy() {
    super.willDestroy(...arguments);
    clearTimeout(this.timer);
    this.stopListening();
    this.request++;
  }

  get matchingTracks() {
    const query = this.query.trim().toLowerCase();
    return this.types.tracks.filter((track) =>
      this.types.pluralOf(track).toLowerCase().includes(query),
    );
  }

  get matchingTools() {
    const query = this.query.trim().toLowerCase();
    return this.tools.all.filter(({ title }) =>
      title.toLowerCase().includes(query),
    );
  }

  get hasResults() {
    if (this.groups) return true;
    return Boolean(
      this.errorMessage &&
      this.query.trim() &&
      (this.matchingTracks.length || this.matchingTools.length),
    );
  }

  get records() {
    return this.groups?.records;
  }

  get files() {
    return this.groups?.files;
  }

  get applications() {
    return this.groups?.applications;
  }

  get notice() {
    if (!this.index?.running)
      return 'The search indexer is not running, so results can be out of date. Run docker compose up -d on the host.';
    if (this.index.error) return this.index.error;
    const count = this.index.files_waiting;
    if (count === 1)
      return '1 file is still being read, so its text may be missing here.';
    return count
      ? `${count} files are still being read, so their text may be missing here.`
      : null;
  }

  canEdit = (application) => application !== 'junction';

  urlFor(query, options = {}) {
    const params = new URLSearchParams({ q: query, per_page: PER_PAGE });
    if (this.args.publicOnly) params.set('public', '1');
    Object.entries(options).forEach(([key, value]) => params.set(key, value));
    return `search.php?${params}`;
  }

  report(data) {
    if (data.success) return true;
    this.errorMessage =
      data.errors?.[0]?.detail ?? data.error_message ?? 'The search failed.';
    return false;
  }

  withPage({ found, hits }, page, earlier = []) {
    const all = [...earlier, ...hits];
    return { found, hits: all, page, hasMore: page * PER_PAGE < found };
  }

  @action
  search() {
    clearTimeout(this.timer);
    this.args.onQuery(this.query.trim());
    return this.load();
  }

  async load() {
    const query = this.query.trim();
    const request = ++this.request;
    this.errorMessage = null;
    if (!query) {
      this.groups = null;
      this.isLoading = false;
      return;
    }
    this.isLoading = true;
    const data = await this.code.request(this.urlFor(query));
    if (request !== this.request) return;
    this.isLoading = false;
    if (!this.report(data)) {
      this.groups = null;
      return;
    }
    this.index = data.index;
    this.groups = Object.fromEntries(
      Object.entries(data.groups).map(([name, group]) => [
        name,
        this.withPage(group, 1),
      ]),
    );
  }

  @action
  async more(name) {
    const { request } = this;
    const group = this.groups[name];
    const page = group.page + 1;
    this.groups = { ...this.groups, [name]: { ...group, isLoading: true } };
    const data = await this.code.request(
      this.urlFor(this.query.trim(), { group: name, page }),
    );
    if (request !== this.request) return;
    this.groups = {
      ...this.groups,
      [name]: this.report(data)
        ? this.withPage(data.groups[name], page, group.hits)
        : group,
    };
  }

  @action
  updateQuery(event) {
    this.query = event.target.value;
    this.request++;
    clearTimeout(this.timer);
    this.timer = setTimeout(this.search, 300);
  }

  @action
  clear() {
    this.query = '';
    this.search();
  }

  @action
  togglePublic() {
    this.args.onTogglePublic();
    this.search();
  }

  @action
  submit(event) {
    event.preventDefault();
    this.search();
  }

  @action
  openCode(hit, line, event) {
    this.code.target = {
      workspace: hit.application,
      path: hit.file,
      line,
      query: event.currentTarget.querySelector('mark')?.textContent ?? '',
    };
    this.router.transitionTo('code', hit.application);
  }

  <template>
    <div class="desk-ask">
      <div>
        <form class="ask ask-search" role="search" {{on "submit" this.submit}}>
          <label class="visually-hidden" for="search">Find anything in your
            archive</label>
          <input
            id="search"
            type="search"
            class="ask-input"
            placeholder="Find anything in your archive"
            maxlength="200"
            autocomplete="off"
            value={{this.query}}
            {{on "input" this.updateQuery}}
          />
          {{#if this.query}}
            <button
              type="button"
              class="text-button"
              {{on "click" this.clear}}
            >Clear</button>
          {{/if}}
        </form>

        <div class="search-options">
          <button
            type="button"
            class="choice"
            aria-pressed="{{@publicOnly}}"
            {{on "click" this.togglePublic}}
          >Public only</button>
          <span class="muted">{{if
              @publicOnly
              "Only results that a visitor could find are shown. Application code is never public."
              "Put words in double quotes to find them in that exact order."
            }}</span>
        </div>
      </div>
      {{#each indexParts as |Part|}}
        <Part />
      {{/each}}
    </div>

    <div aria-live="polite">
      {{#if this.errorMessage}}
        <p class="notice notice-danger">{{this.errorMessage}}</p>
      {{/if}}
      {{#if (and this.groups this.notice)}}
        <p class="notice">{{this.notice}}</p>
      {{/if}}
      {{#if (and this.isLoading (not this.groups))}}
        <p class="muted">Searching</p>
      {{/if}}
    </div>

    {{#if this.hasResults}}
      <div class="search-results {{if this.isLoading 'is-stale'}}">
        {{#if this.groups}}
          <SearchGroup
            @name="records"
            @title="Records"
            @group={{this.records}}
            @onMore={{this.more}}
            as |hits|
          >
            {{#each hits key="id" as |hit|}}
              <LinkTo
                @route="desk.object"
                @models={{array hit.type hit.id}}
                class="hit"
              >
                <span class="row-title">{{htmlSafe hit.title}}</span>
                {{#each hit.fields key="name" as |field|}}
                  <span class="hit-line">{{field.label}}:
                    {{htmlSafe field.text}}</span>
                {{/each}}
                <span class="muted">{{hit.type_name}}
                  #{{hit.id}},
                  {{privacyOf hit}},
                  {{day hit.updated_on}}</span>
              </LinkTo>
            {{/each}}
          </SearchGroup>

          <SearchGroup
            @name="files"
            @title="Uploads"
            @group={{this.files}}
            @onMore={{this.more}}
            as |hits|
          >
            {{#each hits key="path" as |hit|}}
              <a
                class="hit"
                href={{fileUrl hit.url}}
                target="_blank"
                rel="noopener noreferrer"
              >
                <span class="row-title">{{htmlSafe hit.path_html}}</span>
                {{#each hit.matches as |match|}}
                  <span class="hit-line">{{htmlSafe match}}</span>
                {{/each}}
                {{#unless @publicOnly}}
                  <span class="muted">{{privacyOf hit}}{{#if
                      (and hit.public (eq hit.content_privacy "private"))
                    }}, linked to a public record{{/if}}</span>
                {{/unless}}
              </a>
            {{/each}}
          </SearchGroup>

          {{#if this.applications}}
            <SearchGroup
              @name="applications"
              @title="Code"
              @group={{this.applications}}
              @onMore={{this.more}}
              as |hits|
            >
              {{#each hits key="path" as |hit|}}
                <div class="hit hit-code">
                  <button
                    type="button"
                    class="row-title"
                    disabled={{not (this.canEdit hit.application)}}
                    {{on "click" (fn this.openCode hit null)}}
                  >{{htmlSafe hit.path_html}}</button>
                  {{#each hit.matches key="line" as |match|}}
                    <button
                      type="button"
                      class="hit-line"
                      disabled={{not (this.canEdit hit.application)}}
                      {{on "click" (fn this.openCode hit match.line)}}
                    ><span class="muted">{{match.line}}</span>
                      {{htmlSafe match.text}}</button>
                  {{/each}}
                </div>
              {{/each}}
            </SearchGroup>
          {{/if}}
        {{/if}}

        {{#if this.matchingTracks}}
          <section aria-label="Tables">
            <h3 class="label">Tables</h3>
            {{#each this.matchingTracks key="slug" as |track|}}
              <LinkTo
                @route="desk.track.index"
                @model={{track.slug}}
                class="row"
              >
                <span class="row-title row-name">{{this.types.pluralOf
                    track
                  }}</span>
                <span class="muted">{{this.track.count track}}</span>
              </LinkTo>
            {{/each}}
          </section>
        {{/if}}

        {{#if this.matchingTools}}
          <section aria-label="Build">
            <h3 class="label">Build</h3>
            {{#each this.matchingTools key="title" as |tool|}}
              {{#if tool.track}}
                <LinkTo @route={{tool.route}} @model={{tool.track}} class="row">
                  <span class="row-title">{{tool.title}}</span>
                </LinkTo>
              {{else}}
                <LinkTo @route={{tool.route}} class="row">
                  <span class="row-title">{{tool.title}}</span>
                </LinkTo>
              {{/if}}
            {{/each}}
          </section>
        {{/if}}
      </div>
    {{else}}
      {{yield}}
    {{/if}}
  </template>
}
