import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import eq from 'ember-truth-helpers/helpers/eq';
import CopyButton from '../ui/copy-button.gjs';
import ApiKeys from './api-keys.gjs';
import ApiReference from './api-reference.gjs';
import TrackPage from './page.gjs';

export default class TrackApiComponent extends Component {
  @service track;

  <template>
    <TrackPage>
      <:default>
        {{#if (eq this.track.slug "apikey_record")}}
          <ApiKeys />
        {{else}}
          <p>The API follows JSON:API v1.1. Copy the URL to use it in your
            applications.
            <a
              href="https://jsonapi.org"
              target="_blank"
              rel="noopener noreferrer"
            >jsonapi.org</a>
            explains detailed queries. Writing needs an
            <LinkTo @route="desk.track.index" @model="apikey_record">API key</LinkTo>.</p>
          <div class="inline">
            <span class="mono">{{this.track.apiUrl}}</span>
            <CopyButton @text={{this.track.apiUrl}} @label="Copy URL" />
          </div>
          <ApiReference />
        {{/if}}
      </:default>
    </TrackPage>
  </template>
}
