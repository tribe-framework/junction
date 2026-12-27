import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn, get } from '@ember/helper';
import { TrackedObject } from 'tracked-built-ins';
import eq from 'ember-truth-helpers/helpers/eq';
import Diff from './diff.gjs';

const formatDate = (seconds) => new Date(seconds * 1000).toLocaleString();

const plural = (count, word) => `${count} ${word}${count === 1 ? '' : 's'}`;

export default class GitManagerComponent extends Component {
  @service code;

  @tracked status = null;
  @tracked isWorking = false;
  @tracked errorMessage = null;
  @tracked successMessage = null;
  @tracked advice = [];
  @tracked message = '';
  @tracked showsToken = false;
  @tracked opened = null;
  @tracked diff = null;
  resolutions = new TrackedObject();
  conflictId = null;

  constructor(owner, args) {
    super(owner, args);
    this.load();
  }

  get username() {
    return 'junction';
  }

  get tokenLabel() {
    return this.showsToken ? this.status.token : '••••••••••••••••';
  }

  get authUrl() {
    return this.status.url.replace(
      /^(https?:\/\/)/i,
      `$1${this.username}:${this.status.token}@`,
    );
  }

  get isPlainHttp() {
    return (
      /^http:/i.test(this.status.url) &&
      !/^http:\/\/(localhost|127\.0\.0\.1)[:/]/i.test(this.status.url)
    );
  }

  get cloneCommand() {
    return `git clone ${this.status.url}`;
  }

  get existingCommands() {
    return `git remote add tribe ${this.status.url}\ngit pull tribe ${this.status.branch} --no-rebase --allow-unrelated-histories\ngit push tribe HEAD:${this.status.branch}`;
  }

  get summary() {
    const { changes_total: total, ahead, behind } = this.status;
    if (!total && !ahead && !behind) return 'Everything is in sync.';
    return [
      total && `${plural(total, 'uncommitted change')} on this server`,
      ahead && `${plural(ahead, 'commit')} to publish`,
      behind && `${plural(behind, 'pushed commit')} to apply`,
    ]
      .filter(Boolean)
      .join(', ');
  }

  get cannotSync() {
    return (
      this.isWorking ||
      this.status.conflicts.some((file) => !this.resolutions[file.path])
    );
  }

  get hiddenChanges() {
    return this.status.changes_total - this.status.changes.length;
  }

  apply(data) {
    if (data.status !== 'success') {
      this.errorMessage = data.error_message ?? 'The request failed.';
      return false;
    }
    if (data.conflict_id !== this.conflictId) {
      Object.keys(this.resolutions).forEach(
        (key) => delete this.resolutions[key],
      );
      this.conflictId = data.conflict_id;
    }
    this.status = data;
    this.opened = null;
    return true;
  }

  async work(request) {
    this.isWorking = true;
    this.errorMessage = null;
    this.successMessage = null;
    this.advice = [];
    const data = await request();
    this.isWorking = false;
    return data;
  }

  @action
  async load() {
    this.apply(await this.work(() => this.code.request('git.php')));
  }

  @action
  async setup() {
    if (
      !confirm(
        'Start a new git history for this installation? An existing .git folder in the Tribe folder is deleted with its history and remotes. This cannot be undone. The files themselves do not change.',
      )
    )
      return;
    this.apply(
      await this.work(() => this.code.request('git.php', { action: 'setup' })),
    );
  }

  @action
  async sync(event) {
    event.preventDefault();
    const data = await this.work(() =>
      this.code.request('git.php', {
        action: 'sync',
        message: this.message,
        resolutions: { ...this.resolutions },
        conflict_id: this.status.conflict_id ?? '',
      }),
    );
    if (this.apply(data)) {
      this.message = '';
      this.successMessage = data.message;
      this.advice = data.advice;
      return;
    }
    const status = await this.code.request('git.php');
    if (status.status === 'success') this.apply(status);
  }

  @action
  async rotateToken() {
    if (
      !confirm(
        'Create a new access token? The current token stops working on every computer that uses it.',
      )
    )
      return;
    const data = await this.work(() =>
      this.code.request('git.php', { action: 'rotate_token' }),
    );
    if (data.status === 'success') {
      this.status = { ...this.status, token: data.token };
    } else {
      this.errorMessage = data.error_message;
    }
  }

  @action
  toggleToken() {
    this.showsToken = !this.showsToken;
  }

  @action
  copy(text) {
    navigator.clipboard.writeText(text);
  }

  @action
  updateMessage(event) {
    this.message = event.target.value;
  }

  @action
  resolve(path, side) {
    this.resolutions[path] = side;
  }

