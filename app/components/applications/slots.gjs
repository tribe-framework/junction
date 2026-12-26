import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import Slot from './slot.gjs';
import Log from './log.gjs';

export default class ApplicationsSlotsComponent extends Component {
  @service applications;

  <template>
    <Log />

    {{#if this.applications.status}}
      <div class="row g-3 mt-1">
        {{#each this.applications.sites key="target" as |site|}}
          <div class="col-lg-6"><Slot @site={{site}} /></div>
        {{/each}}
      </div>

      {{#if this.applications.status.unassigned.length}}
        <div class="card mt-3">
          <div class="card-header fw-bold">Not in use</div>
          <ul class="list-group list-group-flush">
            {{#each this.applications.status.unassigned as |name|}}
              <li
                class="list-group-item d-flex align-items-center justify-content-between"
              >
                <span class="font-monospace">applications/{{name}}</span>
                <button
                  type="button"
                  class="btn btn-sm btn-outline-danger"
                  disabled={{this.applications.isBusy}}
                  {{on "click" (fn this.applications.remove name)}}
                >Delete</button>
              </li>
            {{/each}}
          </ul>
        </div>
      {{/if}}

      <div class="card mt-3">
        <div
          class="card-body d-flex align-items-center justify-content-between"
        >
          <span><span class="fw-bold">custom</span>
            <span class="small text-muted ms-2">Served by Tribe at /custom/</span></span>
          <LinkTo
            class="btn btn-sm btn-outline-primary"
            @route="code"
            @model="custom"
          >Edit code</LinkTo>
        </div>
      </div>
    {{/if}}
  </template>
}
