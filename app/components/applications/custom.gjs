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
    <section class="block">
      <div class="block-head">
        <h2 class="section-title">custom
          <span class="muted">Served by Tribe at /custom/</span></h2>
        <button
          type="button"
          class="text-button"
          {{on "click" this.toggleReplace}}
        >{{if this.isReplacing "Keep current" "Replace"}}</button>
      </div>
      {{#if this.isReplacing}}
        <Dropzone @label="the custom folder" @onFile={{this.send}} />
        <p class="muted">If
          <code>composer.json</code>
          changed, run
          <code>docker compose restart php_tribe</code>
          on the host after the upload.</p>
      {{else}}
        <div class="actions">
          <LinkTo class="button" @route="code" @model="custom">Edit code</LinkTo>
          <Download @name="custom" />
        </div>
      {{/if}}
    </section>
  </template>
}
