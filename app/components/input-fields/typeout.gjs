import Component from '@glimmer/component';
import { action } from '@ember/object';
import { get } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';

export default class TypeoutFieldComponent extends Component {
  @tracked isEditing = false;
  editor = null;

  mount = modifier((element) => {
    let isGone = false;
    window.tinymce
      .init({
        target: element,
        plugins: 'advlist link image lists',
        license_key: 'gpl',
      })
      .then(([editor]) => {
        if (isGone) editor?.remove();
        else this.editor = editor;
      });
    return () => {
      isGone = true;
      this.editor?.remove();
      this.editor = null;
    };
  });

  @action
  edit() {
    this.isEditing = true;
  }

  @action
  keep() {
    this.args.onChange(this.args.field.input_slug, this.editor.getContent());
    this.isEditing = false;
  }

  <template>
    {{#if this.isEditing}}
      <textarea id={{@inputId}} class="field" {{this.mount}}>{{get
          @values
          @field.input_slug
        }}</textarea>
      <button
        type="button"
        class="text-button link"
        {{on "click" this.keep}}
      >Keep this text</button>
    {{else}}
      <textarea
        id={{@inputId}}
        class="field"
        rows="3"
        disabled
        value={{get @values @field.input_slug}}
      ></textarea>
      <button
        type="button"
        class="text-button link"
        {{on "click" this.edit}}
      >Edit the text</button>
    {{/if}}
  </template>
}
