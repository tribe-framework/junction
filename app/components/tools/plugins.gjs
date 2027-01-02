import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import not from 'ember-truth-helpers/helpers/not';
import ENV from 'junction/config/environment';
import junctionName from '../../utils/junction-name.js';
import TrayPage from '../tray/page.gjs';

const versionOf = (plugin) => plugin.tag ?? plugin.commit.slice(0, 7);

const majorsOf = (majors) => majors.join(', ');

const pathsOf = (plugin) =>
  Object.entries(plugin.files)
    .flatMap(([side, files]) => files.map((file) => `${side}/${file}`))
    .join('\n');

const countOf = (plugin) =>
  plugin.files.tribe.length + plugin.files.junction.length;

export default class PluginsComponent extends Component {
  @tracked status = null;
  @tracked url = '';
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
      } else {
        this.errorMessage = data.error_message ?? 'Could not load plugins.';
      }
    } catch {
      this.errorMessage = 'Could not reach the server.';
    }
  }

  async run(body, question) {
    if (!confirm(question)) return false;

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

        <form class="line-form" {{on "submit" this.install}}>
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

        {{#each this.status.plugins key="name" as |plugin|}}
          <section class="block">
            <div class="block-head">
              <h2 class="section-title">{{plugin.name}}
                <span class="muted">{{if plugin.active "on" "off"}}</span></h2>
              <span class="actions">
                <button
                  type="button"
                  class="text-button"
                  disabled={{this.isLocked}}
                  {{on "click" (fn this.update plugin)}}
                >Update
                  <span class="visually-hidden">{{plugin.name}}</span></button>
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
              <dt>Repository</dt>
              <dd><a
                  href={{plugin.url}}
                  target="_blank"
                  rel="noopener noreferrer"
                >{{plugin.url}}</a></dd>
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
