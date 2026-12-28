import Component from '@glimmer/component';
import { action } from '@ember/object';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import eq from 'ember-truth-helpers/helpers/eq';
import CopyButton from './copy-button.gjs';

export default class CodeSamplesComponent extends Component {
  @tracked index = 0;

  get current() {
    return this.args.samples[this.index];
  }

  @action
  show(index) {
    this.index = index;
  }

  <template>
    <div class="section-head">
      <div class="choices">
        {{#each @samples as |sample index|}}
          <button
            type="button"
            class="choice"
            aria-pressed="{{eq index this.index}}"
            {{on "click" (fn this.show index)}}
          >{{sample.title}}</button>
        {{/each}}
      </div>
      <CopyButton @text={{this.current.code}} @label="Copy code" />
    </div>
    <pre class="output">{{this.current.code}}</pre>
  </template>
}
