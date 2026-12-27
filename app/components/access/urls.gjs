import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import didInsert from '../../modifiers/did-insert.js';
import not from 'ember-truth-helpers/helpers/not';
import JobLog from '../loom/job-log.gjs';
import sameSite from '../../utils/same-site.js';

const isLink = (value) => /^https?:\/\//.test(value ?? '');

const origin = (value) => {
  try {
    return new URL(/^[a-z]+:\/\//i.test(value) ? value : `https://${value}`)
      .origin;
  } catch {
    return '';
  }
};

export default class AccessUrlsComponent extends Component {
  @service access;

  @tracked edits = {};
  @tracked nextJunction = null;
  @tracked copied = null;

  get status() {
    return this.access.status;
  }

  get slug() {
    return this.status?.slug;
  }

  get usesOwnDomain() {
    return this.status.urls.some(
      (u) => u.slug_value && u.value !== u.slug_value,
    );
  }

  get hasChanges() {
    return this.status.urls.some(
      (u) => u.editable && this.valueOf(u) !== this.savedValue(u),
    );
  }

  get movesTo() {
    return this.access.job?.state === 'error' ? null : this.nextJunction;
  }

  get splitsLogin() {
    if (!this.status.editable) return false;
    const [tribe, junction] = ['TRIBE_API_URL', 'JUNCTION_URL'].map((key) => {
      const url = this.status.urls.find((u) => u.key === key);
      return this.valueOf(url) || url.slug_value;
    });
    return !sameSite(tribe, junction);
  }

  get cannotSave() {
    return this.access.isBusy || !this.hasChanges || this.splitsLogin;
  }

  get cannotSwitch() {
    return this.access.isBusy || !this.status.can_switch;
  }

  savedValue = (url) => (url.value === url.slug_value ? '' : url.value);

  valueOf = (url) => this.edits[url.key] ?? this.savedValue(url);

  placeholderOf = (url) => url.slug_value || url.placeholder;

  isCopied = (item) => this.copied === item.command;

  @action
  update(url, event) {
    this.edits = { ...this.edits, [url.key]: event.target.value.trim() };
  }

  @action
  async save() {
    const values = Object.fromEntries(
      this.status.urls
        .filter((u) => u.editable)
        .map((u) => [u.key, this.valueOf(u)]),
    );
    const junction = this.status.urls.find((u) => u.key === 'JUNCTION_URL');
    await this.change(
      { action: 'set', values },
      this.valueOf(junction) || junction.slug_value,
      `Change the addresses? The DNS of each new domain must already point at ${this.status.server_ipv4 ?? 'this server'}. The previous addresses stop working.`,
    );
  }

  @action
  async useSlug() {
    const junction = this.status.urls.find((u) => u.key === 'JUNCTION_URL');
    await this.change(
      { action: 'set', use_slug: true },
      junction.slug_value,
      `Switch every address to ${this.status.cfdns_domain}? The current addresses stop working.`,
    );
  }

  async change(body, junction, message) {
    if (!confirm(message)) return;
    const next = junction ? origin(junction) : '';
    const current = this.status.urls.find((u) => u.key === 'JUNCTION_URL');
    if (await this.access.run(body)) {
      this.edits = {};
      this.nextJunction =
        next && next !== origin(current.value ?? '') ? next : null;
    }
  }

  @action
  async copy(item) {
    await navigator.clipboard.writeText(item.command);
    this.copied = item.command;
  }

  @action
  switchOptional(item) {
    const enabled = !item.on;
    const message = enabled
      ? `Switch ${item.label} on? This starts its container.`
      : `Switch ${item.label} off? This removes its container. Its data in uploads stays.`;
    if (!confirm(message)) return;
    this.nextJunction = null;
    this.access.run({ action: item.name, enabled });
  }

  <template>
    <div class="mt-3" {{didInsert this.access.load}}>
      {{#if this.access.errorMessage}}
        <div class="alert alert-danger">
          <i class="fa-solid fa-circle-xmark"></i>
          {{this.access.errorMessage}}
        </div>
      {{/if}}

      {{#if this.movesTo}}
        <div class="alert alert-warning">
          Junction moves to
          <a href={{this.movesTo}} class="fw-bold">{{this.movesTo}}</a>.
          This page stops updating when the change is applied. Open the new
          address and sign in again.
        </div>
      {{/if}}

      <JobLog @source={{this.access}} />

      {{#if (not this.status)}}
        <div class="text-center text-muted p-5">
          <i class="fa-solid fa-spinner fa-spin"></i>
          Loading addresses
        </div>
      {{else}}
        <div class="card mb-4">
          <div class="card-header fw-bold"><i class="fa-solid fa-globe"></i>
            URLs</div>
          <div class="card-body">
            {{#each this.status.urls as |url|}}
              <div class="row g-2 align-items-center mb-3">
                <div class="col-md-4">
                  <label
                    class="form-label small fw-semibold mb-0"
                    for="access-{{url.key}}"
                  >{{url.label}}</label>
                  <div
                    class="form-text font-monospace mt-0"
                  >{{url.key}}</div>
                </div>
                <div class="col-md-8">
                  {{#if url.editable}}
                    <input
                      id="access-{{url.key}}"
                      type="text"
                      class="form-control form-control-sm font-monospace"
                      placeholder={{this.placeholderOf url}}
                      value={{this.valueOf url}}
                      disabled={{this.access.isBusy}}
                      {{on "input" (fn this.update url)}}
                    />
                  {{/if}}
                  <div class="small font-monospace text-break">
                    {{#if (isLink url.value)}}
                      <a
                        href={{url.value}}
                        target="_blank"
                        rel="noopener noreferrer"
                      >{{url.value}}</a>
                    {{else if url.value}}
                      {{url.value}}
                    {{else}}
                      <span class="text-muted">Not set</span>
                    {{/if}}
                    {{#if url.cert}}
                      <i class="fa-solid fa-lock text-success ms-1"></i>
                    {{/if}}
                  </div>
                </div>
              </div>
            {{/each}}

            {{#if this.status.editable}}
              <div class="small text-muted mb-3">
                Each URL takes one domain.
                {{#if this.status.server_ipv4}}
                  Point its DNS A record at
                  <span
                    class="font-monospace"
                  >{{this.status.server_ipv4}}</span>
                  before you save.
                {{/if}}
                {{#if this.slug}}
                  A URL that you leave empty uses its address on
                  {{this.status.cfdns_domain}}. The Tribe address there keeps
                  working as TRIBE_API_URL_ALIAS when you set your own
                  TRIBE_API_URL.
                {{/if}}
              </div>
              {{#if this.splitsLogin}}
                <div class="alert alert-danger small">JUNCTION_URL and
                  TRIBE_API_URL must be on the same domain. Change both to
                  save.</div>
              {{/if}}
              <div class="d-flex flex-wrap gap-2">
                <button
                  type="button"
                  class="btn btn-primary"
                  disabled={{this.cannotSave}}
                  {{on "click" this.save}}
                ><i class="fa-solid fa-floppy-disk"></i>
                  Save</button>
                {{#if this.slug}}
                  {{#if this.usesOwnDomain}}
                    <button
                      type="button"
                      class="btn btn-outline-secondary"
                      disabled={{this.access.isBusy}}
                      {{on "click" this.useSlug}}
                    ><i class="fa-solid fa-rotate-left"></i>
                      Switch back to
                      {{this.slug}}
                      addresses</button>
                  {{/if}}
                {{/if}}
              </div>
            {{else}}
              <div class="small text-muted">
                To change a URL, run
                <code>sudo node vhost set &lt;service&gt; &lt;url&gt;</code>
                in the project folder, or edit
                <code>.env</code>
                and run
                <code>docker compose up -d</code>.
              </div>
            {{/if}}
          </div>
        </div>

        <div class="card mb-4">
          <div class="card-header fw-bold"><i class="fa-solid fa-terminal"></i>
            Services over SSH</div>
          <div class="card-body">
            <p class="small text-muted">These web interfaces have no public URL.
              Run the command on your computer, keep it running, and open the
              localhost address.</p>
            {{#each this.status.services as |item|}}
              <div class="mb-3">
                <div class="d-flex flex-wrap align-items-center gap-2 small mb-1">
                  <span class="fw-semibold">{{item.label}}</span>
                  {{#if item.optional}}
                    <span
                      class="badge text-bg-{{if item.on 'success' 'secondary'}}"
                    >{{if item.on "on" "off"}}</span>
                    {{#if item.available}}
                      <button
                        type="button"
                        class="btn btn-sm btn-outline-secondary"
                        disabled={{this.cannotSwitch}}
                        {{on "click" (fn this.switchOptional item)}}
                      ><i class="fa-solid fa-power-off"></i>
                        {{if item.on "Switch off" "Switch on"}}
                        <span class="visually-hidden">{{item.label}}</span></button>
                    {{/if}}
                  {{/if}}
                  {{#if item.on}}
                    <a
                      href={{item.url}}
                      target="_blank"
                      rel="noopener noreferrer"
                      class="font-monospace ms-auto"
                    >{{item.url}}</a>
                  {{/if}}
                </div>
                {{#if item.command}}
                  <div class="input-group input-group-sm">
                    <input
                      type="text"
                      readonly
                      class="form-control font-monospace"
                      aria-label="{{item.label}} SSH command"
                      value={{item.command}}
                    />
                    <button
                      type="button"
                      class="btn btn-outline-secondary"
                      {{on "click" (fn this.copy item)}}
                    >{{if (this.isCopied item) "Copied" "Copy"}}</button>
                  </div>
                {{/if}}
                {{#unless item.on}}
                  <div class="form-text">The command works after you switch
                    {{item.label}}
                    on.</div>
                {{/unless}}
              </div>
            {{/each}}
            {{#unless this.status.can_switch}}
              <div class="small text-muted">Switching is not available, because
                the service that does it is not running on the server.</div>
            {{/unless}}
          </div>
        </div>
      {{/if}}
    </div>
  </template>
}
