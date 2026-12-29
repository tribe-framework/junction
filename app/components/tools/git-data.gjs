import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import eq from 'ember-truth-helpers/helpers/eq';
import CopyButton from '../ui/copy-button.gjs';
import GitDiff from './git-diff.gjs';

const plural = (count, word) => `${count} ${word}${count === 1 ? '' : 's'}`;

const formatDate = (seconds) => new Date(seconds * 1000).toLocaleString();

const describe = (branch) =>
  [
    plural(branch.records, 'record'),
    plural(branch.files, 'file'),
    formatDate(branch.created_at),
    branch.pushed_at && `pushed ${formatDate(branch.pushed_at)}`,
    branch.exists
      ? branch.changes && plural(branch.changes, 'change')
      : 'no longer in the hosted git',
  ]
    .filter(Boolean)
    .join(', ');

const isBackup = (branch) => branch.kind === 'backup';

export default class GitDataComponent extends Component {
  @service code;
  @service object;

  @tracked branches = null;
  @tracked access = null;
  @tracked isWorking = false;
  @tracked errorMessage = null;
  @tracked successMessage = null;
  @tracked failed = [];
  @tracked opened = null;
  @tracked diff = null;

  constructor(owner, args) {
    super(owner, args);
    this.load();
  }

  get agentAccess() {
    if (this.access?.token !== this.args.token) return null;
    const dataUrl = this.args.url.replace(/\/git\/[^/]*$/, '/data.php');
    return `Search the database and get the result as a git branch:

curl -X POST '${dataUrl}' \\
  -H 'Authorization: Bearer ${this.access.key}' \\
  -H 'Content-Type: application/json' \\
  -d '{"q": "search words", "limit": 100}'

Optional fields: "type" limits the search to one type, "ids" adds records by id.
The response names the branch. Clone only that branch:

git clone --single-branch --branch BRANCH ${this.args.authUrl}

records/<type>/<id>.json holds one record per file. uploads/ holds the files.
Commit changes and push them to the same branch.
Name a new record file with letters, such as records/<type>/new-1.json, and leave out its id.
Delete a record file to delete the record.
Nothing reaches the database until a person pushes the branch in Junction.`;
  }

  cloneCommand = (branch) =>
    `git clone --single-branch --branch ${branch.name} ${this.args.url}`;

  isOpen = (branch) => this.opened === branch.name;

  async work(request) {
    this.isWorking = true;
    this.errorMessage = null;
    this.successMessage = null;
    this.failed = [];
    const data = await request();
    this.isWorking = false;
    if (data.status === 'success') return data;
    this.errorMessage = data.error_message ?? 'The request failed.';
    return null;
  }

  send(body) {
    return this.work(() => this.code.request('data.php', body));
  }

  @action
  async load() {
    const data = await this.send();
    if (data) this.branches = data.branches;
  }

  @action
  async createAccess() {
    const { token } = this.args;
    const data = await this.send({ action: 'agent_key' });
    if (data) this.access = { key: data.apikey, token };
  }

  @action
  async toggle(branch) {
    this.diff = null;
    if (this.isOpen(branch)) {
      this.opened = null;
      return;
    }
    this.opened = branch.name;
    const data = await this.code.request(
      `git.php?diff=data&path=${encodeURIComponent(branch.name)}`,
    );
    if (!this.isOpen(branch)) return;
    if (data.status === 'success') this.diff = data;
    else this.errorMessage = data.error_message;
  }

