import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { modifier } from 'ember-modifier';
import { LinkTo } from '@ember/routing';
import { TrackedMap, TrackedSet } from 'tracked-built-ins';
import eq from 'ember-truth-helpers/helpers/eq';
import not from 'ember-truth-helpers/helpers/not';
import Tree from './tree.gjs';
import Controls from '../applications/controls.gjs';
import Log from '../applications/log.gjs';
import CodeMirror, {
  loadCodeMirror,
  loadLanguage,
} from '../../utils/code-mirror.js';

function buildTree(files) {
  const root = { children: [] };
  const dirs = new Map([['', root]]);
  for (const { path, type } of files) {
    const cut = path.lastIndexOf('/');
    const node = { path, name: path.slice(cut + 1) };
    if (type === 'dir') {
      node.isDir = true;
      node.children = [];
      dirs.set(path, node);
    }
    dirs.get(path.slice(0, Math.max(cut, 0)))?.children.push(node);
  }
  const sort = (node) => {
    node.children.sort(
      (a, b) =>
        Boolean(b.children) - Boolean(a.children) ||
        a.name.localeCompare(b.name),
    );
    node.children.filter((child) => child.children).forEach(sort);
  };
  sort(root);
  return root.children;
}

export default class CodeEditorComponent extends Component {
  @service code;
  @service colormodes;
  @service applications;

  @tracked files = null;
  @tracked selected = null;
  @tracked active = null;
  @tracked errorMessage = null;
  @tracked isSaving = false;
  tabs = new TrackedMap();
  expanded = new TrackedSet();
  editor = null;
  ready = null;

  constructor(owner, args) {
    super(owner, args);
    this.warn = (event) => {
      if (this.code.hasUnsaved) event.preventDefault();
    };
    window.addEventListener('beforeunload', this.warn);
    this.load();
  }

  willDestroy() {
    super.willDestroy(...arguments);
    window.removeEventListener('beforeunload', this.warn);
    this.code.hasUnsaved = false;
  }

  get isCustom() {
    return this.args.workspace === 'custom';
  }

  get site() {
    return this.applications.siteOf(this.args.workspace);
  }

  get workspaces() {
    return [
      ...this.applications.sites
        .filter((site) => site.slot)
        .map((site) => site.slot.name),
      'custom',
    ];
  }

  get tree() {
    return buildTree(this.files ?? []);
  }

  get openTabs() {
    return [...this.tabs.values()];
  }

  get activeTab() {
    return this.tabs.get(this.active);
  }

  get selectedType() {
    return this.files?.find((file) => file.path === this.selected)?.type;
  }

  get selectedDir() {
    if (this.selectedType === 'dir') return `${this.selected}/`;
    return this.selected?.includes('/')
      ? this.selected.slice(0, this.selected.lastIndexOf('/') + 1)
      : '';
  }

  get customUrl() {
    return this.isCustom && this.active?.endsWith('.php')
      ? `${this.code.apiUrl}/custom/${this.active.split('/').map(encodeURIComponent).join('/')}`
      : null;
  }

  isExpanded = (path) => this.expanded.has(path);

  mount = modifier((element) => {
    let editor = null;
    let isGone = false;
    this.ready = loadCodeMirror().then((library) => {
      if (isGone) return;
      editor = new CodeMirror(library, element, {
        dark: this.colormodes.mode === 'dark',
        onChange: (path) => this.setDirty(path, true),
        onSave: () => this.save(),
      });
      this.editor = editor;
    });
    return () => {
      isGone = true;
      editor?.destroy();
    };
  });

  followMode = modifier((element, [mode]) => {
    this.editor?.setDark(mode === 'dark');
  });

  setDirty(path, dirty) {
    const tab = this.tabs.get(path);
    if (!tab || tab.dirty === dirty) return;
    this.tabs.set(path, { ...tab, dirty });
    this.updateUnsaved();
  }

  updateUnsaved() {
    this.code.hasUnsaved = this.openTabs.some((tab) => tab.dirty);
  }

  report(data) {
    if (data.status === 'success') {
      if (data.files) this.files = data.files;
      return true;
    }
    this.errorMessage = data.error_message ?? 'The request failed.';
    return false;
  }

  query(path) {
    return `code.php?workspace=${encodeURIComponent(this.args.workspace)}${path === undefined ? '' : `&path=${encodeURIComponent(path)}`}`;
  }

