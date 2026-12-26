import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { modifier } from 'ember-modifier';
import eq from 'ember-truth-helpers/helpers/eq';
import and from 'ember-truth-helpers/helpers/and';

const followTail = modifier((element, [log]) => {
  if (log) element.scrollTop = element.scrollHeight;
});

const JOB_LABELS = { create: 'Creating', deploy: 'Deploying' };

export default class ApplicationsLogComponent extends Component {
  @service applications;

  constructor(owner, args) {
    super(owner, args);
    this.applications.attach();
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.applications.detach();
  }

  get title() {
    const { stream, logOwner } = this.applications;
    if (!logOwner) return stream === 'serve' ? 'Dev server stopped' : 'No job';
    const label = stream === 'serve' ? 'Serving' : JOB_LABELS[logOwner.kind];
    return `${label} ${logOwner.name}`;
  }

  get isWorking() {
    return ['running', 'starting'].includes(this.applications.logOwner?.state);
  }

  <template>
    {{#if this.applications.errorMessage}}
      <div
        class="alert alert-danger d-flex align-items-center justify-content-between my-2"
      >
        <span>{{this.applications.errorMessage}}</span>
        <button
          type="button"
          class="btn-close"
          aria-label="Close"
          {{on "click" this.applications.dismissError}}
        ></button>
      </div>
    {{/if}}

    {{#if this.applications.isLogOpen}}
      <div class="card my-2">
        <div
          class="card-header py-1 d-flex align-items-center justify-content-between gap-2"
        >
          <span class="small fw-bold">
            {{#if this.isWorking}}
              <i class="fa-solid fa-spinner fa-spin"></i>
            {{else if (eq this.applications.logOwner.state "success")}}
              <i class="fa-solid fa-circle-check text-success"></i>
            {{else if this.applications.logOwner.error}}
              <i class="fa-solid fa-circle-xmark text-danger"></i>
            {{/if}}
            {{this.title}}
          </span>
          <span class="d-flex align-items-center gap-2">
            {{#if
              (and
                (eq this.applications.stream "job")
                (eq this.applications.job.state "running")
              )
            }}
              <button
                type="button"
                class="btn btn-sm btn-outline-danger py-0"
                {{on "click" this.applications.cancelJob}}
              >Cancel</button>
            {{/if}}
            <button
              type="button"
              class="btn btn-sm py-0
                {{if
                  (eq this.applications.stream 'job')
                  'btn-secondary'
                  'btn-outline-secondary'
                }}"
              {{on "click" (fn this.applications.follow "job")}}
            >Job</button>
            <button
              type="button"
              class="btn btn-sm py-0
                {{if
                  (eq this.applications.stream 'serve')
                  'btn-secondary'
                  'btn-outline-secondary'
                }}"
              {{on "click" (fn this.applications.follow "serve")}}
            >Dev server</button>
            <button
              type="button"
              class="btn-close"
              aria-label="Close"
              {{on "click" this.applications.closeLog}}
            ></button>
          </span>
        </div>
        {{#if this.applications.logOwner.error}}
          <div class="alert alert-danger rounded-0 mb-0 py-1 small">
            {{this.applications.logOwner.error}}
          </div>
        {{/if}}
        <pre
          class="small bg-body-tertiary p-2 mb-0"
          style="height:220px; white-space:pre-wrap"
          {{followTail this.applications.log}}
        >{{this.applications.log}}</pre>
      </div>
    {{/if}}
  </template>
}
