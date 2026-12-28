import Controller from '@ember/controller';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class DeskController extends Controller {
  queryParams = ['q', { publicOnly: 'public' }, { isSearching: 'instant' }];

  @service tray;
  @service types;

  @tracked q = '';
  @tracked publicOnly = false;
  @tracked isSearching = false;

  @action
  setQuery(query) {
    this.q = query;
  }

  @action
  togglePublicOnly() {
    this.publicOnly = !this.publicOnly;
  }

  @action
  toggleSearching() {
    this.isSearching = !this.isSearching;
    if (!this.isSearching) this.q = '';
  }
}
