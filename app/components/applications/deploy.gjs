import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import TrayPage from '../tray/page.gjs';
import Log from './log.gjs';
import RunButtons from './run-buttons.gjs';
import SiteBuilds from './site-builds.gjs';

export default class ApplicationsDeployComponent extends Component {
  @service applications;

  <template>
    <TrayPage @kind="Build an application and publish it" @title="Deploy">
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
              <RunButtons @site={{site}} @only="deploy" />
            {{else if this.applications.status}}
              <LinkTo @route="desk.applications" class="text-button link">Add an
                application</LinkTo>
            {{/if}}
          </div>
        </section>
      {{/each}}

      <Log @stream="job" />

      <SiteBuilds />
    </TrayPage>
  </template>
}
