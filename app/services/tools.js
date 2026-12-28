import Service, { service } from '@ember/service';

const TOOLS = [
  { title: 'Blueprint', route: 'desk.blueprint' },
  { title: 'Code', route: 'desk.applications' },
  { title: 'Serve', route: 'desk.serve' },
  { title: 'Deploy', route: 'desk.deploy' },
  { title: 'Git', route: 'desk.git' },
  { title: 'Uploads', route: 'desk.track.index', track: 'file_record' },
  { title: 'Addresses', route: 'desk.addresses' },
  { title: 'API keys', route: 'desk.track.index', track: 'apikey_record' },
  { title: 'Threads', route: 'desk.threads', isLoomOnly: true },
  { title: 'Versions', route: 'desk.versions' },
  { title: 'Settings', route: 'desk.settings' },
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
