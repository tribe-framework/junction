import Component from '@glimmer/component';
import { service } from '@ember/service';

export default class ProgressComponent extends Component {
  @service auth;
  @service blueprints;
  @service track;

  get isActive() {
    return (
      this.auth.isWorking || this.blueprints.isWorking || this.track.isLoading
    );
  }

  <template>
    {{#if this.isActive}}
      <div class="progress-line" role="status">
        <span class="visually-hidden">Loading</span>
      </div>
    {{/if}}
  </template>
}
