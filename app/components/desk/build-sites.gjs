import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import BuildFiles from './build-files.gjs';
import RunButtons from '../applications/run-buttons.gjs';

const formatDate = (seconds) =>
  new Date(seconds * 1000).toLocaleString(undefined, {
    day: 'numeric',
    month: 'short',
    hour: '2-digit',
    minute: '2-digit',
  });

const noteOf = ({ slot }) =>
  slot.deployed_at
    ? `${slot.name}, deployed ${formatDate(slot.deployed_at)}`
    : `${slot.name}, not deployed yet`;

export default class BuildSitesComponent extends Component {
  @service applications;

  constructor(owner, args) {
    super(owner, args);
    this.applications.attach();
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.applications.detach();
  }

  <template>
    {{#if this.applications.errorMessage}}
      <p
        class="notice notice-danger build-notice"
      >{{this.applications.errorMessage}}
        <button
          type="button"
          class="text-button"
          {{on "click" this.applications.dismissError}}
        >Dismiss</button></p>
    {{/if}}

    {{#each this.applications.sites key="target" as |site|}}
      <section>
        <h3 class="label">{{site.target}}</h3>
        {{#if site.url}}
          <a
            class="build-site"
            href={{site.url}}
            target="_blank"
            rel="noopener noreferrer"
          >{{site.domain}}</a>
        {{else}}
          <span class="build-site">No domain</span>
        {{/if}}
        {{#if site.slot}}
          <div class="muted">{{noteOf site}}</div>
          <div class="build-actions"><RunButtons
              @site={{site}}
              @opensLog={{true}}
            /></div>
          <BuildFiles @workspace={{site.slot.name}} />
        {{else if this.applications.status}}
          <div class="muted">No application yet</div>
          <div class="build-actions"><LinkTo
              @route="desk.applications"
              class="button button-quiet"
            >Add an application</LinkTo></div>
        {{else}}
          <div class="muted">Loading</div>
        {{/if}}
      </section>
    {{/each}}

    <section>
      <h3 class="label">custom</h3>
      <span class="build-site">/custom/</span>
      <div class="muted">Saved files are live at once</div>
      <div class="build-actions"><LinkTo
          @route="code"
          @model="custom"
          class="button button-quiet"
        >Edit code</LinkTo></div>
      <BuildFiles @workspace="custom" />
    </section>
  </template>
}
