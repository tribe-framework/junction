import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { concat, fn, get } from '@ember/helper';
import didInsert from '../../modifiers/did-insert.js';
import Setting from '../tray/setting.gjs';
import not from 'ember-truth-helpers/helpers/not';
import sameSite from '../../utils/same-site.js';

const NAME_RE = /^[a-z][a-z0-9-]{1,31}$/;

function nameWords(raw) {
  return String(raw ?? '')
    .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
    .replace(/([A-Z]+)([A-Z][a-z])/g, '$1 $2')
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter(Boolean);
}

export default class NewThreadComponent extends Component {
  @service('threads') loom;

  @tracked rawName = '';
  @tracked ownName = false;
  @tracked slug = '';
  @tracked slugNames = null;
  @tracked portBase = null;
  @tracked portRange = null;
  @tracked portFree = true;
  @tracked fields = [];
  @tracked values = {};
  @tracked preview = '';
  @tracked errorMessage = null;
  @tracked isLoading = false;

  get slugDomain() {
    return this.loom.status?.loom?.cfdns_domain;
  }

  get usesSlug() {
    return Boolean(this.slugDomain) && !this.ownName;
  }

  get name() {
    if (this.usesSlug) return this.slugNames?.name ?? '';
    return nameWords(this.rawName).join('-');
  }

  get projectName() {
    if (this.usesSlug) return this.slugNames?.project_name ?? '';
    return nameWords(this.rawName).join('_');
  }

  get nameIsValid() {
    return this.usesSlug ? this.slug !== '' : NAME_RE.test(this.name);
  }

  get nameInvalid() {
    return this.rawName.trim() !== '' && (!this.nameIsValid || this.nameTaken);
  }

  get nameTaken() {
    return this.loom.threads.some(
      (t) => t.name === this.name || t.project_name === this.projectName,
    );
  }

  get targetDir() {
    const root = this.loom.status?.loom?.projects_dir ?? '';
    return `${root}/${this.name || '<name>'}`;
  }

  get portEnd() {
    return this.portBase === null ? '' : this.portBase + 9;
  }

  get splitsLogin() {
    return (
      !this.usesSlug &&
      !sameSite(this.values.TRIBE_API_URL, this.values.JUNCTION_URL)
    );
  }

  get canCreate() {
    return (
      !this.splitsLogin &&
      this.nameIsValid &&
      !this.nameTaken &&
      this.portFree &&
      this.portBase !== null &&
      !this.isLoading &&
      !this.loom.isBusy
    );
  }

  @action
  async refresh() {
    this.isLoading = true;
    this.errorMessage = null;
    const sent = this.values;
    try {
      const data = await this.loom.request({
        action: 'env',
        name: this.name,
        slug: this.usesSlug ? this.slug : undefined,
        port_base: this.portBase,
        values: this.fields.length ? this.values : undefined,
      });
      if (data.status !== 'success') {
        this.errorMessage = data.error_message ?? 'Could not build the .env.';
        return;
      }
      this.slug = data.slug ?? '';
      this.slugNames = this.slug ? data : null;
      this.portBase = data.port_base;
      this.portRange = data.port_range;
      this.portFree = data.port_free;
      this.fields = data.fields;
      this.values = Object.fromEntries(
        data.fields.map((f) => [
          f.key,
          this.values[f.key] === sent[f.key] ? f.value : this.values[f.key],
        ]),
      );
      this.preview = data.preview;
    } catch {
      this.errorMessage = 'Could not reach the server.';
    } finally {
      this.isLoading = false;
    }
  }

  @action
  setOwnName(ownName) {
    this.ownName = ownName;
    this.refresh();
  }

  @action
  regenerateSlug() {
    this.slug = '';
    this.refresh();
  }

  @action
  updateName(event) {
    this.rawName = event.target.value;
  }

  @action
  updateValue(key, event) {
    this.values = { ...this.values, [key]: event.target.value };
  }

  @action
  updatePortBase(event) {
    const next = parseInt(event.target.value, 10);
    if (Number.isNaN(next)) return;
    if (this.values.TRIBE_API_URL === `http://localhost:${this.portBase}`) {
      this.values = {
        ...this.values,
        TRIBE_API_URL: `http://localhost:${next}`,
      };
    }
    this.portBase = next;
    this.refresh();
  }

  @action
  async create() {
    if (
      !confirm(
        `Create the Thread ${this.name} in ${this.targetDir} on ports ${this.portBase}-${this.portEnd} and start it?`,
      )
    )
      return;
    const started = await this.loom.run({
      action: 'create',
      name: this.name,
      slug: this.usesSlug ? this.slug : undefined,
      port_base: this.portBase,
      values: this.values,
    });
    if (started) {
      this.rawName = '';
      this.slug = '';
      this.slugNames = null;
      this.portBase = null;
      this.fields = [];
      this.values = {};
      this.preview = '';
    }
  }

