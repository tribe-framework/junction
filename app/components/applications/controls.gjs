import Component from '@glimmer/component';
import { service } from '@ember/service';
import { action } from '@ember/object';
import { on } from '@ember/modifier';
import eq from 'ember-truth-helpers/helpers/eq';

export default class ApplicationsControlsComponent extends Component {
  @service applications;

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

  @action
  async serve() {
    if ((await this.args.beforeRun?.()) === false) return;
    this.applications.startServing(this.name);
  }

  @action
  async deploy() {
    if ((await this.args.beforeRun?.()) === false) return;
    this.applications.deploy(this.args.site);
  }

  <template>
    <div class="d-flex align-items-center gap-2 flex-wrap">
      {{#if this.isServed}}
        <button
          type="button"
          class="btn btn-sm btn-outline-danger"
          disabled={{this.applications.isSending}}
          {{on "click" this.applications.stopServing}}
        >
          {{#if this.isStarting}}
            <i class="fa-solid fa-spinner fa-spin"></i>
          {{else}}
            <i class="fa-solid fa-stop"></i>
          {{/if}}
          Stop
        </button>
        {{#if (eq this.applications.serve.state "running")}}
          {{#if this.applications.status.serve_url}}
            <a
              class="btn btn-sm btn-outline-success"
              href={{this.applications.status.serve_url}}
              target="_blank"
              rel="noopener noreferrer"
            ><i class="fa-solid fa-up-right-from-square"></i> Open</a>
          {{/if}}
        {{/if}}
      {{else}}
        <button
          type="button"
          class="btn btn-sm btn-outline-success"
          disabled={{this.isDeploying}}
          {{on "click" this.serve}}
        ><i class="fa-solid fa-play"></i> Serve</button>
      {{/if}}

      <button
        type="button"
        class="btn btn-sm btn-primary"
        disabled={{this.applications.isBusy}}
        {{on "click" this.deploy}}
      >
        {{#if this.isDeploying}}
          <i class="fa-solid fa-spinner fa-spin"></i>
        {{else}}
          <i class="fa-solid fa-rocket"></i>
        {{/if}}
        Deploy
      </button>
    </div>
    {{#if this.isServed}}
      {{#unless this.applications.status.serve_url}}
        <div class="small text-warning mt-1">Set
          <code>SERVE_PORT</code>
          in
          <code>.env</code>
          and run
          <code>docker compose up -d</code>
          on the host to open the dev server.</div>
      {{else if this.needsServeDomain}}
        <div class="small text-warning mt-1">The dev server is only on
          {{this.applications.status.serve_url}}. Set
          <code>SERVE_URL</code>
          in
          <code>.env</code>
          and run
          <code>node vhost</code>
          to open it from another computer.</div>
      {{/unless}}
    {{/if}}
  </template>
}
