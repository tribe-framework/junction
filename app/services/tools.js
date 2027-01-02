import Service, { service } from '@ember/service';
import { tools } from '../utils/plugins.js';

const TOOLS = [
  { title: 'Blueprint', route: 'desk.blueprint' },
  { title: 'Code', route: 'desk.applications' },
  { title: 'Serve', route: 'desk.serve' },
  { title: 'Deploy', route: 'desk.deploy' },
  { title: 'Git & AI', route: 'desk.git' },
  { title: 'Addresses', route: 'desk.addresses' },
  { title: 'API keys', route: 'desk.track.index', track: 'apikey_record' },
  { title: 'Threads', route: 'desk.threads', isLoomOnly: true },
  { title: 'Backup', route: 'desk.backup', isLoomOnly: true },
  { title: 'Versions', route: 'desk.versions' },
  { title: 'Plugins', route: 'desk.plugins' },
  { title: 'Settings', route: 'desk.settings' },
  ...tools,
];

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
