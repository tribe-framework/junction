import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { htmlSafe } from '@ember/template';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { Modal } from 'bootstrap';
import eq from 'ember-truth-helpers/helpers/eq';
import didInsert from '../../modifiers/did-insert.js';
import fileUrl from '../../helpers/file-url.js';
import Group from './group.gjs';

const PER_PAGE = 10;

const focus = (element) => element.focus();

const day = (seconds) =>
  seconds
    ? new Date(seconds * 1000).toLocaleDateString(undefined, {
        year: 'numeric',
        month: 'short',
        day: 'numeric',
      })
    : '';

const badge = (privacy) =>
  ({ public: 'success', private: 'light' })[privacy] ?? 'warning';

export default class SearchComponent extends Component {
  @service code;
  @service object;
  @service router;
  @service store;
  @service type;
  @service types;

  @tracked query = this.args.query ?? '';
  @tracked publicOnly = this.args.publicOnly === true;
  @tracked groups = null;
  @tracked index = null;
  @tracked isLoading = false;
  @tracked errorMessage = null;
  request = 0;

  constructor(owner, args) {
    super(owner, args);
    if (this.query.trim()) this.load();
  }

  willDestroy() {
    super.willDestroy(...arguments);
    clearTimeout(this.timer);
    this.request++;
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
    if (this.publicOnly) params.set('public', '1');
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
    this.args.onSearch?.(this.query.trim(), this.publicOnly);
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
  submit(event) {
    event.preventDefault();
    this.search();
  }

  @action
  togglePublic() {
    this.publicOnly = !this.publicOnly;
    this.search();
  }

  @action
  async openRecord(hit) {
    this.errorMessage = null;
    const type = this.types.json.modules[hit.type];
    let record;
    try {
      record = await this.store.findRecord(hit.type, String(hit.id), {
        reload: true,
      });
    } catch {
      this.errorMessage = `${hit.type} #${hit.id} could not be opened.`;
      return;
    }
    if (this.isDestroying) return;
    this.type.currentType = type;
    this.object.reloadingVars = true;
    this.object.activateCurrentObject(record);
    this.object.currentType = type;
    this.object.reloadingVars = false;
    const element = document.getElementById('editObjectModal');
    element.addEventListener(
      'hidden.bs.modal',
      () => {
        if (!this.isDestroying) this.search();
      },
      { once: true },
    );
    new Modal(element, {}).show();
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
    <form class='mt-5' role='search' {{on 'submit' this.submit}}>
      <div class='d-flex flex-wrap gap-2'>
        <input
          type='search'
          class='form-control form-control-lg flex-grow-1 w-auto'
          placeholder='Search records, uploads and applications'
          aria-label='Search'
          maxlength='200'
          autocomplete='off'
          value={{this.query}}
          {{on 'input' this.updateQuery}}
          {{didInsert focus}}
        />
        <button type='submit' class='btn btn-lg btn-primary'>Search</button>
        <button
          type='button'
          class='btn btn-lg
            {{if this.publicOnly "btn-success" "btn-outline-success"}}'
          aria-pressed='{{this.publicOnly}}'
          {{on 'click' this.togglePublic}}
        >Public only{{if this.publicOnly ': on'}}</button>
      </div>
      <p class='small text-body-secondary mt-2 mb-0'>
        {{#if this.publicOnly}}
          Only results that a visitor could find are shown. Application code is
          never public.
        {{else}}
          Put words in double quotes to find them in that exact order.
        {{/if}}
      </p>
    </form>

    <div aria-live='polite'>
      {{#if this.errorMessage}}
        <div class='alert alert-danger mt-4 mb-0'>{{this.errorMessage}}</div>
      {{/if}}
      {{#if this.groups}}
        {{#if this.notice}}
          <div class='alert alert-warning mt-4 mb-0'>{{this.notice}}</div>
        {{/if}}
      {{else if this.isLoading}}
        <div class='spinner-border text-primary mt-5' role='status'>
          <span class='visually-hidden'>Loading...</span>
        </div>
      {{/if}}
    </div>

    {{#if this.groups}}
      <div class='pb-5 {{if this.isLoading "opacity-50"}}'>
        <Group
          @name='records'
          @title='Database records'
          @icon='fa-database'
          @group={{this.records}}
          @onMore={{this.more}}
          as |hits|
        >
          <div class='table-responsive'>
            <table class='table align-top mb-0 search-records'>
              <thead>
                <tr>
                  <th scope='col'>Type</th>
                  <th scope='col'>Record</th>
                  <th scope='col'>Matching fields</th>
                  <th scope='col'>Privacy</th>
                  <th scope='col'>Updated</th>
                </tr>
              </thead>
              <tbody>
                {{#each hits key='id' as |hit|}}
                  <tr>
                    <td class='text-capitalize'>{{hit.type_name}}</td>
                    <td>
                      <button
                        type='button'
                        class='btn btn-link p-0 text-start'
                        {{on 'click' (fn this.openRecord hit)}}
                      >{{htmlSafe hit.title}}</button>
                      <div class='small text-body-secondary'>#{{hit.id}}</div>
                    </td>
                    <td>
                      {{#each hit.fields key='name' as |field|}}
                        <div class='mb-1'><span
                            class='text-body-secondary'
                          >{{field.label}}:</span>
                          {{htmlSafe field.text}}</div>
                      {{else}}
                        <span class='text-body-secondary'>Title or slug</span>
                      {{/each}}
                    </td>
                    <td><span
                        class='badge text-bg-{{badge hit.content_privacy}}'
                      >{{if
                          hit.content_privacy
                          hit.content_privacy
                          'not set'
                        }}</span></td>
                    <td class='text-nowrap'>{{day hit.updated_on}}</td>
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>
        </Group>

        <Group
          @name='files'
          @title='Uploads'
          @icon='fa-cloud'
          @group={{this.files}}
          @onMore={{this.more}}
          as |hits|
        >
          <ul class='list-unstyled mb-0'>
            {{#each hits key='path' as |hit|}}
              <li class='mb-3'>
                <a
                  class='font-monospace text-break'
                  href={{fileUrl hit.url}}
                  target='_blank'
                  rel='noopener noreferrer'
                >{{htmlSafe hit.path_html}}</a>
                {{#unless this.publicOnly}}
                  <span
                    class='badge ms-1 text-bg-{{badge hit.content_privacy}}'
                  >{{if
                      hit.content_privacy
                      hit.content_privacy
                      'not set'
                    }}</span>
                  {{#if hit.public}}
                    {{#if (eq hit.content_privacy 'private')}}
                      <span class='badge text-bg-success'>linked to a public
                        record</span>
                    {{/if}}
                  {{/if}}
                {{/unless}}
                {{#each hit.matches as |match|}}
                  <div class='text-break'>{{htmlSafe match}}</div>
                {{/each}}
              </li>
            {{/each}}
          </ul>
        </Group>

        {{#if this.applications}}
          <Group
            @name='applications'
            @title='Applications'
            @icon='fa-code'
            @group={{this.applications}}
            @onMore={{this.more}}
            as |hits|
          >
            <ul class='list-unstyled mb-0'>
              {{#each hits key='path' as |hit|}}
                <li class='mb-3'>
                  {{#if (this.canEdit hit.application)}}
                    <button
                      type='button'
                      class='btn btn-link p-0 font-monospace text-start text-break'
                      {{on 'click' (fn this.openCode hit null)}}
                    >{{htmlSafe hit.path_html}}</button>
                    {{#each hit.matches key='line' as |match|}}
                      <button
                        type='button'
                        class='search-line btn btn-sm d-block w-100 border-0 text-start text-break font-monospace'
                        {{on 'click' (fn this.openCode hit match.line)}}
                      ><span
                          class='text-body-secondary me-2'
                        >{{match.line}}</span>{{htmlSafe match.text}}</button>
                    {{/each}}
                  {{else}}
                    <div class='font-monospace text-break'>{{htmlSafe
                        hit.path_html
                      }}</div>
                    {{#each hit.matches key='line' as |match|}}
                      <div
                        class='search-line small text-break font-monospace'
                      ><span
                          class='text-body-secondary me-2'
                        >{{match.line}}</span>{{htmlSafe match.text}}</div>
                    {{/each}}
                  {{/if}}
                </li>
              {{/each}}
            </ul>
          </Group>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
