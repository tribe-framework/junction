import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { concat, get } from '@ember/helper';
import fileQueue from 'ember-file-upload/helpers/file-queue';
import FileDropzone from 'ember-file-upload/components/file-dropzone';
import FileLink from './file-link.gjs';

export default class SingleFileFieldComponent extends Component {
  @service uploads;

  get extensions() {
    return this.args.extensions ?? [];
  }

  get accept() {
    return this.extensions.map((extension) => `.${extension}`).join(',');
  }

  get dropLabel() {
    return this.accept ? `Drop a ${this.accept} file here` : 'Drop a file here';
  }

  filter = (file, files, index) => {
    if (index > 0) return false;
    if (this.extensions.length === 0) return true;
    const extension = (file.name.split('.').pop() ?? '').toLowerCase();
    if (this.extensions.includes(extension)) return true;
    alert(`Only ${this.accept} files are allowed.`);
    return false;
  };

  @action
  async upload(file) {
    const saved = await this.uploads.save(file);
    if (saved) this.args.onChange(this.args.field.input_slug, saved);
  }

  @action
  remove() {
    this.args.onChange(this.args.field.input_slug, null);
  }

  <template>
    {{#let
      (fileQueue
        name=(concat @type "/" @field.input_slug "/" @id "/single")
        onFileAdded=this.upload
      )
      as |queue|
    }}
      <FileDropzone
        class="dropzone dropzone-slim"
        @queue={{queue}}
        @filter={{this.filter}}
        as |dropzone|
      >
        {{#if queue.files.length}}
          <span role="status">Uploading ({{queue.progress}}%)</span>
          <progress max="100" value={{queue.progress}}></progress>
        {{else}}
          <span>{{if dropzone.active "Drop to upload" this.dropLabel}}</span>
          <label class="button button-quiet">
            Select a file
            <input
              id={{@inputId}}
              type="file"
              class="visually-hidden"
              accept={{this.accept}}
              {{queue.selectFile filter=this.filter}}
            />
          </label>
        {{/if}}
      </FileDropzone>
    {{/let}}
    {{#let (get @values @field.input_slug) as |file|}}
      {{#if file.url}}
        <FileLink @file={{file}} @onRemove={{this.remove}} />
      {{/if}}
    {{/let}}
  </template>
}
