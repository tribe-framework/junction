import Route from '@ember/routing/route';
import { action } from '@ember/object';
import { service } from '@ember/service';

const placeOf = (route) =>
  route && [route.name, ...Object.values(route.params)].join('/');

export default class DeskRoute extends Route {
  @service tray;

  queryParams = {
    q: { replace: true },
    publicOnly: { replace: true },
    isSearching: { replace: true },
  };

  @action
  willTransition(transition) {
    if (placeOf(transition.from) === placeOf(transition.to)) return true;
    if (!this.tray.confirmLeaving()) {
      transition.abort();
      return false;
    }
    this.tray.markSaved();
    return true;
  }
}
