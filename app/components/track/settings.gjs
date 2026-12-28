import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import AsyncButton from '../ui/async-button.gjs';
import Toggle from '../ui/toggle.gjs';
import Setting from '../tray/setting.gjs';
import TrackPage from './page.gjs';

export default class TrackSettingsComponent extends Component {
  @service router;
  @service track;
  @service tray;
  @service types;

  @tracked name = this.track.current.name ?? '';
  @tracked plural = this.track.current.plural ?? '';
  @tracked url = this.track.current.url ?? '';
  @tracked description = this.track.current.description ?? '';
  @tracked editable = this.track.current.editable ?? true;
  @tracked readonly = this.track.current.readonly === true;
  @tracked sendable = this.track.current.sendable === true;
  @tracked hooks = { ...this.track.current.api_hooks };

  @action
  update(key, event) {
    this[key] = event.target.value;
  }

  @action
  updateHook(key, event) {
    this.hooks = { ...this.hooks, [key]: event.target.value };
  }

  @action
  set(key, value) {
    this[key] = value;
  }

  @action
  async save() {
    if (!this.name.trim() || !this.plural.trim()) {
      alert('Singular and plural are compulsory.');
      return;
    }
    await this.types.update(this.track.slug, {
      name: this.name,
      plural: this.plural,
      url: this.url,
      description: this.description,
      editable: this.editable,
      readonly: this.readonly,
      sendable: this.sendable,
      api_hooks: this.hooks,
    });
    this.tray.markSaved();
    this.router.transitionTo('desk.track.index');
  }

  @action
  async remove() {
    if (
      !confirm(
        `Remove the track ${this.track.current.plural}? Its objects are not deleted.`,
      )
    )
      return;
    this.tray.markSaved();
    const { slug } = this.track;
    await this.router.transitionTo('desk.blueprint');
    await this.types.remove(slug);
  }

  <template>
    <TrackPage @isGuarded={{true}}>
      <:default>
        <Setting @for="track-name" @name="Singular">
          <input
            id="track-name"
            type="text"
            class="field"
            placeholder=""
            value={{this.name}}
            {{on "input" (fn this.update "name")}}
          />
        </Setting>
        <Setting @for="track-plural" @name="Plural">
          <input
            id="track-plural"
            type="text"
            class="field"
            placeholder=""
            value={{this.plural}}
            {{on "input" (fn this.update "plural")}}
          />
        </Setting>
        <Setting
          @for="track-url"
          @name="Viewing URL"
          @help="Comes before the slug of each object."
        >
          <input
            id="track-url"
            type="text"
            class="field"
            placeholder="https://domain.tld/track"
            value={{this.url}}
            {{on "input" (fn this.update "url")}}
          />
        </Setting>
        <Setting @for="track-description" @name="Description">
          <input
            id="track-description"
            type="text"
            class="field"
            placeholder="Optional"
            value={{this.description}}
            {{on "input" (fn this.update "description")}}
          />
        </Setting>
        <Setting
          @for="track-editable"
          @name="Editable"
          @help="Objects can be edited after they are created."
        >
          <Toggle
            id="track-editable"
            @value={{this.editable}}
            @onToggle={{fn this.set "editable"}}
          />
        </Setting>
        <Setting
          @for="track-readonly"
          @name="Read-only"
          @help="New objects cannot be created here."
        >
          <Toggle
            id="track-readonly"
            @value={{this.readonly}}
            @onToggle={{fn this.set "readonly"}}
          />
        </Setting>
        <Setting
          @for="track-sendable"
          @name="Sendable"
          @help="Calls the hooks below when sent. A sent object cannot be edited."
        >
          <Toggle
            id="track-sendable"
            @value={{this.sendable}}
            @onToggle={{fn this.set "sendable"}}
          />
        </Setting>
        {{#if this.sendable}}
          <Setting @for="track-on-create" @name="When created">
            <input
              id="track-on-create"
              type="url"
              class="field"
              placeholder="https://"
              value={{this.hooks.on_create}}
              {{on "input" (fn this.updateHook "on_create")}}
            />
          </Setting>
          <Setting @for="track-on-read" @name="When read">
            <input
              id="track-on-read"
              type="url"
              class="field"
              placeholder="https://"
              value={{this.hooks.on_read}}
              {{on "input" (fn this.updateHook "on_read")}}
            />
          </Setting>
          <Setting @for="track-on-update" @name="When updated">
            <input
              id="track-on-update"
              type="url"
              class="field"
              placeholder="https://"
              value={{this.hooks.on_update}}
              {{on "input" (fn this.updateHook "on_update")}}
            />
          </Setting>
          <Setting @for="track-on-delete" @name="When deleted">
            <input
              id="track-on-delete"
              type="url"
              class="field"
              placeholder="https://"
              value={{this.hooks.on_delete}}
              {{on "input" (fn this.updateHook "on_delete")}}
            />
          </Setting>
        {{/if}}
      </:default>
      <:foot>
        <AsyncButton class="button" @onClick={{this.save}}>Save</AsyncButton>
        <AsyncButton class="text-button danger" @onClick={{this.remove}}>Remove
          the track</AsyncButton>
      </:foot>
    </TrackPage>
  </template>
}
