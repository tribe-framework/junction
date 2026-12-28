import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import not from 'ember-truth-helpers/helpers/not';
import { BLUEPRINT_GUIDE_URL } from '../../services/blueprints.js';
import AsyncButton from '../ui/async-button.gjs';
import CopyButton from '../ui/copy-button.gjs';
import Setting from '../tray/setting.gjs';
import TrayPage from '../tray/page.gjs';

export default class PasteBlueprintComponent extends Component {
  @service blueprints;
  @service router;
  @service tray;

  @tracked title = '';
  @tracked json = '';
  @tracked errorMessage = null;

  guideUrl = BLUEPRINT_GUIDE_URL;

  @action
  update(key, event) {
    this[key] = event.target.value;
  }

  @action
  async save() {
    this.errorMessage = null;
    try {
      await this.blueprints.saveExternalBlueprint(this.title.trim(), this.json);
    } catch (error) {
      this.errorMessage = error.message;
      return;
    }
    this.tray.markSaved();
    this.router.transitionTo('desk.blueprint');
  }

  <template>
    <TrayPage @kind="Blueprint" @title="Paste a blueprint" @isGuarded={{true}}>
      <:default>
        <Setting @for="blueprint-title" @name="Title">
          <input
            id="blueprint-title"
            type="text"
            class="field"
            value={{this.title}}
            {{on "input" (fn this.update "title")}}
          />
        </Setting>
        <label class="visually-hidden" for="blueprint-json">Blueprint JSON</label>
        <textarea
          id="blueprint-json"
          class="field mono"
          rows="16"
          spellcheck="false"
          placeholder="Paste blueprint JSON (types.json format)"
          value={{this.json}}
          {{on "input" (fn this.update "json")}}
        ></textarea>
        {{#if this.errorMessage}}
          <p class="notice notice-danger" role="alert">{{this.errorMessage}}</p>
        {{/if}}
        <p class="muted">To create a blueprint with AI, give your AI assistant
          <a
            href={{this.guideUrl}}
            target="_blank"
            rel="noopener noreferrer"
          >this guide</a>
          and describe your project.
          <CopyButton
            class="link"
            @text={{this.guideUrl}}
            @label="Copy the link"
          />
        </p>
        <p class="muted">The blueprint is saved as inactive. Use it from
          Blueprint.</p>
      </:default>
      <:foot>
        <AsyncButton
          class="button"
          @onClick={{this.save}}
          @disabled={{not this.json}}
        >Save the blueprint</AsyncButton>
      </:foot>
    </TrayPage>
  </template>
}
