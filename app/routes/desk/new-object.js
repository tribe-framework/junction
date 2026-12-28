import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskNewObjectRoute extends Route {
  @service router;
  @service track;
  @service types;

  beforeModel() {
    const { writableTracks } = this.types;
    const track =
      writableTracks.find(({ slug }) => slug === this.track.slug) ??
      writableTracks[0];
    if (track) this.router.replaceWith('desk.object', track.slug, 'new');
    else this.router.replaceWith('desk.new-track');
  }
}
