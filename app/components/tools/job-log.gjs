import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import eq from 'ember-truth-helpers/helpers/eq';

const followTail = modifier((element, [log]) => {
  if (log) element.scrollTop = element.scrollHeight;
});

export default class JobLogComponent extends Component {
  @service loom;

  get source() {
    return this.args.source ?? this.loom;
  }

  get job() {
    return this.source.job;
  }

  get title() {
    const labels = {
      create: 'Creating',
      start: 'Starting',
      stop: 'Stopping',
      restart: 'Restarting',
      vhost: 'Installing domains for',
      centrifugo: 'Switching Centrifugo of',
      cronicle: 'Switching Cronicle of',
      access: 'Changing the addresses of',
      up: 'Applying the update to',
      backup: 'Backing up',
      restore: 'Restoring a snapshot of',
      restic: 'Installing restic for',
    };
    return `${labels[this.job.kind] ?? this.job.kind} ${this.job.thread}`;
  }

  <template>
    {{#if this.job}}
      <section class="log" aria-label="Log">
        <div class="log-head">
          <span role="status">{{this.title}}{{if
              (eq this.job.state "running")
              ", in progress"
              (if (eq this.job.state "success") ", done" ", failed")
            }}</span>
          <button
            type="button"
            class="text-button"
            disabled={{this.source.isBusy}}
            {{on "click" this.source.closeJob}}
          >Close</button>
        </div>
        {{#if this.job.error}}
          <p class="notice notice-danger">{{this.job.error}}</p>
        {{/if}}
        <pre class="output" {{followTail this.job.log}}>{{this.job.log}}</pre>
      </section>
    {{/if}}
  </template>
}
