import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';

export default class ToolLinksComponent extends Component {
  @service loom;
  @service tools;

  constructor(owner, args) {
    super(owner, args);
    this.loom.ensureLoaded();
  }

  <template>
    <nav class="tool-links" aria-label="Tools">
      {{#each this.tools.all as |tool|}}
        {{#if tool.track}}
          <LinkTo
            @route={{tool.route}}
            @model={{tool.track}}
            class="text-button"
          >
            {{tool.title}}
          </LinkTo>
        {{else}}
          <LinkTo @route={{tool.route}} class="text-button">
            {{tool.title}}
          </LinkTo>
        {{/if}}
      {{/each}}
    </nav>
  </template>
}
