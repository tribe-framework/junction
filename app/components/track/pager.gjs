import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import eq from 'ember-truth-helpers/helpers/eq';

const LENGTHS = [5, 10, 25, 50, 100, 250, 500];

export default class TrackPagerComponent extends Component {
  @service track;

  get range() {
    const { objects, total, view } = this.track;
    if (!total) return 'No objects';
    const start = (view.page - 1) * view.pageLength + 1;
    const end = start + (objects?.length ?? view.pageLength) - 1;
    return `${start}-${Math.min(end, total)} of ${total}`;
  }

  get previousPage() {
    return this.track.view.page - 1;
  }

  get nextPage() {
    return this.track.view.page + 1;
  }

  get isFirst() {
    return this.previousPage < 1;
  }

  get isLast() {
    return this.nextPage > this.track.pageCount;
  }

  get pages() {
    return Array.from({ length: this.track.pageCount }, (_, i) => i + 1);
  }

  @action
  jump(event) {
    this.track.setPage(Number(event.target.value));
  }

  @action
  resize(event) {
    this.track.setPageLength(Number(event.target.value));
  }

  <template>
    <div class="pager">
      <span class="muted">{{this.range}}</span>
      <button
        type="button"
        class="text-button"
        disabled={{this.isFirst}}
        {{on "click" (fn this.track.setPage this.previousPage)}}
      >Previous</button>
      <select class="field" aria-label="Page" {{on "change" this.jump}}>
        {{#each this.pages as |page|}}
          <option value={{page}} selected={{eq page this.track.view.page}}>Page
            {{page}}</option>
        {{/each}}
      </select>
      <button
        type="button"
        class="text-button"
        disabled={{this.isLast}}
        {{on "click" (fn this.track.setPage this.nextPage)}}
      >Next</button>
      <select
        class="field"
        aria-label="Rows on a page"
        {{on "change" this.resize}}
      >
        {{#each LENGTHS as |length|}}
          <option
            value={{length}}
            selected={{eq length this.track.view.pageLength}}
          >{{length}} rows</option>
        {{/each}}
      </select>
    </div>
  </template>
}
