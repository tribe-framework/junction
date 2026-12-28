import Service, { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { TrackedObject } from 'tracked-built-ins';
import ENV from 'junction/config/environment';

const DEFAULT_VIEW = {
  page: 1,
  pageLength: 25,
  sort: '-id',
  query: '',
  filters: {},
  selection: [],
  showsAllFields: false,
};

export default class TrackService extends Service {
  @service store;
  @service types;

  @tracked slug = null;
  @tracked objects = null;
  @tracked total = 0;
  @tracked isLoading = false;
  @tracked counts = {};
  views = new TrackedObject();
  request = 0;

  get current() {
    return this.types.json?.modules?.[this.slug] ?? null;
  }

  get view() {
    return this.views[this.slug] ?? DEFAULT_VIEW;
  }

  get selection() {
    return this.view.selection;
  }

  get showsAllFields() {
    return this.view.showsAllFields;
  }

  get apiUrl() {
    return `${ENV.TribeENV.API_URL}/api.php/${this.slug}`;
  }

  get pageCount() {
    return Math.max(1, Math.ceil(this.total / this.view.pageLength));
  }

  get activeFilters() {
    return Object.fromEntries(
      Object.entries(this.view.filters).filter(([, value]) => value),
    );
  }

  get isFiltered() {
    return Boolean(
      this.view.query || Object.keys(this.activeFilters).length > 0,
    );
  }

  get filter() {
    if (!this.isFiltered) return {};
    const { query } = this.view;
    return {
      filter: { ...(query ? { title: query } : {}), ...this.activeFilters },
    };
  }

  count = (track) => this.counts[track.slug] ?? track.total_objects ?? 0;

  change(changes) {
    this.views[this.slug] = { ...this.view, ...changes };
  }

  open(slug) {
    if (this.slug !== slug) {
      this.slug = slug;
      this.objects = null;
    }
    return this.load();
  }

  @action
  async load() {
    const { slug, view } = this;
    const request = ++this.request;
    this.isLoading = true;
    let result;
    try {
      result = await this.store.query(slug, {
        show_public_objects_only: false,
        sort: view.sort,
        page: {
          limit: view.pageLength,
          offset: (view.page - 1) * view.pageLength,
        },
        ...this.filter,
      });
    } catch {
      result = [];
    }
    if (request !== this.request) return;
    this.objects = result.filter((object) => object.id !== '0');
    this.total = Number(result.meta?.total_objects ?? this.objects.length);
    if (!this.isFiltered) {
      this.counts = { ...this.counts, [slug]: this.total };
    }
    this.isLoading = false;
  }

  @action
  search(query) {
    this.change({ query: query.trim(), page: 1 });
    return this.load();
  }

  @action
  setFilters(filters) {
    this.change({ filters, page: 1 });
    return this.load();
  }

  @action
  clearFilters() {
    this.change({ query: '', filters: {}, page: 1 });
    return this.load();
  }

  @action
  sortBy(field) {
    this.change({ sort: this.view.sort === field ? `-${field}` : field });
    return this.load();
  }

  @action
  setPage(page) {
    this.change({ page });
    return this.load();
  }

  @action
  setPageLength(pageLength) {
    this.change({ pageLength, page: 1 });
    return this.load();
  }

  @action
  toggleAllFields() {
    this.change({ showsAllFields: !this.showsAllFields });
  }

  @action
  toggleSelected(id) {
    const { selection } = this;
    this.change({
      selection: selection.includes(id)
        ? selection.filter((other) => other !== id)
        : [...selection, id],
    });
  }

  @action
  selectNone() {
    this.change({ selection: [] });
  }

  @action
  async selectAll() {
    const { slug } = this;
    const all = await this.store.query(slug, {
      show_public_objects_only: false,
      sort: this.view.sort,
      page: { limit: -1 },
      ...this.filter,
    });
    if (this.slug === slug) {
      this.change({ selection: all.map((object) => object.id) });
    }
  }
}