  send(body) {
    return this.code.request('code.php', {
      workspace: this.args.workspace,
      ...body,
    });
  }

  @action
  async load() {
    this.errorMessage = null;
    this.report(await this.code.request(this.query()));
  }

  @action
  dismissError() {
    this.errorMessage = null;
  }

  @action
  select(node) {
    this.selected = node.path;
    if (!node.children) return this.open(node.path);
    if (this.expanded.has(node.path)) this.expanded.delete(node.path);
    else this.expanded.add(node.path);
  }

  @action
  async open(path) {
    this.errorMessage = null;
    if (!this.tabs.has(path)) {
      const data = await this.code.request(this.query(path));
      if (!this.report(data)) return;
      if (!data.editable) {
        this.errorMessage = `${path} is not a text file, or it is larger than 2 MB.`;
        return;
      }
      const [language] = await Promise.all([loadLanguage(path), this.ready]);
      if (this.isDestroying) return;
      if (!this.tabs.has(path)) {
        this.tabs.set(path, { path, hash: data.hash, dirty: false });
        this.editor.open(path, data.content, language);
      }
    }
    this.selected = path;
    this.show(path);
  }

  show(path) {
    this.active = path;
    if (this.editor.path !== path) this.editor.open(path);
  }

  @action
  close(path) {
    if (
      this.tabs.get(path).dirty &&
      !confirm(`Close ${path} without saving your changes?`)
    )
      return;
    this.discard(path);
  }

  discard(path) {
    this.tabs.delete(path);
    this.editor.close(path);
    this.updateUnsaved();
    if (this.active === path) {
      const last = this.openTabs.at(-1);
      if (last) this.show(last.path);
      else this.active = null;
    }
  }

  @action
  async save() {
    if (this.activeTab?.dirty) await this.saveFile(this.active);
  }

  @action
  async saveAll() {
    for (const tab of this.openTabs) {
      if (tab.dirty && !(await this.saveFile(tab.path))) return false;
    }
    return true;
  }

  async saveFile(path, force = false) {
    this.isSaving = true;
    this.errorMessage = null;
    const content = this.editor.text(path);
    const data = await this.send({
      action: 'save',
      path,
      content,
      hash: this.tabs.get(path).hash,
      force,
    });
    this.isSaving = false;
    if (
      data.changed &&
      confirm(
        `${path} changed on the server after you opened it. Overwrite the server's version with yours?`,
      )
    ) {
      return this.saveFile(path, true);
    }
    if (!this.report(data)) return false;
    if (this.tabs.has(path)) {
      this.tabs.set(path, {
        path,
        hash: data.hash,
        dirty: this.editor.text(path) !== content,
      });
      this.updateUnsaved();
    }
    return true;
  }

  @action
  async create(type) {
    const path = prompt(
      type === 'dir' ? 'New folder' : 'New file',
      this.selectedDir,
    )?.trim();
    if (!path || path === this.selectedDir) return;
    const clean = path.replace(/\/+$/, '');
    if (!this.report(await this.send({ action: 'create', path: clean, type })))
      return;
    const parents = clean.split('/').slice(0, -1);
    parents.forEach((_, index) =>
      this.expanded.add(parents.slice(0, index + 1).join('/')),
    );
    this.selected = clean;
    if (type === 'file') await this.open(clean);
  }

  tabsUnder(path) {
    return this.openTabs.filter(
      (tab) => tab.path === path || tab.path.startsWith(`${path}/`),
    );
  }

  @action
  async rename() {
    const from = this.selected;
    if (this.tabsUnder(from).some((tab) => tab.dirty)) {
      this.errorMessage = 'Save your changes before you rename this.';
      return;
    }
    const to = prompt('New path', from)?.trim();
    if (!to || to === from) return;
    if (!this.report(await this.send({ action: 'rename', path: from, to })))
      return;
    const wasActive = this.active;
    const moved = this.tabsUnder(from).map((tab) => tab.path);
    moved.forEach((path) => this.discard(path));
    this.selected = to;
    if (moved.includes(wasActive)) {
      await this.open(to + wasActive.slice(from.length));
    }
  }

  @action
  async remove() {
    const path = this.selected;
    if (!confirm(`Delete ${path} from the server?`)) return;
    if (!this.report(await this.send({ action: 'delete', path }))) return;
    this.tabsUnder(path).forEach((tab) => this.discard(tab.path));
    this.selected = null;
  }

