import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import eq from 'ember-truth-helpers/helpers/eq';

const followTail = modifier((element, [log]) => {
  if (log) element.scrollTop = element.scrollHeight;
});

export default class LoomJobLogComponent extends Component {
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
    };
    return `${labels[this.job.kind] ?? this.job.kind} ${this.job.thread}`;
  }

  <template>
    {{#if this.job}}
      <div class="card mb-4">
        <div
          class="card-header d-flex align-items-center justify-content-between"
        >
          <span class="fw-bold">
            {{#if (eq this.job.state "running")}}
              <i class="fa-solid fa-spinner fa-spin"></i>
            {{else if (eq this.job.state "success")}}
              <i class="fa-solid fa-circle-check text-success"></i>
            {{else}}
              <i class="fa-solid fa-circle-xmark text-danger"></i>
            {{/if}}
            {{this.title}}
          </span>
          <button
            type="button"
            class="btn-close"
            aria-label="Close"
            disabled={{this.source.isBusy}}
            {{on "click" this.source.closeJob}}
          ></button>
        </div>
        {{#if this.job.error}}
          <div class="alert alert-danger rounded-0 mb-0 small">
            {{this.job.error}}
          </div>
        {{/if}}
        <pre
          class="small bg-body-tertiary p-3 mb-0"
          style="max-height:360px; white-space:pre-wrap"
          {{followTail this.job.log}}
        >{{this.job.log}}</pre>
      </div>
    {{/if}}
  </template>
}
