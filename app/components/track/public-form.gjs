import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { fn, get } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import AsyncButton from '../ui/async-button.gjs';
import CopyButton from '../ui/copy-button.gjs';
import Toggle from '../ui/toggle.gjs';
import Setting from '../tray/setting.gjs';
import UploadDropzone from '../uploads/dropzone.gjs';
import TrackPage from './page.gjs';

export default class PublicFormComponent extends Component {
  @service track;
  @service tray;
  @service types;

  form = this.track.current.public_form ?? {};

  @tracked isLive = this.form.is_live === true;
  @tracked title = this.form.title ?? '';
  @tracked description = this.form.description ?? '';
  @tracked buttonText = this.form.button_text ?? '';
  @tracked thankyouText = this.form.thankyou_text ?? '';
  @tracked coverUrl = this.form.cover_url ?? '';
  @tracked shown = this.form.modules ? JSON.parse(this.form.modules) : {};

  get url() {
    return `${window.location.origin}/public/form/${this.track.slug}`;
  }

  @action
  update(key, event) {
    this[key] = event.target.value;
  }

  @action
  set(key, value) {
    this[key] = value;
  }

  @action
  setShown(field, isShown) {
    this.shown = { ...this.shown, [field]: isShown };
  }

  @action
  setCover(file) {
    this.coverUrl = file.lg?.url ?? file.url;
    this.tray.markUnsaved();
  }

  @action
  async save() {
    await this.types.update(this.track.slug, {
      public_form: {
        is_live: this.isLive,
        title: this.title,
        button_text: this.buttonText,
        thankyou_text: this.thankyouText,
        description: this.description,
        cover_url: this.coverUrl,
        modules: JSON.stringify(this.shown),
      },
    });
    this.tray.markSaved();
  }

  <template>
    <TrackPage @isGuarded={{true}}>
      <:default>
        <Setting
          @for="form-live"
          @name="Live"
          @help="Anyone with the link can submit the form."
        >
          <Toggle
            id="form-live"
            @value={{this.isLive}}
            @onToggle={{fn this.set "isLive"}}
          />
        </Setting>
        {{#if this.isLive}}
          <Setting @for="form-title" @name="Title">
            <input
              id="form-title"
              type="text"
              class="field"
              placeholder=""
              value={{this.title}}
              {{on "input" (fn this.update "title")}}
            />
          </Setting>
          <Setting @for="form-description" @name="Description">
            <textarea
              id="form-description"
              class="field"
              rows="2"
              value={{this.description}}
              {{on "input" (fn this.update "description")}}
            ></textarea>
          </Setting>
          <Setting @for="form-button" @name="Button text">
            <input
              id="form-button"
              type="text"
              class="field"
              placeholder=""
              value={{this.buttonText}}
              {{on "input" (fn this.update "buttonText")}}
            />
          </Setting>
          <Setting
            @for="form-thanks"
            @name="Thank you text"
            @help="Shown after the form is sent."
          >
            <textarea
              id="form-thanks"
              class="field"
              rows="2"
              value={{this.thankyouText}}
              {{on "input" (fn this.update "thankyouText")}}
            ></textarea>
          </Setting>
          <Setting
            @for="form-cover"
            @name="Cover image"
            @help="700 pixels wide."
          >
            <input
              id="form-cover"
              type="text"
              class="field"
              placeholder="https://"
              value={{this.coverUrl}}
              {{on "input" (fn this.update "coverUrl")}}
            />
            <UploadDropzone @onUpload={{this.setCover}} />
          </Setting>

          <h2 class="section-title">Fields in the form</h2>
          {{#each this.track.current.modules key="input_slug" as |field|}}
            <label class="row row-line">
              <span class="row-title">{{if
                  field.input_placeholder
                  field.input_placeholder
                  field.input_slug
                }}{{if field.input_required " (required)"}}</span>
              <Toggle
                @value={{get this.shown field.input_slug}}
                @onToggle={{fn this.setShown field.input_slug}}
              />
            </label>
          {{/each}}
        {{/if}}
      </:default>
      <:foot>
        <AsyncButton class="button" @onClick={{this.save}}>Save</AsyncButton>
        {{#if this.isLive}}
          <CopyButton @text={{this.url}} @label="Copy form link" />
          <a
            class="text-button"
            href={{this.url}}
            target="_blank"
            rel="noopener noreferrer"
          >Open the form</a>
        {{/if}}
      </:foot>
    </TrackPage>
  </template>
}
