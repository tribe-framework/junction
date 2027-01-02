import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import not from 'ember-truth-helpers/helpers/not';
import or from 'ember-truth-helpers/helpers/or';
import ENV from 'junction/config/environment';
import junctionName from '../../utils/junction-name.js';
import TrayPage from '../tray/page.gjs';
import Toggle from '../ui/toggle.gjs';

const versionOf = (plugin) => plugin.tag ?? plugin.commit.slice(0, 7);

const SOURCES = {
  git: 'Git',
  registry: 'Plugin repository',
  local: 'applications/custom/.plugins in this Loom',
  loom: 'This Loom',
};

const sourceOf = ({ source }) => SOURCES[source] ?? SOURCES.git;

const isOwnCopy = ({ source }) => source === 'local';

const isFromGit = ({ source }) => (source ?? 'git') === 'git';

const audienceOf = ({ threads }) => threads?.join(', ') ?? 'every Thread';

const majorsOf = (majors) => majors.join(', ');

const pathsOf = (plugin) =>
  Object.entries(plugin.files)
    .flatMap(([side, files]) => files.map((file) => `${side}/${file}`))
    .join('\n');

const countOf = (plugin) =>
  plugin.files.tribe.length + plugin.files.junction.length;

export default class PluginsComponent extends Component {
  @tracked status = null;
  @tracked catalog = null;
  @tracked url = '';
  @tracked key = '';
  @tracked sharing = null;
  @tracked everyThread = true;
  @tracked picks = [];
  @tracked isRunning = false;
  @tracked errorMessage = null;
  @tracked successMessage = null;
  @tracked log = '';

  constructor(owner, args) {
    super(owner, args);
    this.load();
  }

  get endpoint() {
    return (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '') + '/upgrades.php';
  }

  get isSupported() {
    return Array.isArray(this.status?.plugins);
  }

  get isLocked() {
    return this.isRunning || !this.status?.available;
  }

  get isLoom() {
    return this.status?.mode === 'loom';
  }

  get offers() {
    return (this.catalog?.catalog ?? []).filter(
      (plugin) => !plugin.installed && (plugin.runs_here || this.isLoom),
    );
  }

  get cannotShare() {
    return this.isLocked || (!this.everyThread && !this.picks.length);
  }

  updateOf = (plugin) =>
    this.catalog?.catalog?.find(
      (entry) =>
        entry.update &&
        entry.name === plugin.name &&
        entry.source === plugin.source,
    );

  isSharing = (plugin) => this.sharing === plugin.name;

  isPicked = (name) => this.picks.includes(name);

  get cannotInstall() {
    return this.isLocked || !this.url;
  }

  @action
  updateUrl(event) {
    this.url = event.target.value.trim();
  }

  async load() {
    try {
      const response = await fetch(`${this.endpoint}?plugins=1`, {
        headers: { Accept: 'application/json' },
      });
      const data = await response.json();
      if (data.status === 'success') {
        this.status = data;
        await this.loadCatalog();
      } else {
        this.errorMessage = data.error_message ?? 'Could not load plugins.';
      }
    } catch {
      this.errorMessage = 'Could not reach the server.';
    }
  }

  async loadCatalog() {
    if (!this.status?.mode) return;
    const response = await fetch(`${this.endpoint}?catalog=1`, {
      headers: { Accept: 'application/json' },
    });
    const data = await response.json();
    if (Array.isArray(data.catalog)) this.catalog = data;
  }

