import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskTrackRoute extends Route {
  @service router;
  @service track;
  @service types;

  model({ slug }) {
    if (!this.types.json.modules[slug]?.modules) {
      this.router.replaceWith('desk.index');
      return null;
    }
    this.track.open(slug);
    return slug;
  }
}
