import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import {
  collectEntries,
  entryToFile,
  zipFiles,
} from '../../utils/pack-folder.js';

export default class ApplicationsDropzoneComponent extends Component {
  @service applications;

  @tracked isDragging = false;

  async sendFolder(collect, suggestion) {
    this.applications.isPacking = true;
    let file = null;
    try {
      const { files, paths } = await collect();
      file = new File([await zipFiles(files, paths)], 'application.zip');
    } catch {
      this.applications.errorMessage = 'Could not pack the folder.';
    }
    this.applications.isPacking = false;
    if (file) await this.args.onFile(file, suggestion);
  }

  @action
  dragOver(event) {
    event.preventDefault();
    this.isDragging = true;
  }

  @action
  dragLeave() {
    this.isDragging = false;
  }

  @action
  async drop(event) {
    event.preventDefault();
    this.isDragging = false;
    if (this.applications.isLocked) return;
    const entries = [...(event.dataTransfer?.items ?? [])]
      .filter((item) => item.kind === 'file')
      .map((item) => item.webkitGetAsEntry())
      .filter(Boolean);
    if (entries.length !== 1) {
      this.applications.errorMessage =
        'Drop one application folder or one .zip file.';
      return;
    }
    const [entry] = entries;
    if (entry.isDirectory) {
      await this.sendFolder(
        () => collectEntries([entry], this.applications.skips),
        entry.name,
      );
    } else {
      await this.args.onFile(await entryToFile(entry), entry.name);
    }
  }

  @action
  async pickZip(event) {
    const [file] = event.target.files;
    event.target.value = '';
    if (file) await this.args.onFile(file, file.name);
  }

  @action
  async pickFolder(event) {
    const files = [...event.target.files].filter(
      (file) => !this.applications.skips(file.webkitRelativePath),
    );
    event.target.value = '';
    if (!files.length) return;
    await this.sendFolder(
      async () => ({
        files,
        paths: files.map((file) => file.webkitRelativePath),
      }),
      files[0].webkitRelativePath.split('/')[0],
    );
  }

  <template>
    {{#if this.applications.isUploading}}
      <div class="dropzone" role="status">
        {{#if this.applications.isPacking}}
          Packing the folder
        {{else}}
          Uploading ({{this.applications.uploadProgress}}%)
        {{/if}}
      </div>
    {{else}}
      <div
        class="dropzone {{if this.isDragging 'dropzone-active'}}"
        {{on "dragover" this.dragOver}}
        {{on "dragleave" this.dragLeave}}
        {{on "drop" this.drop}}
      >
        <div>Drop {{@label}} or a <code>.zip</code> file here</div>
        <div class="actions">
          <label class="button button-quiet">
            Select folder
            <input
              type="file"
              class="visually-hidden"
              webkitdirectory
              disabled={{this.applications.isLocked}}
              {{on "change" this.pickFolder}}
            />
          </label>
          <label class="button button-quiet">
            Select zip file
            <input
              type="file"
              class="visually-hidden"
              accept=".zip"
              disabled={{this.applications.isLocked}}
              {{on "change" this.pickZip}}
            />
          </label>
        </div>
        <div class="muted"><code>node_modules</code>,
          <code>dist</code>
          and
          <code>.git</code>
          are not copied.</div>
      </div>
    {{/if}}
  </template>
}
