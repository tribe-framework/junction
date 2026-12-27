import Controller from '@ember/controller';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';

export default class SearchController extends Controller {
  queryParams = ['q', { publicOnly: 'public' }];

  @tracked q = '';
  @tracked publicOnly = false;

  @action
  remember(query, publicOnly) {
    this.q = query;
    this.publicOnly = publicOnly;
  }
}