  @action
  async push(branch) {
    const plan = await this.send({ action: 'preview', branch: branch.name });
    if (!plan) return;
    const steps = [
      plan.create && `create ${plural(plan.create, 'record')}`,
      plan.update && `overwrite ${plural(plan.update, 'record')}`,
      plan.delete && `delete ${plural(plan.delete, 'record')}`,
      plan.upload && `write ${plural(plan.upload, 'upload')}`,
    ].filter(Boolean);
    const kept = plan.kept
      ? ` ${plural(plan.kept, 'upload')} removed in the branch will stay on the server.`
      : '';
    if (!steps.length) {
      this.successMessage = `This branch has nothing to push.${kept}`;
      return;
    }
    if (
      !confirm(
        `Push ${branch.name} to the database? This will ${steps.join(', ')}. The branch replaces newer versions of these records and files. The current versions are saved in a backup branch first.${kept}`,
      )
    )
      return;
    const data = await this.send({
      action: 'push',
      branch: branch.name,
      tip: plan.tip,
    });
    if (!data) return;
    data.events.forEach(({ type, event, id }) =>
      this.object.callHook(type, event, id),
    );
    this.opened = null;
    await Promise.all([this.load(), this.object.changed()]);
    this.successMessage = `Pushed. The earlier versions are in ${data.backup}.`;
    this.failed = data.failed;
  }

  @action
  async remove(branch) {
    if (
      !confirm(
        `Delete ${branch.name} from the hosted git? The database does not change. Copies that were already cloned remain.`,
      )
    )
      return;
    const data = await this.send({ action: 'delete', branch: branch.name });
    if (data) this.branches = data.branches;
  }

  <template>
    <section class="block">
      <div class="block-head">
        <h2 class="section-title">Data branches</h2>
        <span class="actions">
          <button
            type="button"
            class="text-button"
            disabled={{this.isWorking}}
            {{on "click" this.load}}
          >Refresh</button>
          <button
            type="button"
            class="text-button"
            disabled={{this.isWorking}}
            {{on "click" this.createAccess}}
          >Agent access</button>
        </span>
      </div>
      <p class="muted">An AI agent searches the database and receives the
        matching records and uploads in a branch. Nothing returns to the
        database until you push the branch here.</p>

      <div aria-live="polite">
        {{#if this.errorMessage}}
          <p class="notice notice-danger">{{this.errorMessage}}</p>
        {{/if}}
        {{#if this.successMessage}}
          <p class="notice">{{this.successMessage}}</p>
        {{/if}}
        {{#each this.failed as |entry|}}
          <p class="notice notice-danger">Not written: {{entry}}</p>
        {{/each}}
      </div>

      {{#if this.agentAccess}}
        <p class="notice">The key reads every record except secrets, and the git
          URL can push code. New token ends both.</p>
        <pre class="output">{{this.agentAccess}}</pre>
        <CopyButton @text={{this.agentAccess}} @label="Copy agent access" />
      {{/if}}

      {{#each this.branches key="name" as |branch|}}
        <div class="row-line">
          <button
            type="button"
            class="row"
            disabled={{eq branch.exists false}}
            aria-expanded="{{this.isOpen branch}}"
            {{on "click" (fn this.toggle branch)}}
          >
            <span class="row-title mono">{{branch.name}}</span>
            <span class="muted">{{describe branch}}</span>
          </button>
          <p class="muted">{{if (isBackup branch) "Backup before the push of"}}
            {{branch.query}}</p>
          <div class="actions">
            {{#if branch.exists}}
              <CopyButton @text={{branch.name}} @label="Copy name" />
              <CopyButton
                @text={{this.cloneCommand branch}}
                @label="Copy clone command"
              />
              <button
                type="button"
                class="text-button"
                disabled={{this.isWorking}}
                {{on "click" (fn this.push branch)}}
              >{{if
                  (isBackup branch)
                  "Restore to database"
                  "Push to database"
                }}</button>
            {{/if}}
            <button
              type="button"
              class="text-button danger"
              disabled={{this.isWorking}}
              {{on "click" (fn this.remove branch)}}
            >Delete</button>
          </div>
          {{#if (this.isOpen branch)}}
            {{#if this.diff.diff}}
              <GitDiff @diff={{this.diff}} />
            {{else if this.diff}}
              <p class="muted">No changes since the last export or push.</p>
            {{/if}}
          {{/if}}
        </div>
      {{else}}
        {{#if (eq this.branches.length 0)}}
          <p class="muted">No data branches yet</p>
        {{/if}}
      {{/each}}
    </section>
  </template>
}
