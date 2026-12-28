import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import notEq from 'ember-truth-helpers/helpers/not-eq';
import { recentFiles } from '../../utils/recent-files.js';

const LENGTH = 3;
const SUGGESTED = [/^app\/templates\//, /^[^/]+\.php$/, /^public\//, /./];

const nameOf = (path) => path.split('/').pop();

const rankOf = (path) => SUGGESTED.findIndex((pattern) => pattern.test(path));

export default class BuildFilesComponent extends Component {
  @service code;
  @service router;

  @tracked files = [];

  constructor(owner, args) {
    super(owner, args);
    this.load();
  }

  async load() {
    const { workspace } = this.args;
    const data = await this.code.request(
      `code.php?workspace=${encodeURIComponent(workspace)}`,
    );
    if (this.isDestroying || !data.files) return;
    const paths = data.files
      .filter(({ type }) => type === 'file')
      .map(({ path }) => path);
    const recent = recentFiles(workspace).filter((path) =>
      paths.includes(path),
    );
    const suggested = paths
      .filter((path) => !recent.includes(path))
      .sort((a, b) => rankOf(a) - rankOf(b));
    this.files = [...recent, ...suggested].slice(0, LENGTH);
  }

  @action
  open(path) {
    const { workspace } = this.args;
    this.code.target = { workspace, path };
    this.router.transitionTo('code', workspace);
  }

  <template>
    {{#each this.files as |path|}}
      <button
        type="button"
        class="build-file"
        title={{path}}
        {{on "click" (fn this.open path)}}
      >{{nameOf path}}</button>
    {{/each}}
    {{#if (notEq @workspace "custom")}}
      <LinkTo @route="code" @model={{@workspace}} class="text-button link">All
        files</LinkTo>
    {{/if}}
  </template>
}
