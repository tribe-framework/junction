import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { action } from '@ember/object';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import ENV from 'junction/config/environment';
import { withToken } from '../../utils/git-access.js';
import TrayPage from '../tray/page.gjs';
import CopyButton from '../ui/copy-button.gjs';
import GitTabs from './git-tabs.gjs';

const HIDDEN = '••••••••';

export default class AssistantComponent extends Component {
  @service code;

  @tracked status = null;
  @tracked errorMessage = null;
  @tracked access = null;

  constructor(owner, args) {
    super(owner, args);
    this.load();
  }

  get levels() {
    const { token, read_token: readToken } = this.status;
    return [
      this.level(
        'Read only',
        'can see everything, and cannot change anything.',
        'This access is read-only. Then ask me what I want to know.',
        readToken,
      ),
      this.level(
        'All access',
        'can see everything, and can also push changes and deploy them.',
        'This access can push and deploy. Then ask me what I want to do.',
        token,
      ),
    ];
  }

  level(title, ability, ending, token) {
    const promptWith = (secret) =>
      `Clone this repository, read its AGENTS.md fully and follow it. ${ending}\n\ngit clone --single-branch ${withToken(this.status.url, ENV.JUNCTION_SLUG, secret)}`;
    return {
      title,
      ability,
      prompt: promptWith(token),
      shownPrompt: promptWith(HIDDEN),
    };
  }

  get connections() {
    return this.access.connections.map((connection) => ({
      ...connection,
      title: connection.level === 'deploy' ? 'All access' : 'Read only',
      since: new Date(connection.created_at * 1000).toLocaleDateString(),
    }));
  }

  async load() {
    const [status, access] = await Promise.all([
      this.code.request('git.php'),
      this.code.request('connections.php'),
    ]);
    const failed = [status, access].find((data) => data.status !== 'success');
    if (failed) {
      this.errorMessage = failed.error_message ?? 'The request failed.';
      return;
    }
    this.status = status;
    this.access = access;
  }

  @action
  async disconnect({ id, app }) {
    if (!confirm(`Disconnect ${app}?`)) return;
    const data = await this.code.request('connections.php', { disconnect: id });
    if (data.status === 'success') this.access = data;
    else this.errorMessage = data.error_message ?? 'The request failed.';
  }

  <template>
    <TrayPage
      @kind="One repository of this whole installation"
      @title="Git & AI"
    >
      <:tabs><GitTabs /></:tabs>
      <:default>
        {{#if this.errorMessage}}
          <p class="notice notice-danger">{{this.errorMessage}}</p>
        {{else if this.status.ready}}
          <section class="block">
            <h2 class="section-title">In the {{@name}} app</h2>
            <p>Open
              <a
                href={{@settings}}
                target="_blank"
                rel="noopener noreferrer"
              >{{@place}}</a>,
              {{@steps}}
              Sign in, then choose read only or all access.</p>
            <pre class="output">{{this.access.address}}</pre>
            <CopyButton
              class="button"
              @text={{this.access.address}}
              @label="Copy address"
            />
            {{#each this.connections key="id" as |connection|}}
              <p class="block-line">
                <span>{{connection.app}}
                  <span class="muted">{{connection.title}},
                    {{connection.since}}</span></span>
                <button
                  type="button"
                  class="text-button danger"
                  {{on "click" (fn this.disconnect connection)}}
                >Disconnect</button>
              </p>
            {{/each}}
          </section>
          <section class="block">
            <h2 class="section-title">In {{@app}}</h2>
            <p>Open
              {{@app}}
              on your computer. Copy one of these prompts, paste it there and
              press Enter.</p>
          </section>
          {{#each this.levels key="title" as |level|}}
            <section class="block">
              <h2 class="section-title">{{level.title}}</h2>
              <p>{{@name}} {{level.ability}}</p>
              <pre class="output">{{level.shownPrompt}}</pre>
              <CopyButton
                class="button"
                @text={{level.prompt}}
                @label="Copy prompt"
              />
            </section>
          {{/each}}
        {{else if this.status}}
          <p>Set up git first. Then come back to this page.</p>
          <LinkTo @route="desk.git" class="button">Open Git</LinkTo>
        {{else}}
          <p class="muted">Loading</p>
        {{/if}}
      </:default>
    </TrayPage>
  </template>
}
