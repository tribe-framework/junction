import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import ENV from 'junction/config/environment';
import { on } from '@ember/modifier';
import eq from 'ember-truth-helpers/helpers/eq';
import { fn } from '@ember/helper';
import {
  collectEntries,
  entryToFile,
  zipFiles,
} from '../../utils/pack-folder.js';

export default class ApplicationsSiteBuildsComponent extends Component {
  @tracked target = this.sites[0]?.target;

  @tracked isDragging = false;
  @tracked isUploading = false;
  @tracked uploadProgress = 0;
  @tracked deployedOk = false;
  @tracked errorMessage = null;
  @tracked versions = [];
  @tracked isLoadingVersions = false;
  @tracked isReverting = false;

  get sites() {
    return [
      { target: 'dist', url: ENV.DIST_URL },
      { target: 'dist-php', url: ENV.DIST_PHP_URL },
    ]
      .filter(({ url }) => url?.trim())
      .map(({ target, url }) => ({
        target,
        domain: url
          .trim()
          .replace(/^https?:\/\//i, '')
          .replace(/\/+$/, ''),
      }));
  }

  get domain() {
    return this.sites.find((site) => site.target === this.target)?.domain;
  }

  get apiBase() {
    return ENV.TribeENV.API_URL + '/uploads.php';
  }

  constructor(owner, args) {
    super(owner, args);
    if (this.target) this.loadVersions();
  }

  @action
  setTarget(t) {
    if (this.target === t) return;
    this.target = t;
    this.deployedOk = false;
    this.errorMessage = null;
    this.versions = [];
    this.loadVersions();
  }

  @action
  async loadVersions() {
    this.isLoadingVersions = true;
    try {
      const res = await fetch(
        `${this.apiBase}?action=dist_versions&target=${this.target}`,
      );
      const data = await res.json();
      if (data.status === 'success') this.versions = data.versions ?? [];
    } catch {
      this.versions = [];
    } finally {
      this.isLoadingVersions = false;
    }
  }

  @action
  onDragOver(event) {
    event.preventDefault();
    this.isDragging = true;
  }

  @action
  onDragLeave() {
    this.isDragging = false;
  }

  @action
  async onDrop(event) {
    event.preventDefault();
    this.isDragging = false;

    const items = event.dataTransfer?.items;
    if (!items) return;

    const entries = [];
    for (const item of items) {
      if (item.kind !== 'file') continue;
      const entry = item.webkitGetAsEntry?.();
      if (entry) {
        entries.push(entry);
      } else {
        const file = item.getAsFile();
        if (file) {
          this.uploadZip(file);
          return;
        }
      }
    }

    if (!entries.length) return;

    if (
      entries.length === 1 &&
      entries[0].isFile &&
      entries[0].name.toLowerCase().endsWith('.zip')
    ) {
      const file = await entryToFile(entries[0]);
      this.uploadZip(file);
      return;
    }

    const { files, paths } = await collectEntries(entries);
    if (files.length) this.uploadFolder(files, paths);
  }

  @action
  onZipSelected(event) {
    const file = event.target.files?.[0];
    if (file) this.uploadZip(file);
    event.target.value = '';
  }

  @action
  onFolderSelected(event) {
    const fileList = event.target.files;
    if (!fileList?.length) return;

    const files = [];
    const paths = [];
    for (const f of fileList) {
      files.push(f);
      paths.push(f.webkitRelativePath || f.name);
    }
    this.uploadFolder(files, paths);
    event.target.value = '';
  }

  async uploadZip(file) {
    this.isUploading = true;
    this.uploadProgress = 0;
    this.deployedOk = false;
    this.errorMessage = null;

    const formData = new FormData();
    formData.append('file', file);

    await this._sendWithProgress(
      `${this.apiBase}?action=dist_upload&target=${this.target}`,
      formData,
    );
  }

  async uploadFolder(files, paths) {
    this.isUploading = true;
    this.uploadProgress = 0;
    this.deployedOk = false;
    this.errorMessage = null;

    let blob;
    try {
      blob = await zipFiles(files, paths);
    } catch {
      this.isUploading = false;
      this.errorMessage = 'Could not pack the folder.';
      return;
    }

    await this.uploadZip(
      new File([blob], `${this.target}.zip`, { type: 'application/zip' }),
    );
  }

  async _sendWithProgress(url, formData) {
    try {
      await new Promise((resolve, reject) => {
        const xhr = new XMLHttpRequest();

        xhr.upload.addEventListener('progress', (e) => {
          if (e.lengthComputable) {
            this.uploadProgress = Math.round((e.loaded / e.total) * 100);
          }
        });

        xhr.addEventListener('load', () => {
          try {
            const data = JSON.parse(xhr.responseText);
            if (data.status === 'success') {
              this.deployedOk = true;
              this.versions = data.versions ?? [];
            } else {
              this.errorMessage = data.error_message ?? 'Deployment failed.';
            }
          } catch {
            this.errorMessage = 'Invalid server response.';
          }
          resolve();
        });

        xhr.addEventListener('error', () => {
          this.errorMessage = 'Network error during upload.';
          reject();
        });

        xhr.open('POST', url);
        xhr.send(formData);
      });
    } finally {
      this.isUploading = false;
    }
  }

  @action
  async revertToVersion(timestamp) {
    if (!confirm(`Revert live ${this.domain} to version ${timestamp}?`)) return;

    this.isReverting = true;
    this.errorMessage = null;

    try {
      const formData = new FormData();
      formData.append('action', 'dist_revert');
      formData.append('timestamp', timestamp);
      formData.append('target', this.target);

      const res = await fetch(this.apiBase, { method: 'POST', body: formData });
      const data = await res.json();

      if (data.status === 'success') {
        this.versions = data.versions ?? [];
        this.deployedOk = true;
      } else {
        this.errorMessage = data.error_message ?? 'Revert failed.';
      }
    } catch {
      this.errorMessage = 'Network error during revert.';
    } finally {
      this.isReverting = false;
    }
  }

  @action
  reset() {
    this.deployedOk = false;
    this.errorMessage = null;
    this.uploadProgress = 0;
  }
  <template>
    <section class="block">
      <h2 class="section-title">Upload a finished build</h2>
      {{#if this.sites.length}}
        <div class="choices" role="group" aria-label="Site">
          {{#each this.sites as |site|}}
            <button
              type="button"
              class="choice"
              aria-pressed="{{eq this.target site.target}}"
              {{on "click" (fn this.setTarget site.target)}}
            >{{site.domain}}</button>
          {{/each}}
        </div>

        {{#if this.isUploading}}
          <div class="dropzone" role="status">
            Deploying to
            {{this.domain}}
            ({{this.uploadProgress}}%)
            <progress max="100" value={{this.uploadProgress}}></progress>
          </div>
        {{else if this.deployedOk}}
          <div class="dropzone" role="status">
            {{this.domain}}
            is updated.
            <button
              type="button"
              class="button button-quiet"
              {{on "click" this.reset}}
            >Upload another build</button>
          </div>
        {{else if this.errorMessage}}
          <div class="dropzone" role="alert">
            <span class="danger">{{this.errorMessage}}</span>
            <button
              type="button"
              class="button button-quiet"
              {{on "click" this.reset}}
            >Try again</button>
          </div>
        {{else}}
          <div
            class="dropzone {{if this.isDragging 'dropzone-active'}}"
            {{on "dragover" this.onDragOver}}
            {{on "dragleave" this.onDragLeave}}
            {{on "drop" this.onDrop}}
          >
            <div>Drop a folder or a <code>.zip</code> file here</div>
            <div class="actions">
              <label class="button button-quiet">
                Select folder
                <input
                  type="file"
                  class="visually-hidden"
                  webkitdirectory
                  multiple
                  {{on "change" this.onFolderSelected}}
                />
              </label>
              <label class="button button-quiet">
                Select zip file
                <input
                  type="file"
                  class="visually-hidden"
                  accept=".zip"
                  {{on "change" this.onZipSelected}}
                />
              </label>
            </div>
            <div class="muted">The build goes live on
              {{this.domain}}. The current site is kept as a previous version.</div>
          </div>
        {{/if}}
      {{else}}
        <p class="muted">Set
          <code>DIST_URL</code>
          or
          <code>DIST_PHP_URL</code>
          in the server's
          <code>.env</code>
          and run
          <code>docker compose up -d</code>
          to deploy a site from here.</p>
      {{/if}}
    </section>

    {{#if this.sites.length}}
      <section class="block">
        <div class="block-head">
          <h2 class="section-title">Previous versions
            <span class="muted">{{this.domain}}, up to 7</span></h2>
          <button
            type="button"
            class="text-button"
            disabled={{this.isLoadingVersions}}
            {{on "click" this.loadVersions}}
          >{{if this.isLoadingVersions "Loading" "Refresh"}}</button>
        </div>
        {{#each this.versions as |version|}}
          <div class="row">
            <span class="row-title">{{version.label}}</span>
            <button
              type="button"
              class="text-button link"
              disabled={{this.isReverting}}
              {{on "click" (fn this.revertToVersion version.timestamp)}}
            >{{if this.isReverting "Reverting" "Revert"}}</button>
          </div>
        {{else}}
          <p class="muted">No previous versions.</p>
        {{/each}}
      </section>
    {{/if}}
  </template>
}
