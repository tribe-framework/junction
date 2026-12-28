import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskAccessRoute extends Route {
  @service router;

  beforeModel() {
    this.router.replaceWith('desk.addresses');
  }
}
