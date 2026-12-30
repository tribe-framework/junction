import Controller from '@ember/controller';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class DeskController extends Controller {
  queryParams = ['q', { publicOnly: 'public' }];

  @service tray;
  @service view;

  @tracked q = '';
  @tracked publicOnly = false;

  @action
  setQuery(query) {
    this.q = query;
  }

  @action
  togglePublicOnly() {
    this.publicOnly = !this.publicOnly;
  }
}
