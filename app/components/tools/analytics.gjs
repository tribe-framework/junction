import Component from '@glimmer/component';
import { service } from '@ember/service';
import ENV from 'junction/config/environment';
import TrayPage from '../tray/page.gjs';

export default class AnalyticsComponent extends Component {
  @service lights;

  get embedUrl() {
    if (!ENV.PLAUSIBLE_EMBED_URL) return null;
    const url = new URL(ENV.PLAUSIBLE_EMBED_URL);
    url.searchParams.set('embed', 'true');
    url.searchParams.set('theme', this.lights.isDim ? 'dark' : 'light');
    return url.toString();
  }

  <template>
    <TrayPage @kind="Plausible" @title="Visitors">
      {{#if this.embedUrl}}
        <iframe
          plausible-embed
          class="analytics"
          title="Complete analytics"
          src={{this.embedUrl}}
          loading="lazy"
        ></iframe>
      {{else}}
        <p class="muted">Set
          <code>PLAUSIBLE_EMBED_URL</code>
          in the server's
          <code>.env</code>
          and run
          <code>docker compose up -d</code>
          to see your analytics here.</p>
      {{/if}}
    </TrayPage>
  </template>
}
