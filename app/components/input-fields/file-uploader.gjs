import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { concat, fn, get } from '@ember/helper';
import fileQueue from 'ember-file-upload/helpers/file-queue';
import FileDropzone from 'ember-file-upload/components/file-dropzone';
import FileLink from './file-link.gjs';

export default class FileUploaderFieldComponent extends Component {
  @service uploads;

  get files() {
    return this.args.values[this.args.field.input_slug] || [];
  }

  @action
  async upload(file) {
    const saved = await this.uploads.save(file);
    if (saved) {
      this.args.onChange(this.args.field.input_slug, [...this.files, saved]);
    }
  }

  @action
  remove(index) {
    this.args.onChange(
      this.args.field.input_slug,
      this.files.filter((_, other) => other !== index),
    );
  }

  <template>
    {{#let
      (fileQueue
        name=(concat @type "/" @field.input_slug "/" @id)
        onFileAdded=this.upload
      )
      as |queue|
    }}
      <FileDropzone
        class="dropzone dropzone-slim"
        @queue={{queue}}
        as |dropzone|
      >
        {{#if queue.files.length}}
          <span role="status">Uploading ({{queue.progress}}%)</span>
          <progress max="100" value={{queue.progress}}></progress>
        {{else}}
          <span>{{if dropzone.active "Drop to upload" "Drop files here"}}</span>
          <label class="button button-quiet">
            Select files
            <input
              id={{@inputId}}
              type="file"
              class="visually-hidden"
              multiple
              {{queue.selectFile}}
            />
          </label>
        {{/if}}
      </FileDropzone>
    {{/let}}
    {{#each (get @values @field.input_slug) as |file index|}}
      <FileLink @file={{file}} @onRemove={{fn this.remove index}} />
    {{/each}}
  </template>
}