  <template>
    <div
      class="d-flex flex-column pb-2"
      style="height:calc(100vh - 80px); min-height:520px"
    >
      <div
        class="d-flex align-items-start justify-content-between flex-wrap gap-2 py-2"
      >
        <ul class="nav nav-pills">
          {{#each this.workspaces as |name|}}
            <li class="nav-item">
              <LinkTo class="nav-link py-1" @route="code" @model={{name}}>
                {{name}}
              </LinkTo>
            </li>
          {{/each}}
        </ul>

        <div class="d-flex align-items-start gap-2 flex-wrap">
          <button
            type="button"
            class="btn btn-sm btn-outline-primary"
            disabled={{not this.activeTab.dirty}}
            {{on "click" this.save}}
          >{{if this.isSaving "Saving" "Save"}}</button>
          {{#if this.customUrl}}
            <a
              class="btn btn-sm btn-outline-success"
              href={{this.customUrl}}
              target="_blank"
              rel="noopener noreferrer"
            >Open</a>
          {{/if}}
          {{#if this.site}}
            <div><Controls
                @site={{this.site}}
                @beforeRun={{this.saveAll}}
              /></div>
          {{/if}}
        </div>
      </div>

      {{#if this.errorMessage}}
        <div
          class="alert alert-danger d-flex align-items-center justify-content-between py-2 my-2"
        >
          <span>{{this.errorMessage}}</span>
          <button
            type="button"
            class="btn-close"
            aria-label="Close"
            {{on "click" this.dismissError}}
          ></button>
        </div>
      {{/if}}

      <div
        class="d-flex flex-column flex-md-row flex-grow-1 border overflow-hidden"
        style="min-height:0"
      >
        <div
          class="d-flex flex-column border-end border-bottom"
          style="flex:0 1 280px; min-height:0"
        >
          <div class="d-flex flex-wrap gap-1 p-1 border-bottom">
            <button
              type="button"
              class="btn btn-sm btn-outline-secondary py-0"
              {{on "click" (fn this.create "file")}}
            >New file</button>
            <button
              type="button"
              class="btn btn-sm btn-outline-secondary py-0"
              {{on "click" (fn this.create "dir")}}
            >New folder</button>
            <button
              type="button"
              class="btn btn-sm btn-outline-secondary py-0"
              disabled={{not this.selected}}
              {{on "click" this.rename}}
            >Rename</button>
            <button
              type="button"
              class="btn btn-sm btn-outline-danger py-0"
              disabled={{not this.selected}}
              {{on "click" this.remove}}
            >Delete</button>
            <button
              type="button"
              class="btn btn-sm btn-outline-secondary py-0"
              {{on "click" this.load}}
            >Refresh</button>
          </div>
          <div class="flex-grow-1 overflow-auto py-1">
            <Tree
              @nodes={{this.tree}}
              @depth={{0}}
              @selected={{this.selected}}
              @isExpanded={{this.isExpanded}}
              @onSelect={{this.select}}
            />
          </div>
        </div>

        <div
          class="d-flex flex-column flex-grow-1"
          style="flex-basis:0; min-width:0; min-height:0"
        >
          <div
            class="d-flex flex-nowrap flex-shrink-0 overflow-x-auto border-bottom"
          >
            {{#each this.openTabs key="path" as |tab|}}
              <div
                class="btn-group flex-shrink-0
                  {{if
                    (eq tab.path this.active)
                    'border-bottom border-2 border-primary'
                  }}"
              >
                <button
                  type="button"
                  class="btn btn-sm border-0"
                  title={{tab.path}}
                  {{on "click" (fn this.open tab.path)}}
                >{{if tab.dirty "● "}}{{tab.path}}</button>
                <button
                  type="button"
                  class="btn btn-sm border-0 ps-0"
                  aria-label="Close {{tab.path}}"
                  {{on "click" (fn this.close tab.path)}}
                >×</button>
              </div>
            {{/each}}
          </div>
          <div
            class="flex-grow-1 position-relative overflow-hidden"
            style="min-height:0"
          >
            <div
              class="h-100 {{unless this.active 'invisible'}}"
              {{this.mount}}
              {{this.followMode this.colormodes.mode}}
            ></div>
            {{#unless this.active}}
              <div
                class="position-absolute top-50 start-50 translate-middle text-muted"
              >Select a file to edit</div>
            {{/unless}}
          </div>
        </div>
      </div>

      <Log />
    </div>
  </template>
}
