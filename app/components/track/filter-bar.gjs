import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { fn, get } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';

export default class TrackFilterBarComponent extends Component {
  @service track;
  @service types;

  @tracked query = this.track.view.query;
  @tracked filters = { ...this.track.view.filters };
  @tracked isOpen = Object.keys(this.track.activeFilters).length > 0;

  get fields() {
    return [
      'id',
      ...this.track.current.modules
        .filter((field) => field.list_searchable)
        .map((field) => field.input_slug),
      'content_privacy',
    ];
  }

  @action
  update(event) {
    this.query = event.target.value;
  }

  @action
  updateFilter(field, event) {
    this.filters = { ...this.filters, [field]: event.target.value };
  }

  @action
  search(event) {
    event.preventDefault();
    this.track.search(this.query);
  }

  @action
  filter(event) {
    event.preventDefault();
    this.track.setFilters(this.filters);
  }

  @action
  toggle() {
    this.isOpen = !this.isOpen;
  }

  @action
  clear() {
    this.query = '';
    this.filters = {};
    this.isOpen = false;
    this.track.clearFilters();
  }

  <template>
    <div class="filter-bar">
      <form role="search" class="inline" {{on "submit" this.search}}>
        <input
          type="search"
          class="field"
          aria-label="Search {{this.types.pluralOf this.track.current}}"
          placeholder="Search {{this.types.pluralOf this.track.current}}"
          value={{this.query}}
          {{on "input" this.update}}
        />
      </form>
      <button
        type="button"
        class="choice"
        aria-expanded="{{this.isOpen}}"
        {{on "click" this.toggle}}
      >Filter</button>
      {{#if this.track.isFiltered}}
        <button
          type="button"
          class="choice"
          {{on "click" this.clear}}
        >Clear</button>
      {{/if}}
      <button
        type="button"
        class="choice"
        aria-pressed="{{this.track.showsAllFields}}"
        {{on "click" this.track.toggleAllFields}}
      >All fields</button>
    </div>

    {{#if this.isOpen}}
      <form class="filter-fields" {{on "submit" this.filter}}>
        {{#each this.fields as |field|}}
          <input
            type="text"
            class="field"
            aria-label={{field}}
            placeholder={{field}}
            value={{get this.filters field}}
            {{on "input" (fn this.updateFilter field)}}
          />
        {{/each}}
        <button type="submit" class="button">Search</button>
      </form>
    {{/if}}
  </template>
}
