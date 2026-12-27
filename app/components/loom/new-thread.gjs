import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn, get } from '@ember/helper';
import didInsert from '../../modifiers/did-insert.js';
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

export default class LoomNewThreadComponent extends Component {
  @service loom;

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
      this.errorMessage = 'Could not reach Tribe.';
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
      this.values = { ...this.values, TRIBE_API_URL: `http://localhost:${next}` };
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
    {{#if this.loom.isBusy}}
      <div class="card mb-4">
        <div class="card-body small text-muted"><i
            class="fa-solid fa-hourglass-half"
          ></i>
          A new Thread can be created when the running job finishes.</div>
      </div>
    {{else}}
      <div class="card mb-4" {{didInsert this.refresh}}>
        <div class="card-header fw-bold"><i class="fa-solid fa-plus"></i>
          New Thread</div>
        <div class="card-body">
          {{#if this.errorMessage}}
            <div class="alert alert-danger small">{{this.errorMessage}}</div>
          {{/if}}

          {{#if this.slugDomain}}
            <div class="btn-group btn-group-sm mb-3">
              <button
                type="button"
                class="btn btn-outline-primary {{if this.usesSlug 'active'}}"
                {{on "click" (fn this.setOwnName false)}}
              >Slug on {{this.slugDomain}}</button>
              <button
                type="button"
                class="btn btn-outline-primary {{unless this.usesSlug 'active'}}"
                {{on "click" (fn this.setOwnName true)}}
              >Own name and domains</button>
            </div>
          {{/if}}

          <div class="row g-3">
            {{#if this.usesSlug}}
            <div class="col-md-6">
              <label class="form-label small fw-semibold mb-1" for="thread-slug">
                Slug
              </label>
              <div class="input-group input-group-sm">
                <input
                  id="thread-slug"
                  type="text"
                  readonly
                  class="form-control font-monospace"
                  value={{this.slug}}
                />
                <button
                  type="button"
                  class="btn btn-outline-secondary"
                  disabled={{this.isLoading}}
                  {{on "click" this.regenerateSlug}}
                ><i class="fa-solid fa-shuffle"></i> Regenerate</button>
              </div>
              <div class="form-text">The slug is locked when you create the
                Thread.</div>
              <div class="form-text font-monospace">{{this.targetDir}}</div>
              <div class="form-text font-monospace">PROJECT_NAME={{this.projectName}}</div>
              {{#each this.slugNames.slug_urls as |url|}}
                <div class="form-text font-monospace">{{url.value}}</div>
              {{/each}}
            </div>
            {{else}}
            <div class="col-md-6">
              <label class="form-label small fw-semibold mb-1" for="thread-name">
                Name
              </label>
              <input
                id="thread-name"
                type="text"
                class="form-control form-control-sm
                  {{if this.nameInvalid 'is-invalid'}}"
                placeholder="my-project"
                value={{this.rawName}}
                {{on "input" this.updateName}}
                {{on "change" this.refresh}}
              />
              <div class="form-text font-monospace">{{this.targetDir}}</div>
              {{#if this.projectName}}
                <div class="form-text font-monospace">PROJECT_NAME={{this.projectName}}</div>
              {{/if}}
              {{#if this.nameTaken}}
                <div class="invalid-feedback">This Thread already exists.</div>
              {{else if this.rawName}}
                <div class="invalid-feedback">Use 2 to 32 letters or digits,
                  starting with a letter. Spaces, hyphens, underscores and
                  camel case separate words.</div>
              {{/if}}
            </div>
            {{/if}}

            <div class="col-md-6">
              <label class="form-label small fw-semibold mb-1" for="thread-port">
                Port block
              </label>
              <div class="input-group input-group-sm">
                <input
                  id="thread-port"
                  type="number"
                  step="10"
                  min={{this.portRange.start}}
                  max={{this.portRange.end}}
                  class="form-control {{unless this.portFree 'is-invalid'}}"
                  value={{this.portBase}}
                  {{on "change" this.updatePortBase}}
                />
                <span class="input-group-text font-monospace">to
                  {{this.portEnd}}</span>
              </div>
              <div class="form-text">
                {{#if this.portFree}}
                  Free. Detected from the Loom range
                  {{this.portRange.start}}-{{this.portRange.end}}.
                {{else}}
                  <span class="text-danger">These ports are in use.</span>
                {{/if}}
              </div>
            </div>

            {{#each this.fields as |field|}}
              <div class="col-md-6">
                <label
                  class="form-label small fw-semibold mb-1"
                  for="thread-{{field.key}}"
                >{{field.label}}</label>
                <input
                  id="thread-{{field.key}}"
                  type="text"
                  class="form-control form-control-sm font-monospace"
                  placeholder={{field.placeholder}}
                  value={{get this.values field.key}}
                  {{on "input" (fn this.updateValue field.key)}}
                  {{on "change" this.refresh}}
                />
                <div class="form-text">
                  <span class="font-monospace">{{field.key}}</span>
                  {{#if field.hint}}· {{field.hint}}{{/if}}
                </div>
              </div>
            {{/each}}
          </div>

          {{#if this.preview}}
            <details class="mt-3">
              <summary class="small text-muted">.env preview</summary>
              <pre
                class="small bg-body-tertiary p-2 mt-2"
                style="max-height:320px"
              >{{this.preview}}</pre>
            </details>
          {{/if}}

          {{#if this.splitsLogin}}
            <div class="alert alert-danger small mt-3 mb-0">JUNCTION_URL and
              TRIBE_API_URL must be on the same domain.</div>
          {{/if}}

          <div class="mt-3 d-flex gap-2">
            <button
              type="button"
              class="btn btn-primary"
              disabled={{not this.canCreate}}
              {{on "click" this.create}}
            ><i class="fa-solid fa-rocket"></i>
              Create and start</button>
            <button
              type="button"
              class="btn btn-outline-secondary"
              disabled={{this.isLoading}}
              {{on "click" this.refresh}}
            ><i class="fa-solid fa-rotate"></i>
              Refresh .env</button>
          </div>
        </div>
      </div>
    {{/if}}
  </template>
}