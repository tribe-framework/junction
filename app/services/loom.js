import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import ENV from 'junction/config/environment';

export default class LoomService extends Service {
  @tracked status = null;
  @tracked isLoading = false;
  @tracked errorMessage = null;
  @tracked job = null;
  loaded = null;
  timer = null;

  get endpoint() {
    return (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '') + '/loom.php';
  }

  get isLoom() {
    return this.status?.is_loom === true;
  }

  get hasAgent() {
    return this.status?.agent === true;
  }

  get threads() {
    return this.status?.threads ?? [];
  }

  get isBusy() {
    return this.job?.state === 'running';
  }

  ensureLoaded() {
    this.loaded ??= this.load();
    return this.loaded;
  }

  async request(body) {
    const response = await fetch(this.endpoint, {
      method: 'POST',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(body),
    });
    return response.json();
  }

  @action
  async load() {
    this.isLoading = true;
    this.errorMessage = null;
    try {
      const response = await fetch(this.endpoint, {
        headers: { Accept: 'application/json' },
      });
      const data = await response.json();
      if (data.status === 'success') {
        this.status = data;
        if (data.job?.state === 'running' && this.job?.id !== data.job.id) {
          this.follow(data.job);
        }
      } else {
        this.loaded = null;
        this.errorMessage =
          data.error_message ?? 'The server sent an invalid response.';
      }
    } catch {
      this.loaded = null;
      this.errorMessage = 'Could not reach the server.';
    } finally {
      this.isLoading = false;
    }
  }

  async run(body) {
    this.errorMessage = null;
    try {
      const data = await this.request(body);
      if (data.status === 'success' && data.job) {
        this.follow(data.job);
        return true;
      }
      this.errorMessage = data.error_message ?? 'The request failed.';
    } catch {
      this.errorMessage = 'Could not reach the server.';
    }
    return false;
  }

  follow(job) {
    clearTimeout(this.timer);
    this.job = { ...job, log: '', offset: 0 };
    this.poll();
  }

  @action
  async poll() {
    if (!this.job) return;
    const { id, offset } = this.job;
    try {
      const response = await fetch(
        `${this.endpoint}?job=${encodeURIComponent(id)}&offset=${offset}`,
        { headers: { Accept: 'application/json' } },
      );
      const data = await response.json();
      if (this.job?.id !== id) return;
      if (data.status !== 'success') {
        this.job = null;
        this.errorMessage = data.error_message ?? 'The request failed.';
        return;
      }
      this.job = {
        ...data.job,
        log: this.job.log + (data.job.log ?? ''),
        offset: data.job.offset,
      };
    } catch {
      this.timer = setTimeout(this.poll, 3000);
      return;
    }
    if (this.job.state === 'running') {
      this.timer = setTimeout(this.poll, 1000);
    } else {
      this.load();
    }
  }

  @action
  closeJob() {
    if (!this.isBusy) this.job = null;
  }
}
