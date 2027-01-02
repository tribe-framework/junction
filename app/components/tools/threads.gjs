import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import junctionName, { nameFromSlug } from '../../utils/junction-name.js';
import TrayPage from '../tray/page.gjs';
import not from 'ember-truth-helpers/helpers/not';
import NewThread from './new-thread.gjs';
import JobLog from './job-log.gjs';

const threadName = (thread) =>
  thread.junction_slug ? nameFromSlug(thread.junction_slug) : junctionName;

export default class ThreadsComponent extends Component {
  @service('threads') loom;

  @tracked picks = {};

  constructor(owner, args) {
    super(owner, args);
    this.loom.load();
  }

  key = (thread, label, kind) => `${thread.name}:${label}:${kind}`;

  isPicked = (thread, domain, kind) => {
    const value = this.picks[this.key(thread, domain.label, kind)];
    if (value !== undefined) return value;
    return kind === 'service' ? !domain.nginx : false;
  };

  offersWww = (domain) => domain.www && !domain.domain.startsWith('www.');

  portEnd = (thread) => (thread.port_base ? thread.port_base + 9 : '');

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
    <TrayPage @kind="Other projects in this Loom" @title="Threads">
      {{#if this.loom.errorMessage}}
        <p class="notice notice-danger">{{this.loom.errorMessage}}</p>
      {{/if}}

      {{#if (not this.loom.status)}}
        <p class="muted">Loading Threads</p>
      {{else if (not this.loom.isLoom)}}
        <p>{{junctionName}}
          does not belong to a Loom. Threads are available when the project's
          <code>docker-compose.yml</code>
          includes
          <code>config/docker-compose.loom.yml</code>.</p>
      {{else if (not this.loom.hasAgent)}}
        <p>loomd is not running. Threads are created and started by loomd, a
          small service on the host. Install it once from the Loom folder:</p>
        <pre class="output">sudo node loomd install</pre>
        <button type="button" class="button" {{on "click" this.loom.load}}>Check
          again</button>
      {{else}}
        <p class="muted">Loom
          {{this.loom.status.loom.name}}, Threads in
          {{this.loom.status.loom.projects_dir}}, ports
          {{this.loom.status.loom.port_range.start}}-{{this.loom.status.loom.port_range.end}},
          {{#if this.loom.status.next_port_base}}
            next free block
            {{this.loom.status.next_port_base}}
          {{else}}
            <span class="danger">no free port block left</span>
          {{/if}}</p>

        <JobLog @source={{this.loom}} />

        {{#each this.loom.threads as |thread|}}
          <section class="block">
            <div class="block-head">
              <h2 class="section-title">{{thread.name}}
                <span
                  class="muted"
                >{{thread.running}}/{{thread.containers.length}}
                  running, ports
                  {{thread.port_base}}-{{this.portEnd thread}}</span></h2>
              <span class="actions">
                <button
                  type="button"
                  class="text-button"
                  disabled={{this.loom.isBusy}}
                  {{on "click" (fn this.compose "start" thread)}}
                >Start</button>
                <button
                  type="button"
                  class="text-button"
                  disabled={{this.loom.isBusy}}
                  {{on "click" (fn this.compose "restart" thread)}}
                >Restart</button>
                <button
                  type="button"
                  class="text-button danger"
                  disabled={{this.loom.isBusy}}
                  {{on "click" (fn this.compose "stop" thread)}}
                >Stop</button>
              </span>
            </div>
            <p class="mono muted">{{thread.dir}}</p>

            <div class="actions">
              {{#if thread.urls.tribe}}
                <a
                  class="text-button link"
                  href={{thread.urls.tribe}}
                  target="_blank"
                  rel="noopener noreferrer"
                >API</a>
              {{/if}}
              {{#if thread.urls.junction}}
                <a
                  class="text-button link"
                  href={{thread.urls.junction}}
                  target="_blank"
                  rel="noopener noreferrer"
                >{{threadName thread}}</a>
              {{/if}}
              {{#if thread.urls.dist}}
                <a
                  class="text-button link"
                  href={{thread.urls.dist}}
                  target="_blank"
                  rel="noopener noreferrer"
                >Dist</a>
              {{/if}}
              {{#if thread.urls.dist_php}}
                <a
                  class="text-button link"
                  href={{thread.urls.dist_php}}
                  target="_blank"
                  rel="noopener noreferrer"
                >Dist PHP</a>
              {{/if}}
            </div>

            {{#each thread.optional as |item|}}
              <div class="actions">
                <span>{{item.label}}
                  <span class="muted">{{if item.on "on" "off"}}</span></span>
                {{#if item.available}}
                  <button
                    type="button"
                    class="text-button"
                    disabled={{this.loom.isBusy}}
                    {{on "click" (fn this.switchOptional thread item)}}
                  >{{if item.on "Switch off" "Switch on"}}</button>
                {{else}}
                  <span class="muted">Update this Thread's framework to switch
                    {{item.label}}.</span>
                {{/if}}
              </div>
            {{/each}}

            {{#if thread.domains.length}}
              <div class="sheet-scroll">
                <table class="sheet">
                  <thead>
                    <tr>
                      <th scope="col">Install</th>
                      <th scope="col">Service</th>
                      <th scope="col">Domain</th>
                      <th scope="col">nginx</th>
                      <th scope="col">Certificate</th>
                      <th scope="col">www alias</th>
                    </tr>
                  </thead>
                  <tbody>
                    {{#each thread.domains as |domain|}}
                      <tr>
                        <td><input
                            type="checkbox"
                            aria-label="Install {{domain.domain}}"
                            checked={{this.isPicked thread domain "service"}}
                            {{on
                              "change"
                              (fn this.toggle thread domain "service")
                            }}
                          /></td>
                        <td>{{domain.label}}</td>
                        <td>{{domain.domain}}</td>
                        <td>{{if domain.nginx domain.nginx "No"}}</td>
                        <td>{{if domain.cert "Yes" "No"}}</td>
                        <td>
                          {{#if (this.offersWww domain)}}
                            <input
                              type="checkbox"
                              aria-label="Add www.{{domain.domain}}"
                              checked={{this.isPicked thread domain "www"}}
                              {{on
                                "change"
                                (fn this.toggle thread domain "www")
                              }}
                            />
                          {{/if}}
                        </td>
                      </tr>
                    {{/each}}
                  </tbody>
                </table>
              </div>
              <div class="actions">
                <button
                  type="button"
                  class="button button-quiet"
                  disabled={{not (this.canInstall thread)}}
                  {{on "click" (fn this.installDomains thread)}}
                >Install domains</button>
                <span class="muted">A domain that any nginx file already serves
                  is refused.</span>
              </div>
            {{else}}
              <p class="muted">No public domains in this Thread's .env. Set
                BARE_URL and the other URLs to install domains.</p>
            {{/if}}

            {{#if thread.containers.length}}
              <details>
                <summary>Containers</summary>
                {{#each thread.containers as |container|}}
                  <div class="row">
                    <span class="row-title mono">{{container.service}}</span>
                    <span class="muted">{{container.state}},
                      {{container.status}}</span>
                  </div>
                {{/each}}
              </details>
            {{/if}}
          </section>
        {{else}}
          <p class="muted">No Threads yet.</p>
        {{/each}}

        <NewThread />
      {{/if}}
    </TrayPage>
  </template>
}
