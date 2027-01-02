import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import eq from 'ember-truth-helpers/helpers/eq';
import not from 'ember-truth-helpers/helpers/not';
import junctionName from '../../utils/junction-name.js';
import TraySetting from '../tray/setting.gjs';
import TrayPage from '../tray/page.gjs';
import AsyncButton from '../ui/async-button.gjs';
import Toggle from '../ui/toggle.gjs';
import JobLog from './job-log.gjs';

const UNITS = ['B', 'KB', 'MB', 'GB', 'TB'];

const formatDate = (time) => new Date(time).toLocaleString();

const formatSize = (bytes) => {
  if (bytes === null || bytes === undefined) return '';
  const step = bytes
    ? Math.min(UNITS.length - 1, Math.floor(Math.log2(bytes) / 10))
    : 0;
  return `${(bytes / 1024 ** step).toFixed(step ? 1 : 0)} ${UNITS[step]}`;
};

export default class BackupComponent extends Component {
  @service backup;

  @tracked edits = {};
  @tracked opened = null;

  constructor(owner, args) {
    super(owner, args);
    this.backup.load();
  }

  get status() {
    return this.backup.status;
  }

  get form() {
    const { folder, daily, at } = this.status;
    return { folder, daily, at, ...this.edits };
  }

  get hasChanges() {
    return ['folder', 'daily', 'at'].some(
      (key) => this.form[key] !== this.status[key],
    );
  }

  get cannotSave() {
    return this.backup.isBusy || !this.form.folder || !this.hasChanges;
  }

  get cannotRun() {
    return this.backup.isBusy || !this.status.restic.is_usable;
  }

  @action
  edit(key, event) {
    this.edits = { ...this.edits, [key]: event.target.value.trim() };
  }

  @action
  setDaily(daily) {
    this.edits = { ...this.edits, daily };
  }

  @action
  async save() {
    const data = await this.backup.ask({ action: 'set', ...this.form });
    if (!data) return;
    this.edits = {};
    this.opened = null;
    this.backup.status = data;
  }

  @action
  run() {
    return this.backup.run({ action: 'run' });
  }

  @action
  update() {
    return this.backup.run({ action: 'update' });
  }

  @action
  async open({ id }) {
    if (this.opened?.id === id) {
      this.opened = null;
      return;
    }
    const data = await this.backup.ask({ action: 'contents', snapshot: id });
    if (data) this.opened = { id, names: data.names };
  }

  @action
  async restore(name) {
    const { id } = this.opened;
    if (
      !confirm(
        `Restore ${name || 'everything'} from snapshot ${id}? It goes to a new folder in ${this.status.folder}. The live projects do not change.`,
      )
    )
      return;
    if (await this.backup.run({ action: 'restore', snapshot: id, name }))
      this.opened = null;
  }

