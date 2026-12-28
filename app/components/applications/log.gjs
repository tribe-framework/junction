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
    if (args.stream) {
      Promise.resolve().then(() => this.applications.follow(args.stream));
    }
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
      <p class="notice notice-danger">
        {{this.applications.errorMessage}}
        <button
          type="button"
          class="text-button"
          {{on "click" this.applications.dismissError}}
        >Dismiss</button>
      </p>
    {{/if}}

    {{#if (and this.applications.isLogOpen this.applications.logOwner)}}
      <section class="log" aria-label="Log">
        <div class="log-head">
          <span role="status">{{this.title}}{{if
              this.isWorking
              ", in progress"
            }}{{if
              (eq this.applications.logOwner.state "success")
              ", done"
            }}{{if this.applications.logOwner.error ", failed"}}</span>
          <div class="choices">
            {{#if
              (and
                (eq this.applications.stream "job")
                (eq this.applications.job.state "running")
              )
            }}
              <button
                type="button"
                class="choice choice-danger"
                {{on "click" this.applications.cancelJob}}
              >Cancel</button>
            {{/if}}
            <button
              type="button"
              class="choice"
              aria-pressed="{{eq this.applications.stream 'job'}}"
              {{on "click" (fn this.applications.follow "job")}}
            >Job</button>
            <button
              type="button"
              class="choice"
              aria-pressed="{{eq this.applications.stream 'serve'}}"
              {{on "click" (fn this.applications.follow "serve")}}
            >Dev server</button>
            <button
              type="button"
              class="choice"
              {{on "click" this.applications.closeLog}}
            >Close</button>
          </div>
        </div>
        {{#if this.applications.logOwner.error}}
          <p
            class="notice notice-danger"
          >{{this.applications.logOwner.error}}</p>
        {{/if}}
        <pre
          class="output"
          {{followTail this.applications.log}}
        >{{this.applications.log}}</pre>
      </section>
    {{/if}}
  </template>
}
