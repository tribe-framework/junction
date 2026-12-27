import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import Custom from './custom.gjs';
import Slot from './slot.gjs';
import Log from './log.gjs';
import Download from './download.gjs';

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
                <span class="d-flex align-items-center gap-2">
                  <Download @name={{name}} />
                  <button
                    type="button"
                    class="btn btn-sm btn-outline-danger"
                    disabled={{this.applications.isBusy}}
                    {{on "click" (fn this.applications.remove name)}}
                  >Delete</button>
                </span>
              </li>
            {{/each}}
          </ul>
        </div>
      {{/if}}

      <Custom />
    {{/if}}
  </template>
}
