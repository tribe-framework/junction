import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import didInsert from '../../modifiers/did-insert.js';
import not from 'ember-truth-helpers/helpers/not';
import NewThread from './new-thread.gjs';
import JobLog from './job-log.gjs';

export default class LoomThreadsComponent extends Component {
  @service loom;

  @tracked picks = {};

  key = (thread, label, kind) => `${thread.name}:${label}:${kind}`;

  isPicked = (thread, domain, kind) => {
    const value = this.picks[this.key(thread, domain.label, kind)];
    if (value !== undefined) return value;
    return kind === 'service' ? !domain.nginx : false;
  };

  offersWww = (domain) => domain.www && !domain.domain.startsWith('www.');

  portEnd = (thread) => (thread.port_base ? thread.port_base + 9 : '');

  stateClass = (thread) => {
    if (!thread.containers.length) return 'secondary';
    if (thread.running === thread.containers.length) return 'success';
    return thread.running ? 'warning' : 'danger';
  };

  stateBadge = (state) => (state === 'running' ? 'success' : 'secondary');

  canInstall = (thread) =>
    !this.loom.isBusy &&
    thread.domains.some((d) => this.isPicked(thread, d, 'service'));

  @action
  toggle(thread, domain, kind, event) {
    this.picks = {
      ...this.picks,
      [this.key(thread, domain.label, kind)]: event.target.checked,
    };
  }

  @action
  compose(kind, thread) {
    if (
      kind !== 'start' &&
      !confirm(
        `${kind === 'stop' ? 'Stop' : 'Restart'} every container of ${thread.name}?`,
      )
    )
      return;
    this.loom.run({ action: kind, thread: thread.name });
  }

  @action
  switchOptional(thread, item) {
    const enabled = !item.on;
    const message = enabled
      ? `Switch ${item.label} on for ${thread.name}? This starts its container.`
      : `Switch ${item.label} off for ${thread.name}? This removes its container. Its data in uploads stays.` +
        (item.domain
          ? ` An nginx site for ${item.domain} stays until you remove it with sudo node vhost uninstall.`
          : '');
    if (!confirm(message)) return;
    this.loom.run({ action: item.name, thread: thread.name, enabled });
  }

  @action
  installDomains(thread) {
    const chosen = thread.domains.filter((d) =>
      this.isPicked(thread, d, 'service'),
    );
    const www = chosen.filter(
      (d) => this.offersWww(d) && this.isPicked(thread, d, 'www'),
    );
    const list = chosen
      .map((d) => d.domain + (www.includes(d) ? ` + www.${d.domain}` : ''))
      .join(', ');
    if (
      !confirm(
        `Install nginx sites and request certificates for ${list}? Their DNS must already point at this server.`,
      )
    )
      return;
    this.loom.run({
      action: 'vhost',
      thread: thread.name,
      services: chosen.map((d) => d.label),
      www: www.map((d) => d.label),
    });
  }

