import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class DeskObjectJsonRoute extends Route {
  @service object;
  @service router;
  @service types;

  async model({ type, id }) {
    if (!this.types.json.modules[type]?.modules) {
      this.router.replaceWith('desk.index');
      return [];
    }
    try {
      const record = await this.object.find(type, id);
      return [{ type, record }];
    } catch {
      alert(`${type} #${id} could not be opened.`);
      this.router.replaceWith('desk.index');
      return [];
    }
  }
}
