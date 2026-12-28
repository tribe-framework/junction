import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array, get } from '@ember/helper';
import PowerSelect from 'ember-power-select/components/power-select';

export default class SelectFieldComponent extends Component {
  @service object;
  @service store;
  @service types;

  get linkedType() {
    return this.types.linkedTypeOf(this.args.field);
  }

  get titleSlug() {
    return this.linkedType ? this.types.primaryOf(this.linkedType) : 'title';
  }

  get options() {
    const { linkedType } = this;
    if (linkedType) {
      return this.store
        .peekAll(linkedType)
        .filter((record) => record.id && record.id !== '0')
        .map((record) => record.modules);
    }
    const { input_options: options } = this.args.field;
    return Array.isArray(options) ? options : [];
  }

  get value() {
    return this.args.values[this.args.field.input_slug];
  }

  get selected() {
    return this.options.find(({ slug }) => slug === this.value) ?? null;
  }

  get selectedMany() {
    const slugs = [this.value ?? []].flat();
    return slugs
      .map((value) => this.options.find(({ slug }) => slug === value))
      .filter(Boolean);
  }

  get links() {
    if (!this.linkedType || this.object.viaPublicForm) return [];
    return this.args.field.input_multiple
      ? this.selectedMany
      : [this.selected].filter(Boolean);
  }

  @action
  change(option) {
    this.args.onChange(this.args.field.input_slug, option?.slug ?? null);
  }

  @action
  changeMany(options) {
    this.args.onChange(this.args.field.input_slug, [
      ...new Set(options.map(({ slug }) => slug)),
    ]);
  }

  <template>
    {{#if @field.input_multiple}}
      <PowerSelect
        @multiple={{true}}
        @selected={{this.selectedMany}}
        @options={{this.options}}
        @searchEnabled={{true}}
        @searchField={{this.titleSlug}}
        @onChange={{this.changeMany}}
        as |option|
      >{{get option this.titleSlug}}</PowerSelect>
    {{else}}
      <PowerSelect
        @triggerId={{@inputId}}
        @selected={{this.selected}}
        @options={{this.options}}
        @searchEnabled={{true}}
        @searchField={{this.titleSlug}}
        @allowClear={{true}}
        @onChange={{this.change}}
        as |option|
      >{{get option this.titleSlug}}</PowerSelect>
    {{/if}}
    {{#if this.links}}
      <div class="actions">
        {{#each this.links key="id" as |linked|}}
          <LinkTo
            @route="desk.object"
            @models={{array this.linkedType linked.id}}
            class="text-button link"
          >Open {{get linked this.titleSlug}}</LinkTo>
        {{/each}}
      </div>
    {{/if}}
  </template>
}
