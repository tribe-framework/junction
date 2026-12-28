import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import and from 'ember-truth-helpers/helpers/and';
import notEq from 'ember-truth-helpers/helpers/not-eq';

export default class TrayPageComponent extends Component {
  @service tray;

  @action
  guard() {
    if (this.args.isGuarded) this.tray.markUnsaved();
  }

  <template>
    <div
      class="tray-body {{if @isSheet 'tray-body-sheet'}}"
      {{on "input" this.guard}}
      {{on "change" this.guard}}
    >
      <div class="tray-head">
        {{#if (has-block "kind")}}
          <div class="muted">{{yield to="kind"}}</div>
        {{else if @kind}}
          <div class="muted">{{@kind}}</div>
        {{/if}}
        <h1 class="title">{{@title}}</h1>
        {{yield to="tabs"}}
      </div>
      {{yield}}
    </div>
    {{#if (and (has-block "foot") (notEq @hasFoot false))}}
      <div class="tray-foot">{{yield to="foot"}}</div>
    {{/if}}
  </template>
}
