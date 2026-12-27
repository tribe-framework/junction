import Route from '@ember/routing/route';

export default class SearchRoute extends Route {
  queryParams = {
    q: { replace: true },
    publicOnly: { replace: true },
  };
}
