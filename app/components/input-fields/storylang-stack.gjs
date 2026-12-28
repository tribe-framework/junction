import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';

export default class StorylangStackFieldComponent extends Component {
  @service types;

  get description() {
    return (
      this.args.values[this.args.field.input_slug]?.platformDescription ??
      this.types.webapp.project_description ??
      ''
    );
  }

  @action
  update(event) {
    this.args.onChange(this.args.field.input_slug, {
      platformDescription: event.target.value,
    });
  }

  <template>
    <textarea
      id={{@inputId}}
      class="field"
      rows="6"
      placeholder="Describe your platform"
      value={{this.description}}
      {{on "input" this.update}}
    ></textarea>
  </template>
}