  <template>
    <section class="block">
      <h2 class="section-title">New Thread</h2>
      {{#if this.loom.isBusy}}
        <p class="muted">A new Thread can be created when the running job
          finishes.</p>
      {{else}}
        <div {{didInsert this.refresh}}>
          {{#if this.errorMessage}}
            <p class="notice notice-danger">{{this.errorMessage}}</p>
          {{/if}}

          {{#if this.slugDomain}}
            <div class="choices">
              <button
                type="button"
                class="choice"
                aria-pressed="{{this.usesSlug}}"
                {{on "click" (fn this.setOwnName false)}}
              >Slug on {{this.slugDomain}}</button>
              <button
                type="button"
                class="choice"
                aria-pressed="{{not this.usesSlug}}"
                {{on "click" (fn this.setOwnName true)}}
              >Own name and domains</button>
            </div>
          {{/if}}

          {{#if this.usesSlug}}
            <Setting
              @for="thread-slug"
              @name="Slug"
              @help="The slug is locked when you create the Thread."
            >
              <div class="inline">
                <input
                  id="thread-slug"
                  type="text"
                  readonly
                  class="field"
                  value={{this.slug}}
                />
                <button
                  type="button"
                  class="text-button"
                  disabled={{this.isLoading}}
                  {{on "click" this.regenerateSlug}}
                >Regenerate</button>
              </div>
              <span class="muted">{{this.targetDir}}</span>
              <span class="muted">PROJECT_NAME={{this.projectName}}</span>
              {{#each this.slugNames.slug_urls as |url|}}
                <span class="muted">{{url.value}}</span>
              {{/each}}
            </Setting>
          {{else}}
            <Setting @for="thread-name" @name="Name">
              <input
                id="thread-name"
                type="text"
                class="field"
                aria-invalid="{{this.nameInvalid}}"
                placeholder="my-project"
                value={{this.rawName}}
                {{on "input" this.updateName}}
                {{on "change" this.refresh}}
              />
              <span class="muted">{{this.targetDir}}</span>
              {{#if this.projectName}}
                <span class="muted">PROJECT_NAME={{this.projectName}}</span>
              {{/if}}
              {{#if this.nameTaken}}
                <span class="danger">This Thread already exists.</span>
              {{else if this.nameInvalid}}
                <span class="danger">Use 2 to 32 letters or digits, starting
                  with a letter. Spaces, hyphens, underscores and camel case
                  separate words.</span>
              {{/if}}
            </Setting>
          {{/if}}

          <Setting @for="thread-port" @name="Port block">
            <div class="inline">
              <input
                id="thread-port"
                type="number"
                step="10"
                min={{this.portRange.start}}
                max={{this.portRange.end}}
                class="field"
                aria-invalid="{{not this.portFree}}"
                value={{this.portBase}}
                {{on "change" this.updatePortBase}}
              />
              <span class="muted">to {{this.portEnd}}</span>
            </div>
            {{#if this.portFree}}
              <span class="muted">Free. Detected from the Loom range
                {{this.portRange.start}}-{{this.portRange.end}}.</span>
            {{else}}
              <span class="danger">These ports are in use.</span>
            {{/if}}
          </Setting>

          {{#each this.fields key="key" as |field|}}
            <Setting @for={{concat "thread-" field.key}} @name={{field.label}}>
              <input
                id="thread-{{field.key}}"
                type="text"
                class="field"
                placeholder={{field.placeholder}}
                value={{get this.values field.key}}
                {{on "input" (fn this.updateValue field.key)}}
                {{on "change" this.refresh}}
              />
              <span class="muted">{{field.key}}{{if
                  field.hint
                  ", "
                }}{{field.hint}}</span>
            </Setting>
          {{/each}}

          {{#if this.preview}}
            <details>
              <summary>.env preview</summary>
              <pre class="output">{{this.preview}}</pre>
            </details>
          {{/if}}

          {{#if this.splitsLogin}}
            <p class="notice notice-danger">JUNCTION_URL and TRIBE_API_URL must
              be on the same domain.</p>
          {{/if}}

          <div class="actions">
            <button
              type="button"
              class="button"
              disabled={{not this.canCreate}}
              {{on "click" this.create}}
            >Create and start</button>
            <button
              type="button"
              class="text-button"
              disabled={{this.isLoading}}
              {{on "click" this.refresh}}
            >Refresh .env</button>
          </div>
        </div>
      {{/if}}
    </section>
  </template>
}
