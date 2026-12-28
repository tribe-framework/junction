import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import not from 'ember-truth-helpers/helpers/not';
import fileUrl from '../../helpers/file-url';
import AsyncButton from '../ui/async-button.gjs';
import CopyButton from '../ui/copy-button.gjs';
import TrayPage from '../tray/page.gjs';
import MdFile from '../input-fields/md-file.gjs';

const docField = { input_slug: 'file' };

let nextDraftId = 0;

class DocDraft {
  id = ++nextDraftId;
  @tracked title;
  @tracked url;

  constructor({ title = '', url = '' } = {}) {
    this.title = title;
    this.url = url;
  }

  get file() {
    return this.url ? { url: this.url } : null;
  }
}

export default class DocsComponent extends Component {
  @service types;
  @service tray;

  @tracked drafts = [];

  get docs() {
    const docs = this.types.json?.modules?.webapp?.docs;
    return Array.isArray(docs) ? docs : [];
  }

  get lockedDocs() {
    return this.docs.filter((doc) => doc.locked);
  }

  get canSave() {
    return this.drafts.every((draft) => draft.title.trim() && draft.url);
  }

  constructor(owner, args) {
    super(owner, args);
    this.loadDrafts();
  }

  @action
  loadDrafts() {
    this.drafts = this.docs
      .filter((doc) => !doc.locked)
      .map((doc) => new DocDraft(doc));
  }

  @action
  addDraft() {
    this.drafts = [...this.drafts, new DocDraft()];
    this.tray.markUnsaved();
  }

  @action
  removeDraft(draft) {
    this.drafts = this.drafts.filter((d) => d !== draft);
    this.tray.markUnsaved();
  }

  @action
  setTitle(draft, event) {
    draft.title = event.target.value;
  }

  @action
  setUrl(draft, slug, file) {
    draft.url = file?.url ?? '';
    this.tray.markUnsaved();
  }

  @action
  async save() {
    await this.types.update('webapp', {
      docs: this.drafts.map((draft) => ({
        title: draft.title.trim(),
        url: draft.url,
      })),
    });
    this.tray.markSaved();
    this.loadDrafts();
  }

  <template>
    <TrayPage @kind="Project" @title="Docs" @isGuarded={{true}}>
      <:default>
        {{#each this.lockedDocs as |doc|}}
          <div class="row">
            <a
              class="row-title"
              href={{doc.url}}
              target="_blank"
              rel="noopener noreferrer"
            >{{doc.title}}</a>
            <CopyButton @text={{doc.url}} @label="Copy URL" />
          </div>
        {{/each}}

        {{#each this.drafts key="id" as |draft|}}
          <section class="block">
            <div class="block-head">
              <input
                type="text"
                class="field"
                placeholder="Document title"
                aria-label="Document title"
                value={{draft.title}}
                {{on "input" (fn this.setTitle draft)}}
              />
              {{#if draft.url}}
                <a
                  class="text-button"
                  href={{fileUrl draft.url}}
                  target="_blank"
                  rel="noopener noreferrer"
                >Open</a>
                <CopyButton @text={{fileUrl draft.url}} @label="Copy URL" />
              {{/if}}
              <button
                type="button"
                class="text-button danger"
                {{on "click" (fn this.removeDraft draft)}}
              >Remove</button>
            </div>
            <MdFile
              @field={{docField}}
              @type="webapp"
              @id={{draft.id}}
              @values={{draft}}
              @onChange={{fn this.setUrl draft}}
            />
          </section>
        {{/each}}
      </:default>
      <:foot>
        <AsyncButton
          class="button"
          @onClick={{this.save}}
          @disabled={{not this.canSave}}
        >Save</AsyncButton>
        <button
          type="button"
          class="text-button"
          {{on "click" this.addDraft}}
        >Add a document</button>
      </:foot>
    </TrayPage>
  </template>
}
