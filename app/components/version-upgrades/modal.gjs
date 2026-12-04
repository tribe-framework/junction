import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { service } from '@ember/service';
import ENV from 'junction/config/environment';
import didInsert from '../../modifiers/did-insert.js';
import not from 'ember-truth-helpers/helpers/not';
import eq from 'ember-truth-helpers/helpers/eq';

const SOURCE_LABELS = {
  github: 'GitHub',
  custom: 'applications/junction',
  loom: 'Loom',
};

export default class VersionUpgradesModalComponent extends Component {
  @service versions;

  @tracked status = null;
  @tracked isLoading = false;
  @tracked runningAction = null;
  @tracked errorMessage = null;
  @tracked successMessage = null;
  @tracked log = '';
  @tracked reloadJunction = false;
  @tracked buildLog = '';
  @tracked buildState = null;
  buildOffset = 0;
  buildTimer = null;

  get endpoint() {
    return (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '') + '/upgrades.php';
  }

  get isBusy() {
    return this.runningAction !== null || this.status?.busy === true;
  }

  get junction() {
    return this.status?.junction ?? null;
  }

  get tribe() {
    return this.status?.tribe ?? null;
  }

  get framework() {
    return this.status?.framework ?? null;
  }

  get custom() {
    return this.status?.custom ?? null;
  }

  get junctionSource() {
    return SOURCE_LABELS[this.junction?.source] ?? 'GitHub';
  }

  get junctionLatestLabel() {
    return this.junction?.source === 'github' ? 'Latest tag' : 'Prepared dist';
  }

  get customFiles() {
    return (this.custom?.files ?? []).join(', ');
  }

  get customDist() {
    const dist = this.custom?.dist;
    if (!dist) return null;
    return {
      version: dist.version,
      date: this.formatDate(dist.built_at),
      current: !this.custom.rebuild_available,
    };
  }

  get isBuilding() {
    return (
      this.custom?.pending === true ||
      this.buildState?.state === 'running' ||
      this.custom?.build?.state === 'running'
    );
  }

  get lastBuild() {
    return this.buildState ?? this.custom?.build ?? null;
  }

  get canBuild() {
    return (
      this.status?.ready &&
      this.custom?.builder &&
      !this.isBuilding &&
      !this.isBusy
    );
  }

  get frameworkUpToDate() {
    return !!this.framework?.latest && !this.framework.update_available;
  }

  get canUpgradeFramework() {
    return (
      this.status?.ready &&
      this.framework?.available &&
      this.framework?.update_available &&
      !this.isBusy
    );
  }

  get frameworkPrevious() {
    const previous = this.framework?.previous;
    if (!previous) return null;
    return {
      date: this.formatDate(previous.created_at),
      label: previous.version ?? 'unknown version',
    };
  }

  get junctionUpToDate() {
    return !!this.junction?.latest && !this.junction.update_available;
  }

  get canUpgradeJunction() {
    return (
      this.status?.ready &&
      this.junction?.available &&
      this.junction?.update_available &&
      !this.isBusy
    );
  }

  get tribeUpToDate() {
    return !!this.tribe?.latest && !this.tribe.update_available;
  }

  get canUpgradeTribe() {
    return (
      this.status?.ready &&
      this.tribe?.available &&
      this.tribe?.update_available &&
      !this.isBusy
    );
  }

  get junctionPrevious() {
    const previous = this.junction?.previous;
    if (!previous) return null;
    return {
      date: this.formatDate(previous.created_at),
      label: previous.version ?? 'unknown version',
    };
  }

  get tribePrevious() {
    const previous = this.tribe?.previous;
    if (!previous) return null;
    return {
      date: this.formatDate(previous.created_at),
      label:
        (typeof previous.version === 'string'
          ? previous.version
          : (previous.version ?? []).find((p) => p.name === 'tribe/core')
              ?.version) ?? 'unknown version',
    };
  }

  formatDate(seconds) {
    return new Date(seconds * 1000).toLocaleString();
  }

  @action
  setup(element) {
    element.addEventListener('show.bs.modal', async () => {
      this.errorMessage = null;
      this.successMessage = null;
      this.log = '';
      await this.loadStatus();
      if (this.isBuilding) this.watchBuild();
    });
    element.addEventListener('hidden.bs.modal', () => this.stopWatching());
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.stopWatching();
  }

