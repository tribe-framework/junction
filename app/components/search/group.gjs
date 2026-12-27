import { on } from '@ember/modifier';
import { fn } from '@ember/helper';

const SearchGroup = <template>
  <section class='mt-5' aria-label={{@title}}>
    <h2 class='h5 fw-normal d-flex align-items-center gap-2 mb-3'>
      <i class='fa-solid {{@icon}}'></i>
      {{@title}}
      <span class='badge text-bg-light fw-light'>{{@group.found}}</span>
    </h2>

    {{#if @group.hits.length}}
      {{yield @group.hits}}
      {{#if @group.hasMore}}
        <button
          type='button'
          class='btn btn-sm btn-outline-primary mt-3'
          disabled={{@group.isLoading}}
          {{on 'click' (fn @onMore @name)}}
        >{{if @group.isLoading 'Loading' 'Show more'}}</button>
      {{/if}}
    {{else}}
      <p class='text-body-secondary mb-0'>No matches</p>
    {{/if}}
  </section>
</template>;

export default SearchGroup;
