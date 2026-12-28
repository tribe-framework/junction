import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { htmlSafe } from '@ember/template';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { modifier } from 'ember-modifier';
import { LinkTo } from '@ember/routing';
import { TrackedMap, TrackedSet } from 'tracked-built-ins';
import eq from 'ember-truth-helpers/helpers/eq';
import not from 'ember-truth-helpers/helpers/not';
import Tree from './tree.gjs';
import Results from './results.gjs';
import ToolLinks from '../desk/tool-links.gjs';
import Log from '../applications/log.gjs';
import RunButtons from '../applications/run-buttons.gjs';
import CodeMirror, {
  loadCodeMirror,
  loadLanguage,
} from '../../utils/code-mirror.js';
import { rememberFile } from '../../utils/recent-files.js';

const FONT_SIZE_KEY = 'junction_code_font_size';
const WRAP_KEY = 'junction_code_wrap';
const MIN_FONT_SIZE = 10;
const MAX_FONT_SIZE = 28;

const clampFontSize = (size) =>
  Math.min(MAX_FONT_SIZE, Math.max(MIN_FONT_SIZE, size));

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
  @service applications;
  @service router;

  @tracked files = null;
  @tracked selected = null;
  @tracked active = null;
  @tracked errorMessage = null;
  @tracked isSaving = false;
  @tracked fontSize = clampFontSize(
    Number(localStorage.getItem(FONT_SIZE_KEY)) || 15,
  );
  @tracked wrap = localStorage.getItem(WRAP_KEY) === 'true';
  @tracked isFullscreen = false;
  @tracked isExpandedPane = false;
  @tracked query = '';
  @tracked results = null;
  @tracked isTruncated = false;
  minFontSize = MIN_FONT_SIZE;
  maxFontSize = MAX_FONT_SIZE;
  tabs = new TrackedMap();
  expanded = new TrackedSet();
  editor = null;
  ready = null;

  constructor(owner, args) {
    super(owner, args);
    this.warn = (event) => {
      if (this.tabs.size) event.preventDefault();
    };
    window.addEventListener('beforeunload', this.warn);
    window.addEventListener('keydown', this.handleKey, true);
    document.addEventListener('fullscreenchange', this.followFullscreen);
    this.load().then(this.openTarget);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    window.removeEventListener('beforeunload', this.warn);
    window.removeEventListener('keydown', this.handleKey, true);
    document.removeEventListener('fullscreenchange', this.followFullscreen);
    navigator.keyboard?.unlock?.();
    clearTimeout(this.searchTimer);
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

  get isText() {
    return Boolean(this.activeTab && !this.activeTab.image);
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

  get isSearched() {
    return this.results !== null;
  }

  get fontStyle() {
    return htmlSafe(
      `--code-font-size:${this.fontSize}px; height:100vh; min-height:520px`,
    );
  }

  handleKey = (event) => {
    const { code, key, altKey, shiftKey } = event;
    const mod = event.ctrlKey || event.metaKey;
    if (shiftKey || event.getModifierState('AltGraph')) return;
    const isSave = mod && !altKey && key.toLowerCase() === 's';
    const isClose =
      this.active !== null &&
      ((mod && !altKey && key.toLowerCase() === 'w') ||
        (altKey && !mod && (code === 'KeyW' || key === 'F4')));
    if (!isSave && !isClose) return;
    event.preventDefault();
    event.stopPropagation();
    if (event.repeat) return;
    if (isSave) this.save();
    else this.close(this.active);
  };

  followFullscreen = () => {
    this.isFullscreen = document.fullscreenElement === this.root;
    if (!this.isFullscreen) navigator.keyboard?.unlock?.();
  };

  holdRoot = modifier((element) => {
    this.root = element;
  });

  holdBar = modifier((element, [isExpanded]) => {
    if (isExpanded) element.scrollIntoView({ block: 'start' });
  });

  isExpanded = (path) => this.expanded.has(path);

  mount = modifier((element) => {
    let editor = null;
    let isGone = false;
    this.ready = loadCodeMirror().then((library) => {
      if (isGone) return;
      editor = new CodeMirror(library, element, {
        wrap: this.wrap,
        onChange: (path) => this.setDirty(path, true),
      });
      this.editor = editor;
    });
    return () => {
      isGone = true;
      editor?.destroy();
    };
  });

  followSettings = modifier((element, [wrap, fontSize]) => {
    if (fontSize) this.editor?.setWrap(wrap);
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

  urlFor(path) {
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
    this.report(await this.code.request(this.urlFor()));
  }

  @action
  async openTarget() {
    const { target } = this.code;
    this.code.target = null;
    if (target?.workspace !== this.args.workspace || this.isDestroying) return;
    const { path, line, query } = target;
    path
      .split('/')
      .slice(0, -1)
      .forEach((_, index, parents) =>
        this.expanded.add(parents.slice(0, index + 1).join('/')),
      );
    await this.open(path);
    if (line && this.active === path) this.editor.goTo(line, query);
  }

  @action
  goBack() {
    this.router.transitionTo(this.code.origin ?? 'desk.index');
  }

  @action
  dismissError() {
    this.errorMessage = null;
  }

  @action
  resizeFont(step) {
    this.fontSize = clampFontSize(this.fontSize + step);
    localStorage.setItem(FONT_SIZE_KEY, this.fontSize);
  }

  @action
  toggleWrap() {
    this.wrap = !this.wrap;
    localStorage.setItem(WRAP_KEY, this.wrap);
  }

  @action
  findInFile() {
    this.editor.toggleSearch();
  }

  @action
  togglePane() {
    this.isExpandedPane = !this.isExpandedPane;
  }

  @action
  async toggleFullscreen() {
    if (this.isFullscreen) {
      await document.exitFullscreen();
      return;
    }
    try {
      await this.root.requestFullscreen();
      await navigator.keyboard?.lock?.(['KeyW', 'F4', 'AltLeft', 'AltRight']);
    } catch (error) {
      if (!this.isFullscreen) this.errorMessage = error.message;
    }
  }

  @action
  updateQuery(event) {
    this.query = event.target.value;
    this.results = null;
    clearTimeout(this.searchTimer);
    if (this.query.trim().length > 1) {
      this.searchTimer = setTimeout(this.searchFiles, 300);
    }
  }

  @action
  submitQuery(event) {
    event.preventDefault();
    clearTimeout(this.searchTimer);
    if (this.query.trim()) this.searchFiles();
  }

  @action
  clearQuery() {
    clearTimeout(this.searchTimer);
    this.query = '';
    this.results = null;
  }

  @action
  async searchFiles() {
    const { query } = this;
    const data = await this.code.request(
      `${this.urlFor()}&search=${encodeURIComponent(query)}`,
    );
    if (this.isDestroying || query !== this.query) return;
    if (!this.report(data)) return;
    if (!data.results) {
      this.errorMessage = 'Update Tribe to search in files.';
      return;
    }
    this.results = data.results;
    this.isTruncated = data.truncated;
  }

  @action
  async openMatch(path, line) {
    const { query } = this;
    await this.open(path);
    if (line && this.active === path) this.editor.goTo(line, query);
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
      const data = await this.code.request(this.urlFor(path));
      if (!this.report(data)) return;
      if (!data.editable && !data.image) {
        this.errorMessage = `${path} cannot be opened. Text files can be up to 2 MB and images up to 8 MB.`;
        return;
      }
      const [language] = await Promise.all([loadLanguage(path), this.ready]);
      if (this.isDestroying) return;
      if (!this.tabs.has(path)) {
        this.tabs.set(path, {
          path,
          hash: data.hash,
          image: data.image,
          dirty: false,
        });
        if (!data.image) this.editor.open(path, data.content, language);
      }
    }
    this.selected = path;
    rememberFile(this.args.workspace, path);
    this.show(path);
  }

  show(path) {
    this.active = path;
    if (!this.activeTab.image && this.editor.path !== path)
      this.editor.open(path);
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
    if (this.activeTab?.dirty && !this.isSaving)
      await this.saveFile(this.active);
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
      class="code-root d-flex flex-column
        {{if this.isExpandedPane 'code-expanded'}}"
      style={{this.fontStyle}}
      {{this.holdRoot}}
    >
      <div class="ui code-head" data-view="dim">
        <button
          type="button"
          class="code-logo"
          title="Go back"
          aria-label="Go back"
          {{on "click" this.goBack}}
        ><img src="/favicon.png" width="28" height="28" alt="" /></button>
        <ToolLinks />
        <nav class="choices" aria-label="Workspace">
          {{#each this.workspaces as |name|}}
            <LinkTo
              class="choice"
              @route="code"
              @model={{name}}
            >{{name}}</LinkTo>
          {{/each}}
        </nav>

        <div class="actions">
          <button
            type="button"
            class="button button-quiet"
            disabled={{not this.activeTab.dirty}}
            {{on "click" this.save}}
          >{{if this.isSaving "Saving" "Save"}}</button>
          {{#if this.customUrl}}
            <a
              class="button button-quiet"
              href={{this.customUrl}}
              target="_blank"
              rel="noopener noreferrer"
            >Open</a>
          {{/if}}
          {{#if this.site}}
            <div><RunButtons
                @site={{this.site}}
                @beforeRun={{this.saveAll}}
              /></div>
          {{/if}}
        </div>
      </div>

      {{#if this.errorMessage}}
        <p class="ui notice notice-danger">
          {{this.errorMessage}}
          <button
            type="button"
            class="text-button"
            {{on "click" this.dismissError}}
          >Dismiss</button>
        </p>
      {{/if}}

      <div
        class="code-editor d-flex flex-column flex-md-row flex-grow-1 overflow-hidden"
        data-bs-theme="dark"
        style="min-height:0"
      >
        <div
          class="code-files d-flex flex-column border-end border-bottom"
          style="flex:0 1 280px; min-width:0; min-height:0"
        >
          <div class="d-flex gap-1 p-1 border-bottom">
            <button
              type="button"
              class="btn btn-sm code-icon"
              title="New file"
              aria-label="New file"
              {{on "click" (fn this.create "file")}}
            ><i class="fa-solid fa-file-circle-plus"></i></button>
            <button
              type="button"
              class="btn btn-sm code-icon"
              title="New folder"
              aria-label="New folder"
              {{on "click" (fn this.create "dir")}}
            ><i class="fa-solid fa-folder-plus"></i></button>
            <button
              type="button"
              class="btn btn-sm code-icon"
              title="Rename"
              aria-label="Rename"
              disabled={{not this.selected}}
              {{on "click" this.rename}}
            ><i class="fa-solid fa-pen"></i></button>
            <button
              type="button"
              class="btn btn-sm code-icon"
              title="Delete"
              aria-label="Delete"
              disabled={{not this.selected}}
              {{on "click" this.remove}}
            ><i class="fa-solid fa-trash"></i></button>
            <button
              type="button"
              class="btn btn-sm code-icon"
              title="Refresh"
              aria-label="Refresh"
              {{on "click" this.load}}
            ><i class="fa-solid fa-arrows-rotate"></i></button>
          </div>
          <form
            class="d-flex border-bottom"
            role="search"
            {{on "submit" this.submitQuery}}
          >
            <input
              type="text"
              class="form-control form-control-sm border-0"
              placeholder="Search in files"
              aria-label="Search in files"
              spellcheck="false"
              value={{this.query}}
              {{on "input" this.updateQuery}}
            />
            {{#if this.query}}
              <button
                type="button"
                class="btn btn-sm code-icon"
                title="Clear search"
                aria-label="Clear search"
                {{on "click" this.clearQuery}}
              ><i class="fa-solid fa-xmark"></i></button>
            {{/if}}
          </form>
          <div class="flex-grow-1 overflow-auto py-1">
            {{#if this.isSearched}}
              <Results
                @results={{this.results}}
                @isTruncated={{this.isTruncated}}
                @selected={{this.selected}}
                @onOpen={{this.openMatch}}
              />
            {{else}}
              <Tree
                @nodes={{this.tree}}
                @depth={{0}}
                @selected={{this.selected}}
                @isExpanded={{this.isExpanded}}
                @onSelect={{this.select}}
              />
            {{/if}}
          </div>
        </div>

        <div
          class="code-pane d-flex flex-column flex-grow-1"
          style="flex-basis:0; min-width:0; min-height:0"
        >
          <div
            {{this.holdBar this.isExpandedPane}}
            class="code-bar d-flex flex-shrink-0 border-bottom"
          >
            <div class="d-flex flex-nowrap flex-grow-1 overflow-x-auto">
              {{#each this.openTabs key="path" as |tab|}}
                <div
                  class="code-tab btn-group flex-shrink-0
                    {{if (eq tab.path this.active) 'code-tab-active'}}"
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
            <div class="d-flex flex-shrink-0 gap-1 p-1">
              <button
                type="button"
                class="btn btn-sm code-icon"
                title="Find in this file"
                aria-label="Find in this file"
                disabled={{not this.isText}}
                {{on "click" this.findInFile}}
              ><i class="fa-solid fa-magnifying-glass"></i></button>
              <button
                type="button"
                class="btn btn-sm code-icon {{if this.wrap 'code-on'}}"
                title="Word wrap"
                aria-label="Word wrap"
                aria-pressed="{{this.wrap}}"
                {{on "click" this.toggleWrap}}
              ><i class="fa-solid fa-arrow-turn-down"></i></button>
              <button
                type="button"
                class="btn btn-sm code-icon"
                title="Smaller font"
                aria-label="Smaller font"
                disabled={{eq this.fontSize this.minFontSize}}
                {{on "click" (fn this.resizeFont -1)}}
              ><i class="fa-solid fa-minus"></i></button>
              <button
                type="button"
                class="btn btn-sm code-icon"
                title="Larger font"
                aria-label="Larger font"
                disabled={{eq this.fontSize this.maxFontSize}}
                {{on "click" (fn this.resizeFont 1)}}
              ><i class="fa-solid fa-plus"></i></button>
              <button
                type="button"
                class="btn btn-sm code-icon d-md-none
                  {{if this.isExpandedPane 'code-on'}}"
                title="Taller editor"
                aria-label="Taller editor"
                aria-pressed="{{this.isExpandedPane}}"
                {{on "click" this.togglePane}}
              ><i class="fa-solid fa-arrows-up-down"></i></button>
              <button
                type="button"
                class="btn btn-sm code-icon {{if this.isFullscreen 'code-on'}}"
                title="Full screen"
                aria-label="Full screen"
                aria-pressed="{{this.isFullscreen}}"
                {{on "click" this.toggleFullscreen}}
              ><i class="fa-solid fa-expand"></i></button>
            </div>
          </div>
          <div
            class="flex-grow-1 position-relative overflow-hidden"
            style="min-height:0"
          >
            <div
              class="h-100 {{unless this.isText 'invisible'}}"
              {{this.mount}}
              {{this.followSettings this.wrap this.fontSize}}
            ></div>
            {{#if this.activeTab.image}}
              <div
                class="position-absolute top-0 start-0 w-100 h-100 d-flex align-items-center justify-content-center p-3"
              >
                <img
                  class="mw-100 mh-100"
                  src={{this.activeTab.image}}
                  alt={{this.active}}
                />
              </div>
            {{/if}}
            {{#unless this.active}}
              <div
                class="position-absolute top-50 start-50 translate-middle text-muted"
              >Select a file to edit</div>
            {{/unless}}
          </div>
        </div>
      </div>

      <div class="ui code-log"><Log /></div>
    </div>
  </template>
}
