import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskTrackSelectionRoute extends Route {
  @service object;
  @service router;
  @service track;

  beforeModel() {
    if (!this.track.selection.length) {
      this.router.replaceWith('desk.track.index');
      return;
    }
    this.object.viaPublicForm = false;
  }

  model() {
    return this.track.slug;
  }
}
