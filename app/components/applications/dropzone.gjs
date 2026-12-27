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
      <div
        class="text-center p-5 border border-2"
        style="border-style:dashed !important"
      >
        {{#if this.applications.isPacking}}
          Packing the folder
        {{else}}
          Uploading ({{this.applications.uploadProgress}}%)
        {{/if}}
      </div>
    {{else}}
      <div
        class="text-center p-4 border border-2
          {{if this.isDragging 'border-primary text-primary'}}"
        style="border-style:dashed !important"
        {{on "dragover" this.dragOver}}
        {{on "dragleave" this.dragLeave}}
        {{on "drop" this.drop}}
      >
        <div class="fs-5 mb-3">Drop
          {{@label}}
          or
          <code>.zip</code>
          here</div>
        <label class="btn btn-sm btn-outline-secondary">
          Select folder
          <input
            type="file"
            class="d-none"
            webkitdirectory
            disabled={{this.applications.isLocked}}
            {{on "change" this.pickFolder}}
          />
        </label>
        <label class="btn btn-sm btn-outline-secondary">
          Select zip file
          <input
            type="file"
            class="d-none"
            accept=".zip"
            disabled={{this.applications.isLocked}}
            {{on "change" this.pickZip}}
          />
        </label>
        <div class="small text-muted mt-3"><code>node_modules</code>,
          <code>dist</code>
          and
          <code>.git</code>
          are not copied.</div>
      </div>
    {{/if}}
  </template>
}
