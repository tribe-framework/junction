import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import TrayPage from '../tray/page.gjs';
import Log from './log.gjs';
import RunButtons from './run-buttons.gjs';

export default class ApplicationsServeComponent extends Component {
  @service applications;

  <template>
    <TrayPage @kind="Try an application before you deploy it" @title="Serve">
      {{#each this.applications.sites key="target" as |site|}}
        <section class="block block-line">
          <div>
            <h2 class="section-title">{{if
                site.domain
                site.domain
                site.target
              }}</h2>
            <span class="muted">{{if
                site.slot
                site.slot.name
                "No application yet"
              }}</span>
          </div>
          <div>
            {{#if site.slot}}
              <RunButtons @site={{site}} @only="serve" />
            {{else if this.applications.status}}
              <LinkTo @route="desk.applications" class="text-button link">Add an
                application</LinkTo>
            {{/if}}
          </div>
        </section>
      {{/each}}

      <Log @stream="serve" />
    </TrayPage>
  </template>
}
