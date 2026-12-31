import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { READ_ONLY_ENDING, promptFor } from '../../utils/git-access.js';
import CopyButton from '../ui/copy-button.gjs';

export default class UseWithAiComponent extends Component {
  @service code;
  @service router;

  @tracked status = null;
  @tracked errorMessage = null;

  constructor(owner, args) {
    super(owner, args);
    this.router.on('routeDidChange', this.reload);
    this.load();
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.router.off('routeDidChange', this.reload);
  }

  get prompt() {
    const { url, read_token: token } = this.status;
    return promptFor(url, READ_ONLY_ENDING, token);
  }

  reload = ({ from, to }) => {
    if (from && from.name !== to?.name && to?.name === 'desk.index')
      this.load();
  };

  async load() {
    const data = await this.code.request('git.php');
    if (this.isDestroying) return;
    if (data.status === 'success') {
      this.status = data;
      this.errorMessage = null;
    } else {
      this.status = null;
      this.errorMessage = data.error_message ?? 'The request failed.';
    }
  }

  <template>
    <section aria-labelledby="use-with-ai-title">
      <div class="section-head">
        <h2 id="use-with-ai-title" class="section-title">Use with AI</h2>
        {{#if this.status.ready}}
          <CopyButton class="link" @text={{this.prompt}} @label="Copy prompt" />
        {{else if this.status}}
          <LinkTo @route="desk.git" class="text-button link">Open Git</LinkTo>
        {{/if}}
      </div>
      {{#if this.errorMessage}}
        <p class="notice notice-danger">{{this.errorMessage}}</p>
      {{else if this.status.ready}}
        <h3 class="label">Read only</h3>
        <p class="muted">Your AI assistant can see everything, and cannot change
          anything. Paste the prompt into it to start.</p>
      {{else if this.status}}
        <p class="muted">Set up git first. Then come back to this page.</p>
      {{else}}
        <p class="muted">Loading</p>
      {{/if}}
    </section>
  </template>
}
