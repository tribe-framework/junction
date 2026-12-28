import Service, { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';

const LENGTH = 5;

const SOURCES = { uploads: 'file_record', trash: 'deleted_record' };

export default class FeedService extends Service {
  @service object;
  @service store;
  @service types;

  @tracked tab = 'latest';
  @tracked records = null;
  @tracked source = null;
  request = 0;

  constructor() {
    super(...arguments);
    this.object.onChange(this.load);
  }

  @action
  show(tab) {
    this.tab = tab;
    if (tab !== 'tracks') return this.load();
  }

  @action
  async load() {
    const { tab } = this;
    if (tab === 'tracks') return;
    const request = ++this.request;
    const source = SOURCES[tab] ?? null;
    const slugs = source ? [source] : this.types.tracks.map(({ slug }) => slug);
    const filter = ['pending', 'draft'].includes(tab)
      ? { filter: { content_privacy: tab } }
      : {};
    const isOldestFirst = tab === 'pending';
    const results = await Promise.all(
      slugs.map((slug) =>
        this.store
          .query(slug, {
            show_public_objects_only: false,
            sort: isOldestFirst ? 'updated_on' : '-updated_on',
            page: { limit: LENGTH },
            ...filter,
          })
          .catch(() => []),
      ),
    );
    if (request !== this.request) return;
    const order = isOldestFirst ? 1 : -1;
    this.source = source;
    this.records = results
      .flatMap((result) => [...result])
      .filter((record) => record.id !== '0')
      .sort((a, b) => order * (a.modules.updated_on - b.modules.updated_on))
      .slice(0, LENGTH);
  }
}
