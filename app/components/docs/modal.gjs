import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { later } from '@ember/runloop';
import eq from 'ember-truth-helpers/helpers/eq';
import not from 'ember-truth-helpers/helpers/not';
import didInsert from '../../modifiers/did-insert.js';
import fileUrl from '../../helpers/file-url';
import MdFile from '../input-fields/md-file.gjs';

const docType = { slug: 'webapp' };
const docModule = { input_slug: 'file', input_placeholder: 'Markdown file' };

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

export default class DocsModalComponent extends Component {
  @service types;
  @service colormodes;

  @tracked drafts = [];
  @tracked copiedUrl = null;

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

  @action
  setup(element) {
    element.addEventListener('show.bs.modal', this.loadDrafts);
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
  }

  @action
  removeDraft(draft) {
    this.drafts = this.drafts.filter((d) => d !== draft);
  }

  @action
  setTitle(draft, event) {
    draft.title = event.target.value;
  }

  @action
  setUrl(draft, slug, file) {
    draft.url = file?.url ?? '';
  }

  @action
  copyUrl(url) {
    navigator.clipboard.writeText(url);
    this.copiedUrl = url;
    later(
      this,
      () => {
        if (this.copiedUrl === url) this.copiedUrl = null;
      },
      2000,
    );
  }

  @action
  async save(e) {
    if (!this.canSave) return;
    this.colormodes.buttonLoading(e);
    const modules = this.types.json.modules;
    this.types.json.modules = {
      ...modules,
      webapp: {
        ...modules.webapp,
        docs: this.drafts.map((draft) => ({
          title: draft.title.trim(),
          url: draft.url,
        })),
      },
    };
    await this.types.json.save();
    await this.types.fetchAgain();
    this.loadDrafts();
    this.colormodes.buttonUnloading(e);
  }

  <template>
    <div
      class="modal fade"
      id="docsModal"
      tabindex="-1"
      aria-labelledby="docsModalLabel"
      aria-hidden="true"
      {{didInsert this.setup}}
    >
      <div class="modal-dialog modal-lg modal-dialog-scrollable">
        <div class="modal-content">
          <div class="modal-header">
            <h1 class="modal-title fs-5" id="docsModalLabel"><i
                class="fa-solid fa-book"
              ></i>
              Docs</h1>
            <button
              type="button"
              class="btn-close"
              data-bs-dismiss="modal"
              aria-label="Close"
            ></button>
          </div>

          <div class="modal-body">
            <ul class="list-group mb-4">
              {{#each this.lockedDocs as |doc|}}
                <li
                  class="list-group-item d-flex align-items-center justify-content-between gap-2"
                >
                  <a
                    href={{doc.url}}
                    target="_blank"
                    rel="noopener noreferrer"
                    class="text-reset text-decoration-none"
                  ><i class="fa-solid fa-lock me-2 opacity-50"></i>{{doc.title}}
                    <i
                      class="fa-solid fa-up-right-from-square small ms-1"
                    ></i></a>
                  <button
                    type="button"
                    class="btn btn-sm btn-outline-{{this.colormodes.inverseMode}}"
                    {{on "click" (fn this.copyUrl doc.url)}}
                  >{{if (eq this.copiedUrl doc.url) "Copied!" "Copy URL"}}
                    <i class="fa-solid fa-copy"></i></button>
                </li>
              {{/each}}
            </ul>

            {{#each this.drafts key="id" as |draft|}}
              <div class="border rounded p-3 mb-3">
                <div class="d-flex align-items-center gap-2 mb-3">
                  <input
                    type="text"
                    class="form-control"
                    placeholder="Document title"
                    value={{draft.title}}
                    {{on "input" (fn this.setTitle draft)}}
                  />
                  {{#if draft.url}}
                    <a
                      href={{fileUrl draft.url}}
                      target="_blank"
                      rel="noopener noreferrer"
                      class="btn btn-outline-{{this.colormodes.inverseMode}}"
                      title="Open in new tab"
                    ><i class="fa-solid fa-up-right-from-square"></i></a>
                    <button
                      type="button"
                      class="btn btn-outline-{{this.colormodes.inverseMode}} text-nowrap"
                      {{on "click" (fn this.copyUrl (fileUrl draft.url))}}
                    >{{if
                        (eq this.copiedUrl (fileUrl draft.url))
                        "Copied!"
                        "Copy URL"
                      }}</button>
                  {{/if}}
                  <button
                    type="button"
                    class="btn btn-outline-danger"
                    title="Remove document"
                    {{on "click" (fn this.removeDraft draft)}}
                  ><i class="fa-solid fa-trash"></i></button>
                </div>
                <MdFile
                  @mutObjectModuleValue={{fn this.setUrl draft}}
                  @type={{docType}}
                  @module={{docModule}}
                  @id={{draft.id}}
                  @object={{draft}}
                />
              </div>
            {{/each}}

            <button
              type="button"
              class="btn btn-outline-{{this.colormodes.inverseMode}}"
              {{on "click" this.addDraft}}
            ><i class="fa-solid fa-plus"></i> Add document</button>
          </div>

          <div
            class="modal-footer p-1 d-flex align-items-center justify-content-between"
          >
            <button
              type="button"
              class="btn btn-outline-secondary"
              data-bs-dismiss="modal"
            >Close without saving</button>
            <button
              type="button"
              class="btn btn-primary"
              disabled={{not this.canSave}}
              {{on "click" this.save}}
            >Save changes</button>
          </div>
        </div>
      </div>
    </div>
  </template>
}
