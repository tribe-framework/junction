import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import eq from 'ember-truth-helpers/helpers/eq';
import ReorderList from '../ui/reorder-list.gjs';
import TrackPage from './page.gjs';

export default class TrackFieldsComponent extends Component {
  @service field;
  @service track;
  @service types;

  noteOf = (field) => {
    const linked = this.types.json.modules[this.types.linkedTypeOf(field)];
    if (linked) return `Points to ${linked.plural}`;
    const inputType = this.field.inputTypes.find(
      ({ slug }) => slug === field.input_type,
    );
    return inputType?.title ?? field.input_type;
  };

  @action
  async reorder(slugs) {
    this.field.track = this.track.slug;
    await this.field.reorder(slugs);
  }

  <template>
    <TrackPage>
      <:default>
        <ReorderList @onSave={{this.reorder}}>
          {{#each this.track.current.modules key="input_slug" as |field|}}
            <div class="row row-line" data-slug={{field.input_slug}}>
              <span
                class="drag-handle"
                title="Drag to reorder"
                aria-hidden="true"
              ></span>
              {{#if (eq field.input_slug "content_privacy")}}
                <span class="row-title">{{field.input_slug}}</span>
                <span class="muted">Privacy</span>
              {{else}}
                <LinkTo
                  @route="desk.track.field"
                  @model={{field.input_slug}}
                  class="row-title"
                >{{field.input_slug}}</LinkTo>
                <span class="muted">{{this.noteOf field}}</span>
              {{/if}}
            </div>
          {{/each}}
        </ReorderList>
      </:default>
      <:foot>
        <LinkTo @route="desk.track.new-field" class="button">Add a field</LinkTo>
      </:foot>
    </TrackPage>
  </template>
}
