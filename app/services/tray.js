import Service, { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { titles, tools } from '../utils/plugins.js';

const TITLES = {
  'desk.analytics': 'Visitors',
  'desk.blueprint': 'Blueprint',
  'desk.paste-blueprint': 'Paste a blueprint',
  'desk.new-track': 'New track',
  'desk.applications': 'Code',
  'desk.serve': 'Serve',
  'desk.deploy': 'Deploy',
  'desk.git': 'Git & AI',
  'desk.claude': 'Claude',
  'desk.chatgpt': 'ChatGPT',
  'desk.addresses': 'Addresses',
  'desk.threads': 'Threads',
  'desk.backup': 'Backup',
  'desk.versions': 'Versions',
  'desk.plugins': 'Plugins',
  'desk.settings': 'Settings',
  ...Object.fromEntries(
    tools.filter((tool) => !tool.track).map((tool) => [tool.route, tool.title]),
  ),
  ...titles,
};

const GIT_TABS = ['desk.git', 'desk.claude', 'desk.chatgpt'];

export default class TrayService extends Service {
  @service router;
  @service object;
  @service types;

  @tracked entries = [];
  @tracked buildLift = 0;
  @tracked width = null;
  hasUnsaved = false;
  isFresh = false;

  constructor() {
    super(...arguments);
    this.router.on('routeDidChange', this.follow);
    this.follow();
  }

  get isOpen() {
    return this.entries.length > 0;
  }

  get isBuildOpen() {
    return this.buildLift > 0;
  }

  get isWide() {
    return this.width === 100;
  }

  get crumbs() {
    if (this.entries.length < 2) return [];
    return this.entries.map((entry, index) => ({
      ...entry,
      title: this.titleOf(entry),
      isLast: index === this.entries.length - 1,
    }));
  }

  titleOf({ name, params }) {
    if (TITLES[name]) return TITLES[name];
    const { slug, type, id } = params;
    const track = this.types.json.modules[slug ?? type];
    if (name.startsWith('desk.track.'))
      return track ? this.types.pluralOf(track) : slug;
    const title =
      id === 'new'
        ? `New ${track?.name ?? type}`
        : this.object.titleOf(this.object.peek(type, id) ?? { id });
    return name === 'desk.object-json' ? `${title}, JSON` : title;
  }

  keyOf(name, { slug, type, id }) {
    if (name.startsWith('desk.track.')) return `track:${slug}`;
    if (GIT_TABS.includes(name)) return 'desk.git';
    return [name, type, id].filter(Boolean).join(':');
  }

  @action
  follow() {
    const route = this.router.currentRoute;
    const isFresh = this.isFresh;
    this.isFresh = false;
    if (!route?.name.startsWith('desk.') || route.name === 'desk.index') {
      this.entries = [];
      this.width = null;
      return;
    }
    const params = { ...route.parent?.params, ...route.params };
    const key = this.keyOf(route.name, params);
    const entry = {
      key,
      name: route.name,
      params,
      url: this.router.currentURL.split('?')[0],
    };
    const at = this.entries.findIndex((other) => other.key === key);
    if (isFresh) this.entries = [entry];
    else if (at === -1) this.entries = [...this.entries, entry];
    else this.entries = [...this.entries.slice(0, at), entry];
  }

  @action
  startFresh() {
    this.isFresh = true;
  }

  @action
  continueTrail() {
    this.isFresh = false;
  }

  @action
  goTo(url) {
    this.router.transitionTo(url);
  }

  @action
  close() {
    return this.router.transitionTo('desk.index');
  }

  @action
  back() {
    const previous = this.entries.at(-2);
    this.router.transitionTo(previous?.url ?? 'desk.index');
  }

  @action
  markUnsaved() {
    this.hasUnsaved = true;
  }

  @action
  markSaved() {
    this.hasUnsaved = false;
  }

  @action
  toggleWide() {
    this.width = this.isWide ? null : 100;
  }

  confirmLeaving() {
    return !this.hasUnsaved || confirm('Leave without saving your changes?');
  }
}
