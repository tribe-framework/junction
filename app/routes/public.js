import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class PublicRoute extends Route {
  @service object;
  @service types;

  model({ slug }) {
    this.object.viaPublicForm = true;
    return this.types.json.modules[slug] ?? null;
  }
}
