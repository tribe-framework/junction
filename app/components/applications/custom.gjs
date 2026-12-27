import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { LinkTo } from '@ember/routing';
import Download from './download.gjs';
import Dropzone from './dropzone.gjs';

export default class ApplicationsCustomComponent extends Component {
  @service applications;

  @tracked isReplacing = false;

  @action
  toggleReplace() {
    this.isReplacing = !this.isReplacing;
  }

  @action
  async send(file, source) {
    if (
      !confirm(
        `Replace the files in applications/custom with ${source}? Files that are not in the upload are deleted from the server. This cannot be undone. The new files are live at /custom/ immediately.`,
      )
    )
      return;
    await this.applications.upload(file, 'custom', 'custom');
    this.isReplacing = false;
  }

  <template>
    <div class="card mt-3">
      <div
        class="card-body d-flex align-items-center justify-content-between flex-wrap gap-2"
      >
        <span><span class="fw-bold">custom</span>
          <span class="small text-muted ms-2">Served by Tribe at /custom/</span></span>
        <span class="d-flex align-items-center gap-2">
          <button
            type="button"
            class="btn btn-sm btn-link p-0"
            {{on "click" this.toggleReplace}}
          >{{if this.isReplacing "Keep current" "Replace"}}</button>
          <Download @name="custom" />
          <LinkTo
            class="btn btn-sm btn-outline-primary"
            @route="code"
            @model="custom"
          >Edit code</LinkTo>
        </span>
      </div>
      {{#if this.isReplacing}}
        <div class="card-body pt-0">
          <Dropzone @label="the custom folder" @onFile={{this.send}} />
          <div class="form-text">If
            <code>composer.json</code>
            changed, run
            <code>docker compose restart php_tribe</code>
            on the host after the upload.</div>
        </div>
      {{/if}}
    </div>
  </template>
}
