import Service, { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';

const LENGTH = 5;

export default class FeedService extends Service {
  @service object;
  @service store;
  @service types;

  @tracked tab = 'latest';
  @tracked records = null;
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
    const isOldestFirst = tab === 'pending';
    const results = await Promise.all(
      this.types.tracks.map((track) =>
        this.store
          .query(track.slug, {
            show_public_objects_only: false,
            sort: isOldestFirst ? 'updated_on' : '-updated_on',
            page: { limit: LENGTH },
            ...(tab === 'latest' ? {} : { filter: { content_privacy: tab } }),
          })
          .catch(() => []),
      ),
    );
    if (request !== this.request) return;
    const order = isOldestFirst ? 1 : -1;
    this.records = results
      .flatMap((result) => [...result])
      .filter((record) => record.id !== '0')
      .sort((a, b) => order * (a.modules.updated_on - b.modules.updated_on))
      .slice(0, LENGTH);
  }
}
