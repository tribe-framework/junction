import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array, fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import { TrackedObject } from 'tracked-built-ins';
import eq from 'ember-truth-helpers/helpers/eq';
import AsyncButton from '../ui/async-button.gjs';
import TrayPage from '../tray/page.gjs';
import CheckboxField from '../input-fields/checkbox.gjs';
import CsvFileField from '../input-fields/csv-file.gjs';
import EditorjsField from '../input-fields/editorjs.gjs';
import FileUploaderField from '../input-fields/file-uploader.gjs';
import HtmlFileField from '../input-fields/html-file.gjs';
import MdFileField from '../input-fields/md-file.gjs';
import SelectField from '../input-fields/select.gjs';
import SingleFileField from '../input-fields/single-file.gjs';
import StorylangStackField from '../input-fields/storylang-stack.gjs';
import TextareaField from '../input-fields/textarea.gjs';
import TextField from '../input-fields/text.gjs';
import TypeoutField from '../input-fields/typeout.gjs';
import UuidV4Field from '../input-fields/uuid-v4.gjs';
import VisualGuideField from '../input-fields/visual-guide.gjs';

const INPUTS = {
  checkbox: CheckboxField,
  'csv-file': CsvFileField,
  editorjs: EditorjsField,
  file_uploader: FileUploaderField,
  'html-file': HtmlFileField,
  json: TextareaField,
  'md-file': MdFileField,
  select: SelectField,
  'single-file': SingleFileField,
  'storylang-stack': StorylangStackField,
  textarea: TextareaField,
  typeout: TypeoutField,
  'uuid-v4': UuidV4Field,
  'visual-guide': VisualGuideField,
};

const NOT_REPEATED = [
  'checkbox',
  'csv-file',
  'editorjs',
  'file_uploader',
  'html-file',
  'md-file',
  'select',
  'single-file',
  'storylang-stack',
  'typeout',
  'visual-guide',
];

const NOT_IN_BULK = [
  'csv-file',
  'editorjs',
  'file_uploader',
  'html-file',
  'md-file',
  'single-file',
];

const PRIVACY = 'content_privacy';

const PRIVACY_TITLES = {
  public: 'Public',
  private: 'Private',
  pending: 'For moderation',
  draft: 'Draft',
};

const inputOf = (field) => INPUTS[field.input_type] ?? TextField;

const isRepeated = (field) =>
  field.input_multiple === true && !NOT_REPEATED.includes(field.input_type);

const privacyTitle = (option) => PRIVACY_TITLES[option.slug] ?? option.title;

const helpOf = ({ input_placeholder: text, input_slug: slug }) =>
  text && ![slug, `enter ${slug}`].includes(text.toLowerCase()) ? text : '';

function toList(value) {
  if (Array.isArray(value)) return [...value];
  if (value && typeof value === 'object') return Object.values(value);
  return value ? [value] : [];
}

export default class ObjectEditorComponent extends Component {
  @service editorjs;
  @service object;
  @service router;
  @service track;
  @service tray;
  @service types;

  @tracked updatesSlug = false;
  values = new TrackedObject(this.initialValues);

  get type() {
    return this.types.json.modules[this.args.type];
  }

  get record() {
    return this.args.record ?? null;
  }

  get id() {
    return this.record?.id ?? (this.args.isBulk ? 'bulk' : 'new');
  }

  get initialValues() {
    const values = JSON.parse(JSON.stringify(this.record?.modules ?? {}));
    if (this.args.isBulk) return values;
    this.type.modules
      .filter((field) => field.input_multiple === true)
      .forEach((field) => {
        const list = toList(values[field.input_slug]);
        values[field.input_slug] =
          isRepeated(field) && !list.length ? [''] : list;
      });
    if (
      !this.record &&
      !this.object.viaPublicForm &&
      this.privacyOptions.some(({ slug }) => slug === 'draft')
    ) {
      values[PRIVACY] ??= 'draft';
    }
    return values;
  }

  get shownFields() {
    if (!this.object.viaPublicForm) return null;
    try {
      return JSON.parse(this.type.public_form.modules);
    } catch {
      return {};
    }
  }

  get fields() {
    const { shownFields } = this;
    const { isBulk } = this.args;
    return this.type.modules.filter((field) => {
      const { input_slug: slug, input_type: type } = field;
      if (type === 'hidden') return false;
      if (shownFields) return Boolean(shownFields[slug]);
      if (slug === PRIVACY) return false;
      return !(
        isBulk &&
        (field.input_primary ||
          field.input_multiple === true ||
          NOT_IN_BULK.includes(type))
      );
    });
  }

  get privacyOptions() {
    const field = this.type.modules.find(
      ({ input_slug: slug }) => slug === PRIVACY,
    );
    return Array.isArray(field?.input_options) ? field.input_options : [];
  }

  get title() {
    if (this.args.isBulk) return `${this.track.selection.length} selected`;
    return this.record
      ? this.object.titleOf(this.record)
      : `New ${this.type.name}`;
  }

  get canCopy() {
    const primary = this.type.modules.find((field) => field.input_primary);
    return !this.type.sendable && !this.type.readonly && !primary?.input_unique;
  }

  get saveLabel() {
    if (this.object.viaPublicForm)
      return this.type.public_form?.button_text || 'Send';
    return 'Save';
  }

  inputId = (field) => `${this.args.type}-${field.input_slug}-${this.id}`;

  @action
  change(slug, value) {
    this.values[slug] = value;
    this.tray.markUnsaved();
  }

  @action
  updateSlug() {
    this.updatesSlug =
      !this.updatesSlug &&
      confirm(
        'Update the slug when you save? This affects every object that points here.',
      );
  }

  @action
  changeTrack(event) {
    this.router.transitionTo('desk.object', event.target.value, 'new');
  }