  <template>
    <TrayPage @kind="Snapshots of this Loom" @title="Backup">
      {{#if this.backup.errorMessage}}
        <p
          class="notice notice-danger"
          role="alert"
        >{{this.backup.errorMessage}}</p>
      {{/if}}

      {{#if (not this.status)}}
        {{#if this.backup.isLoading}}
          <p class="muted">Loading backups</p>
        {{else}}
          <button
            type="button"
            class="button"
            {{on "click" this.backup.load}}
          >Try again</button>
        {{/if}}
      {{else if (not this.backup.isLoom)}}
        <p>{{junctionName}}
          does not belong to a Loom. Backups are made by the Loom, for itself
          and all of its Threads.</p>
      {{else if (not this.backup.hasAgent)}}
        <p>loomd is not running, or it is older than this page. Run this once in
          the Loom folder:</p>
        <pre class="output">sudo node loomd install</pre>
        <button
          type="button"
          class="button"
          {{on "click" this.backup.load}}
        >Check again</button>
      {{else}}
        <p class="muted">Saves
          {{this.status.source}}, which holds the Loom, its Threads and a fresh
          database dump.</p>

        {{#if this.status.restic.is_usable}}
          <div class="actions">
            <span>restic {{this.status.restic.version}}</span>
            <AsyncButton
              class="text-button"
              @onClick={{this.update}}
              @disabled={{this.backup.isBusy}}
            >Update</AsyncButton>
          </div>
        {{else}}
          <p class="notice">{{#if this.status.restic.version}}restic
              {{this.status.restic.version}}
              is too old. Backups need 0.17 or later.{{else}}restic is not
              installed on the server.{{/if}}</p>
          <AsyncButton
            class="button"
            @onClick={{this.update}}
            @disabled={{this.backup.isBusy}}
          >{{if
              this.status.restic.version
              "Update restic"
              "Install restic"
            }}</AsyncButton>
        {{/if}}

        <JobLog @source={{this.backup}} />

        <section class="block">
          <h2 class="section-title">Where and when</h2>
          <TraySetting
            @name="Folder on the server"
            @for="backup-folder"
            @help="Use a second disk or a mounted network drive. The folder above it must exist."
          >
            <input
              id="backup-folder"
              type="text"
              class="field mono"
              placeholder="/mnt/backup/restic"
              autocomplete="off"
              spellcheck="false"
              value={{this.form.folder}}
              {{on "input" (fn this.edit "folder")}}
            />
          </TraySetting>
          <TraySetting @name="Every day" @for="backup-daily">
            <Toggle
              id="backup-daily"
              @value={{this.form.daily}}
              @onToggle={{this.setDaily}}
            />
          </TraySetting>
          {{#if this.form.daily}}
            <TraySetting
              @name="Time"
              @for="backup-at"
              @help={{this.status.zone}}
            >
              <input
                id="backup-at"
                type="time"
                class="field"
                value={{this.form.at}}
                {{on "input" (fn this.edit "at")}}
              />
            </TraySetting>
          {{/if}}
          <div class="actions">
            <AsyncButton
              class="button"
              @onClick={{this.save}}
              @disabled={{this.cannotSave}}
            >Save</AsyncButton>
            {{#if this.status.folder}}
              <AsyncButton
                class="button button-quiet"
                @onClick={{this.run}}
                @disabled={{this.cannotRun}}
              >Back up now</AsyncButton>
            {{/if}}
          </div>
          {{#if this.status.disk.is_shared}}
            <p class="notice">This folder is on the same disk as the projects.
              It helps after a mistake, but not if the disk or the server is
              lost.</p>
          {{/if}}
          {{#if this.status.folder}}
            <p class="muted">Snapshots are encrypted with the key in
              <code>{{this.status.key_file}}</code>
              on the server. Keep a copy of it somewhere else. Without it, no
              snapshot can be opened.</p>
          {{/if}}
        </section>

        {{#if this.status.folder}}
          <section class="block">
            <div class="block-head">
              <h2 class="section-title">Snapshots
                <span class="muted">{{this.status.total}}</span></h2>
              {{#if this.status.disk}}
                <span class="muted">{{formatSize this.status.disk.free}}
                  free</span>
              {{/if}}
            </div>

            {{#if this.status.last}}
              {{#if (eq this.status.last.state "error")}}
                <p class="notice notice-danger">The backup of
                  {{formatDate this.status.last.started_at}}
                  failed.
                  {{this.status.last.error}}</p>
              {{else if this.status.last.warning}}
                <p class="notice">{{this.status.last.warning}}</p>
              {{/if}}
            {{/if}}

            {{#if this.status.snapshots_error}}
              <p
                class="notice notice-danger"
              >{{this.status.snapshots_error}}</p>
            {{else}}
              {{#each this.status.snapshots key="id" as |snapshot|}}
                <div class="row row-line">
                  <span class="row-title">{{formatDate snapshot.time}}</span>
                  <span class="muted">{{formatSize snapshot.size}}</span>
                  <AsyncButton
                    class="text-button"
                    aria-expanded="{{eq this.opened.id snapshot.id}}"
                    @onClick={{fn this.open snapshot}}
                    @disabled={{this.backup.isBusy}}
                  >Restore
                    <span class="visually-hidden">{{formatDate
                        snapshot.time
                      }}</span></AsyncButton>
                </div>
                {{#if (eq this.opened.id snapshot.id)}}
                  <div class="actions">
                    <button
                      type="button"
                      class="text-button link"
                      {{on "click" (fn this.restore "")}}
                    >Everything</button>
                    {{#each this.opened.names as |name|}}
                      <button
                        type="button"
                        class="text-button link"
                        {{on "click" (fn this.restore name)}}
                      >{{if (eq name "backup") "Database dump" name}}</button>
                    {{/each}}
                  </div>
                {{/if}}
              {{else}}
                <p class="muted">No snapshots yet.</p>
              {{/each}}
            {{/if}}

            <p class="muted">Keeps 14 daily, 8 weekly, 12 monthly and 3 yearly
              snapshots. Older ones are removed once a week.</p>
          </section>
        {{/if}}

        <section class="block">
          <h2 class="section-title">On your own computer</h2>
          {{#each this.status.pulls as |pull|}}
            <div class="row">
              <span class="row-title mono">{{pull.source}}</span>
              <span class="muted">{{formatDate pull.at}}{{unless
                  pull.is_complete
                  ", some files missing"
                }}</span>
            </div>
          {{/each}}
          <p class="muted">A computer at home can pull the same backup over SSH.
            It needs no Tailscale, no public address and no open port. Follow
            <a
              class="link"
              href="https://github.com/tribe-framework/tribe/tree/master/config/restic"
              target="_blank"
              rel="noopener noreferrer"
            >config/restic</a>.</p>
        </section>
      {{/if}}
    </TrayPage>
  </template>
}
