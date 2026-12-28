import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import eq from 'ember-truth-helpers/helpers/eq';

export default class ApplicationsDownloadComponent extends Component {
  @service applications;

  <template>
    <button
      type="button"
      class="text-button"
      disabled={{this.applications.downloading}}
      {{on "click" (fn this.applications.download @name)}}
    >{{if
        (eq this.applications.downloading @name)
        "Downloading"
        "Download zip"
      }}</button>
  </template>
}
