import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskTrackFieldRoute extends Route {
  @service field;
  @service router;

  model({ field }) {
    this.field.open(this.modelFor('desk.track'), field);
    if (!this.field.current) this.router.replaceWith('desk.track.fields');
    return [field];
  }

  serialize([field]) {
    return { field };
  }
}
