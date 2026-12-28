import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import PowerSelect from 'ember-power-select/components/power-select';
import AsyncButton from '../ui/async-button.gjs';
import Toggle from '../ui/toggle.gjs';
import Setting from '../tray/setting.gjs';
import FieldOptions from './field-options.gjs';
import TrackPage from './page.gjs';

const REPEATABLE = [
  'select',
  'text',
  'textarea',
  'url',
  'number',
  'color',
  'date',
  'email',
  'tel',
  'datetime-local',
];

export default class FieldEditorComponent extends Component {
  @service field;
  @service router;
  @service tray;

  get canBeRequired() {
    return !['editorjs', 'file_uploader'].includes(this.field.inputType?.slug);
  }

  get canRepeat() {
    return REPEATABLE.includes(this.field.inputType?.slug);
  }

  get hasOptions() {
    return this.field.inputType?.slug === 'select' && !this.field.isLinked;
  }

  @action
  updatePlaceholder(event) {
    this.field.placeholder = event.target.value;
  }

  leave() {
    this.tray.markSaved();
    this.router.transitionTo('desk.track.fields');
  }

  @action
  async save() {
    if (await this.field.save()) this.leave();
  }

  @action
  async remove() {
    if (
      !confirm(
        `Remove the field ${this.args.slug}? The saved data stays in the objects.`,
      )
    )
      return;
    await this.field.remove();
    this.leave();
  }

  <template>
    <TrackPage @isGuarded={{true}}>
      <:default>
        <h2 class="section-title">{{@slug}}</h2>

        <Setting
          @for="field-placeholder"
          @name="Placeholder"
          @help="Describes the field in forms."
        >
          <input
            id="field-placeholder"
            type="text"
            class="field"
            value={{this.field.placeholder}}
            {{on "input" this.updatePlaceholder}}
          />
        </Setting>

        {{#if this.field.isPrimary}}
          <Setting
            @for="field-unique"
            @name="Unique"
            @help="Refuses two objects with the same value."
          >
            <Toggle
              id="field-unique"
              @value={{this.field.isUnique}}
              @onToggle={{fn this.field.set "isUnique"}}
            />
          </Setting>
        {{else}}
          <Setting
            @for="field-linked"
            @name="Point to another track"
            @help="Links the objects of another track."
          >
            <Toggle
              id="field-linked"
              @value={{this.field.isLinked}}
              @onToggle={{this.field.setLinked}}
            />
          </Setting>

          {{#if this.field.isLinked}}
            <Setting @name="Linked track">
              <PowerSelect
                @selected={{this.field.linkedType}}
                @options={{this.field.linkableTypes}}
                @onChange={{fn this.field.set "linkedType"}}
                @placeholder="Choose a track"
                as |slug|
              >{{slug}}</PowerSelect>
            </Setting>
          {{/if}}

          <Setting @name="Input type">
            <PowerSelect
              @selected={{this.field.inputType}}
              @options={{this.field.availableInputTypes}}
              @onChange={{fn this.field.set "inputType"}}
              @placeholder="Choose an input type"
              as |type|
            >{{type.title}}</PowerSelect>
          </Setting>

          {{#if this.hasOptions}}
            <FieldOptions />
          {{/if}}

          {{#if this.canBeRequired}}
            <Setting
              @for="field-required"
              @name="Required"
              @help="An object cannot be published without it."
            >
              <Toggle
                id="field-required"
                @value={{this.field.isRequired}}
                @onToggle={{fn this.field.set "isRequired"}}
              />
            </Setting>
          {{/if}}

          {{#if this.canRepeat}}
            <Setting
              @for="field-multiple"
              @name="Multiple"
              @help="Allows more than one entry."
            >
              <Toggle
                id="field-multiple"
                @value={{this.field.isMultiple}}
                @onToggle={{fn this.field.set "isMultiple"}}
              />
            </Setting>
          {{/if}}

          <Setting
            @for="field-listed"
            @name="Show in the table"
            @help="Adds a column to the table."
          >
            <Toggle
              id="field-listed"
              @value={{this.field.isListed}}
              @onToggle={{fn this.field.set "isListed"}}
            />
          </Setting>
          <Setting
            @for="field-searchable"
            @name="Searchable"
            @help="Adds the field to the table filter."
          >
            <Toggle
              id="field-searchable"
              @value={{this.field.isSearchable}}
              @onToggle={{fn this.field.set "isSearchable"}}
            />
          </Setting>
          <Setting
            @for="field-sortable"
            @name="Sortable"
            @help="Lets the table sort by it."
          >
            <Toggle
              id="field-sortable"
              @value={{this.field.isSortable}}
              @onToggle={{fn this.field.set "isSortable"}}
            />
          </Setting>
        {{/if}}
      </:default>
      <:foot>
        <AsyncButton class="button" @onClick={{this.save}}>Save</AsyncButton>
        {{#unless this.field.isPrimary}}
          <AsyncButton
            class="text-button danger"
            @onClick={{this.remove}}
          >Remove the field</AsyncButton>
        {{/unless}}
      </:foot>
    </TrackPage>
  </template>
}
