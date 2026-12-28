import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskSearchRoute extends Route {
  @service router;

  beforeModel() {
    this.router.replaceWith('desk.index', {
      queryParams: { isSearching: true },
    });
  }
}
