import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import TrayPage from '../tray/page.gjs';
import Custom from './custom.gjs';
import Download from './download.gjs';
import Log from './log.gjs';
import Slot from './slot.gjs';

export default class ApplicationsSlotsComponent extends Component {
  @service applications;

  <template>
    <TrayPage @kind="Applications on this server" @title="Code">
      <Log />

      {{#if this.applications.status}}
        {{#each this.applications.sites key="target" as |site|}}
          <Slot @site={{site}} />
        {{/each}}

        <Custom />

        {{#if this.applications.status.unassigned.length}}
          <section class="block">
            <h2 class="section-title">Not in use</h2>
            {{#each this.applications.status.unassigned as |name|}}
              <div class="row">
                <span class="row-title mono">applications/{{name}}</span>
                <span class="actions">
                  <Download @name={{name}} />
                  <button
                    type="button"
                    class="text-button danger"
                    disabled={{this.applications.isBusy}}
                    {{on "click" (fn this.applications.remove name)}}
                  >Delete</button>
                </span>
              </div>
            {{/each}}
          </section>
        {{/if}}
      {{else}}
        <p class="muted">Loading</p>
      {{/if}}
    </TrayPage>
  </template>
}