  async collect() {
    const editors = this.type.modules.filter(
      (field) => field.input_type === 'editorjs',
    );
    for (const { input_slug: slug } of editors) {
      const editor = this.editorjs.instances[slug];
      if (editor) {
        await editor.isReady;
        this.values[slug] = await editor.save();
      }
    }
    const modules = { ...this.values };
    this.type.modules.filter(isRepeated).forEach(({ input_slug: slug }) => {
      if (Array.isArray(modules[slug])) {
        modules[slug] = modules[slug]
          .map((value) => (typeof value === 'string' ? value.trim() : value))
          .filter(Boolean);
      }
    });
    delete modules.slug_update;
    if (this.updatesSlug) modules.slug_update = true;
    if (this.object.viaPublicForm && !modules[PRIVACY]) {
      modules[PRIVACY] = 'private';
    }
    return modules;
  }

  missingFields(modules) {
    const privacy = modules[PRIVACY];
    if (this.type.sendable || !privacy || privacy === 'draft') return [];
    return this.type.modules.filter(
      (field) =>
        field.input_required === true &&
        [modules[field.input_slug] ?? []].flat().filter(Boolean).length === 0,
    );
  }

  leave() {
    this.tray.markSaved();
    if (this.args.onSaved) this.args.onSaved();
    else if (this.args.isBulk) this.router.transitionTo('desk.track.index');
    else this.tray.back();
  }

  @action
  async save() {
    const modules = await this.collect();
    const missing = this.missingFields(modules);
    if (missing.length) {
      alert(
        `Fill the required fields: ${missing.map((field) => field.input_slug).join(', ')}.`,
      );
      return;
    }
    if (this.record) {
      await this.object.update(this.args.type, this.record.id, modules);
    } else {
      await this.object.create(this.args.type, modules);
    }
    this.leave();
  }

  @action
  async saveMany() {
    const { selection } = this.track;
    const modules = Object.fromEntries(
      Object.entries(this.values).filter(([, value]) => value !== undefined),
    );
    await this.object.updateMany(this.args.type, selection, modules);
    this.track.selectNone();
    this.track.load();
    this.leave();
  }

  @action
  async copy() {
    if (!confirm(`Make a copy of ${this.title}?`)) return;
    const copy = await this.object.copy(this.record);
    this.router.transitionTo('desk.object', this.args.type, copy.id);
  }

  @action
  async remove() {
    if (!confirm(`Delete ${this.title}?`)) return;
    this.tray.markSaved();
    await this.object.remove(this.args.type, [this.record.id]);
    this.leave();
  }

  <template>
    <TrayPage @title={{this.title}}>
      <:kind>
        {{#if this.record}}
          {{this.type.name}}
          #{{this.record.id}},
          {{this.record.modules.slug}}
          <button
            type="button"
            class="text-button link"
            aria-pressed="{{this.updatesSlug}}"
            {{on "click" this.updateSlug}}
          >{{if
              this.updatesSlug
              "The slug updates when you save"
              "Update slug"
            }}</button>
        {{else if @isBulk}}
          {{this.type.plural}}. Only the fields that you fill are changed.
        {{else if this.object.viaPublicForm}}
          {{this.type.plural}}
        {{else}}
          <label class="track-choice">Track
            <select class="field" {{on "change" this.changeTrack}}>
              {{#each this.types.writableTracks key="slug" as |track|}}
                <option
                  value={{track.slug}}
                  selected={{eq track.slug @type}}
                >{{track.name}}</option>
              {{/each}}
            </select>
          </label>
        {{/if}}
      </:kind>
      <:default>
        {{yield}}
        {{#each this.fields key="input_slug" as |field|}}
          <div class="setting">
            <label class="setting-name" for={{this.inputId field}}>{{if
                this.object.viaPublicForm
                (if
                  field.input_placeholder
                  field.input_placeholder
                  field.input_slug
                )
                field.input_slug
              }}{{if field.input_required " *"}}</label>
            <div class="setting-value">
              {{#let (inputOf field) as |Input|}}
                <Input
                  @field={{field}}
                  @type={{@type}}
                  @id={{this.id}}
                  @inputId={{this.inputId field}}
                  @values={{this.values}}
                  @onChange={{this.change}}
                />
              {{/let}}
              {{#unless this.object.viaPublicForm}}
                <span class="muted setting-help">{{helpOf field}}</span>
              {{/unless}}
            </div>
          </div>
        {{/each}}
      </:default>
      <:foot>
        {{#unless this.object.viaPublicForm}}
          {{#if this.privacyOptions.length}}
            <div class="segments" role="group" aria-label="Privacy">
              {{#each this.privacyOptions key="slug" as |option|}}
                <button
                  type="button"
                  class="segment"
                  title={{option.title}}
                  aria-pressed="{{eq this.values.content_privacy option.slug}}"
                  {{on "click" (fn this.change "content_privacy" option.slug)}}
                >{{privacyTitle option}}</button>
              {{/each}}
            </div>
          {{/if}}
        {{/unless}}
        <AsyncButton
          class="button"
          @onClick={{if @isBulk this.saveMany this.save}}
        >{{this.saveLabel}}</AsyncButton>
        {{#if this.record}}
          {{#if this.canCopy}}
            <AsyncButton
              class="text-button"
              @onClick={{this.copy}}
            >Copy</AsyncButton>
          {{/if}}
          <LinkTo
            @route="desk.object-json"
            @models={{array @type this.record.id}}
            class="text-button"
          >JSON</LinkTo>
          <AsyncButton
            class="text-button danger"
            @onClick={{this.remove}}
          >Delete</AsyncButton>
        {{/if}}
      </:foot>
    </TrayPage>
  </template>
}
