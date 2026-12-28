import Route from '@ember/routing/route';
import { action } from '@ember/object';
import { service } from '@ember/service';

export default class CodeRoute extends Route {
  @service code;
  @service router;

  beforeModel({ from }) {
    if (from?.name.startsWith('desk'))
      this.code.origin = this.router.currentURL;
  }

  model({ workspace }) {
    return [workspace];
  }

  serialize(workspace) {
    return { workspace };
  }

  @action
  willTransition(transition) {
    if (
      this.code.hasUnsaved &&
      !confirm('Leave without saving your changes?')
    ) {
      transition.abort();
      return false;
    }
    return true;
  }
}
