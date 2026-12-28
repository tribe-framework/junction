import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import eq from 'ember-truth-helpers/helpers/eq';
import Toggle from '../ui/toggle.gjs';
import Download from './download.gjs';
import Dropzone from './dropzone.gjs';
import RunButtons from './run-buttons.gjs';

const NAME_RE = /^[a-z][a-z0-9-]{1,63}$/;

const TYPES = [
  { id: 'ember', label: 'Ember' },
  { id: 'static', label: 'Static HTML' },
];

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
  @tracked newType = 'ember';

  types = TYPES;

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
  setType(type) {
    this.newType = type;
  }

  @action
  async create(event) {
    event.preventDefault();
    if (!this.canCreate || !this.confirmReplace(this.newName)) return;
    const started = await this.applications.run({
      action: 'create',
      name: this.newName,
      type: this.newType,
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
    <section class="block">
      <div class="block-head">
        <h2 class="section-title">{{if this.occupant this.occupant "Empty"}}
          <span class="muted">{{@site.target}}{{if @site.domain ", "}}{{#if
              @site.url
            }}<a
                href={{@site.url}}
                target="_blank"
                rel="noopener noreferrer"
              >{{@site.domain}}</a>{{/if}}</span></h2>
        {{#if this.occupant}}
          <button
            type="button"
            class="text-button"
            {{on "click" this.toggleReplace}}
          >{{if this.isReplacing "Keep current" "Replace"}}</button>
        {{/if}}
      </div>

      {{#if this.showsForm}}
        <Dropzone
          @label="an ember-tribe or static HTML folder"
          @onFile={{this.send}}
        />

        <form class="line-form" {{on "submit" this.create}}>
          <label for="new-{{@site.target}}">Or create a new application</label>
          <div class="choices" role="group" aria-label="Application type">
            {{#each this.types as |type|}}
              <button
                type="button"
                class="choice"
                aria-pressed="{{eq this.newType type.id}}"
                {{on "click" (fn this.setType type.id)}}
              >{{type.label}}</button>
            {{/each}}
          </div>
          <input
            id="new-{{@site.target}}"
            type="text"
            class="field"
            placeholder="folder-name"
            autocomplete="off"
            value={{this.newName}}
            {{on "input" this.updateName}}
          />
          <button
            type="submit"
            class="button"
            disabled={{this.cannotCreate}}
          >Create</button>
          <span class="muted">Use lowercase letters, digits and hyphens.</span>
        </form>

        {{#if this.applications.status.unassigned.length}}
          <p class="muted">Or use a folder that is already in
            <code>applications/</code></p>
          <div class="actions">
            {{#each this.applications.status.unassigned as |name|}}
              <button
                type="button"
                class="button button-quiet"
                disabled={{this.applications.isLocked}}
                {{on "click" (fn this.useExisting name)}}
              >{{name}}</button>
            {{/each}}
          </div>
        {{/if}}
      {{else}}
        <p class="muted">
          {{#if this.deployedAt}}
            Last deployed
            {{this.deployedAt}}
          {{else}}
            Not deployed from here yet
          {{/if}}
        </p>

        <div class="actions">
          <LinkTo class="button" @route="code" @model={{this.occupant}}>Edit
            code</LinkTo>
          <RunButtons @site={{@site}} @opensLog={{true}} @isQuiet={{true}} />
        </div>

        <div class="actions">
          {{#unless (eq @site.slot.type "static")}}
            <label class="check"><Toggle
                @value={{@site.slot.php}}
                @disabled={{this.applications.isBusy}}
                @onToggle={{fn this.applications.setPhp @site.target}}
              />
              <span>Run on PHP, with
                <code>node php-dist</code>
                after the build</span></label>
          {{/unless}}
          <Download @name={{this.occupant}} />
          <button
            type="button"
            class="text-button danger"
            disabled={{this.applications.isBusy}}
            {{on "click" (fn this.applications.remove this.occupant)}}
          >Delete application</button>
        </div>
      {{/if}}
    </section>
  </template>
}
