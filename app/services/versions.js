import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import ENV from 'junction/config/environment';

export default class VersionsService extends Service {
  @tracked junction = null;
  @tracked framework = null;
  @tracked tribe = null;
  loaded = null;

  get endpoint() {
    return (
      (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '') +
      '/upgrades.php?versions=1'
    );
  }

  @action
  load() {
    this.loaded ??= this.refresh();
    return this.loaded;
  }

  @action
  async refresh() {
    try {
      const response = await fetch(this.endpoint, {
        headers: { Accept: 'application/json' },
      });
      const data = await response.json();
      if (data.status === 'success') {
        this.junction = data.junction ?? null;
        this.framework = data.framework ?? null;
        this.tribe = data.tribe ?? null;
      }
    } catch {
      this.loaded = null;
    }
  }
}