  stopWatching() {
    clearTimeout(this.buildTimer);
    this.buildTimer = null;
  }

  watchBuild() {
    this.stopWatching();
    this.buildLog = '';
    this.buildOffset = 0;
    this.pollBuild();
  }

  async pollBuild() {
    try {
      const response = await fetch(
        `${this.endpoint}?build=1&offset=${this.buildOffset}`,
        { headers: { Accept: 'application/json' } },
      );
      const data = await response.json();
      if (data.status === 'success') {
        this.buildLog = data.reset ? data.log : this.buildLog + data.log;
        this.buildOffset = data.offset;
        this.buildState = data.build;
        if (!data.pending && data.build?.state !== 'running') {
          this.buildTimer = null;
          await this.loadStatus();
          return;
        }
      }
    } catch {
      this.buildState = null;
    }
    this.buildTimer = setTimeout(() => this.pollBuild(), 2000);
  }

  @action
  async loadStatus() {
    this.isLoading = true;
    try {
      const response = await fetch(this.endpoint, {
        headers: { Accept: 'application/json' },
      });
      const data = await response.json();
      if (data.status === 'success') {
        this.status = data;
      } else {
        this.errorMessage = data.error_message ?? 'Could not load versions.';
      }
    } catch {
      this.errorMessage = 'Could not reach Tribe.';
    } finally {
      this.isLoading = false;
    }
  }

