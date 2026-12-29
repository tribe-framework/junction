import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import ENV from 'junction/config/environment';

const SKIP = new Set(['node_modules', '.git', '__MACOSX', '.DS_Store']);
const SKIP_ROOT = new Set(['dist', 'tmp']);

export default class ApplicationsService extends Service {
  @service code;

  @tracked status = null;
  @tracked errorMessage = null;
  @tracked isSending = false;
  @tracked isPacking = false;
  @tracked uploadProgress = null;
  @tracked downloading = null;
  @tracked stream = 'job';
  @tracked log = '';
  @tracked isLogOpen = false;
  logKey = null;
  offset = 0;
  viewers = 0;
  timer = null;

  get sites() {
    return [
      { target: 'dist', url: ENV.DIST_URL?.trim() },
      { target: 'dist-php', url: ENV.DIST_PHP_URL?.trim() },
    ].map(({ target, url }) => ({
      target,
      url: url
        ? /^https?:\/\//i.test(url)
          ? url
          : `${/^(localhost|[\d.]+)(:|$)/.test(url) ? 'http' : 'https'}://${url}`
        : null,
      domain: url?.replace(/^https?:\/\//i, '').replace(/\/+$/, ''),
      slot: this.status?.slots?.[target] ?? null,
    }));
  }

  get job() {
    return this.status?.job ?? null;
  }

  get serve() {
    return this.status?.serve ?? null;
  }

  get isBusy() {
    return this.isSending || this.job?.state === 'running';
  }

  get isUploading() {
    return this.isPacking || this.uploadProgress !== null;
  }

  get isLocked() {
    return this.isUploading || this.isBusy;
  }

  get logOwner() {
    return this.stream === 'serve' ? this.serve : this.job;
  }

  siteOf = (name) => this.sites.find((site) => site.slot?.name === name);

  isServed = (name) =>
    this.serve?.name === name && this.serve.state !== 'error';

  skips = (path) => {
    const segments = path.split('/').slice(1);
    return (
      segments.some((segment) => SKIP.has(segment)) ||
      SKIP_ROOT.has(segments[0])
    );
  };

  attach() {
    this.viewers += 1;
    if (this.viewers === 1) this.poll();
  }

  detach() {
    this.viewers -= 1;
    if (this.viewers === 0) clearTimeout(this.timer);
  }

  apply(data) {
    if (data.status !== 'success') {
      this.errorMessage = data.error_message ?? 'The request failed.';
      return false;
    }
    this.status = data;
    return true;
  }

  schedule() {
    clearTimeout(this.timer);
    if (this.viewers === 0) return;
    const fast =
      this.job?.state === 'running' || this.serve?.state === 'starting';
    if (fast || this.serve || this.status === null) {
      this.timer = setTimeout(() => this.poll(), fast ? 1000 : 4000);
    }
  }

  @action
  async poll() {
    clearTimeout(this.timer);
    const { stream, logKey } = this;
    const data = await this.code.request(
      `applications.php?log=${stream}&offset=${this.offset}`,
    );
    if (this.viewers === 0) return;
    if (stream === this.stream && logKey === this.logKey && this.apply(data)) {
      const key = this.logOwner?.started_at ?? null;
      if (key !== this.logKey) {
        this.logKey = key;
        this.log = '';
        this.offset = 0;
        if (key !== null) return this.poll();
      } else {
        this.log = data.reset ? data.log : this.log + data.log;
        this.offset = data.offset;
      }
    }
    this.schedule();
  }

  @action
  follow(stream) {
    this.isLogOpen = true;
    if (this.stream !== stream) {
      this.stream = stream;
      this.logKey = null;
      this.log = '';
      this.offset = 0;
    }
    this.poll();
  }

  @action
  closeLog() {
    this.isLogOpen = false;
  }

  @action
  dismissError() {
    this.errorMessage = null;
  }

  async run(body) {
    this.errorMessage = null;
    this.isSending = true;
    const done = this.apply(await this.code.request('applications.php', body));
    this.isSending = false;
    if (done && (body.action === 'create' || body.action === 'deploy')) {
      this.follow('job');
    } else if (done && body.action === 'serve') {
      this.follow('serve');
    } else {
      this.schedule();
    }
    return done;
  }

  async upload(file, name, target, replace) {
    this.errorMessage = null;
    this.uploadProgress = 0;
    const form = new FormData();
    form.append('file', file);
    form.append('name', name);
    form.append('target', target);
    form.append('replace', replace ?? '');

    const data = await new Promise((resolve) => {
      const xhr = new XMLHttpRequest();
      xhr.upload.addEventListener('progress', (event) => {
        if (event.lengthComputable) {
          this.uploadProgress = Math.round((event.loaded / event.total) * 100);
        }
      });
      xhr.addEventListener('load', () => {
        try {
          resolve(JSON.parse(xhr.responseText));
        } catch {
          resolve({ error_message: 'The server sent an invalid response.' });
        }
      });
      xhr.addEventListener('error', () =>
        resolve({ error_message: 'The upload was interrupted.' }),
      );
      xhr.open('POST', `${this.code.apiUrl}/applications.php`);
      xhr.send(form);
    });

    this.uploadProgress = null;
    this.apply(data);
    this.schedule();
  }

  @action
  async download(name) {
    this.errorMessage = null;
    this.downloading = name;
    try {
      const response = await fetch(
        `${this.code.apiUrl}/applications.php?download=${name}`,
      );
      if (response.ok) {
        const link = document.createElement('a');
        link.href = URL.createObjectURL(await response.blob());
        link.download = `${name}.zip`;
        link.click();
        setTimeout(() => URL.revokeObjectURL(link.href), 60000);
      } else {
        this.errorMessage = (await response.json()).error_message;
      }
    } catch {
      this.errorMessage = `Could not download ${name}.`;
    }
    this.downloading = null;
  }

  @action
  startServing(name) {
    return this.run({ action: 'serve', name });
  }

  @action
  stopServing() {
    return this.run({ action: 'stop' });
  }

  @action
  cancelJob() {
    return this.run({ action: 'cancel' });
  }

  @action
  deploy(site) {
    const { name, type } = site.slot;
    const task =
      type === 'static' ? `Publish ${name}` : `Build ${name} and publish it`;
    if (
      !confirm(
        `${task} to ${site.domain ?? site.target}? The current site is kept as a previous version in Deploy.`,
      )
    )
      return;
    return this.run({ action: 'deploy', target: site.target });
  }

  @action
  setPhp(target, enabled) {
    return this.run({ action: 'php', target, enabled });
  }

  @action
  remove(name) {
    if (
      !confirm(
        `Delete the folder applications/${name} from the server? The published site stays online.`,
      )
    )
      return;
    return this.run({ action: 'remove', name });
  }
}
