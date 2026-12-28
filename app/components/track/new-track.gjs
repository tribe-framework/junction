import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import not from 'ember-truth-helpers/helpers/not';
import { toSlug } from '../../services/field.js';
import AsyncButton from '../ui/async-button.gjs';
import Setting from '../tray/setting.gjs';
import TrayPage from '../tray/page.gjs';

export default class NewTrackComponent extends Component {
  @service router;
  @service tray;
  @service types;

  @tracked name = '';
  @tracked plural = '';
  @tracked primary = 'title';
  @tracked description = '';

  get canSave() {
    return [this.name, this.plural, this.primary].every((text) => text.trim());
  }

  get exists() {
    const names = [this.name, this.plural].map((text) =>
      text.trim().toLowerCase(),
    );
    return Object.entries(this.types.json.modules).some(
      ([slug, track]) =>
        slug === toSlug(this.name) ||
        (slug !== 'webapp' &&
          [track.name, track.plural].some((text) =>
            names.includes(text?.toLowerCase()),
          )),
    );
  }

  @action
  update(key, event) {
    this[key] = event.target.value;
  }

  @action
  async save() {
    if (this.exists) {
      alert('A track with this name already exists.');
      return;
    }
    const slug = toSlug(this.name.trim());
    await this.types.update(slug, {
      name: this.name.trim(),
      slug,
      plural: this.plural.trim(),
      description: this.description,
      modules: [
        {
          input_slug: toSlug(this.primary.trim()),
          input_primary: true,
          input_type: 'text',
          var_type: 'string',
          input_placeholder: `Enter ${this.primary.trim()}`,
          input_unique: false,
          list_field: true,
          list_searchable: true,
          list_sortable: true,
        },
      ],
    });
    this.tray.markSaved();
    this.router.transitionTo('desk.track.fields', slug);
  }

  <template>
    <TrayPage @kind="Blueprint" @title="New track" @isGuarded={{true}}>
      <:default>
        <Setting @for="track-name" @name="Singular">
          <input
            id="track-name"
            type="text"
            class="field"
            placeholder="case"
            value={{this.name}}
            {{on "input" (fn this.update "name")}}
          />
        </Setting>
        <Setting @for="track-plural" @name="Plural">
          <input
            id="track-plural"
            type="text"
            class="field"
            placeholder="cases"
            value={{this.plural}}
            {{on "input" (fn this.update "plural")}}
          />
        </Setting>
        <Setting
          @for="track-primary"
          @name="Primary field"
          @help="Names each object. Usually title or name."
        >
          <input
            id="track-primary"
            type="text"
            class="field"
            placeholder=""
            value={{this.primary}}
            {{on "input" (fn this.update "primary")}}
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
      </:default>
      <:foot>
        <AsyncButton
          class="button"
          @onClick={{this.save}}
          @disabled={{not this.canSave}}
        >Create the track</AsyncButton>
      </:foot>
    </TrayPage>
  </template>
}
