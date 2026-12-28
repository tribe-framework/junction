import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskDistRoute extends Route {
  @service router;

  beforeModel() {
    this.router.replaceWith('desk.deploy');
  }
}
