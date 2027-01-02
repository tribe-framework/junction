import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { service } from '@ember/service';
import ENV from 'junction/config/environment';
import { concat } from '@ember/helper';
import junctionName from '../../utils/junction-name.js';
import TrayPage from '../tray/page.gjs';
import Version from './version.gjs';
import JobLog from './job-log.gjs';
import not from 'ember-truth-helpers/helpers/not';
import eq from 'ember-truth-helpers/helpers/eq';

const SOURCE_LABELS = {
  github: 'GitHub',
  custom: 'plugins',
  loom: 'Loom',
  shared: 'Loom',
};

export default class VersionsComponent extends Component {
  @service access;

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
    return (
      this.runningAction !== null ||
      this.status?.busy === true ||
      this.access.isBusy
    );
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

  get builds() {
    return [this.custom, this.custom?.threads]
      .filter((build) => build?.plugins.length)
      .map((build) => ({
        title:
          build === this.custom ? 'This installation' : 'Threads of this Loom',
        plugins: build.plugins.join(', '),
        dist: build.dist && {
          version: build.dist.version,
          date: this.formatDate(build.dist.built_at),
        },
        isCurrent: !build.rebuild_available,
      }));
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

  get pendingUpdates() {
    return [
      ['Framework', this.framework],
      ['Core', this.tribe],
      [junctionName, this.junction],
    ]
      .filter(([, item]) => item?.available && item.update_available)
      .map(([label, item]) => `${label} to ${item.latest.tag}`);
  }

  get canUpgradeAll() {
    return (
      this.status?.ready &&
      this.status.upgrade_all &&
      this.pendingUpdates.length > 0 &&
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

  constructor(owner, args) {
    super(owner, args);
    this.start();
  }

  async start() {
    await this.loadStatus();
    if (this.isBuilding && !this.isDestroying) this.watchBuild();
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
      if (this.isDestroying) return;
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
      this.errorMessage = 'Could not reach the server.';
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
        this.errorMessage = data.error_message ?? null;
        if (data.job) this.access.follow(data.job);
        if (data.reload_junction) this.reloadJunction = true;
        if (name === 'build_junction') this.watchBuild();
      } else {
        this.errorMessage = data.error_message ?? 'The request failed.';
        this.loadStatus();
      }
    } catch {
      this.errorMessage =
        'Lost contact with the server. Reopen Versions to see the current state.';
    } finally {
      this.runningAction = null;
    }
  }

  @action
  upgradeAll() {
    this.run(
      'upgrade_all',
      `Update ${this.pendingUpdates.join(', ')}? A framework update replaces everything except .env, docker-compose.yml, logs, applications, uploads and config/mysql/my.cnf, and can restart the containers. The current versions are kept for one revert.`,
    );
  }

  @action
  upgradeJunction() {
    this.run(
      'upgrade_junction',
      `Update ${junctionName} to ${this.junction.latest.tag}? The current version is kept for one revert.`,
    );
  }

  @action
  buildJunction() {
    this.run(
      'build_junction',
      `Build a custom ${junctionName} from ${this.custom.latest?.tag ?? 'the latest tag'} with the installed plugins? The build runs in the background and takes several minutes. The installed ${junctionName} does not change until you update it.`,
    );
  }

  @action
  upgradeFramework() {
    this.run(
      'upgrade_framework',
      `Update the framework to ${this.framework.latest.tag}? Everything except .env, docker-compose.yml, logs, applications, uploads and config/mysql/my.cnf is replaced, and the containers can restart. The current version is kept for one revert.`,
    );
  }

  @action
  revertFramework() {
    const previous = this.frameworkPrevious;
    this.run(
      'revert_framework',
      `Revert the framework to ${previous.label} from ${previous.date}? The current version is not kept after the revert.`,
    );
  }

  @action
  upgradeTribe() {
    this.run(
      'upgrade_tribe',
      `Update the core to ${this.tribe.latest.tag}? The current version is kept for one revert.`,
    );
  }

  @action
  revertJunction() {
    const previous = this.junctionPrevious;
    this.run(
      'revert_junction',
      `Revert ${junctionName} to ${previous.label} from ${previous.date}? The current version is not kept after the revert.`,
    );
  }

  @action
  revertTribe() {
    const previous = this.tribePrevious;
    this.run(
      'revert_tribe',
      `Revert the core to ${previous.label} from ${previous.date}? The current version is not kept after the revert.`,
    );
  }

  @action
  reload() {
    window.location.reload();
  }

  <template>
    <TrayPage
      @kind="Updates replace software only. Your uploads and content stay."
      @title="Versions"
    >
      <div aria-live="polite">
        {{#if this.successMessage}}
          <p class="notice">{{this.successMessage}}
            {{#if this.reloadJunction}}
              <button
                type="button"
                class="text-button link"
                {{on "click" this.reload}}
              >Reload {{junctionName}}</button>
            {{/if}}</p>
        {{/if}}
        {{#if this.errorMessage}}
          <p class="notice notice-danger">{{this.errorMessage}}</p>
        {{/if}}
        {{#if this.access.errorMessage}}
          <p class="notice notice-danger">{{this.access.errorMessage}}</p>
        {{/if}}
      </div>

      <JobLog @source={{this.access}} />

      {{#if this.log}}
        <details>
          <summary>Command output</summary>
          <pre class="output">{{this.log}}</pre>
        </details>
      {{/if}}

      {{#if this.status}}
        {{#if (not this.status.ready)}}
          <p class="notice">The backups folder is not available to the server.
            Upgrades stay disabled until
            <code>uploads/.versions</code>
            is mounted at
            <code>/var/www/versions</code>.</p>
        {{/if}}

        <section class="block">
          <button
            type="button"
            class="button {{unless this.canUpgradeAll 'button-quiet'}}"
            disabled={{not this.canUpgradeAll}}
            {{on "click" this.upgradeAll}}
          >{{if
              (eq this.runningAction "upgrade_all")
              "Updating all"
              "Update all"
            }}</button>
          {{#unless this.status.upgrade_all}}
            <p class="muted">Update the framework once below to enable Update
              all.</p>
          {{/unless}}
          <details>
            <summary class="mt-3">Update separately</summary>
            <div class="actions">
              <button
                type="button"
                class="button
                  {{unless this.canUpgradeFramework 'button-quiet'}}"
                disabled={{not this.canUpgradeFramework}}
                {{on "click" this.upgradeFramework}}
              >{{if
                  (eq this.runningAction "upgrade_framework")
                  "Updating framework"
                  "Update framework"
                }}</button>
              <button
                type="button"
                class="button {{unless this.canUpgradeTribe 'button-quiet'}}"
                disabled={{not this.canUpgradeTribe}}
                {{on "click" this.upgradeTribe}}
              >{{if
                  (eq this.runningAction "upgrade_tribe")
                  "Updating core"
                  "Update core"
                }}</button>
              <button
                type="button"
                class="button {{unless this.canUpgradeJunction 'button-quiet'}}"
                disabled={{not this.canUpgradeJunction}}
                {{on "click" this.upgradeJunction}}
              >{{if
                  (eq this.runningAction "upgrade_junction")
                  (concat "Updating " junctionName)
                  (concat "Update " junctionName)
                }}</button>
            </div>
          </details>
        </section>

        <Version
          @title="Framework"
          @package={{this.framework}}
          @isUpToDate={{this.frameworkUpToDate}}
          @previous={{this.frameworkPrevious}}
          @onRevert={{this.revertFramework}}
          @isBusy={{this.isBusy}}
        >
          {{#if (not this.framework.available)}}
            <p class="danger">The project folder is not mounted or not writable
              at
              <code>/var/www/project</code>
              in the API container.</p>
          {{/if}}
        </Version>

        <Version
          @title={{junctionName}}
          @source={{this.junctionSource}}
          @package={{this.junction}}
          @latestLabel={{this.junctionLatestLabel}}
          @isUpToDate={{this.junctionUpToDate}}
          @previous={{this.junctionPrevious}}
          @onRevert={{this.revertJunction}}
          @isBusy={{this.isBusy}}
        >
          {{#if (not this.junction.available)}}
            <p class="danger">{{junctionName}}
              dist is not mounted in the API container.</p>
          {{/if}}
        </Version>

        {{#if this.custom}}
          <section class="block">
            <div class="block-head">
              <h2 class="section-title">Custom {{junctionName}} build</h2>
              <button
                type="button"
                class="button {{unless this.canBuild 'button-quiet'}}"
                disabled={{not this.canBuild}}
                {{on "click" this.buildJunction}}
              >{{if this.isBuilding "Building" "Build"}}</button>
            </div>
            <dl class="facts">
              {{#each this.builds key="title" as |build|}}
                <dt>{{build.title}}</dt>
                <dd>
                  <span class="mono">{{build.plugins}}</span><br />
                  {{#if build.dist}}
                    {{build.dist.version}},
                    {{build.dist.date}}
                    {{if build.isCurrent "(up to date)" "(rebuild available)"}}
                  {{else}}
                    None yet
                  {{/if}}
                </dd>
              {{/each}}
              <dt>Latest {{junctionName}} tag</dt>
              <dd>
                {{#if this.custom.latest}}
                  <a
                    href={{this.custom.latest.html_url}}
                    target="_blank"
                    rel="noopener noreferrer"
                  >{{this.custom.latest.tag}}</a>
                {{else}}
                  <span class="danger">{{this.custom.latest_error}}</span>
                {{/if}}
              </dd>
            </dl>
            {{#unless this.custom.builder}}
              <p class="danger">The
                <code>junction_builder</code>
                container is not running. Run
                <code>docker compose up -d</code>
                on the host.</p>
            {{/unless}}
            {{#if (eq this.lastBuild.state "error")}}
              <p class="danger">The last build failed:
                {{this.lastBuild.error}}</p>
            {{/if}}
            {{#if this.buildLog}}
              <details open={{this.isBuilding}}>
                <summary>Build output</summary>
                <pre class="output">{{this.buildLog}}</pre>
              </details>
            {{/if}}
            <p class="muted">A build prepares the dist only. Install it with
              Update all.
              {{#if this.custom.is_loom}}
                Threads that use every published plugin install the Loom's build
                from their own Versions page. Other Threads make their own.
              {{/if}}</p>
          </section>
        {{/if}}

        <Version
          @title="Core"
          @package={{this.tribe}}
          @isUpToDate={{this.tribeUpToDate}}
          @previous={{this.tribePrevious}}
          @onRevert={{this.revertTribe}}
          @isBusy={{this.isBusy}}
        >
          {{#if (not this.tribe.healthy)}}
            <p class="danger">The installed packages do not load. Revert to the
              previous version above.</p>
          {{/if}}
          {{#if (not this.tribe.available)}}
            <p class="danger">The core's vendor folder is not writable by
              php-fpm.</p>
          {{/if}}
        </Version>
      {{else if this.isLoading}}
        <p class="muted">Checking versions</p>
      {{/if}}
    </TrayPage>
  </template>
}