  @action
  async toggle(kind, key) {
    const id = `${kind}:${key}`;
    this.diff = null;
    if (this.opened === id) {
      this.opened = null;
      return;
    }
    this.opened = id;
    const name = kind === 'commit' ? 'sha' : 'path';
    const data = await this.code.request(
      `git.php?diff=${kind}&${name}=${encodeURIComponent(key)}`,
    );
    if (this.opened !== id) return;
    if (data.status === 'success') this.diff = data;
    else this.errorMessage = data.error_message;
  }

  isOpen = (kind, key) => this.opened === `${kind}:${key}`;

  <template>
    {{#if this.errorMessage}}
      <div class="alert alert-danger mt-3">{{this.errorMessage}}</div>
    {{/if}}
    {{#if this.successMessage}}
      <div class="alert alert-success mt-3">
        {{this.successMessage}}
        {{#each this.advice as |entry|}}
          <div class="mt-1">{{entry}}</div>
        {{/each}}
      </div>
    {{/if}}

    {{#if this.status}}
      {{#if this.status.ready}}
        {{#if this.status.nested.length}}
          <div class="alert alert-warning mt-3">
            These folders have their own git repository, so their files are not
            part of this one:
            {{#each this.status.nested as |path|}}
              <code class="me-2">{{path}}</code>
            {{/each}}
            Remove the
            <code>.git</code>
            folder inside them to include them.
          </div>
        {{/if}}

        <div class="card mt-3">
          <div
            class="card-header d-flex align-items-center justify-content-between"
          >
            <span><span class="fw-bold">Sync</span>
              <span
                class="badge text-bg-secondary ms-2"
              >{{this.status.branch}}</span></span>
            <button
              type="button"
              class="btn btn-sm btn-outline-secondary"
              disabled={{this.isWorking}}
              {{on "click" this.load}}
            >Refresh</button>
          </div>
          <div class="card-body">
            <p>{{this.summary}}</p>

            {{#if this.status.conflicts.length}}
              <div class="alert alert-warning">
                Both sides changed these files. Choose the version to keep for
                each one. The live files do not change until you sync.
              </div>
              {{#each this.status.conflicts key="path" as |file|}}
                <div
                  class="d-flex align-items-center justify-content-between flex-wrap gap-2 border-bottom py-1"
                >
                  <button
                    type="button"
                    class="btn btn-sm btn-link font-monospace p-0"
                    {{on "click" (fn this.toggle "conflict" file.path)}}
                  >{{file.path}}</button>
                  <span class="d-flex gap-3 small">
                    <label><input
                        type="radio"
                        name="conflict-{{file.path}}"
                        checked={{eq (get this.resolutions file.path) "server"}}
                        {{on "change" (fn this.resolve file.path "server")}}
                      />
                      This server{{unless file.server " (deleted)"}}</label>
                    <label><input
                        type="radio"
                        name="conflict-{{file.path}}"
                        checked={{eq (get this.resolutions file.path) "remote"}}
                        {{on "change" (fn this.resolve file.path "remote")}}
                      />
                      Pushed{{unless file.remote " (deleted)"}}</label>
                  </span>
                </div>
                {{#if (this.isOpen "conflict" file.path)}}
                  {{#if this.diff}}
                    <div class="small text-muted mt-1">Red lines are on this
                      server. Green lines were pushed.</div>
                    <Diff @diff={{this.diff}} />
                  {{/if}}
                {{/if}}
              {{/each}}
            {{/if}}

            <form class="input-group mt-3" {{on "submit" this.sync}}>
              <input
                type="text"
                class="form-control"
                placeholder="Describe the changes on this server (optional)"
                aria-label="Commit message"
                value={{this.message}}
                {{on "input" this.updateMessage}}
              />
              <button
                type="submit"
                class="btn btn-primary"
                disabled={{this.cannotSync}}
              >{{if this.isWorking "Working" "Sync"}}</button>
            </form>
          </div>
        </div>

        {{#if this.status.changes.length}}
          <div class="card mt-3">
            <div class="card-header fw-bold">Changes on this server</div>
            <div class="card-body py-2">
              {{#each this.status.changes key="path" as |change|}}
                <div class="small">
                  <span
                    class="badge text-bg-secondary fw-normal"
                  >{{change.state}}</span>
                  <button
                    type="button"
                    class="btn btn-sm btn-link font-monospace p-0"
                    {{on "click" (fn this.toggle "change" change.path)}}
                  >{{change.path}}</button>
                </div>
                {{#if (this.isOpen "change" change.path)}}
                  {{#if this.diff}}<Diff @diff={{this.diff}} />{{/if}}
                {{/if}}
              {{/each}}
              {{#if this.hiddenChanges}}
                <div class="small text-muted">and
                  {{this.hiddenChanges}}
                  more</div>
              {{/if}}
            </div>
          </div>
        {{/if}}

        {{#if this.status.incoming.length}}
          <div class="card mt-3">
            <div class="card-header fw-bold">Pushed, not applied yet</div>
            <div class="card-body py-2">
              {{#each this.status.incoming key="sha" as |commit|}}
                <div class="small">
                  <button
                    type="button"
                    class="btn btn-sm btn-link font-monospace p-0"
                    {{on "click" (fn this.toggle "commit" commit.sha)}}
                  >{{commit.short}}</button>
                  {{commit.subject}}
                  <span class="text-muted">{{commit.author}},
                    {{formatDate commit.time}}</span>
                </div>
                {{#if (this.isOpen "commit" commit.sha)}}
                  {{#if this.diff}}<Diff @diff={{this.diff}} />{{/if}}
                {{/if}}
              {{/each}}
            </div>
          </div>
        {{/if}}

        <div class="card mt-3">
          <div class="card-header fw-bold">Connect from your computer</div>
          <div class="card-body">
            {{#if this.isPlainHttp}}
              <div class="alert alert-warning">
                This address uses HTTP, so the token travels unencrypted. Set
                <code>TRIBE_API_URL</code>
                to an HTTPS address.
              </div>
            {{/if}}
            <dl class="row small mb-2">
              <dt class="col-sm-3">URL</dt>
              <dd class="col-sm-9 font-monospace">{{this.status.url}}</dd>
              <dt class="col-sm-3">Username</dt>
              <dd class="col-sm-9 font-monospace">{{this.username}}</dd>
              <dt class="col-sm-3">Access token</dt>
              <dd class="col-sm-9"><span
                  class="font-monospace text-break"
                >{{this.tokenLabel}}</span></dd>
            </dl>
            <div class="d-flex flex-wrap gap-2 mb-3">
              <button
                type="button"
                class="btn btn-sm btn-outline-secondary"
                {{on "click" this.toggleToken}}
              >{{if this.showsToken "Hide token" "Show token"}}</button>
              <button
                type="button"
                class="btn btn-sm btn-outline-secondary"
                {{on "click" (fn this.copy this.status.token)}}
              >Copy token</button>
              <button
                type="button"
                class="btn btn-sm btn-outline-secondary"
                {{on "click" (fn this.copy this.authUrl)}}
              >Copy URL with token</button>
              <button
                type="button"
                class="btn btn-sm btn-outline-danger"
                disabled={{this.isWorking}}
                {{on "click" this.rotateToken}}
              >New token</button>
            </div>
            <div class="small">New copy:</div>
            <pre
              class="small bg-body-tertiary border p-2"
            >{{this.cloneCommand}}</pre>
            <div class="small">Existing Tribe folder:</div>
            <pre
              class="small bg-body-tertiary border p-2 mb-0"
            >{{this.existingCommands}}</pre>
          </div>
        </div>

        <div class="card mt-3">
          <div class="card-header fw-bold">History</div>
          <div class="card-body py-2">
            {{#each this.status.history key="sha" as |commit|}}
              <div class="small">
                <button
                  type="button"
                  class="btn btn-sm btn-link font-monospace p-0"
                  {{on "click" (fn this.toggle "commit" commit.sha)}}
                >{{commit.short}}</button>
                {{commit.subject}}
                <span class="text-muted">{{commit.author}},
                  {{formatDate commit.time}}</span>
              </div>
              {{#if (this.isOpen "commit" commit.sha)}}
                {{#if this.diff}}<Diff @diff={{this.diff}} />{{/if}}
              {{/if}}
            {{/each}}
          </div>
        </div>
      {{else}}
        <div class="card mt-3">
          <div class="card-body">
            <p>Tribe can host a git repository of this whole installation. You
              push to it from your computer, and Sync exchanges the changes with
              the live files.</p>
            <p class="small text-muted">The history starts today. The first
              commit holds every file except those in
              <code>.gitignore</code>, such as
              <code>.env</code>
              and
              <code>uploads</code>. If the Tribe folder already has a
              <code>.git</code>
              folder, it is deleted with its history and remotes.</p>
            <button
              type="button"
              class="btn btn-primary"
              disabled={{this.isWorking}}
              {{on "click" this.setup}}
            >{{if this.isWorking "Setting up" "Set up git"}}</button>
          </div>
        </div>
      {{/if}}
    {{else if this.isWorking}}
      <div class="text-center text-muted p-5">Loading</div>
    {{/if}}
  </template>
}
