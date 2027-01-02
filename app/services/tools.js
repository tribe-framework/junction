import Service, { service } from '@ember/service';
import { placeTools } from '../utils/plugins.js';

const TOOLS = placeTools([
  { title: 'Blueprint', route: 'desk.blueprint' },
  { title: 'Code', route: 'desk.applications' },
  { title: 'Serve', route: 'desk.serve' },
  { title: 'Deploy', route: 'desk.deploy' },
  { title: 'Addresses', route: 'desk.addresses' },
  { title: 'API keys', route: 'desk.track.index', track: 'apikey_record' },
  { title: 'Versions', route: 'desk.versions' },
  { title: 'Plugins', route: 'desk.plugins' },
  { title: 'Settings', route: 'desk.settings' },
]);

export default class ToolsService extends Service {
  @service loom;
  @service types;

  get all() {
    return TOOLS.filter(
      (tool) =>
        (!tool.isLoomOnly || this.loom.isLoom) &&
        (!tool.track || this.types.json.modules[tool.track]),
    );
  }
}
