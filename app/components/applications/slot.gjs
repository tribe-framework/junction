import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import XToggle from '../x-toggle.gjs';
import Controls from './controls.gjs';
import Download from './download.gjs';
import Dropzone from './dropzone.gjs';

const NAME_RE = /^[a-z][a-z0-9-]{1,63}$/;

const slug = (raw) =>
  raw
    .replace(/( \(\d+\))?\.zip$/i, '')
    .replace(/([a-z0-9])([A-Z])/g, '$1-$2')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^[^a-z]+|-+$/g, '');

export default class ApplicationsSlotComponent extends Component {
  @service applications;

  @tracked isReplacing = false;
  @tracked newName = '';

  get occupant() {
    return this.args.site.slot?.name ?? null;
  }

  get showsForm() {
    return !this.occupant || this.isReplacing;
  }

  get canCreate() {
    return NAME_RE.test(this.newName) && !this.applications.isLocked;
  }

  get cannotCreate() {
    return !this.canCreate;
  }

  get deployedAt() {
    const seconds = this.args.site.slot?.deployed_at;
    return seconds ? new Date(seconds * 1000).toLocaleString() : null;
  }

  confirmReplace(name) {
    return (
      !this.occupant ||
      confirm(
        `Put ${name} in ${this.args.site.target} and delete the current folder applications/${this.occupant} from the server? This cannot be undone. The published site stays online until you deploy.`,
      )
    );
  }

  @action
  async send(file, suggestion) {
    const name = prompt('Folder name in applications/', slug(suggestion));
    if (name === null || !this.confirmReplace(name)) return;
    await this.applications.upload(
      file,
      name.trim(),
      this.args.site.target,
      this.occupant,
    );
    this.isReplacing = false;
  }

  @action
  toggleReplace() {
    this.isReplacing = !this.isReplacing;
  }

  @action
  updateName(event) {
    this.newName = event.target.value.trim();
  }

  @action
  async create(event) {
    event.preventDefault();
    if (!this.canCreate || !this.confirmReplace(this.newName)) return;
    const started = await this.applications.run({
      action: 'create',
      name: this.newName,
      target: this.args.site.target,
      replace: this.occupant ?? '',
    });
    if (started) {
      this.newName = '';
      this.isReplacing = false;
    }
  }

  @action
  async useExisting(name) {
    if (!this.confirmReplace(name)) return;
    await this.applications.run({
      action: 'assign',
      name,
      target: this.args.site.target,
      replace: this.occupant ?? '',
    });
    this.isReplacing = false;
  }

  <template>
    <div class="card h-100">
      <div
        class="card-header d-flex align-items-center justify-content-between"
      >
        <span>
          <span class="fw-bold">{{@site.target}}</span>
          {{#if @site.url}}
            <a
              class="small text-muted ms-2"
              href={{@site.url}}
              target="_blank"
              rel="noopener noreferrer"
            >{{@site.domain}}</a>
          {{/if}}
        </span>
        {{#if this.occupant}}
          <button
            type="button"
            class="btn btn-sm btn-link p-0"
            {{on "click" this.toggleReplace}}
          >{{if this.isReplacing "Keep current" "Replace"}}</button>
        {{/if}}
      </div>

      <div class="card-body">
        {{#if this.showsForm}}
          <Dropzone @label="an ember-tribe folder" @onFile={{this.send}} />

          <form class="mt-3" {{on "submit" this.create}}>
            <label class="form-label small" for="new-{{@site.target}}">Or create
              a new application</label>
            <div class="input-group">
              <input
                id="new-{{@site.target}}"
                type="text"
                class="form-control"
                placeholder="folder-name"
                autocomplete="off"
                value={{this.newName}}
                {{on "input" this.updateName}}
              />
              <button
                type="submit"
                class="btn btn-primary"
                disabled={{this.cannotCreate}}
              >Create</button>
            </div>
            <div class="form-text">Use lowercase letters, digits and hyphens.</div>
          </form>

          {{#if this.applications.status.unassigned.length}}
            <div class="small mt-3">Or use a folder that is already in
              <code>applications/</code>:</div>
            {{#each this.applications.status.unassigned as |name|}}
              <button
                type="button"
                class="btn btn-sm btn-outline-secondary mt-1 me-1"
                disabled={{this.applications.isLocked}}
                {{on "click" (fn this.useExisting name)}}
              >{{name}}</button>
            {{/each}}
          {{/if}}
        {{else}}
          <div class="fs-4 mb-1">{{this.occupant}}</div>
          <div class="small text-muted mb-3">
            {{#if this.deployedAt}}
              Last deployed
              {{this.deployedAt}}
            {{else}}
              Not deployed from here yet
            {{/if}}
          </div>

          <div class="d-flex align-items-start gap-2 flex-wrap mb-3">
            <LinkTo
              class="btn btn-sm btn-outline-primary"
              @route="code"
              @model={{this.occupant}}
            >Edit code</LinkTo>
            <Download @name={{this.occupant}} />
            <div><Controls @site={{@site}} /></div>
          </div>

          <div class="d-flex align-items-center gap-2 small">
            <XToggle
              @value={{@site.slot.php}}
              @disabled={{this.applications.isBusy}}
              @onToggle={{fn this.applications.setPhp @site.target}}
            />
            <span>Run on PHP (<code>node php-dist</code>
              after the build)</span>
          </div>

          <button
            type="button"
            class="btn btn-sm btn-link text-danger p-0 mt-3"
            disabled={{this.applications.isBusy}}
            {{on "click" (fn this.applications.remove this.occupant)}}
          >Delete application</button>
        {{/if}}
      </div>
    </div>
  </template>
}
