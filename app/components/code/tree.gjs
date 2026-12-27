import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import eq from 'ember-truth-helpers/helpers/eq';

const indent = (depth) => `padding-left:${0.5 + depth * 0.9}rem`;
const next = (depth) => depth + 1;

const CodeTree = <template>
  <ul class="list-unstyled mb-0">
    {{#each @nodes key="path" as |node|}}
      <li>
        <button
          type="button"
          class="btn btn-sm w-100 border-0 text-start text-truncate py-0
            {{if (eq node.path @selected) 'code-selected'}}"
          style={{indent @depth}}
          title={{node.path}}
          {{on "click" (fn @onSelect node)}}
        >
          {{#if node.isDir}}
            {{#if (@isExpanded node.path)}}
              <span>▾</span>
            {{else}}
              <span>▸</span>
            {{/if}}
          {{/if}}
          {{node.name}}
        </button>
        {{#if node.isDir}}
          {{#if (@isExpanded node.path)}}
            <CodeTree
              @nodes={{node.children}}
              @depth={{next @depth}}
              @selected={{@selected}}
              @isExpanded={{@isExpanded}}
              @onSelect={{@onSelect}}
            />
          {{/if}}
        {{/if}}
      </li>
    {{/each}}
  </ul>
</template>;

export default CodeTree;
