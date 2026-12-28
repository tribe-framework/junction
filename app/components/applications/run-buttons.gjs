import Component from '@glimmer/component';
import { service } from '@ember/service';
import { action } from '@ember/object';
import { on } from '@ember/modifier';
import eq from 'ember-truth-helpers/helpers/eq';

export default class ApplicationsRunButtonsComponent extends Component {
  @service applications;
  @service router;

  get name() {
    return this.args.site.slot.name;
  }

  get isServed() {
    return this.applications.isServed(this.name);
  }

  get isStarting() {
    return this.isServed && this.applications.serve.state === 'starting';
  }

  get isDeploying() {
    const { job } = this.applications;
    return job?.state === 'running' && job.name === this.name;
  }

  get needsServeDomain() {
    const { status } = this.applications;
    return (
      !status.serve_domain &&
      !['localhost', '127.0.0.1'].includes(window.location.hostname)
    );
  }

  get showsServe() {
    return this.args.only !== 'deploy';
  }

  get showsDeploy() {
    return this.args.only !== 'serve';
  }

  showLog(route) {
    if (this.args.opensLog) this.router.transitionTo(route);
  }

  @action
  async serve() {
    if ((await this.args.beforeRun?.()) === false) return;
    if (await this.applications.startServing(this.name))
      this.showLog('desk.serve');
  }

  @action
  async deploy() {
    if ((await this.args.beforeRun?.()) === false) return;
    if (await this.applications.deploy(this.args.site))
      this.showLog('desk.deploy');
  }

  <template>
    <div class="actions">
      {{#if this.showsDeploy}}
        <button
          type="button"
          class="button {{if @isQuiet 'button-quiet'}}"
          disabled={{this.applications.isBusy}}
          {{on "click" this.deploy}}
        >{{if this.isDeploying "Deploying" "Deploy"}}</button>
      {{/if}}

      {{#if this.showsServe}}
        {{#if this.isServed}}
          <button
            type="button"
            class="button button-quiet"
            disabled={{this.applications.isSending}}
            {{on "click" this.applications.stopServing}}
          >{{if this.isStarting "Starting, stop" "Stop"}}</button>
          {{#if (eq this.applications.serve.state "running")}}
            {{#if this.applications.status.serve_url}}
              <a
                class="button button-quiet"
                href={{this.applications.status.serve_url}}
                target="_blank"
                rel="noopener noreferrer"
              >Open</a>
            {{/if}}
          {{/if}}
        {{else}}
          <button
            type="button"
            class="button button-quiet"
            disabled={{this.isDeploying}}
            {{on "click" this.serve}}
          >Serve</button>
        {{/if}}
      {{/if}}
    </div>
    {{#if this.isServed}}
      {{#unless this.applications.status.serve_url}}
        <p class="muted">Set
          <code>SERVE_PORT</code>
          in
          <code>.env</code>
          and run
          <code>docker compose up -d</code>
          on the host to open the dev server.</p>
      {{else if this.needsServeDomain}}
        <p class="muted">The dev server is only on
          {{this.applications.status.serve_url}}. Set
          <code>SERVE_URL</code>
          in
          <code>.env</code>
          and run
          <code>node vhost</code>
          to open it from another computer.</p>
      {{/unless}}
    {{/if}}
  </template>
}
