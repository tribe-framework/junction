import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import fileQueue from 'ember-file-upload/helpers/file-queue';
import FileDropzone from 'ember-file-upload/components/file-dropzone';

export default class UploadDropzoneComponent extends Component {
  @service object;
  @service uploads;

  @action
  async upload(file) {
    const saved = await this.uploads.save(file);
    if (!saved) return;
    await this.object.changed();
    this.args.onUpload?.(saved);
  }

  <template>
    {{#let
      (fileQueue name=(if @name @name "uploads") onFileAdded=this.upload)
      as |queue|
    }}
      <FileDropzone
        class="dropzone dropzone-slim"
        @queue={{queue}}
        as |dropzone|
      >
        {{#if queue.files.length}}
          <span role="status">Uploading
            {{queue.files.length}}
            files ({{queue.progress}}%)</span>
          <progress max="100" value={{queue.progress}}></progress>
        {{else}}
          <span>{{if dropzone.active "Drop to upload" "Drop files here"}}</span>
          <label class="button button-quiet">
            Select files
            <input
              type="file"
              class="visually-hidden"
              multiple
              {{queue.selectFile}}
            />
          </label>
        {{/if}}
      </FileDropzone>
    {{/let}}
  </template>
}