  async run(body, question) {
    if (question && !confirm(question)) return false;

    this.isRunning = true;
    this.errorMessage = null;
    this.successMessage = null;
    this.log = '';

    try {
      const response = await fetch(this.endpoint, {
        method: 'POST',
        headers: {
          Accept: 'application/json',
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(body),
      });
      const data = await response.json();
      this.log = data.log ?? '';
      if (data.status === 'success') {
        this.status = data;
        this.successMessage = data.message;
        await this.loadCatalog();
        return true;
      }
      this.errorMessage = data.error_message ?? 'The request failed.';
    } catch {
      this.errorMessage =
        'Lost contact with the server. Reopen Plugins to see the current state.';
    } finally {
      this.isRunning = false;
    }
    return false;
  }

  @action
  async install(event) {
    event.preventDefault();
    if (this.cannotInstall) return;
    const done = await this.run(
      { action: 'install_plugin', url: this.url },
      `Install the plugin from ${this.url}? Its code runs on this server with access to your database and files. Install only plugins that you trust.`,
    );
    if (done) this.url = '';
  }

  @action
  installOffer(plugin) {
    this.run(
      { action: 'install_plugin', name: plugin.name, source: plugin.source },
      `Install ${plugin.name} ${plugin.version}? Its code runs on this server with access to your database and files.`,
    );
  }

  @action
  customise(plugin) {
    this.run(
      { action: 'customise_plugin', name: plugin.name },
      `Copy ${plugin.name} to applications/custom/.plugins and use that copy from now on? You can then edit it on the Code page.`,
    );
  }

  @action
  openSharing(plugin) {
    this.sharing = this.sharing === plugin.name ? null : plugin.name;
    const threads = this.catalog?.published.find(
      ({ name }) => name === plugin.name,
    )?.threads;
    this.everyThread = !threads;
    this.picks = threads ?? [];
    requestAnimationFrame(() =>
      document
        .querySelector('#publish-plugin')
        ?.scrollIntoView({ block: 'center' }),
    );
  }

  @action
  setEveryThread(everyThread) {
    this.everyThread = everyThread;
  }

  @action
  pick(name, event) {
    const others = this.picks.filter((other) => other !== name);
    this.picks = event.target.checked ? [...others, name] : others;
  }

  @action
  async publish(name) {
    const done = await this.run({
      action: 'publish_plugin',
      name,
      threads: this.everyThread ? null : this.picks,
    });
    if (done) this.sharing = null;
  }

  @action
  unpublish(plugin) {
    this.run(
      { action: 'unpublish_plugin', name: plugin.name },
      `Stop publishing ${plugin.name}? Threads that installed it keep it.`,
    );
  }

  @action
  updateKey(event) {
    this.key = event.target.value.trim();
  }

  @action
  async saveKey(event) {
    event.preventDefault();
    if (await this.run({ action: 'key_plugin', key: this.key })) this.key = '';
  }

  @action
  removeKey() {
    this.run(
      { action: 'key_plugin', key: '' },
      'Remove the plugin key? Installed plugins keep working, but private plugins are no longer offered or updated.',
    );
  }

  @action
  update(plugin) {
    this.run(
      { action: 'update_plugin', name: plugin.name },
      `Update ${plugin.name} to its newest matching release?`,
    );
  }

  @action
  remove(plugin) {
    this.run(
      { action: 'remove_plugin', name: plugin.name },
      `Remove ${plugin.name}? The original files come back.`,
    );
  }

  <template>
    <TrayPage @kind="Extend and override with git" @title="Plugins">
      <div aria-live="polite">
        {{#if this.successMessage}}
          <p class="notice">{{this.successMessage}}</p>
        {{/if}}
        {{#if this.errorMessage}}
          <p class="notice notice-danger">{{this.errorMessage}}</p>
        {{/if}}
      </div>

      {{#if this.log}}
        <details>
          <summary>Command output</summary>
          <pre class="output">{{this.log}}</pre>
        </details>
      {{/if}}

      {{#if this.isSupported}}
        {{#unless this.status.available}}
          <p class="notice">The project folder or the backups folder is not
            writable, so plugins cannot be changed.</p>
        {{/unless}}

        {{#unless this.status.junction_ready}}
          <p class="notice">{{junctionName}}
            does not match the installed plugins yet.
            {{#if this.status.junction_builds.length}}
              Build it and update it in
            {{else}}
              Update it in
            {{/if}}
            <LinkTo @route="desk.versions">Versions</LinkTo>.</p>
        {{/unless}}

        <form
          class="line-form"
          aria-label="Git repository"
          {{on "submit" this.install}}
        >
          <label for="plugin-url">Git repository</label>
          <input
            id="plugin-url"
            type="url"
            class="field"
            placeholder="https://github.com/name/plugin"
            value={{this.url}}
            disabled={{this.isLocked}}
            {{on "input" this.updateUrl}}
          />
          <button
            type="submit"
            class="button"
            disabled={{this.cannotInstall}}
          >{{if this.isRunning "Working" "Install"}}</button>
        </form>

        {{#if this.sharing}}
          <section class="block" id="publish-plugin">
            <h2 class="section-title">Publish {{this.sharing}} to Threads</h2>
            <p class="muted">A copy in applications/custom/.plugins is published
              before the installed version. Threads install the plugin from
              their own Plugins page.</p>
            <label class="setting">
              <span class="setting-name">Every Thread</span>
              <Toggle
                @value={{this.everyThread}}
                @onToggle={{this.setEveryThread}}
              />
            </label>
            {{#unless this.everyThread}}
              {{#each this.catalog.threads as |name|}}
                <label class="row">
                  <input
                    type="checkbox"
                    checked={{this.isPicked name}}
                    {{on "change" (fn this.pick name)}}
                  />
                  <span class="row-title">{{name}}</span>
                </label>
              {{else}}
                <p class="muted">No Threads were found. Check that loomd is
                  running.</p>
              {{/each}}
            {{/unless}}
            <div class="actions">
              <button
                type="button"
                class="button"
                disabled={{this.cannotShare}}
                {{on "click" (fn this.publish this.sharing)}}
              >Publish</button>
            </div>
          </section>
        {{/if}}

        {{#each this.status.plugins key="name" as |plugin|}}
          <section class="block">
            <div class="block-head">
              <h2 class="section-title">{{plugin.name}}
                <span class="muted">{{if plugin.active "on" "off"}}</span></h2>
              <span class="actions">
                {{#if (or (isFromGit plugin) (this.updateOf plugin))}}
                  <button
                    type="button"
                    class="text-button"
                    disabled={{this.isLocked}}
                    {{on "click" (fn this.update plugin)}}
                  >Update
                    <span
                      class="visually-hidden"
                    >{{plugin.name}}</span></button>
                {{/if}}
                {{#if this.isLoom}}
                  {{#unless (isOwnCopy plugin)}}
                    <button
                      type="button"
                      class="text-button"
                      disabled={{this.isLocked}}
                      {{on "click" (fn this.customise plugin)}}
                    >Customise
                      <span
                        class="visually-hidden"
                      >{{plugin.name}}</span></button>
                  {{/unless}}
                  <button
                    type="button"
                    class="text-button"
                    aria-expanded="{{this.isSharing plugin}}"
                    disabled={{this.isLocked}}
                    {{on "click" (fn this.openSharing plugin)}}
                  >Publish to Threads
                    <span
                      class="visually-hidden"
                    >{{plugin.name}}</span></button>
                {{/if}}
                <button
                  type="button"
                  class="text-button"
                  disabled={{this.isLocked}}
                  {{on "click" (fn this.remove plugin)}}
                >Remove
                  <span class="visually-hidden">{{plugin.name}}</span></button>
              </span>
            </div>
            {{#if plugin.description}}
              <p>{{plugin.description}}</p>
            {{/if}}
            {{#if plugin.reason}}
              <p class="danger">{{plugin.reason}}</p>
            {{else if (not plugin.active)}}
              <p class="danger">The files of this plugin are not applied. Update
                it to try again.</p>
            {{/if}}
            <dl class="facts">
              <dt>Installed</dt>
              <dd>{{versionOf plugin}}</dd>
              {{#if plugin.type}}
                <dt>Type</dt>
                <dd>{{plugin.type}}</dd>
              {{/if}}
              <dt>Source</dt>
              <dd>{{#if (isFromGit plugin)}}<a
                    href={{plugin.url}}
                    target="_blank"
                    rel="noopener noreferrer"
                  >{{plugin.url}}</a>{{else}}{{sourceOf plugin}}{{/if}}</dd>
              <dt>Allows</dt>
              <dd>Framework
                {{majorsOf plugin.tribe}},
                {{junctionName}}
                {{majorsOf plugin.junction}}</dd>
            </dl>
            <details>
              <summary>Files ({{countOf plugin}})</summary>
              <pre class="output">{{pathsOf plugin}}</pre>
            </details>
          </section>
        {{else}}
          <p class="muted">No plugins are installed.</p>
        {{/each}}

        {{#if this.catalog}}
          <section class="block">
            <h2 class="section-title">Available</h2>
            {{#each this.catalog.errors as |message|}}
              <p class="notice notice-danger">{{message}}</p>
            {{/each}}
            {{#each this.offers as |plugin|}}
              <div class="row row-line">
                <span class="row-title">{{plugin.name}}
                  <span class="muted">{{plugin.version}},
                    {{plugin.type}},
                    {{sourceOf plugin}}</span></span>
                {{#if plugin.runs_here}}
                  <button
                    type="button"
                    class="text-button"
                    disabled={{this.isLocked}}
                    {{on "click" (fn this.installOffer plugin)}}
                  >Install
                    <span
                      class="visually-hidden"
                    >{{plugin.name}}</span></button>
                {{else}}
                  <button
                    type="button"
                    class="text-button"
                    aria-expanded="{{this.isSharing plugin}}"
                    disabled={{this.isLocked}}
                    {{on "click" (fn this.openSharing plugin)}}
                  >Publish to Threads
                    <span
                      class="visually-hidden"
                    >{{plugin.name}}</span></button>
                {{/if}}
              </div>
              {{#if plugin.description}}
                <p class="muted">{{plugin.description}}</p>
              {{/if}}
            {{else}}
              <p class="muted">There are no other plugins for this installation.</p>
            {{/each}}
          </section>

          {{#if this.isLoom}}
            <section class="block">
              <h2 class="section-title">Published to Threads</h2>
              {{#each this.catalog.published key="name" as |plugin|}}
                <div class="row row-line">
                  <span class="row-title">{{plugin.name}}
                    <span class="muted">{{plugin.version}},
                      {{audienceOf plugin}}</span></span>
                  <button
                    type="button"
                    class="text-button"
                    aria-expanded="{{this.isSharing plugin}}"
                    disabled={{this.isLocked}}
                    {{on "click" (fn this.openSharing plugin)}}
                  >{{if plugin.changed "Publish changes" "Change"}}
                    <span
                      class="visually-hidden"
                    >{{plugin.name}}</span></button>
                  <button
                    type="button"
                    class="text-button"
                    disabled={{this.isLocked}}
                    {{on "click" (fn this.unpublish plugin)}}
                  >Stop
                    <span
                      class="visually-hidden"
                    >{{plugin.name}}</span></button>
                </div>
              {{else}}
                <p class="muted">No plugins are published to the Threads.</p>
              {{/each}}
            </section>

            <section class="block">
              <h2 class="section-title">Plugin key</h2>
              <p class="muted">{{if
                  this.catalog.has_key
                  "A key is saved. Enter a new one to replace it."
                  "A key shows the private plugins that were shared with this Loom."
                }}</p>
              <form
                class="line-form"
                aria-label="Plugin key"
                {{on "submit" this.saveKey}}
              >
                <label for="plugin-key">Key</label>
                <input
                  id="plugin-key"
                  type="password"
                  class="field"
                  autocomplete="off"
                  value={{this.key}}
                  disabled={{this.isLocked}}
                  {{on "input" this.updateKey}}
                />
                <button
                  type="submit"
                  class="button"
                  disabled={{or this.isLocked (not this.key)}}
                >Save</button>
              </form>
              {{#if this.catalog.has_key}}
                <button
                  type="button"
                  class="text-button danger"
                  disabled={{this.isLocked}}
                  {{on "click" this.removeKey}}
                >Remove the key</button>
              {{/if}}
            </section>
          {{/if}}
        {{/if}}
      {{else if this.status}}
        <p class="notice">Update the framework in
          <LinkTo @route="desk.versions">Versions</LinkTo>
          to use plugins.</p>
      {{else if (not this.errorMessage)}}
        <p class="muted">Loading plugins</p>
      {{/if}}
    </TrayPage>
  </template>
}
