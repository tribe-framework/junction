import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import eq from 'ember-truth-helpers/helpers/eq';

const CodeResults = <template>
  {{#if @isTruncated}}
    <div class="small text-warning px-2">Only the first matches are shown.</div>
  {{/if}}
  <ul class="list-unstyled mb-0">
    {{#each @results key="path" as |result|}}
      <li>
        <button
          type="button"
          class="btn btn-sm w-100 border-0 text-start text-truncate py-0
            {{if (eq result.path @selected) 'code-selected'}}"
          title={{result.path}}
          {{on "click" (fn @onOpen result.path null)}}
        >{{result.path}}</button>
        {{#each result.matches key="line" as |match|}}
          <button
            type="button"
            class="code-match btn btn-sm w-100 border-0 text-start text-truncate py-0"
            title={{match.text}}
            {{on "click" (fn @onOpen result.path match.line)}}
          ><span class="code-line">{{match.line}}</span>
            {{match.text}}</button>
        {{/each}}
      </li>
    {{else}}
      <li class="px-2 text-muted">No matches</li>
    {{/each}}
  </ul>
</template>;

export default CodeResults;