  async run(name, question) {
    if (!confirm(question)) return;

    this.runningAction = name;
    this.errorMessage = null;
    this.successMessage = null;
    this.log = '';

    try {
      const response = await fetch(this.endpoint, {
        method: 'POST',
        headers: {
          Accept: 'application/json',
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ action: name }),
      });
      const data = await response.json();
      this.log = data.log ?? '';

      if (data.status === 'success') {
        this.status = data;
        this.successMessage = data.message;
        if (data.reload_junction) this.reloadJunction = true;
        if (name === 'build_junction') this.watchBuild();
        this.versions.refresh();
      } else {
        this.errorMessage = data.error_message ?? 'The request failed.';
        this.loadStatus();
      }
    } catch {
      this.errorMessage =
        'Lost contact with Tribe. Reopen this window to see the current state.';
    } finally {
      this.runningAction = null;
    }
  }

  @action
  upgradeJunction() {
    this.run(
      'upgrade_junction',
      `Update Junction to ${this.junction.latest.tag}? The current version is kept for one revert.`,
    );
  }

  @action
  buildJunction() {
    this.run(
      'build_junction',
      `Build a custom Junction from ${this.custom.latest?.tag ?? 'the latest tag'} with the files in applications/junction? The build runs in the background and takes several minutes. The installed Junction does not change until you update it.`,
    );
  }

  @action
  upgradeFramework() {
    this.run(
      'upgrade_framework',
      `Update Tribe to ${this.framework.latest.tag}? Everything except .env, docker-compose.yml, logs, applications, uploads and config/mysql/my.cnf is replaced. The current version is kept for one revert.`,
    );
  }

  @action
  revertFramework() {
    const previous = this.frameworkPrevious;
    this.run(
      'revert_framework',
      `Revert Tribe to ${previous.label} from ${previous.date}? The current version is not kept after the revert.`,
    );
  }

  @action
  upgradeTribe() {
    this.run(
      'upgrade_tribe',
      `Update Tribe core to ${this.tribe.latest.tag}? The current version is kept for one revert.`,
    );
  }

  @action
  revertJunction() {
    const previous = this.junctionPrevious;
    this.run(
      'revert_junction',
      `Revert Junction to ${previous.label} from ${previous.date}? The current version is not kept after the revert.`,
    );
  }

  @action
  revertTribe() {
    const previous = this.tribePrevious;
    this.run(
      'revert_tribe',
      `Revert Tribe core to ${previous.label} from ${previous.date}? The current version is not kept after the revert.`,
    );
  }

  @action
  reload() {
    window.location.reload();
  }

  <template>
    <div
      class="modal fade"
      id="versionUpgradesModal"
      tabindex="-1"
      aria-labelledby="versionUpgradesModalLabel"
      aria-hidden="true"
      data-bs-backdrop="static"
      {{didInsert this.setup}}
    >
      <div class="modal-dialog modal-lg modal-dialog-scrollable">
        <div class="modal-content">
          <div class="modal-header">
            <h1 class="modal-title fs-5" id="versionUpgradesModalLabel"><i
                class="fa-solid fa-circle-up"
              ></i>
              Version upgrades</h1>
            <button
              type="button"
              class="btn-close"
              data-bs-dismiss="modal"
              aria-label="Close"
              disabled={{this.runningAction}}
            ></button>
          </div>

          <div class="modal-body">
            {{#if this.successMessage}}
              <div
                class="alert alert-success d-flex align-items-center justify-content-between"
              >
                <span><i class="fa-solid fa-circle-check"></i>
                  {{this.successMessage}}</span>
                {{#if this.reloadJunction}}
                  <button
                    type="button"
                    class="btn btn-sm btn-success"
                    {{on "click" this.reload}}
                  ><i class="fa-solid fa-rotate-right"></i>
                    Reload Junction</button>
                {{/if}}
              </div>
            {{/if}}

            {{#if this.errorMessage}}
              <div class="alert alert-danger">
                <i class="fa-solid fa-circle-xmark"></i>
                {{this.errorMessage}}
              </div>
            {{/if}}

            {{#if this.log}}
              <details class="mb-3">
                <summary class="small text-muted">Command output</summary>
                <pre
                  class="small bg-body-tertiary p-2 mt-2"
                  style="max-height:240px"
                >{{this.log}}</pre>
              </details>
            {{/if}}

            {{#if this.status}}
              {{#if (not this.status.ready)}}
                <div class="alert alert-warning">
                  The backups folder is not available to Tribe. Upgrades stay
                  disabled until
                  <code>uploads/.versions</code>
                  is mounted at
                  <code>/var/www/versions</code>.
                </div>
              {{/if}}

              <div class="card mb-4">
                <div
                  class="card-header d-flex align-items-center justify-content-between"
                >
                  <span class="fw-bold"><i class="fa-solid fa-cubes"></i>
                    Tribe framework</span>
                  <button
                    type="button"
                    class="btn btn-sm btn-primary"
                    disabled={{not this.canUpgradeFramework}}
                    {{on "click" this.upgradeFramework}}
                  >
                    {{#if (eq this.runningAction "upgrade_framework")}}
                      <i class="fa-solid fa-spinner fa-spin"></i>
                      Updating
                    {{else}}
                      <i class="fa-solid fa-cloud-arrow-down"></i>
                      Update
                    {{/if}}
                  </button>
                </div>
                <div class="card-body small">
                  <div>Installed:
                    <span class="font-monospace">{{if
                        this.framework.installed
                        this.framework.installed
                        "unknown"
                      }}</span></div>
                  <div>Latest tag:
                    {{#if this.framework.latest}}
                      <a
                        class="font-monospace"
                        href={{this.framework.latest.html_url}}
                        target="_blank"
                        rel="noopener noreferrer"
                      >{{this.framework.latest.tag}}</a>
                      {{#if this.frameworkUpToDate}}
                        <span class="text-success">(up to date)</span>
                      {{/if}}
                    {{else}}
                      <span
                        class="text-danger"
                      >{{this.framework.latest_error}}</span>
                    {{/if}}
                  </div>
                  {{#if (not this.framework.available)}}
                    <div class="text-danger mt-2">The project folder is not
                      mounted or not writable at
                      <code>/var/www/project</code>
                      in the Tribe container.</div>
                  {{/if}}

                  {{#if this.frameworkPrevious}}
                    <div
                      class="d-flex align-items-center justify-content-between mt-3 pt-2 border-top"
                    >
                      <span class="font-monospace text-muted">Previous:
                        {{this.frameworkPrevious.label}}
                        ·
                        {{this.frameworkPrevious.date}}</span>
                      <button
                        type="button"
                        class="btn btn-outline-warning btn-sm py-0 px-2"
                        disabled={{this.isBusy}}
                        {{on "click" this.revertFramework}}
                      ><i class="fa-solid fa-rotate-left"></i>
                        Revert</button>
                    </div>
                  {{/if}}
                </div>
              </div>

              <div class="card mb-4">
                <div
                  class="card-header d-flex align-items-center justify-content-between"
                >
                  <span class="fw-bold"><i class="fa-solid fa-layer-group"></i>
                    Junction dist
                    <span
                      class="badge text-bg-secondary fw-normal ms-1"
                    >{{this.junctionSource}}</span></span>
                  <button
                    type="button"
                    class="btn btn-sm btn-primary"
                    disabled={{not this.canUpgradeJunction}}
                    {{on "click" this.upgradeJunction}}
                  >
                    {{#if (eq this.runningAction "upgrade_junction")}}
                      <i class="fa-solid fa-spinner fa-spin"></i>
                      Updating
                    {{else}}
                      <i class="fa-solid fa-cloud-arrow-down"></i>
                      Update
                    {{/if}}
                  </button>
                </div>
                <div class="card-body small">
                  <div>Installed:
                    <span class="font-monospace">{{if
                        this.junction.installed
                        this.junction.installed
                        "unknown"
                      }}</span></div>
                  <div>{{this.junctionLatestLabel}}:
                    {{#if this.junction.latest}}
                      {{#if this.junction.latest.html_url}}
                        <a
                          class="font-monospace"
                          href={{this.junction.latest.html_url}}
                          target="_blank"
                          rel="noopener noreferrer"
                        >{{this.junction.latest.tag}}</a>
                      {{else}}
                        <span
                          class="font-monospace"
                        >{{this.junction.latest.tag}}</span>
                      {{/if}}
                      {{#if this.junctionUpToDate}}
                        <span class="text-success">(up to date)</span>
                      {{/if}}
                    {{else}}
                      <span
                        class="text-danger"
                      >{{this.junction.latest_error}}</span>
                    {{/if}}
                  </div>
                  {{#if (not this.junction.available)}}
                    <div class="text-danger mt-2">Junction dist is not mounted
                      in the Tribe container.</div>
                  {{/if}}

                  {{#if this.junctionPrevious}}
                    <div
                      class="d-flex align-items-center justify-content-between mt-3 pt-2 border-top"
                    >
                      <span class="font-monospace text-muted">Previous:
                        {{this.junctionPrevious.label}}
                        ·
                        {{this.junctionPrevious.date}}</span>
                      <button
                        type="button"
                        class="btn btn-outline-warning btn-sm py-0 px-2"
                        disabled={{this.isBusy}}
                        {{on "click" this.revertJunction}}
                      ><i class="fa-solid fa-rotate-left"></i>
                        Revert</button>
                    </div>
                  {{/if}}
                </div>
              </div>

              {{#if this.custom}}
                <div class="card mb-4">
                  <div
                    class="card-header d-flex align-items-center justify-content-between"
                  >
                    <span class="fw-bold"><i class="fa-solid fa-paintbrush"></i>
                      Custom Junction build</span>
                    <button
                      type="button"
                      class="btn btn-sm btn-primary"
                      disabled={{not this.canBuild}}
                      {{on "click" this.buildJunction}}
                    >
                      {{#if this.isBuilding}}
                        <i class="fa-solid fa-spinner fa-spin"></i>
                        Building
                      {{else}}
                        <i class="fa-solid fa-hammer"></i>
                        Build
                      {{/if}}
                    </button>
                  </div>
                  <div class="card-body small">
                    <div>Files:
                      <span class="font-monospace">{{this.customFiles}}</span></div>
                    <div>Prepared dist:
                      {{#if this.customDist}}
                        <span
                          class="font-monospace"
                        >{{this.customDist.version}}</span>
                        <span class="text-muted">·
                          {{this.customDist.date}}</span>
                        {{#if this.customDist.current}}
                          <span class="text-success">(up to date)</span>
                        {{else}}
                          <span class="text-warning">(rebuild available)</span>
                        {{/if}}
                      {{else}}
                        <span class="text-muted">none yet</span>
                      {{/if}}
                    </div>
                    <div>Latest Junction tag:
                      {{#if this.custom.latest}}
                        <a
                          class="font-monospace"
                          href={{this.custom.latest.html_url}}
                          target="_blank"
                          rel="noopener noreferrer"
                        >{{this.custom.latest.tag}}</a>
                      {{else}}
                        <span
                          class="text-danger"
                        >{{this.custom.latest_error}}</span>
                      {{/if}}
                    </div>
                    {{#unless this.custom.builder}}
                      <div class="text-danger mt-2">The
                        <code>junction_builder</code>
                        container is not running. Run
                        <code>docker compose up -d</code>
                        on the host.</div>
                    {{/unless}}
                    {{#if (eq this.lastBuild.state "error")}}
                      <div class="text-danger mt-2">The last build failed:
                        {{this.lastBuild.error}}</div>
                    {{/if}}
                    {{#if this.buildLog}}
                      <details class="mt-2" open={{this.isBuilding}}>
                        <summary class="text-muted">Build output</summary>
                        <pre
                          class="small bg-body-tertiary p-2 mt-2"
                          style="max-height:240px"
                        >{{this.buildLog}}</pre>
                      </details>
                    {{/if}}
                    <div class="text-muted mt-2">A build prepares the dist only.
                      Install it with Update on Junction dist.
                      {{#if this.custom.is_loom}}
                        Threads of this Loom without their own
                        <code>applications/junction</code>
                        files install it from their own Version upgrades
                        window.
                      {{/if}}</div>
                  </div>
                </div>
              {{/if}}

              <div class="card">
                <div
                  class="card-header d-flex align-items-center justify-content-between"
                >
                  <span class="fw-bold"><i class="fa-brands fa-php"></i>
                    Tribe core</span>
                  <button
                    type="button"
                    class="btn btn-sm btn-primary"
                    disabled={{not this.canUpgradeTribe}}
                    {{on "click" this.upgradeTribe}}
                  >
                    {{#if (eq this.runningAction "upgrade_tribe")}}
                      <i class="fa-solid fa-spinner fa-spin"></i>
                      Updating
                    {{else}}
                      <i class="fa-solid fa-cloud-arrow-down"></i>
                      Update
                    {{/if}}
                  </button>
                </div>
                <div class="card-body small">
                  <div>Installed:
                    <span class="font-monospace">{{if
                        this.tribe.installed
                        this.tribe.installed
                        "unknown"
                      }}</span></div>
                  <div>Latest tag:
                    {{#if this.tribe.latest}}
                      <a
                        class="font-monospace"
                        href={{this.tribe.latest.html_url}}
                        target="_blank"
                        rel="noopener noreferrer"
                      >{{this.tribe.latest.tag}}</a>
                      {{#if this.tribeUpToDate}}
                        <span class="text-success">(up to date)</span>
                      {{/if}}
                    {{else}}
                      <span
                        class="text-danger"
                      >{{this.tribe.latest_error}}</span>
                    {{/if}}
                  </div>
                  {{#if (not this.tribe.healthy)}}
                    <div class="text-danger mt-2">The installed packages do not
                      load. Revert to the previous version below.</div>
                  {{/if}}
                  {{#if (not this.tribe.available)}}
                    <div class="text-danger mt-2">Tribe's vendor folder is not
                      writable by php-fpm.</div>
                  {{/if}}

                  {{#if this.tribePrevious}}
                    <div
                      class="d-flex align-items-center justify-content-between mt-3 pt-2 border-top"
                    >
                      <span class="font-monospace text-muted">Previous:
                        {{this.tribePrevious.label}}
                        ·
                        {{this.tribePrevious.date}}</span>
                      <button
                        type="button"
                        class="btn btn-outline-warning btn-sm py-0 px-2"
                        disabled={{this.isBusy}}
                        {{on "click" this.revertTribe}}
                      ><i class="fa-solid fa-rotate-left"></i>
                        Revert</button>
                    </div>
                  {{/if}}
                </div>
              </div>
            {{else if this.isLoading}}
              <div class="text-center text-muted py-4"><i
                  class="fa-solid fa-spinner fa-spin"
                ></i>
                Checking versions</div>
            {{/if}}
          </div>

          <div class="modal-footer p-1 small text-muted justify-content-start">
            Version upgrades only affect the software code. Your uploaded files and content remain intact.
          </div>
        </div>
      </div>
    </div>
  </template>
}
