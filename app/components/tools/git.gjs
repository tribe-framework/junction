import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn, get } from '@ember/helper';
import { TrackedObject } from 'tracked-built-ins';
import eq from 'ember-truth-helpers/helpers/eq';
import ENV from 'junction/config/environment';
import { isPlainHttp, withToken } from '../../utils/git-access.js';
import junctionName from '../../utils/junction-name.js';
import TrayPage from '../tray/page.gjs';
import CopyButton from '../ui/copy-button.gjs';
import GitTabs from './git-tabs.gjs';
import GitCommits from './git-commits.gjs';
import GitData from './git-data.gjs';
import GitDiff from './git-diff.gjs';

const plural = (count, word) => `${count} ${word}${count === 1 ? '' : 's'}`;

export default class GitComponent extends Component {
  @service code;
  @service object;

  @tracked status = null;
  @tracked branches = [];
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
    return ENV.JUNCTION_SLUG;
  }

  get tokens() {
    const { url, token, read_token: readToken } = this.status;
    return [
      { level: 'read', title: 'Read-only token', token: readToken },
      { level: 'deploy', title: 'All access token', token },
    ].map((entry) => ({
      ...entry,
      label: this.showsToken ? entry.token : '••••••••••••••••',
      url: withToken(url, this.username, entry.token),
    }));
  }

  get isPlainHttp() {
    return isPlainHttp(this.status.url);
  }

  get cloneCommand() {
    return `git clone --single-branch ${this.status.url}`;
  }

  get existingCommands() {
    return `git remote add server ${this.status.url}\ngit pull server ${this.status.branch} --no-rebase --allow-unrelated-histories\ngit push server HEAD:${this.status.branch}`;
  }

  get pendingData() {
    return this.branches.filter(
      (branch) =>
        branch.kind === 'export' && branch.exists && branch.changes > 0,
    );
  }

  get pastData() {
    return this.branches.filter((branch) => !this.pendingData.includes(branch));
  }

  get hasPushed() {
    return this.status.incoming.length > 0 || this.pendingData.length > 0;
  }

  get summary() {
    const { changes_total: total, ahead, behind } = this.status;
    const data = this.pendingData.length;
    if (!total && !ahead && !behind && !data) return 'Everything is in sync.';
    return [
      total && `${plural(total, 'uncommitted change')} on this server`,
      ahead && `${plural(ahead, 'commit')} to publish`,
      behind && `${plural(behind, 'pushed commit')} to apply`,
      data && `${data} data ${data === 1 ? 'branch' : 'branches'} to apply`,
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
    await this.loadData();
  }

  async loadData() {
    if (!this.status?.ready) return;
    const data = await this.code.request('data.php');
    if (data.status === 'success') this.branches = data.branches;
    else this.errorMessage = data.error_message;
  }

  async planData(branches) {
    const plans = [];
    const problems = [];
    for (const { name } of branches) {
      const plan = await this.code.request('data.php', {
        action: 'preview',
        branch: name,
      });
      if (plan.status === 'success') plans.push({ ...plan, name });
      else problems.push(`${name}: ${plan.error_message}`);
    }
    return { plans, problems };
  }

  describePlan(plan) {
    const steps = [
      plan.create && `create ${plural(plan.create, 'record')}`,
      plan.update && `overwrite ${plural(plan.update, 'record')}`,
      plan.delete && `delete ${plural(plan.delete, 'record')}`,
      plan.upload && `write ${plural(plan.upload, 'file')}`,
      plan.kept && `keep ${plural(plan.kept, 'file')} that the branch removed`,
    ].filter(Boolean);
    return `${plan.name}: ${steps.join(', ') || 'nothing to change'}`;
  }

  async applyData(plans) {
    const notes = [];
    const problems = [];
    for (const plan of plans) {
      if (!plan.create && !plan.update && !plan.delete && !plan.upload)
        continue;
      const data = await this.code.request('data.php', {
        action: 'push',
        branch: plan.name,
        tip: plan.tip,
      });
      if (data.status !== 'success') {
        problems.push(`${plan.name}: ${data.error_message}`);
        continue;
      }
      problems.push(...data.failed.map((entry) => `Not written: ${entry}`));
      notes.push(
        `Applied ${plan.name}. The earlier versions are in ${data.backup}.`,
      );
      data.events.forEach(({ type, event, id }) =>
        this.object.callHook(type, event, id),
      );
    }
    if (notes.length) await this.object.changed();
    return { notes, problems };
  }

  @action
  async setup() {
    if (
      !confirm(
        'Start a new git history for this installation? An existing .git folder in the project folder is deleted with its history and remotes. This cannot be undone. The files themselves do not change.',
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
    const { plans, problems } = await this.work(() =>
      this.planData(this.pendingData),
    );
    const { outside, outside_id: outsideId } = this.status;
    const warnings = [
      outside.length &&
        `The pushed commits change files outside the applications folder:\n${outside.slice(0, 10).join('\n')}${outside.length > 10 ? `\nand ${outside.length - 10} more` : ''}`,
      plans.length &&
        `The database will change. The current versions are saved in a backup first.\n${plans.map((plan) => this.describePlan(plan)).join('\n')}`,
    ].filter(Boolean);
    if (
      warnings.length &&
      !confirm(`${warnings.join('\n\n')}\n\nContinue with the sync?`)
    )
      return;

    const data = await this.work(() =>
      this.code.request('git.php', {
        action: 'sync',
        message: this.message,
        resolutions: { ...this.resolutions },
        conflict_id: this.status.conflict_id ?? '',
        accepted: outsideId ?? '',
      }),
    );
    if (!this.apply(data)) {
      const status = await this.code.request('git.php');
      if (status.status === 'success') this.apply(status);
      return;
    }
    this.message = '';
    const applied = await this.work(() => this.applyData(plans));
    await this.loadData();
    this.successMessage = data.message;
    this.advice = [...applied.notes, ...data.advice];
    this.errorMessage = [...problems, ...applied.problems].join(' ') || null;
  }

  @action
  async restore(branch) {
    const { plans, problems } = await this.work(() => this.planData([branch]));
    if (problems.length) {
      this.errorMessage = problems.join(' ');
      return;
    }
    if (
      !confirm(
        `Restore the earlier versions? The current versions are saved in a new backup first.\n${this.describePlan(plans[0])}`,
      )
    )
      return;
    const applied = await this.work(() => this.applyData(plans));
    this.opened = null;
    await this.loadData();
    this.successMessage = applied.notes.join(' ') || null;
    this.errorMessage = applied.problems.join(' ') || null;
  }

  @action
  async removeData(branch) {
    if (
      !confirm(
        `Delete ${branch.name} from the hosted git? The database does not change. Copies that were already cloned remain.`,
      )
    )
      return;
    const data = await this.work(() =>
      this.code.request('data.php', { action: 'delete', branch: branch.name }),
    );
    if (data.status === 'success') this.branches = data.branches;
    else this.errorMessage = data.error_message;
  }

  @action
  async rotateToken(level) {
    if (
      !confirm(
        `Create a new ${level === 'read' ? 'read-only' : 'all access'} token? The current one stops working everywhere it is used.`,
      )
    )
      return;
    const data = await this.work(() =>
      this.code.request('git.php', { action: 'rotate_token', level }),
    );
    if (data.status === 'success') {
      this.status = {
        ...this.status,
        token: data.token,
        read_token: data.read_token,
      };
      this.errorMessage = data.warning ?? null;
    } else {
      this.errorMessage = data.error_message;
    }
  }

  @action
  toggleToken() {
    this.showsToken = !this.showsToken;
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
    <TrayPage
      @kind="One repository of this whole installation"
      @title="Git & AI"
    >
      <:tabs><GitTabs /></:tabs>
      <:default>
        <div aria-live="polite">
          {{#if this.errorMessage}}
            <p class="notice notice-danger">{{this.errorMessage}}</p>
          {{/if}}
          {{#if this.successMessage}}
            <div class="notice">
              {{this.successMessage}}
              {{#each this.advice as |entry|}}
                <div>{{entry}}</div>
              {{/each}}
            </div>
          {{/if}}
        </div>

        {{#if this.status}}
          {{#if this.status.ready}}
            {{#if this.status.nested.length}}
              <p class="notice">These folders have their own git repository, so
                their files are not part of this one:
                {{#each this.status.nested as |path|}}
                  <code>{{path}}</code>
                {{/each}}
                Remove the
                <code>.git</code>
                folder inside them to include them.</p>
            {{/if}}

            <section class="block">
              <div class="block-head">
                <h2 class="section-title">Sync
                  <span class="muted">{{this.status.branch}}</span></h2>
                <button
                  type="button"
                  class="text-button"
                  disabled={{this.isWorking}}
                  {{on "click" this.load}}
                >Refresh</button>
              </div>
              <p>{{this.summary}}</p>

              {{#if this.status.conflicts.length}}
                <p class="notice">Both sides changed these files. Choose the
                  version to keep for each one. The live files do not change
                  until you sync.</p>
                {{#each this.status.conflicts key="path" as |file|}}
                  <div class="row row-line">
                    <button
                      type="button"
                      class="row-title mono"
                      {{on "click" (fn this.toggle "conflict" file.path)}}
                    >{{file.path}}</button>
                    <span class="actions">
                      <label class="check"><input
                          type="radio"
                          name="conflict-{{file.path}}"
                          checked={{eq
                            (get this.resolutions file.path)
                            "server"
                          }}
                          {{on "change" (fn this.resolve file.path "server")}}
                        />
                        This server{{unless file.server " (deleted)"}}</label>
                      <label class="check"><input
                          type="radio"
                          name="conflict-{{file.path}}"
                          checked={{eq
                            (get this.resolutions file.path)
                            "remote"
                          }}
                          {{on "change" (fn this.resolve file.path "remote")}}
                        />
                        Pushed{{unless file.remote " (deleted)"}}</label>
                    </span>
                  </div>
                  {{#if (this.isOpen "conflict" file.path)}}
                    {{#if this.diff}}
                      <p class="muted">Red lines are on this server. Green lines
                        were pushed.</p>
                      <GitDiff @diff={{this.diff}} />
                    {{/if}}
                  {{/if}}
                {{/each}}
              {{/if}}

              <form class="line-form" {{on "submit" this.sync}}>
                <label for="commit-message">Describe the changes on this server
                  (optional)</label>
                <input
                  id="commit-message"
                  type="text"
                  class="field"
                  value={{this.message}}
                  {{on "input" this.updateMessage}}
                />
                <button
                  type="submit"
                  class="button"
                  disabled={{this.cannotSync}}
                >{{if this.isWorking "Working" "Sync"}}</button>
              </form>
            </section>

            {{#if this.status.changes.length}}
              <section class="block">
                <h2 class="section-title">Changes on this server</h2>
                {{#each this.status.changes key="path" as |change|}}
                  <button
                    type="button"
                    class="row"
                    {{on "click" (fn this.toggle "change" change.path)}}
                  >
                    <span class="row-title mono">{{change.path}}</span>
                    <span class="muted">{{change.state}}</span>
                  </button>
                  {{#if (this.isOpen "change" change.path)}}
                    {{#if this.diff}}<GitDiff @diff={{this.diff}} />{{/if}}
                  {{/if}}
                {{/each}}
                {{#if this.hiddenChanges}}
                  <p class="muted">and {{this.hiddenChanges}} more</p>
                {{/if}}
              </section>
            {{/if}}

            {{#if this.hasPushed}}
              <section class="block">
                <h2 class="section-title">Pushed, not applied yet</h2>
                <GitCommits
                  @commits={{this.status.incoming}}
                  @isOpen={{this.isOpen}}
                  @onToggle={{this.toggle}}
                  @diff={{this.diff}}
                />
                <GitData
                  @branches={{this.pendingData}}
                  @url={{this.status.url}}
                  @isOpen={{this.isOpen}}
                  @onToggle={{this.toggle}}
                  @onDelete={{this.removeData}}
                  @deleteLabel="Discard"
                  @diff={{this.diff}}
                  @isWorking={{this.isWorking}}
                />
              </section>
            {{/if}}

            <section class="block">
              <h2 class="section-title">Connect from your computer</h2>
              {{#if this.isPlainHttp}}
                <p class="notice">This address uses HTTP, so the token travels
                  unencrypted. Set
                  <code>TRIBE_API_URL</code>
                  to an HTTPS address.</p>
              {{/if}}
              <dl class="facts">
                <dt>URL</dt>
                <dd class="mono">{{this.status.url}}</dd>
                <dt>Username</dt>
                <dd class="mono">{{this.username}}</dd>
              </dl>
              <p class="muted">Both tokens can read everything. Only the all
                access token can push and deploy.</p>
              {{#each this.tokens key="level" as |entry|}}
                <dl class="facts">
                  <dt>{{entry.title}}</dt>
                  <dd class="mono">{{entry.label}}</dd>
                </dl>
                <div class="actions">
                  <CopyButton @text={{entry.token}} @label="Copy token" />
                  <CopyButton
                    @text={{entry.url}}
                    @label="Copy URL with token"
                  />
                  <button
                    type="button"
                    class="text-button danger"
                    disabled={{this.isWorking}}
                    {{on "click" (fn this.rotateToken entry.level)}}
                  >New token</button>
                </div>
              {{/each}}
              <button
                type="button"
                class="text-button"
                {{on "click" this.toggleToken}}
              >{{if this.showsToken "Hide tokens" "Show tokens"}}</button>
              <p class="muted">New copy</p>
              <pre class="output">{{this.cloneCommand}}</pre>
              <p class="muted">Existing project folder</p>
              <pre class="output">{{this.existingCommands}}</pre>
            </section>

            <section class="block">
              <h2 class="section-title">History</h2>
              <GitCommits
                @commits={{this.status.history}}
                @isOpen={{this.isOpen}}
                @onToggle={{this.toggle}}
                @diff={{this.diff}}
              />
            </section>

            {{#if this.pastData.length}}
              <section class="block">
                <h2 class="section-title">Data history</h2>
                <GitData
                  @branches={{this.pastData}}
                  @url={{this.status.url}}
                  @isOpen={{this.isOpen}}
                  @onToggle={{this.toggle}}
                  @onRestore={{this.restore}}
                  @onDelete={{this.removeData}}
                  @deleteLabel="Delete"
                  @diff={{this.diff}}
                  @isWorking={{this.isWorking}}
                />
              </section>
            {{/if}}
          {{else}}
            <p>{{junctionName}}
              can host a git repository of this whole installation. You push to
              it from your computer, and Sync exchanges the changes with the
              live files.</p>
            <p class="muted">The history starts today. The first commit holds
              every file except those in
              <code>.gitignore</code>, such as
              <code>.env</code>
              and
              <code>uploads</code>. If the project folder already has a
              <code>.git</code>
              folder, it is deleted with its history and remotes.</p>
            <button
              type="button"
              class="button"
              disabled={{this.isWorking}}
              {{on "click" this.setup}}
            >{{if this.isWorking "Setting up" "Set up git"}}</button>
          {{/if}}
        {{else if this.isWorking}}
          <p class="muted">Loading</p>
        {{/if}}
      </:default>
    </TrayPage>
  </template>
}
