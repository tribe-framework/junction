import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import not from 'ember-truth-helpers/helpers/not';
import junctionName from '../../utils/junction-name.js';
import TrayPage from '../tray/page.gjs';
import CopyButton from '../ui/copy-button.gjs';
import JobLog from './job-log.gjs';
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

export default class AddressesComponent extends Component {
  @service access;

  @tracked edits = {};
  @tracked nextJunction = null;

  constructor(owner, args) {
    super(owner, args);
    this.access.load();
  }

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
    <TrayPage @kind="Where everything lives" @title="Addresses">
      {{#if this.access.errorMessage}}
        <p class="notice notice-danger">{{this.access.errorMessage}}</p>
      {{/if}}

      {{#if this.movesTo}}
        <p class="notice">{{junctionName}}
          moves to
          <a href={{this.movesTo}}>{{this.movesTo}}</a>. This page stops
          updating when the change is applied. Open the new address and sign in
          again.</p>
      {{/if}}

      <JobLog @source={{this.access}} />

      {{#if (not this.status)}}
        <p class="muted">Loading addresses</p>
      {{else}}
        {{#each this.status.urls as |url|}}
          <div class="setting">
            <label class="setting-name" for="address-{{url.key}}">{{url.label}}
              <span class="setting-key">{{url.key}}</span></label>
            <div class="setting-value">
              {{#if url.editable}}
                <input
                  id="address-{{url.key}}"
                  type="text"
                  class="field"
                  placeholder={{this.placeholderOf url}}
                  value={{this.valueOf url}}
                  disabled={{this.access.isBusy}}
                  {{on "input" (fn this.update url)}}
                />
              {{/if}}
              <span class="muted">
                {{#if (isLink url.value)}}
                  <a
                    href={{url.value}}
                    target="_blank"
                    rel="noopener noreferrer"
                  >{{url.value}}</a>
                {{else if url.value}}
                  {{url.value}}
                {{else}}
                  Not set
                {{/if}}
                {{if url.cert "(certificate installed)"}}
              </span>
            </div>
          </div>
        {{/each}}

        {{#if this.status.editable}}
          <p class="muted">Each URL takes one domain.
            {{#if this.status.server_ipv4}}
              Point its DNS A record at
              {{this.status.server_ipv4}}
              before you save.
            {{/if}}
            {{#if this.slug}}
              A URL that you leave empty uses its address on
              {{this.status.cfdns_domain}}. The API address there keeps working
              as TRIBE_API_URL_ALIAS when you set your own TRIBE_API_URL.
            {{/if}}</p>
          {{#if this.splitsLogin}}
            <p class="notice notice-danger">JUNCTION_URL and TRIBE_API_URL must
              be on the same domain. Change both to save.</p>
          {{/if}}
          <div class="actions">
            <button
              type="button"
              class="button"
              disabled={{this.cannotSave}}
              {{on "click" this.save}}
            >Save</button>
            {{#if this.slug}}
              {{#if this.usesOwnDomain}}
                <button
                  type="button"
                  class="text-button"
                  disabled={{this.access.isBusy}}
                  {{on "click" this.useSlug}}
                >Switch back to {{this.slug}} addresses</button>
              {{/if}}
            {{/if}}
          </div>
        {{else}}
          <p class="muted">To change a URL, run
            <code>sudo node vhost set &lt;service&gt; &lt;url&gt;</code>
            in the project folder, or edit
            <code>.env</code>
            and run
            <code>docker compose up -d</code>.</p>
        {{/if}}

        <section class="block">
          <h2 class="section-title">Services over SSH</h2>
          <p class="muted">These web interfaces have no public URL. Run the
            command on your computer, keep it running, and open the localhost
            address.</p>
          {{#each this.status.services as |item|}}
            <div class="service">
              <div class="block-head">
                <span>{{item.label}}
                  {{#if item.optional}}
                    <span class="muted">{{if item.on "on" "off"}}</span>
                  {{/if}}</span>
                <span class="actions">
                  {{#if item.on}}
                    <a
                      class="text-button link"
                      href={{item.url}}
                      target="_blank"
                      rel="noopener noreferrer"
                    >{{item.url}}</a>
                  {{/if}}
                  {{#if item.command}}
                    <CopyButton @text={{item.command}} @label="Copy command" />
                  {{/if}}
                  {{#if item.optional}}
                    {{#if item.available}}
                      <button
                        type="button"
                        class="text-button"
                        disabled={{this.cannotSwitch}}
                        {{on "click" (fn this.switchOptional item)}}
                      >{{if item.on "Switch off" "Switch on"}}
                        <span
                          class="visually-hidden"
                        >{{item.label}}</span></button>
                    {{/if}}
                  {{/if}}
                </span>
              </div>
              {{#if item.command}}
                <pre class="output">{{item.command}}</pre>
              {{/if}}
              {{#unless item.on}}
                <p class="muted">The command works after you switch
                  {{item.label}}
                  on.</p>
              {{/unless}}
            </div>
          {{/each}}
          {{#unless this.status.can_switch}}
            <p class="muted">Switching is not available, because the service
              that does it is not running on the server.</p>
          {{/unless}}
        </section>
      {{/if}}
    </TrayPage>
  </template>
}
