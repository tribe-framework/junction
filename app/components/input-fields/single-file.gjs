import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import ENV from 'junction/config/environment';
import fileUrl from '../../helpers/file-url';
import { later } from '@ember/runloop';
import htmlSafe from 'ember-cli-string-helpers/helpers/html-safe';
import { on } from '@ember/modifier';
import { fn, concat, get } from '@ember/helper';
import fileQueue from 'ember-file-upload/helpers/file-queue';
import FileDropzone from 'ember-file-upload/components/file-dropzone';

export default class InputFieldsSingleFileComponent extends Component {
  @service store;
  @service colormodes;

  explodeFilename = (url) => {
    if (typeof url !== 'string') return '';
    return url.split('/uploads/')[1] ?? url;
  };

  get inputId() {
    return (
      this.args.type.slug +
      '-' +
      this.args.module.input_slug +
      '-' +
      this.args.id +
      '-uploader'
    );
  }

  get copyId() {
    return 'copy-' + this.inputId;
  }

  get extensions() {
    return this.args.extensions ?? [];
  }

  get accept() {
    return this.extensions.map((ext) => '.' + ext).join(',');
  }

  get icon() {
    return this.args.icon ?? 'fa-file';
  }

  get label() {
    return this.args.label ?? 'File';
  }

  filter = (file, files, index) => {
    if (index > 0) return false;
    if (this.extensions.length === 0) return true;
    const ext = (file.name.split('.').pop() ?? '').toLowerCase();
    if (this.extensions.includes(ext)) return true;
    alert('Only ' + this.accept + ' files are allowed.');
    return false;
  };

  @action
  triggerSelectFile() {
    document.getElementById(this.inputId).click();
  }

  @action
  async uploadFile(file) {
    try {
      const response = await file.upload(ENV.TribeENV.API_URL + '/uploads.php');
      const data = await response.json();
      if (data.status == 'success') {
        this.args.mutObjectModuleValue(this.args.module.input_slug, data.file);

        let obj = this.store.createRecord('file_record', {
          modules: {
            title: data.file.name,
            mime: data.file.mime,
            url: data.file.url,
            file: data.file,
            content_privacy: 'private',
          },
        });
        await obj.save();
      } else if (data.status == 'error') {
        alert(data.error_message);
      }
    } catch (error) {
      file.state = 'aborted';
    }
  }

  @action
  deleteFile() {
    this.args.mutObjectModuleValue(this.args.module.input_slug, null);
  }

  @action
  copyLink(text) {
    document.getElementById(this.copyId).innerHTML = 'Copied!';

    navigator.clipboard.writeText(text);

    later(
      this,
      () => {
        document.getElementById(this.copyId).innerHTML = 'Copy link';
      },
      2000,
    );
  }

  <template>
    <div class="mb-3"><div class="card px-0">

        <div class="card-header border-0 text-uppercase">
          <i class="fa-solid {{this.icon}}"></i>
          <span class="ms-1">{{if
              @module.input_placeholder
              @module.input_placeholder
              this.label
            }}
            {{if
              @module.input_required
              (htmlSafe '<span class="text-danger">*</span>')
            }}</span>
        </div>

        <div class="card-body p-0" {{on "click" this.triggerSelectFile}}>

          {{#let
            (fileQueue
              name=(concat @type.slug "/" @module.input_slug "/" @id)
              onFileAdded=this.uploadFile
            )
            as |queue|
          }}
            <div class="d-none">
              <input
                class="form-control"
                type="file"
                accept={{this.accept}}
                id={{this.inputId}}
                {{queue.selectFile filter=this.filter}}
              />
            </div>
            <FileDropzone
              @queue={{queue}}
              @filter={{this.filter}}
              as |dropzone|
            >
              {{#if dropzone.active}}
                <div
                  class="text-center w-100 fs-4 p-3"
                  style="border: 2px dashed #000;"
                ><i
                    class="fa-solid fa-wand-magic-sparkles fa-spin"
                  ></i>&nbsp;&nbsp;Drop to upload</div>
              {{else if queue.files.length}}
                <div
                  class="text-center w-100 fs-4 p-3"
                  style="border: 2px dashed #eee;"
                ><i class="fa-solid fa-clock"></i>&nbsp;Uploading ({{queue.progress}}%
                  done).</div>
                <div
                  class="progress"
                  role="progressbar"
                  aria-valuenow="{{queue.progress}}"
                  aria-valuemin="0"
                  aria-valuemax="100"
                >
                  <div
                    class="progress-bar progress-bar-striped progress-bar-animated"
                    style="width: {{queue.progress}}%"
                  ></div>
                </div>
              {{else if dropzone.supported}}
                <div
                  class="text-center text-muted w-100 fs-4 p-3"
                  style="border: 2px dashed #eee;"
                ><i class="fa-solid fa-cloud-arrow-up"></i>&nbsp;&nbsp;Drag and
                  drop
                  {{if this.accept (concat "a " this.accept) "a"}}
                  file here to upload it</div>
              {{/if}}
            </FileDropzone>
          {{/let}}

        </div>

        {{#let (get @object @module.input_slug) as |file|}}
          {{#if file.url}}
            <div class="card-footer border-0" style="overflow-x: scroll;">
              <div class="my-1 d-flex align-items-center justify-content-start">
                <a
                  href="{{fileUrl file.url}}"
                  class="me-2 btn btn-sm btn-outline-{{this.colormodes.inverseMode}}"
                  target="new"
                >View file
                  <i class="fa-solid fa-up-right-from-square"></i></a>
                <button
                  {{on "click" (fn this.copyLink (fileUrl file.url))}}
                  type="button"
                  class="me-2 btn btn-sm btn-outline-{{this.colormodes.inverseMode}}"
                ><span id={{this.copyId}}>Copy link</span>
                  <i class="fa-solid fa-copy"></i></button>
                <span
                  class="me-3 text-danger cursor-pointer"
                  {{on "click" this.deleteFile}}
                ><i class="fa-solid fa-circle-xmark"></i></span>
                <span class="text-muted">{{this.explodeFilename
                    file.url
                  }}</span>
              </div>
            </div>
          {{/if}}
        {{/let}}

      </div>
      <div class="form-text text-end">{{if
          @module.input_placeholder
          @module.input_placeholder
          (concat "Enter " @module.input_slug)
        }}</div>
    </div>
  </template>
}
