import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import fileUrl from '../../helpers/file-url.js';
import CopyButton from '../ui/copy-button.gjs';
import UploadDropzone from '../uploads/dropzone.gjs';

const toJson = (file) => JSON.stringify(file, null, '\t');

export default class UploadBoxComponent extends Component {
  @tracked uploaded = [];

  @action
  showUploaded(file) {
    this.uploaded = [file, ...this.uploaded];
  }

  <template>
    <section aria-label="Upload files">
      <UploadDropzone @name="desk-uploads" @onUpload={{this.showUploaded}} />
      {{#each this.uploaded as |file|}}
        <div class="row">
          <span class="row-title">{{file.name}}</span>
          <CopyButton @text={{fileUrl file.url}} @label="Copy link" />
          <CopyButton @text={{toJson file}} @label="Copy JSON" />
        </div>
      {{/each}}
    </section>
  </template>
}
