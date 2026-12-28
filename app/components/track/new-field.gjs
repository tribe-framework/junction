import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import not from 'ember-truth-helpers/helpers/not';
import AsyncButton from '../ui/async-button.gjs';
import Setting from '../tray/setting.gjs';
import TrackPage from './page.gjs';

export default class NewFieldComponent extends Component {
  @service field;
  @service router;
  @service track;

  @tracked name = '';

  @action
  update(event) {
    this.name = event.target.value;
  }

  @action
  async save() {
    this.field.track = this.track.slug;
    const slug = await this.field.create(this.name.trim());
    if (slug) this.router.transitionTo('desk.track.field', slug);
  }

  <template>
    <TrackPage>
      <:default>
        <Setting
          @for="field-name"
          @name="Field name"
          @help="For example body, publishing date or description."
        >
          <input
            id="field-name"
            type="text"
            class="field"
            value={{this.name}}
            {{on "input" this.update}}
          />
        </Setting>
      </:default>
      <:foot>
        <AsyncButton
          class="button"
          @onClick={{this.save}}
          @disabled={{not this.name}}
        >Add the field</AsyncButton>
      </:foot>
    </TrackPage>
  </template>
}