  <template>
    <div class="mt-3" {{didInsert this.loom.load}}>
      {{#if this.loom.errorMessage}}
        <div class="alert alert-danger">
          <i class="fa-solid fa-circle-xmark"></i>
          {{this.loom.errorMessage}}
        </div>
      {{/if}}

      {{#if (not this.loom.status)}}
        <div class="text-center text-muted p-5">
          <i class="fa-solid fa-spinner fa-spin"></i>
          Loading Threads
        </div>
      {{else if (not this.loom.isLoom)}}
        <div class="alert alert-secondary">
          This Junction does not belong to a Loom. Threads are available when
          the project's
          <code>docker-compose.yml</code>
          includes
          <code>config/docker-compose.loom.yml</code>.
        </div>
      {{else if (not this.loom.hasAgent)}}
        <div class="alert alert-warning">
          <p class="fw-bold mb-2"><i class="fa-solid fa-plug-circle-xmark"></i>
            loomd is not running</p>
          <p class="mb-2">Threads are created and started by loomd, a small
            service on the host. Install it once from the Loom folder:</p>
          <pre class="bg-body-tertiary p-2 mb-2">sudo node loomd install</pre>
          <button
            type="button"
            class="btn btn-sm btn-outline-dark"
            {{on "click" this.loom.load}}
          ><i class="fa-solid fa-rotate"></i> Check again</button>
        </div>
      {{else}}
        <p class="small text-muted mb-3">
          Loom
          <span class="fw-bold">{{this.loom.status.loom.name}}</span>
          · Threads in
          <span class="font-monospace">{{this.loom.status.loom.projects_dir}}</span>
          · ports
          {{this.loom.status.loom.port_range.start}}-{{this.loom.status.loom.port_range.end}}
          {{#if this.loom.status.next_port_base}}
            · next free block
            {{this.loom.status.next_port_base}}
          {{else}}
            · <span class="text-danger">no free port block left</span>
          {{/if}}
        </p>

        <JobLog />

        {{#each this.loom.threads as |thread|}}
          <div class="card mb-3">
            <div
              class="card-header d-flex flex-wrap gap-2 align-items-center justify-content-between"
            >
              <span>
                <span class="fw-bold">{{thread.name}}</span>
                <span
                  class="badge text-bg-{{this.stateClass thread}} ms-1"
                >{{thread.running}}/{{thread.containers.length}} running</span>
                <span class="small text-muted ms-1 font-monospace">:{{thread.port_base}}-{{this.portEnd
                    thread
                  }}</span>
              </span>
              <span class="btn-group btn-group-sm">
                <button
                  type="button"
                  class="btn btn-outline-success"
                  disabled={{this.loom.isBusy}}
                  {{on "click" (fn this.compose "start" thread)}}
                ><i class="fa-solid fa-play"></i> Start</button>
                <button
                  type="button"
                  class="btn btn-outline-secondary"
                  disabled={{this.loom.isBusy}}
                  {{on "click" (fn this.compose "restart" thread)}}
                ><i class="fa-solid fa-rotate-right"></i> Restart</button>
                <button
                  type="button"
                  class="btn btn-outline-danger"
                  disabled={{this.loom.isBusy}}
                  {{on "click" (fn this.compose "stop" thread)}}
                ><i class="fa-solid fa-stop"></i> Stop</button>
              </span>
            </div>
            <div class="card-body small">
              <div class="font-monospace text-muted mb-2">{{thread.dir}}</div>

              <div class="d-flex flex-wrap gap-3 mb-3">
                {{#if thread.urls.tribe}}
                  <a href={{thread.urls.tribe}} target="_blank" rel="noopener noreferrer"><i
                      class="fa-solid fa-server"
                    ></i>
                    Tribe</a>
                {{/if}}
                {{#if thread.urls.junction}}
                  <a href={{thread.urls.junction}} target="_blank" rel="noopener noreferrer"><i
                      class="fa-solid fa-table-cells"
                    ></i>
                    Junction</a>
                {{/if}}
                {{#if thread.urls.dist}}
                  <a href={{thread.urls.dist}} target="_blank" rel="noopener noreferrer"><i
                      class="fa-brands fa-html5"
                    ></i>
                    Dist</a>
                {{/if}}
                {{#if thread.urls.dist_php}}
                  <a href={{thread.urls.dist_php}} target="_blank" rel="noopener noreferrer"><i
                      class="fa-brands fa-php"
                    ></i>
                    Dist PHP</a>
                {{/if}}
              </div>

              {{#each thread.optional as |item|}}
                <div class="d-flex flex-wrap gap-2 align-items-center mb-2">
                  <span class="fw-bold">{{item.label}}</span>
                  <span
                    class="badge text-bg-{{if item.on 'success' 'secondary'}}"
                  >{{if item.on "on" "off"}}</span>
                  {{#if item.available}}
                    <button
                      type="button"
                      class="btn btn-sm btn-outline-secondary"
                      disabled={{this.loom.isBusy}}
                      {{on "click" (fn this.switchOptional thread item)}}
                    ><i class="fa-solid fa-power-off"></i>
                      {{if item.on "Switch off" "Switch on"}}</button>
                  {{else}}
                    <span class="text-muted">Update this Thread's framework to
                      switch
                      {{item.label}}.</span>
                  {{/if}}
                </div>
              {{/each}}
              <div class="mb-3"></div>

              {{#if thread.domains.length}}
                <table class="table table-sm align-middle mb-2">
                  <thead>
                    <tr>
                      <th></th>
                      <th>Service</th>
                      <th>Domain</th>
                      <th>nginx</th>
                      <th>Certificate</th>
                      <th>www alias</th>
                    </tr>
                  </thead>
                  <tbody>
                    {{#each thread.domains as |domain|}}
                      <tr>
                        <td><input
                            type="checkbox"
                            class="form-check-input"
                            checked={{this.isPicked thread domain "service"}}
                            {{on
                              "change"
                              (fn this.toggle thread domain "service")
                            }}
                          /></td>
                        <td>{{domain.label}}</td>
                        <td class="font-monospace">{{domain.domain}}</td>
                        <td>{{#if domain.nginx}}<i
                              class="fa-solid fa-check text-success"
                            ></i>
                            <span
                              class="text-muted font-monospace"
                            >{{domain.nginx}}</span>{{else}}<i
                              class="fa-solid fa-minus text-muted"
                            ></i>{{/if}}</td>
                        <td>{{#if domain.cert}}<i
                              class="fa-solid fa-lock text-success"
                            ></i>{{else}}<i
                              class="fa-solid fa-lock-open text-muted"
                            ></i>{{/if}}</td>
                        <td>
                          {{#if (this.offersWww domain)}}
                            <input
                              type="checkbox"
                              class="form-check-input"
                              checked={{this.isPicked thread domain "www"}}
                              {{on "change" (fn this.toggle thread domain "www")}}
                            />
                          {{/if}}
                        </td>
                      </tr>
                    {{/each}}
                  </tbody>
                </table>
                <button
                  type="button"
                  class="btn btn-sm btn-primary"
                  disabled={{not (this.canInstall thread)}}
                  {{on "click" (fn this.installDomains thread)}}
                ><i class="fa-solid fa-globe"></i>
                  Install domains</button>
                <span class="text-muted ms-2">A domain that any nginx file already
                  serves is refused.</span>
              {{else}}
                <div class="text-muted">No public domains in this Thread's
                  .env. Set BARE_URL and the other URLs to install domains.</div>
              {{/if}}

              {{#if thread.containers.length}}
                <details class="mt-3">
                  <summary class="text-muted">Containers</summary>
                  <ul class="list-unstyled mt-2 mb-0">
                    {{#each thread.containers as |c|}}
                      <li>
                        <span
                          class="badge text-bg-{{this.stateBadge c.state}}"
                        >{{c.state}}</span>
                        <span class="font-monospace">{{c.service}}</span>
                        <span class="text-muted">{{c.status}}</span>
                      </li>
                    {{/each}}
                  </ul>
                </details>
              {{/if}}
            </div>
          </div>
        {{else}}
          <div class="text-muted mb-4">No Threads yet.</div>
        {{/each}}

        <NewThread />
      {{/if}}
    </div>
  </template>
}
